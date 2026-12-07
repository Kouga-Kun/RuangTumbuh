<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\InterestCategory;
use App\Models\ParentGuide;
use App\Models\SdActivity;
use App\Models\SdActivityOption;
use App\Models\SdActivityQuestion;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AdminSdContentController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    // === INTEREST CATEGORIES ===
    public function interestCategories(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => InterestCategory::orderBy('sort_order')->get(),
        ]);
    }

    public function storeInterestCategory(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'code' => ['required', 'string', 'max:30', 'unique:interest_categories,code'],
            'name' => ['required', 'string', 'max:120'],
            'kid_label' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'parent_explanation' => ['nullable', 'string'],
            'icon_key' => ['nullable', 'string', 'max:50'],
            'color_hex' => ['nullable', 'string', 'max:20'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
        ]);

        $cat = InterestCategory::create(array_merge($validated, [
            'code' => strtoupper(trim($validated['code'])),
            'is_active' => true,
        ]));

        $this->auditLog->log($request->user(), 'sd_interest_category.created', 'InterestCategory', $cat->id, "Menambahkan kategori minat SD: {$cat->name}.", null, $cat->toArray(), $request);

        return response()->json(['success' => true, 'message' => 'Kategori minat SD ditambahkan.', 'data' => $cat], 201);
    }

    public function updateInterestCategory(Request $request, int $id): JsonResponse
    {
        $cat = InterestCategory::findOrFail($id);
        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:120'],
            'kid_label' => ['sometimes', 'required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'parent_explanation' => ['nullable', 'string'],
            'icon_key' => ['nullable', 'string', 'max:50'],
            'color_hex' => ['nullable', 'string', 'max:20'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $cat->update($validated);
        $this->auditLog->log($request->user(), 'sd_interest_category.updated', 'InterestCategory', $cat->id, "Memperbarui kategori minat SD: {$cat->name}.", null, $validated, $request);

        return response()->json(['success' => true, 'message' => 'Kategori minat diperbarui.', 'data' => $cat->fresh()]);
    }

    // === SD ACTIVITIES ===
    public function activities(Request $request): JsonResponse
    {
        $moduleType = $request->query('module_type');
        $gradeBand = $request->query('grade_band');

        $activities = SdActivity::query()
            ->when($moduleType, fn ($q) => $q->where('module_type', $moduleType))
            ->when($gradeBand, fn ($q) => $q->where('grade_band', $gradeBand))
            ->withCount(['questions', 'attempts', 'results'])
            ->orderBy('module_type')
            ->orderBy('grade_band')
            ->orderByDesc('version')
            ->get();

        return response()->json(['success' => true, 'data' => $activities]);
    }

    public function showActivity(int $id): JsonResponse
    {
        $activity = SdActivity::with([
            'questions' => fn ($q) => $q->orderBy('sort_order')->with(['interestCategory', 'options.mappedInterestCategory']),
        ])->withCount(['attempts', 'results'])->findOrFail($id);

        $activity->questions->each(function ($q) {
            $q->options->each->makeVisible(['score_value', 'is_correct', 'mapped_interest_category_id']);
        });

        return response()->json(['success' => true, 'data' => $activity]);
    }

    public function storeActivity(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'code' => ['required', 'string', 'max:60'],
            'module_type' => ['required', Rule::in([SdActivity::MODULE_INTEREST, SdActivity::MODULE_ABILITY])],
            'grade_band' => ['required', Rule::in(['1-2', '3-4', '5-6'])],
            'title' => ['required', 'string', 'min:3', 'max:180'],
            'kid_title' => ['required', 'string', 'min:3', 'max:180'],
            'description' => ['nullable', 'string'],
            'instructions' => ['nullable', 'string'],
            'audio_intro_text' => ['nullable', 'string'],
            'illustration_key' => ['nullable', 'string', 'max:60'],
            'estimated_minutes' => ['nullable', 'integer', 'min:1', 'max:45'],
            'reward_stars' => ['nullable', 'integer', 'min:5', 'max:100'],
            'is_active' => ['boolean'],
        ]);

        $code = strtoupper(trim($validated['code']));
        $nextVer = (int) SdActivity::where('code', $code)->max('version') + 1;

        $activity = SdActivity::create(array_merge($validated, [
            'code' => $code,
            'version' => $nextVer,
            'created_by' => $request->user()->id,
        ]));

        $this->auditLog->log($request->user(), 'sd_activity.created', 'SdActivity', $activity->id, "Membuat aktivitas SD: {$activity->title} (Kelas {$activity->grade_band}).", null, $activity->toArray(), $request);

        return response()->json(['success' => true, 'message' => 'Aktivitas SD berhasil dibuat.', 'data' => $activity], 201);
    }

    public function updateActivity(Request $request, int $id): JsonResponse
    {
        $activity = SdActivity::findOrFail($id);
        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:3', 'max:180'],
            'kid_title' => ['sometimes', 'required', 'string', 'min:3', 'max:180'],
            'grade_band' => ['sometimes', Rule::in(['1-2', '3-4', '5-6'])],
            'description' => ['nullable', 'string'],
            'instructions' => ['nullable', 'string'],
            'audio_intro_text' => ['nullable', 'string'],
            'estimated_minutes' => ['nullable', 'integer', 'min:1', 'max:45'],
            'reward_stars' => ['nullable', 'integer', 'min:5', 'max:100'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $activity->update($validated);
        $this->auditLog->log($request->user(), 'sd_activity.updated', 'SdActivity', $activity->id, "Memperbarui aktivitas SD: {$activity->title}.", null, $validated, $request);

        return response()->json(['success' => true, 'message' => 'Aktivitas SD diperbarui.', 'data' => $activity->fresh()]);
    }

    public function archiveActivity(Request $request, int $id): JsonResponse
    {
        $activity = SdActivity::findOrFail($id);
        $activity->update(['is_active' => false, 'archived_at' => now()]);
        $this->auditLog->log($request->user(), 'sd_activity.archived', 'SdActivity', $activity->id, "Mengarsipkan aktivitas SD: {$activity->title}.", null, null, $request);

        return response()->json(['success' => true, 'message' => 'Aktivitas SD diarsipkan.']);
    }

    // === SD QUESTIONS & OPTIONS ===
    public function storeQuestion(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'activity_id' => ['required', 'integer', 'exists:sd_activities,id'],
            'interest_category_id' => ['nullable', 'integer', 'exists:interest_categories,id'],
            'skill_domain' => ['nullable', Rule::in(['LITERACY', 'NUMERACY', 'LOGIC', 'SPATIAL', 'CREATIVITY'])],
            'prompt_text' => ['required', 'string', 'min:4'],
            'question_format' => ['nullable', Rule::in(['picture_choice', 'story_choice', 'puzzle_mcq', 'scale_3'])],
            'difficulty_level' => ['nullable', Rule::in(['easy', 'medium', 'hard'])],
            'audio_transcript' => ['nullable', 'string'],
            'hint_text' => ['nullable', 'string'],
            'weight' => ['nullable', 'numeric', 'min:0.5', 'max:10'],
            'options' => ['required', 'array', 'min:2'],
            'options.*.option_label' => ['required', 'string', 'max:20'],
            'options.*.option_text' => ['required', 'string'],
            'options.*.illustration_key' => ['nullable', 'string', 'max:60'],
            'options.*.score_value' => ['nullable', 'integer'],
            'options.*.is_correct' => ['nullable', 'boolean'],
            'options.*.mapped_interest_category_id' => ['nullable', 'integer', 'exists:interest_categories,id'],
        ]);

        $activity = SdActivity::findOrFail($validated['activity_id']);
        if ($activity->module_type === SdActivity::MODULE_ABILITY) {
            $hasCorrect = collect($validated['options'])->contains(static fn (array $opt) => ! empty($opt['is_correct']));
            if (! $hasCorrect) {
                return response()->json([
                    'success' => false,
                    'message' => 'Pertanyaan tantangan kemampuan wajib memiliki minimal 1 pilihan jawaban benar.',
                    'errors' => ['options' => ['Tandai minimal satu pilihan sebagai jawaban benar.']],
                ], 422);
            }
        }

        $question = DB::transaction(function () use ($validated): SdActivityQuestion {
            $maxOrder = (int) SdActivityQuestion::where('activity_id', $validated['activity_id'])->max('sort_order');
            $created = SdActivityQuestion::create([
                'activity_id' => $validated['activity_id'],
                'interest_category_id' => $validated['interest_category_id'] ?? null,
                'skill_domain' => $validated['skill_domain'] ?? null,
                'prompt_text' => $validated['prompt_text'],
                'question_format' => $validated['question_format'] ?? 'story_choice',
                'difficulty_level' => $validated['difficulty_level'] ?? 'easy',
                'audio_transcript' => $validated['audio_transcript'] ?? $validated['prompt_text'],
                'hint_text' => $validated['hint_text'] ?? null,
                'weight' => $validated['weight'] ?? 1.0,
                'sort_order' => $maxOrder + 1,
                'is_active' => true,
            ]);

            foreach ($validated['options'] as $idx => $opt) {
                SdActivityOption::create([
                    'question_id' => $created->id,
                    'option_label' => $opt['option_label'],
                    'option_text' => $opt['option_text'],
                    'illustration_key' => $opt['illustration_key'] ?? null,
                    'score_value' => $opt['score_value'] ?? (! empty($opt['is_correct']) ? 1 : 3),
                    'is_correct' => (bool) ($opt['is_correct'] ?? false),
                    'mapped_interest_category_id' => $opt['mapped_interest_category_id'] ?? null,
                    'sort_order' => $idx + 1,
                ]);
            }

            return $created->load('options');
        });

        $question->options->each->makeVisible(['score_value', 'is_correct', 'mapped_interest_category_id']);
        $this->auditLog->log($request->user(), 'sd_question.created', 'SdActivityQuestion', $question->id, "Menambahkan soal SD baru pada aktivitas #{$question->activity_id}.", null, ['prompt_text' => $question->prompt_text], $request);

        return response()->json(['success' => true, 'message' => 'Pertanyaan SD berhasil ditambahkan.', 'data' => $question], 201);
    }

    public function deleteQuestion(Request $request, int $id): JsonResponse
    {
        $q = SdActivityQuestion::findOrFail($id);
        $q->update(['is_active' => false]);
        $q->delete();
        $this->auditLog->log($request->user(), 'sd_question.archived', 'SdActivityQuestion', $q->id, "Mengarsipkan pertanyaan SD #{$q->id}.", null, null, $request);

        return response()->json(['success' => true, 'message' => 'Pertanyaan SD diarsipkan.']);
    }

    // === PARENT GUIDES ===
    public function guides(Request $request): JsonResponse
    {
        $gradeBand = $request->query('grade_band');
        $search = trim((string) $request->query('search', ''));

        $guides = ParentGuide::with('interestCategory:id,code,name,color_hex')
            ->when($gradeBand, fn ($q) => $q->where('target_grade_band', $gradeBand))
            ->when($search !== '', fn ($q) => $q->where('title', 'like', "%{$search}%"))
            ->latest()
            ->get();

        return response()->json(['success' => true, 'data' => $guides]);
    }

    public function storeGuide(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'min:4', 'max:200'],
            'summary' => ['required', 'string', 'max:350'],
            'content_markdown' => ['required', 'string', 'min:20'],
            'target_grade_band' => ['required', Rule::in(['1-2', '3-4', '5-6', 'all'])],
            'interest_category_id' => ['nullable', 'integer', 'exists:interest_categories,id'],
            'read_time_minutes' => ['nullable', 'integer', 'min:1', 'max:30'],
            'is_published' => ['boolean'],
        ]);

        $slug = Str::slug($validated['title']);
        if (ParentGuide::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $isPublished = (bool) ($validated['is_published'] ?? true);
        $guide = ParentGuide::create(array_merge($validated, [
            'slug' => $slug,
            'is_published' => $isPublished,
            'published_at' => $isPublished ? now() : null,
            'created_by' => $request->user()->id,
        ]));

        $this->auditLog->log($request->user(), 'parent_guide.created', 'ParentGuide', $guide->id, "Menambahkan panduan orang tua: {$guide->title}.", null, ['title' => $guide->title], $request);

        return response()->json(['success' => true, 'message' => 'Panduan orang tua berhasil ditambahkan.', 'data' => $guide->load('interestCategory')], 201);
    }

    public function updateGuide(Request $request, int $id): JsonResponse
    {
        $guide = ParentGuide::findOrFail($id);
        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:4', 'max:200'],
            'summary' => ['sometimes', 'required', 'string', 'max:350'],
            'content_markdown' => ['sometimes', 'required', 'string', 'min:20'],
            'target_grade_band' => ['sometimes', Rule::in(['1-2', '3-4', '5-6', 'all'])],
            'interest_category_id' => ['nullable', 'integer', 'exists:interest_categories,id'],
            'read_time_minutes' => ['nullable', 'integer', 'min:1', 'max:30'],
            'is_published' => ['sometimes', 'boolean'],
        ]);

        $guide->update($validated);
        $this->auditLog->log($request->user(), 'parent_guide.updated', 'ParentGuide', $guide->id, "Memperbarui panduan orang tua: {$guide->title}.", null, ['title' => $guide->title], $request);

        return response()->json(['success' => true, 'message' => 'Panduan orang tua diperbarui.', 'data' => $guide->fresh()->load('interestCategory')]);
    }

    public function deleteGuide(Request $request, int $id): JsonResponse
    {
        $guide = ParentGuide::findOrFail($id);
        $guide->update(['is_published' => false]);
        $guide->delete();
        $this->auditLog->log($request->user(), 'parent_guide.archived', 'ParentGuide', $guide->id, "Mengarsipkan panduan orang tua: {$guide->title}.", null, null, $request);

        return response()->json(['success' => true, 'message' => 'Panduan orang tua diarsipkan.']);
    }
}
