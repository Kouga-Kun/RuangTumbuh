<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminAuditLog;
use App\Models\InterestExplorationAnswer;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationQuestion;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AdminInterestExplorationController extends Controller
{
    public function domains(): JsonResponse
    {
        $domains = InterestExplorationDomain::query()
            ->withCount(['questions as active_questions_count' => fn ($q) => $q->where('is_active', true)])
            ->orderBy('sort_order')
            ->get()
            ->map(function (InterestExplorationDomain $d): array {
                $arr = $d->toPublicArray();
                $arr['active_questions_count'] = $d->active_questions_count;

                return $arr;
            })
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'domains' => $domains,
                'response_scale' => InterestExplorationQuestion::adminResponseOptions(),
            ],
        ]);
    }

    public function index(Request $request): JsonResponse
    {
        $band = $request->query('grade_band');
        $domainCode = $request->query('domain_code');
        $status = (string) $request->query('status', 'all'); // all | active | inactive | archived
        $search = trim((string) $request->query('search', ''));
        $perPage = max(10, min(150, (int) $request->integer('per_page', 44)));

        $query = $status === 'archived'
            ? InterestExplorationQuestion::onlyTrashed()
            : ($status === 'all' ? InterestExplorationQuestion::withTrashed() : InterestExplorationQuestion::query());

        $query->with('domain:id,code,name,short_name,domain_group,color_hex,related_riasec_codes')
            ->withCount('answers');

        if ($status === 'active') {
            $query->where('is_active', true);
        } elseif ($status === 'inactive') {
            $query->where('is_active', false);
        }

        if (is_string($band) && in_array($band, InterestExplorationQuestion::ALLOWED_BANDS, true)) {
            $query->where('grade_band', $band);
        }

        if (is_string($domainCode) && trim($domainCode) !== '') {
            $codeUpper = strtoupper(trim($domainCode));
            $query->whereHas('domain', fn ($dq) => $dq->where('code', $codeUpper));
        }

        if ($search !== '') {
            $like = '%' . $search . '%';
            $query->where(function ($sub) use ($like) {
                $sub->where('question_text', 'like', $like)
                    ->orWhere('code', 'like', $like);
            });
        }

        $paginated = $query
            ->orderBy('grade_band')
            ->orderBy('domain_id')
            ->orderBy('item_number')
            ->orderBy('id')
            ->paginate($perPage);

        $items = collect($paginated->items())->map(fn (InterestExplorationQuestion $q) => $this->formatQuestion($q))->values();

        return response()->json([
            'success' => true,
            'data' => [
                'summary' => $this->buildSummary(),
                'response_scale' => InterestExplorationQuestion::adminResponseOptions(),
                'items' => $items,
                'meta' => [
                    'current_page' => $paginated->currentPage(),
                    'last_page' => $paginated->lastPage(),
                    'per_page' => $paginated->perPage(),
                    'total' => $paginated->total(),
                ],
            ],
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $question = InterestExplorationQuestion::withTrashed()
            ->with(['domain', 'editor:id,name'])
            ->withCount('answers')
            ->findOrFail($id);

        $payload = $this->formatQuestion($question);
        $payload['editor_name'] = $question->editor?->name;
        $payload['history_protected'] = true;

        return response()->json([
            'success' => true,
            'data' => $payload,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'domain_code' => ['required', 'string', 'exists:interest_exploration_domains,code'],
            'grade_band' => ['required', 'string', Rule::in(InterestExplorationQuestion::ALLOWED_BANDS)],
            'item_number' => ['nullable', 'integer', 'min:1', 'max:99'],
            'question_text' => ['required', 'string', 'min:8', 'max:1000'],
            'is_active' => ['nullable', 'boolean'],
            'related_riasec_codes' => ['nullable', 'array'],
            'related_riasec_codes.*' => ['string', Rule::in(InterestExplorationDomain::RIASEC_CODES)],
        ]);

        $domain = InterestExplorationDomain::where('code', $validated['domain_code'])->firstOrFail();
        $band = $validated['grade_band'];

        // Check normalized duplicate text inside the entire bank
        $normNew = mb_strtolower((string) preg_replace('/\s+/u', ' ', trim($validated['question_text'])), 'UTF-8');
        $dup = InterestExplorationQuestion::query()
            ->where('grade_band', $band)
            ->get(['id', 'code', 'question_text'])
            ->first(fn ($q) => mb_strtolower((string) preg_replace('/\s+/u', ' ', trim($q->question_text)), 'UTF-8') === $normNew);
        if ($dup !== null) {
            throw ValidationException::withMessages([
                'question_text' => ["Teks pertanyaan sama dengan {$dup->code} pada kelompok kelas {$band}."],
            ]);
        }

        $nextItem = $validated['item_number'] ?? (
            (int) InterestExplorationQuestion::withTrashed()
                ->where('domain_id', $domain->id)
                ->where('grade_band', $band)
                ->max('item_number') + 1
        );

        $bandTag = 'G' . str_replace('-', '', $band);
        $code = sprintf('MF-MIN-%s-%s-%02d', $bandTag, $domain->code, $nextItem);
        if (InterestExplorationQuestion::withTrashed()->where('code', $code)->exists()) {
            $suffix = (int) InterestExplorationQuestion::withTrashed()->max('id') + 1;
            $code = sprintf('MF-MIN-%s-%s-%02d-X%d', $bandTag, $domain->code, $nextItem, $suffix);
        }

        $actor = $request->user();
        $question = InterestExplorationQuestion::create([
            'domain_id' => $domain->id,
            'code' => $code,
            'grade_band' => $band,
            'item_number' => $nextItem,
            'question_text' => trim($validated['question_text']),
            'response_options' => InterestExplorationQuestion::adminResponseOptions(),
            'related_riasec_codes' => $validated['related_riasec_codes'] ?? ($domain->related_riasec_codes ?? []),
            'source_version' => 'ADMIN_CUSTOM',
            'is_active' => (bool) ($validated['is_active'] ?? true),
            'sort_order' => (int) InterestExplorationQuestion::withTrashed()->max('sort_order') + 1,
            'updated_by' => $actor->id,
        ]);

        $question->load('domain');

        AdminAuditLog::create([
            'actor_id' => $actor->id,
            'actor_name' => $actor->name,
            'action' => 'interest_132_question_created',
            'entity_type' => 'interest_exploration_question',
            'entity_id' => $question->id,
            'description' => "Menambahkan pertanyaan Kenali Minatku {$question->code} ({$domain->short_name}, Kelas {$band}).",
            'new_values' => ['code' => $question->code, 'grade_band' => $band, 'is_active' => $question->is_active],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => "Pertanyaan {$question->code} berhasil ditambahkan.",
            'data' => $this->formatQuestion($question),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $question = InterestExplorationQuestion::withTrashed()->with('domain')->findOrFail($id);

        $validated = $request->validate([
            'domain_code' => ['sometimes', 'required', 'string', 'exists:interest_exploration_domains,code'],
            'grade_band' => ['sometimes', 'required', 'string', Rule::in(InterestExplorationQuestion::ALLOWED_BANDS)],
            'item_number' => ['sometimes', 'required', 'integer', 'min:1', 'max:99'],
            'question_text' => ['sometimes', 'required', 'string', 'min:8', 'max:1000'],
            'is_active' => ['sometimes', 'boolean'],
            'restore' => ['sometimes', 'boolean'],
            'related_riasec_codes' => ['nullable', 'array'],
            'related_riasec_codes.*' => ['string', Rule::in(InterestExplorationDomain::RIASEC_CODES)],
        ]);

        $old = [
            'question_text' => $question->question_text,
            'is_active' => $question->is_active,
            'domain_id' => $question->domain_id,
            'grade_band' => $question->grade_band,
        ];

        $domainId = $question->domain_id;
        if (isset($validated['domain_code'])) {
            $domainId = InterestExplorationDomain::where('code', $validated['domain_code'])->firstOrFail()->id;
        }

        if ($request->boolean('restore', false) && $question->trashed()) {
            $question->restore();
        }

        $question->update([
            'domain_id' => $domainId,
            'grade_band' => $validated['grade_band'] ?? $question->grade_band,
            'item_number' => $validated['item_number'] ?? $question->item_number,
            'question_text' => isset($validated['question_text']) ? trim($validated['question_text']) : $question->question_text,
            'is_active' => array_key_exists('is_active', $validated) ? (bool) $validated['is_active'] : $question->is_active,
            'related_riasec_codes' => array_key_exists('related_riasec_codes', $validated)
                ? ($validated['related_riasec_codes'] ?? [])
                : $question->related_riasec_codes,
            'updated_by' => $request->user()->id,
        ]);

        $question->load('domain')->loadCount('answers');

        AdminAuditLog::create([
            'actor_id' => $request->user()->id,
            'actor_name' => $request->user()->name,
            'action' => 'interest_132_question_updated',
            'entity_type' => 'interest_exploration_question',
            'entity_id' => $question->id,
            'description' => "Memperbarui pertanyaan Kenali Minatku {$question->code}. Histori jawaban anak tetap memakai snapshot asli.",
            'old_values' => $old,
            'new_values' => [
                'question_text' => $question->question_text,
                'is_active' => $question->is_active,
                'domain_id' => $question->domain_id,
                'grade_band' => $question->grade_band,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan berhasil diperbarui. Histori jawaban anak sebelumnya tetap terjaga.',
            'data' => $this->formatQuestion($question),
        ]);
    }

    /**
     * Non-destructive archive (soft delete) — protects already-answered history!
     */
    public function archive(Request $request, int $id): JsonResponse
    {
        $question = InterestExplorationQuestion::withTrashed()->findOrFail($id);
        $answerCount = InterestExplorationAnswer::where('question_id', $question->id)->count();

        if (! $question->trashed()) {
            $question->update([
                'is_active' => false,
                'updated_by' => $request->user()->id,
            ]);
            $question->delete();
        }

        AdminAuditLog::create([
            'actor_id' => $request->user()->id,
            'actor_name' => $request->user()->name,
            'action' => 'interest_132_question_archived',
            'entity_type' => 'interest_exploration_question',
            'entity_id' => $question->id,
            'description' => "Mengarsipkan pertanyaan {$question->code} secara non-destruktif ({$answerCount} jawaban historis tetap aman).",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => $answerCount > 0
                ? "Pertanyaan {$question->code} sudah pernah dijawab {$answerCount} kali sehingga diarsipkan secara aman (non-destruktif) tanpa menghapus histori anak."
                : "Pertanyaan {$question->code} berhasil diarsipkan (non-destruktif).",
        ]);
    }

    private function formatQuestion(InterestExplorationQuestion $q): array
    {
        $d = $q->domain;

        return [
            'id' => $q->id,
            'code' => $q->code,
            'grade_band' => $q->grade_band,
            'item_number' => $q->item_number,
            'domain_id' => $q->domain_id,
            'domain_code' => $d?->code ?? '',
            'domain_name' => $d?->name ?? '',
            'domain_short_name' => $d?->short_name ?? '',
            'domain_group' => $d?->domain_group ?? InterestExplorationDomain::GROUP_RIASEC,
            'domain_color_hex' => $d?->color_hex ?? '#2563EB',
            'related_riasec_codes' => $q->related_riasec_codes ?? ($d?->related_riasec_codes ?? []),
            'question_text' => $q->question_text,
            'response_options' => InterestExplorationQuestion::adminResponseOptions(),
            'source_version' => $q->source_version,
            'is_active' => $q->trashed() ? false : $q->is_active,
            'is_archived' => $q->trashed(),
            'answers_count' => (int) ($q->answers_count ?? 0),
            'updated_at' => $q->updated_at?->toIso8601String(),
        ];
    }

    private function buildSummary(): array
    {
        $domains = InterestExplorationDomain::query()->orderBy('sort_order')->get();
        $all = InterestExplorationQuestion::withTrashed()
            ->select(['id', 'domain_id', 'grade_band', 'is_active', 'deleted_at'])
            ->get();

        $active = 0;
        $inactive = 0;
        $archived = 0;
        $byBand = ['1-2' => 0, '3-4' => 0, '5-6' => 0];
        $activeByBand = ['1-2' => 0, '3-4' => 0, '5-6' => 0];
        $matrix = [];

        foreach ($domains as $d) {
            $matrix[$d->id] = [
                'code' => $d->code,
                'short_name' => $d->short_name,
                'domain_group' => $d->domain_group,
                '1-2' => 0,
                '3-4' => 0,
                '5-6' => 0,
                'total' => 0,
            ];
        }

        foreach ($all as $q) {
            if ($q->trashed()) {
                $archived++;
                continue;
            }
            if (isset($byBand[$q->grade_band])) {
                $byBand[$q->grade_band]++;
            }
            if ($q->is_active) {
                $active++;
                if (isset($activeByBand[$q->grade_band])) {
                    $activeByBand[$q->grade_band]++;
                }
                if (isset($matrix[$q->domain_id][$q->grade_band])) {
                    $matrix[$q->domain_id][$q->grade_band]++;
                    $matrix[$q->domain_id]['total']++;
                }
            } else {
                $inactive++;
            }
        }

        return [
            'total_non_archived' => $active + $inactive,
            'active' => $active,
            'inactive' => $inactive,
            'archived' => $archived,
            'domains_count' => $domains->count(),
            'by_band' => $byBand,
            'active_by_band' => $activeByBand,
            'domains' => $domains->map(fn (InterestExplorationDomain $d) => $d->toPublicArray())->values()->all(),
            'matrix_active' => array_values($matrix),
            'source_notice' => 'Materi awal Versi 1.0 (132 pertanyaan, bank instrumen RuangTumbuh). Perubahan teks tidak mengubah histori jawaban anak karena setiap sesi menyimpan snapshot.',
        ];
    }
}
