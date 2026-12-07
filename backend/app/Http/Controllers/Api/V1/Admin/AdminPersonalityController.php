<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\PersonalityDimension;
use App\Models\PersonalityEducationMaterial;
use App\Models\PersonalityQuestion;
use App\Models\PersonalityQuestionOption;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AdminPersonalityController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function dimensions(): JsonResponse
    {
        $dims = PersonalityDimension::orderBy('sort_order')->get()->map(static fn (PersonalityDimension $d) => [
            'id' => $d->id,
            'code' => $d->code,
            'name' => $d->name,
            'kid_label' => $d->kid_label,
            'description' => $d->description,
            'color_hex' => $d->color_hex,
            'icon_key' => $d->icon_key,
            'is_active' => $d->is_active,
            'tendencies' => collect(PersonalityDimension::TENDENCY_CATALOG[$d->code] ?? [])
                ->map(static fn (string $label, string $code) => ['code' => $code, 'label' => $label])
                ->values()
                ->all(),
        ]);

        return response()->json([
            'success' => true,
            'data' => $dims,
            'meta' => [
                // Sengaja TANPA 'omnivert' agar tidak dapat dipetakan sebagai hasil asesmen otomatis
                'valid_social_signals' => [
                    ['code' => null, 'label' => 'Tidak ada sinyal spektrum sosial'],
                    ['code' => 'introvert_leaning', 'label' => 'Cenderung tenang / mandiri / kelompok kecil'],
                    ['code' => 'extrovert_leaning', 'label' => 'Cenderung ramai / interaksi kelompok'],
                    ['code' => 'balanced', 'label' => 'Campuran / seimbang'],
                    ['code' => 'situational', 'label' => 'Bergantung pada situasi'],
                ],
            ],
        ]);
    }

    // === BANK PERTANYAAN KEPRIBADIAN ===

    public function questions(Request $request): JsonResponse
    {
        $gradeBand = $request->query('grade_band');
        $dimensionId = $request->query('dimension_id');
        $isActive = $request->query('is_active');
        $search = trim((string) $request->query('search', ''));

        $items = PersonalityQuestion::with([
            'dimension:id,code,name,color_hex',
            'options',
        ])
            ->withCount('answers')
            ->when($gradeBand, fn ($q) => $q->where('grade_band', $gradeBand))
            ->when($dimensionId, fn ($q) => $q->where('dimension_id', (int) $dimensionId))
            ->when($isActive !== null && $isActive !== '', fn ($q) => $q->where('is_active', filter_var($isActive, FILTER_VALIDATE_BOOLEAN)))
            ->when($search !== '', fn ($q) => $q->where(function ($sub) use ($search) {
                $sub->where('prompt_text', 'like', "%{$search}%")
                    ->orWhere('context_story', 'like', "%{$search}%")
                    ->orWhere('code', 'like', "%{$search}%");
            }))
            ->orderBy('grade_band')
            ->orderBy('dimension_id')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        $activeByBand = PersonalityQuestion::where('is_active', true)
            ->selectRaw('grade_band, COUNT(*) as total')
            ->groupBy('grade_band')
            ->pluck('total', 'grade_band');

        return response()->json([
            'success' => true,
            'data' => $items,
            'meta' => [
                'active_count_by_band' => [
                    '1-2' => (int) ($activeByBand['1-2'] ?? 0),
                    '3-4' => (int) ($activeByBand['3-4'] ?? 0),
                    '5-6' => (int) ($activeByBand['5-6'] ?? 0),
                ],
                'total_items' => $items->count(),
            ],
        ]);
    }

    public function storeQuestion(Request $request): JsonResponse
    {
        $validated = $this->validateQuestion($request, false);
        $dim = PersonalityDimension::findOrFail((int) $validated['dimension_id']);
        $this->assertValidOptionTendencies($dim->code, $validated['options']);

        $bandSlug = str_replace('-', '', $validated['grade_band']);
        $code = ! empty($validated['code'])
            ? Str::upper(trim($validated['code']))
            : "PERS_{$bandSlug}_".Str::upper(Str::substr($dim->code, 0, 3)).'_'.Str::upper(Str::random(4));
        if (PersonalityQuestion::withTrashed()->where('code', $code)->exists()) {
            $code .= '_'.Str::upper(Str::random(3));
        }

        $question = DB::transaction(function () use ($validated, $dim, $code, $request): PersonalityQuestion {
            $maxOrder = (int) PersonalityQuestion::where('grade_band', $validated['grade_band'])->max('sort_order');
            $created = PersonalityQuestion::create([
                'code' => $code,
                'dimension_id' => $dim->id,
                'grade_band' => $validated['grade_band'],
                'prompt_text' => $validated['prompt_text'],
                'context_story' => $validated['context_story'] ?? null,
                'illustration_key' => $validated['illustration_key'] ?? $dim->icon_key,
                'audio_transcript' => $validated['audio_transcript']
                    ?? trim((! empty($validated['context_story']) ? $validated['context_story'].' ' : '').$validated['prompt_text']),
                'sort_order' => $validated['sort_order'] ?? ($maxOrder + 1),
                'is_active' => (bool) ($validated['is_active'] ?? true),
                'created_by' => $request->user()->id,
            ]);

            $labels = ['A', 'B', 'C', 'D'];
            foreach (array_values($validated['options']) as $idx => $opt) {
                $tCode = $opt['tendency_code'];
                PersonalityQuestionOption::create([
                    'question_id' => $created->id,
                    'option_label' => $opt['option_label'] ?? ($labels[$idx] ?? (string) ($idx + 1)),
                    'option_text' => $opt['option_text'],
                    'tendency_code' => $tCode,
                    'tendency_label' => $opt['tendency_label'] ?? PersonalityDimension::tendencyLabelFor($dim->code, $tCode),
                    'behavior_summary' => $opt['behavior_summary'],
                    'social_spectrum_signal' => $opt['social_spectrum_signal'] ?? null,
                    'illustration_key' => $opt['illustration_key'] ?? null,
                    'sort_order' => $idx + 1,
                ]);
            }

            return $created->load(['dimension:id,code,name,color_hex', 'options']);
        });

        $this->auditLog->log(
            $request->user(),
            'personality_question.created',
            'PersonalityQuestion',
            $question->id,
            "Menambahkan pertanyaan kepribadian ({$question->grade_band} / {$dim->code}).",
            null,
            ['code' => $question->code, 'grade_band' => $question->grade_band, 'dimension' => $dim->code],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan kepribadian berhasil ditambahkan.',
            'data' => $question,
        ], 201);
    }

    public function updateQuestion(Request $request, int $id): JsonResponse
    {
        $question = PersonalityQuestion::with('dimension')->findOrFail($id);
        $old = [
            'prompt_text' => $question->prompt_text,
            'grade_band' => $question->grade_band,
            'is_active' => $question->is_active,
        ];

        $validated = $this->validateQuestion($request, true);
        $targetDim = isset($validated['dimension_id'])
            ? PersonalityDimension::findOrFail((int) $validated['dimension_id'])
            : $question->dimension;

        if (isset($validated['options'])) {
            $this->assertValidOptionTendencies($targetDim->code, $validated['options']);
        }

        $updated = DB::transaction(function () use ($question, $validated, $targetDim): PersonalityQuestion {
            $question->update(array_filter([
                'dimension_id' => $validated['dimension_id'] ?? null,
                'grade_band' => $validated['grade_band'] ?? null,
                'prompt_text' => $validated['prompt_text'] ?? null,
                'context_story' => array_key_exists('context_story', $validated) ? $validated['context_story'] : null,
                'illustration_key' => $validated['illustration_key'] ?? null,
                'audio_transcript' => $validated['audio_transcript'] ?? null,
                'sort_order' => $validated['sort_order'] ?? null,
            ], static fn ($v) => $v !== null));

            if (array_key_exists('is_active', $validated)) {
                $question->update(['is_active' => (bool) $validated['is_active']]);
            }

            if (isset($validated['options'])) {
                $labels = ['A', 'B', 'C', 'D'];
                $keptIds = [];
                foreach (array_values($validated['options']) as $idx => $opt) {
                    $tCode = $opt['tendency_code'];
                    $payload = [
                        'option_label' => $opt['option_label'] ?? ($labels[$idx] ?? (string) ($idx + 1)),
                        'option_text' => $opt['option_text'],
                        'tendency_code' => $tCode,
                        'tendency_label' => $opt['tendency_label'] ?? PersonalityDimension::tendencyLabelFor($targetDim->code, $tCode),
                        'behavior_summary' => $opt['behavior_summary'],
                        'social_spectrum_signal' => $opt['social_spectrum_signal'] ?? null,
                        'illustration_key' => $opt['illustration_key'] ?? null,
                        'sort_order' => $idx + 1,
                    ];

                    if (! empty($opt['id'])) {
                        $existingOpt = PersonalityQuestionOption::where('id', (int) $opt['id'])
                            ->where('question_id', $question->id)
                            ->first();
                        if ($existingOpt) {
                            $existingOpt->update($payload);
                            $keptIds[] = $existingOpt->id;
                            continue;
                        }
                    }

                    $newOpt = PersonalityQuestionOption::create(array_merge($payload, ['question_id' => $question->id]));
                    $keptIds[] = $newOpt->id;
                }

                // Soft-delete opsi yang dihapus agar riwayat jawaban anak tetap utuh!
                PersonalityQuestionOption::where('question_id', $question->id)
                    ->whereNotIn('id', $keptIds)
                    ->delete();
            }

            return $question->fresh()->load(['dimension:id,code,name,color_hex', 'options'])->loadCount('answers');
        });

        $this->auditLog->log(
            $request->user(),
            'personality_question.updated',
            'PersonalityQuestion',
            $updated->id,
            "Memperbarui pertanyaan kepribadian #{$updated->id} ({$updated->code}).",
            $old,
            ['prompt_text' => $updated->prompt_text, 'grade_band' => $updated->grade_band, 'is_active' => $updated->is_active],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan kepribadian berhasil diperbarui.',
            'data' => $updated,
        ]);
    }

    /**
     * Selalu arsipkan (soft delete + is_active=false) — TIDAK PERNAH menghapus destruktif riwayat anak.
     */
    public function archiveQuestion(Request $request, int $id): JsonResponse
    {
        $question = PersonalityQuestion::withCount('answers')->findOrFail($id);
        $question->update(['is_active' => false]);
        $question->delete();

        $note = $question->answers_count > 0
            ? "Pertanyaan diarsipkan secara aman (riwayat {$question->answers_count} jawaban anak tetap terjaga)."
            : 'Pertanyaan kepribadian berhasil diarsipkan.';

        $this->auditLog->log(
            $request->user(),
            'personality_question.archived',
            'PersonalityQuestion',
            $question->id,
            "Mengarsipkan pertanyaan kepribadian {$question->code} (digunakan pada {$question->answers_count} jawaban).",
            null,
            ['answers_preserved' => $question->answers_count],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => $note,
            'data' => ['id' => $question->id, 'archived' => true, 'answers_preserved' => $question->answers_count],
        ]);
    }

    // === MATERI EDUKASI KEPRIBADIAN ===

    public function educationIndex(Request $request): JsonResponse
    {
        $sectionType = $request->query('section_type');
        $search = trim((string) $request->query('search', ''));

        $items = PersonalityEducationMaterial::query()
            ->when($sectionType, fn ($q) => $q->where('section_type', $sectionType))
            ->when($search !== '', fn ($q) => $q->where(function ($sub) use ($search) {
                $sub->where('title', 'like', "%{$search}%")
                    ->orWhere('summary', 'like', "%{$search}%")
                    ->orWhere('term_key', 'like', "%{$search}%");
            }))
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $items,
        ]);
    }

    public function storeEducation(Request $request): JsonResponse
    {
        $validated = $this->validateEducation($request, false);
        $slug = ! empty($validated['slug']) ? Str::slug($validated['slug']) : Str::slug($validated['title']);
        if (PersonalityEducationMaterial::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        // Pastikan istilah omnivert selalu ditandai is_popular_term_only = true
        $isPopularOnly = ($validated['term_key'] ?? null) === 'omnivert'
            ? true
            : (bool) ($validated['is_popular_term_only'] ?? false);

        $maxOrder = (int) PersonalityEducationMaterial::max('sort_order');
        $mat = PersonalityEducationMaterial::create(array_merge($validated, [
            'slug' => $slug,
            'is_popular_term_only' => $isPopularOnly,
            'sort_order' => $validated['sort_order'] ?? ($maxOrder + 1),
            'is_active' => (bool) ($validated['is_active'] ?? true),
            'created_by' => $request->user()->id,
        ]));

        $this->auditLog->log(
            $request->user(),
            'personality_education.created',
            'PersonalityEducationMaterial',
            $mat->id,
            "Menambahkan materi edukasi kepribadian: {$mat->title}.",
            null,
            ['slug' => $mat->slug, 'section_type' => $mat->section_type],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Materi edukasi kepribadian berhasil ditambahkan.',
            'data' => $mat,
        ], 201);
    }

    public function updateEducation(Request $request, int $id): JsonResponse
    {
        $mat = PersonalityEducationMaterial::findOrFail($id);
        $old = ['title' => $mat->title, 'is_active' => $mat->is_active];

        $validated = $this->validateEducation($request, true);
        if (($validated['term_key'] ?? $mat->term_key) === 'omnivert') {
            $validated['is_popular_term_only'] = true;
        }

        $mat->update($validated);
        $fresh = $mat->fresh();

        $this->auditLog->log(
            $request->user(),
            'personality_education.updated',
            'PersonalityEducationMaterial',
            $fresh->id,
            "Memperbarui materi edukasi kepribadian: {$fresh->title}.",
            $old,
            ['title' => $fresh->title, 'is_active' => $fresh->is_active],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Materi edukasi kepribadian berhasil diperbarui.',
            'data' => $fresh,
        ]);
    }

    public function archiveEducation(Request $request, int $id): JsonResponse
    {
        $mat = PersonalityEducationMaterial::findOrFail($id);
        $mat->update(['is_active' => false]);
        $mat->delete();

        $this->auditLog->log(
            $request->user(),
            'personality_education.archived',
            'PersonalityEducationMaterial',
            $mat->id,
            "Mengarsipkan materi edukasi kepribadian: {$mat->title}.",
            null,
            null,
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Materi edukasi kepribadian diarsipkan.',
        ]);
    }

    private function validateQuestion(Request $request, bool $isUpdate): array
    {
        $req = $isUpdate ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'code' => ['nullable', 'string', 'max:80'],
            'dimension_id' => [...$req, 'integer', 'exists:personality_dimensions,id'],
            'grade_band' => [...$req, 'string', Rule::in(['1-2', '3-4', '5-6'])],
            'prompt_text' => [...$req, 'string', 'min:8', 'max:500'],
            'context_story' => ['nullable', 'string', 'max:500'],
            'illustration_key' => ['nullable', 'string', 'max:60'],
            'audio_transcript' => ['nullable', 'string', 'max:800'],
            'sort_order' => ['nullable', 'integer', 'min:1', 'max:999'],
            'is_active' => ['sometimes', 'boolean'],
            'options' => [...$req, 'array', 'min:3', 'max:4'],
            'options.*.id' => ['nullable', 'integer'],
            'options.*.option_label' => ['nullable', 'string', 'max:10'],
            'options.*.option_text' => ['required', 'string', 'min:3', 'max:350'],
            'options.*.tendency_code' => ['required', 'string', 'max:50'],
            'options.*.tendency_label' => ['nullable', 'string', 'max:120'],
            'options.*.behavior_summary' => ['required', 'string', 'min:5', 'max:300'],
            // Tolak tegas 'omnivert' atau nilai tak sah pada social_spectrum_signal
            'options.*.social_spectrum_signal' => ['nullable', 'string', Rule::in(PersonalityDimension::VALID_SOCIAL_SIGNALS)],
            'options.*.illustration_key' => ['nullable', 'string', 'max:60'],
        ]);
    }

    private function assertValidOptionTendencies(string $dimensionCode, array $options): void
    {
        $allowed = PersonalityDimension::validTendenciesFor($dimensionCode);
        foreach ($options as $idx => $opt) {
            if (! in_array($opt['tendency_code'] ?? '', $allowed, true)) {
                throw ValidationException::withMessages([
                    "options.{$idx}.tendency_code" => ["Pemetaan kecenderungan '{$opt['tendency_code']}' tidak valid untuk dimensi {$dimensionCode}."],
                ]);
            }
        }
    }

    private function validateEducation(Request $request, bool $isUpdate): array
    {
        $req = $isUpdate ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'slug' => ['nullable', 'string', 'max:120'],
            'section_type' => [...$req, 'string', Rule::in(PersonalityEducationMaterial::VALID_SECTION_TYPES)],
            'term_key' => ['nullable', 'string', Rule::in(PersonalityEducationMaterial::VALID_TERM_KEYS)],
            'title' => [...$req, 'string', 'min:3', 'max:200'],
            'subtitle' => ['nullable', 'string', 'max:260'],
            'summary' => [...$req, 'string', 'min:10', 'max:600'],
            'is_popular_term_only' => ['sometimes', 'boolean'],
            'popular_term_notice' => ['nullable', 'string', 'max:600'],
            'body_paragraphs' => ['nullable', 'array'],
            'body_paragraphs.*' => ['required', 'string', 'max:1000'],
            'characteristics' => ['nullable', 'array'],
            'characteristics.*' => ['required', 'string', 'max:300'],
            'child_behavior_examples' => ['nullable', 'array'],
            'child_behavior_examples.*' => ['required', 'string', 'max:300'],
            'common_misunderstandings' => ['nullable', 'array'],
            'common_misunderstandings.*' => ['required', 'string', 'max:300'],
            'positive_potentials' => ['nullable', 'array'],
            'positive_potentials.*' => ['required', 'string', 'max:300'],
            'comfort_needs' => ['nullable', 'array'],
            'comfort_needs.*' => ['required', 'string', 'max:300'],
            'parent_guidance' => ['nullable', 'array'],
            'parent_guidance.*' => ['required', 'string', 'max:350'],
            'suggested_activities' => ['nullable', 'array'],
            'suggested_activities.*' => ['required', 'string', 'max:300'],
            'comparison_overview' => ['nullable', 'string', 'max:260'],
            'comparison_key_note' => ['nullable', 'string', 'max:260'],
            'sort_order' => ['nullable', 'integer', 'min:1', 'max:999'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
    }
}
