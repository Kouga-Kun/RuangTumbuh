<?php

namespace App\Http\Controllers\Api\V1\Child;

use App\Http\Controllers\Controller;
use App\Models\Achievement;
use App\Models\Career;
use App\Models\ChildActivityAnswer;
use App\Models\ChildActivityAttempt;
use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\InterestCategory;
use App\Models\SdActivity;
use App\Models\SdActivityQuestion;
use App\Services\AchievementService;
use App\Services\SdScoringService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class ChildModeController extends Controller
{
    public function __construct(
        private readonly SdScoringService $scoring,
        private readonly AchievementService $achievements,
    ) {
    }

    public function dashboard(ChildProfile $child): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        $activities = SdActivity::active()
            ->where('grade_band', $child->grade_band)
            ->withCount(['questions' => fn ($q) => $q->where('is_active', true)])
            ->orderBy('module_type')
            ->orderBy('id')
            ->get();

        $completedIds = ChildActivityResult::where('child_profile_id', $child->id)
            ->pluck('activity_id')
            ->unique()
            ->all();

        $inProgressByActivity = ChildActivityAttempt::where('child_profile_id', $child->id)
            ->where('status', ChildActivityAttempt::STATUS_IN_PROGRESS)
            ->withCount('answers')
            ->latest('started_at')
            ->get()
            ->keyBy('activity_id');

        $latestInterest = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->latest('calculated_at')
            ->first();

        $latestAbility = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->latest('calculated_at')
            ->first();

        $unlockedAchievements = $child->achievements()
            ->orderByDesc('child_achievements.unlocked_at')
            ->limit(6)
            ->get();

        $recentLogs = ChildActivityLog::where('child_profile_id', $child->id)
            ->latest('occurred_at')
            ->limit(6)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'child' => $child,
                'stats' => [
                    'total_stars' => $child->total_stars,
                    'activities_completed' => ChildActivityResult::where('child_profile_id', $child->id)->count(),
                    'badges_unlocked' => $child->achievements()->count(),
                    'badges_total' => Achievement::where('is_active', true)->count(),
                    'favorite_careers' => $child->favoriteCareers()->count(),
                ],
                'activities' => $activities->map(function (SdActivity $a) use ($completedIds, $inProgressByActivity) {
                    $inProg = $inProgressByActivity->get($a->id);

                    return [
                        'id' => $a->id,
                        'code' => $a->code,
                        'module_type' => $a->module_type,
                        'grade_band' => $a->grade_band,
                        'title' => $a->title,
                        'kid_title' => $a->kid_title,
                        'description' => $a->description,
                        'instructions' => $a->instructions,
                        'audio_intro_text' => $a->audio_intro_text,
                        'illustration_key' => $a->illustration_key,
                        'estimated_minutes' => $a->estimated_minutes,
                        'reward_stars' => $a->reward_stars,
                        'questions_count' => $a->questions_count,
                        'is_completed' => in_array($a->id, $completedIds, true),
                        'in_progress_attempt_id' => $inProg?->id,
                        'in_progress_answered' => $inProg?->answers_count ?? 0,
                    ];
                })->values(),
                'latest_interest' => $latestInterest ? [
                    'dominant_categories' => $latestInterest->dominant_categories ?? [],
                    'kid_feedback' => $latestInterest->kid_feedback,
                    'calculated_at' => $latestInterest->calculated_at?->toIso8601String(),
                ] : null,
                'latest_ability' => $latestAbility ? [
                    'overall_score' => $latestAbility->overall_score,
                    'stars_earned' => $latestAbility->stars_earned,
                    'kid_feedback' => $latestAbility->kid_feedback,
                    'calculated_at' => $latestAbility->calculated_at?->toIso8601String(),
                ] : null,
                'recent_badges' => $unlockedAchievements,
                'recent_activities' => $recentLogs,
            ],
        ]);
    }

    public function activities(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);
        $moduleType = $request->query('module_type');

        $activities = SdActivity::active()
            ->where('grade_band', $child->grade_band)
            ->when($moduleType, fn ($q) => $q->where('module_type', $moduleType))
            ->withCount(['questions' => fn ($q) => $q->where('is_active', true)])
            ->orderBy('id')
            ->get();

        $latestResults = ChildActivityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->get()
            ->unique('activity_id')
            ->keyBy('activity_id');

        $inProgress = ChildActivityAttempt::where('child_profile_id', $child->id)
            ->where('status', ChildActivityAttempt::STATUS_IN_PROGRESS)
            ->withCount('answers')
            ->latest('started_at')
            ->get()
            ->keyBy('activity_id');

        return response()->json([
            'success' => true,
            'data' => $activities->map(function (SdActivity $a) use ($latestResults, $inProgress) {
                $res = $latestResults->get($a->id);
                $att = $inProgress->get($a->id);

                return [
                    'id' => $a->id,
                    'code' => $a->code,
                    'module_type' => $a->module_type,
                    'grade_band' => $a->grade_band,
                    'title' => $a->title,
                    'kid_title' => $a->kid_title,
                    'description' => $a->description,
                    'instructions' => $a->instructions,
                    'audio_intro_text' => $a->audio_intro_text,
                    'illustration_key' => $a->illustration_key,
                    'estimated_minutes' => $a->estimated_minutes,
                    'reward_stars' => $a->reward_stars,
                    'questions_count' => $a->questions_count,
                    'in_progress_attempt' => $att ? [
                        'id' => $att->id,
                        'answered_count' => $att->answers_count,
                        'current_question_index' => $att->current_question_index,
                    ] : null,
                    'latest_result' => $res ? [
                        'id' => $res->id,
                        'stars_earned' => $res->stars_earned,
                        'overall_score' => $res->overall_score,
                        'kid_feedback' => $res->kid_feedback,
                        'calculated_at' => $res->calculated_at?->toIso8601String(),
                    ] : null,
                ];
            })->values(),
        ]);
    }

    public function startAttempt(Request $request, ChildProfile $child, SdActivity $activity): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        if (! $activity->is_active || $activity->archived_at !== null) {
            return response()->json([
                'success' => false,
                'message' => 'Aktivitas ini sedang tidak tersedia.',
            ], 404);
        }

        if ($activity->grade_band !== $child->grade_band) {
            return response()->json([
                'success' => false,
                'message' => "Aktivitas ini dirancang untuk Kelas {$activity->grade_band} SD dan tidak sesuai dengan jenjang {$child->nickname} (Kelas {$child->grade_band} SD).",
            ], 422);
        }

        if (! $activity->questions()->where('is_active', true)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Aktivitas ini belum memiliki pertanyaan aktif. Silakan coba aktivitas lainnya.',
            ], 422);
        }

        $forceNew = $request->boolean('force_new', false);
        $idempotencyKey = $request->input('idempotency_key') ? trim((string) $request->input('idempotency_key')) : null;

        [$attempt, $resumed] = DB::transaction(function () use ($child, $activity, $forceNew, $idempotencyKey): array {
            if ($idempotencyKey) {
                $byKey = ChildActivityAttempt::where('child_profile_id', $child->id)
                    ->where('activity_id', $activity->id)
                    ->where('idempotency_key', $idempotencyKey)
                    ->first();
                if ($byKey) {
                    return [$byKey, true];
                }
            }

            $existing = ChildActivityAttempt::where('child_profile_id', $child->id)
                ->where('activity_id', $activity->id)
                ->where('status', ChildActivityAttempt::STATUS_IN_PROGRESS)
                ->lockForUpdate()
                ->latest('started_at')
                ->first();

            if ($existing) {
                if ($forceNew) {
                    $existing->update(['status' => ChildActivityAttempt::STATUS_ABANDONED]);
                } else {
                    return [$existing, true];
                }
            }

            $created = ChildActivityAttempt::create([
                'child_profile_id' => $child->id,
                'activity_id' => $activity->id,
                'module_type' => $activity->module_type,
                'activity_version' => $activity->version,
                'grade_band_snapshot' => $child->grade_band,
                'status' => ChildActivityAttempt::STATUS_IN_PROGRESS,
                'current_question_index' => 0,
                'idempotency_key' => $idempotencyKey,
                'started_at' => now(),
                'last_saved_at' => now(),
            ]);

            return [$created, false];
        });

        return response()->json([
            'success' => true,
            'message' => $resumed ? 'Melanjutkan aktivitas yang sedang berjalan.' : 'Ayo mulai petualangan baru!',
            'data' => $this->formatAttemptPayload($attempt),
        ], $resumed ? 200 : 201);
    }

    public function saveAnswers(Request $request, ChildProfile $child, ChildActivityAttempt $attempt): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);
        Gate::authorize('update', $attempt);

        if ((int) $attempt->child_profile_id !== (int) $child->id) {
            return response()->json(['success' => false, 'message' => 'Percobaan ini bukan milik profil anak aktif.'], 403);
        }

        if ($attempt->status !== ChildActivityAttempt::STATUS_IN_PROGRESS) {
            return response()->json(['success' => false, 'message' => 'Aktivitas ini sudah tidak aktif.'], 422);
        }

        $validated = $request->validate([
            'current_question_index' => ['nullable', 'integer', 'min:0'],
            'answers' => ['required', 'array', 'min:1'],
            'answers.*.question_id' => ['required', 'integer'],
            'answers.*.option_id' => ['required', 'integer'],
        ]);

        $validQuestions = SdActivityQuestion::where('activity_id', $attempt->activity_id)
            ->where('is_active', true)
            ->with('options:id,question_id')
            ->get()
            ->keyBy('id');

        DB::transaction(function () use ($attempt, $validated, $validQuestions): void {
            foreach ($validated['answers'] as $row) {
                $q = $validQuestions->get($row['question_id']);
                if (! $q) {
                    throw ValidationException::withMessages([
                        'answers' => ["Pertanyaan ID {$row['question_id']} tidak termasuk aktivitas ini."],
                    ]);
                }

                if (! $q->options->contains('id', $row['option_id'])) {
                    throw ValidationException::withMessages([
                        'answers' => ["Pilihan tidak valid untuk pertanyaan ID {$q->id}."],
                    ]);
                }

                ChildActivityAnswer::updateOrCreate(
                    ['attempt_id' => $attempt->id, 'question_id' => $q->id],
                    ['option_id' => $row['option_id']]
                );
            }

            $updates = ['last_saved_at' => now()];
            if (array_key_exists('current_question_index', $validated) && $validated['current_question_index'] !== null) {
                $updates['current_question_index'] = $validated['current_question_index'];
            }
            $attempt->update($updates);
        });

        return response()->json([
            'success' => true,
            'message' => 'Jawaban tersimpan!',
            'data' => [
                'attempt_id' => $attempt->id,
                'answered_count' => $attempt->answers()->count(),
                'current_question_index' => $attempt->fresh()->current_question_index,
            ],
        ]);
    }

    public function submitAttempt(ChildProfile $child, ChildActivityAttempt $attempt): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);
        Gate::authorize('update', $attempt);

        if ((int) $attempt->child_profile_id !== (int) $child->id) {
            return response()->json(['success' => false, 'message' => 'Percobaan ini bukan milik profil anak aktif.'], 403);
        }

        $outcome = $this->scoring->evaluate($attempt);

        return response()->json([
            'success' => true,
            'message' => 'Hore! Aktivitas selesai!',
            'data' => $outcome,
        ]);
    }

    public function careers(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        $search = trim((string) $request->query('search', ''));
        $interestCatId = $request->query('interest_category_id') ? (int) $request->query('interest_category_id') : null;
        $showAll = $request->boolean('show_all', false);
        $perPage = min(40, max(6, (int) $request->query('per_page', 12)));

        $maxGrade = $showAll ? 6 : max(2, $child->grade_level);

        $paginated = Career::where('is_active', true)
            ->where('is_kid_visible', true)
            ->where('min_grade_level', '<=', $maxGrade)
            ->with('interestCategories:id,code,name,kid_label,color_hex')
            ->when($interestCatId, fn ($q) => $q->whereHas('interestCategories', fn ($c) => $c->where('interest_categories.id', $interestCatId)))
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('kid_friendly_title', 'like', "%{$search}%")
                        ->orWhere('title', 'like', "%{$search}%")
                        ->orWhere('kid_friendly_description', 'like', "%{$search}%");
                });
            })
            ->orderBy('min_grade_level')
            ->orderBy('kid_friendly_title')
            ->paginate($perPage);

        $favIds = $child->favoriteCareers()->pluck('careers.id')->all();

        $items = collect($paginated->items())->map(static fn (Career $c) => [
            'id' => $c->id,
            'title' => $c->kid_friendly_title ?: $c->title,
            'original_title' => $c->title,
            'category' => $c->category,
            'description' => $c->kid_friendly_description ?: $c->description,
            'fun_facts' => $c->kid_fun_facts ?? [],
            'daily_activities' => $c->kid_daily_activities ?? [],
            'illustration_key' => $c->illustration_key ?: 'work',
            'audio_url' => $c->audio_url,
            'min_grade_level' => $c->min_grade_level,
            'is_favorited' => in_array($c->id, $favIds, true),
            'interest_categories' => $c->interestCategories,
        ]);

        return response()->json([
            'success' => true,
            'data' => $items,
            'filters' => [
                'interest_categories' => InterestCategory::where('is_active', true)->orderBy('sort_order')->get(['id', 'code', 'name', 'kid_label', 'color_hex']),
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function toggleFavoriteCareer(ChildProfile $child, Career $career): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        if (! $career->is_active || ! $career->is_kid_visible) {
            return response()->json([
                'success' => false,
                'message' => 'Profesi ini tidak tersedia pada katalog anak.',
            ], 404);
        }

        $exists = $child->favoriteCareers()->where('careers.id', $career->id)->exists();
        $newBadges = [];

        if ($exists) {
            $child->favoriteCareers()->detach($career->id);
            $isFav = false;
            $msg = 'Cita-cita dihapus dari favorit.';
        } else {
            $child->favoriteCareers()->syncWithoutDetaching([$career->id]);
            $isFav = true;
            $label = $career->kid_friendly_title ?: $career->title;
            $msg = "Hore! {$label} disimpan ke daftar cita-citamu!";

            ChildActivityLog::create([
                'child_profile_id' => $child->id,
                'event_type' => 'career_favorited',
                'title' => "Menyimpan Cita-Cita: {$label}",
                'subtitle' => $career->category,
                'metadata' => ['career_id' => $career->id],
                'occurred_at' => now(),
            ]);

            $newBadges = $this->achievements->evaluate($child);
        }

        return response()->json([
            'success' => true,
            'message' => $msg,
            'data' => [
                'is_favorited' => $isFav,
                'new_achievements' => $newBadges,
                'child_total_stars' => (int) $child->fresh()->total_stars,
            ],
        ]);
    }

    public function achievements(ChildProfile $child): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        $all = Achievement::where('is_active', true)->orderBy('criteria_threshold')->get();
        $unlockedMap = $child->achievements()->get()->keyBy('id');

        $badges = $all->map(static function (Achievement $a) use ($unlockedMap) {
            $u = $unlockedMap->get($a->id);

            return [
                'id' => $a->id,
                'code' => $a->code,
                'title' => $a->title,
                'description' => $a->description,
                'icon_key' => $a->icon_key,
                'color_hex' => $a->color_hex,
                'stars_bonus' => $a->stars_bonus,
                'unlocked' => $u !== null,
                'unlocked_at' => $u?->pivot?->unlocked_at,
            ];
        });

        return response()->json([
            'success' => true,
            'data' => [
                'total_stars' => $child->total_stars,
                'unlocked_count' => $unlockedMap->count(),
                'total_count' => $all->count(),
                'badges' => $badges,
            ],
        ]);
    }

    public function history(ChildProfile $child): JsonResponse
    {
        Gate::authorize('accessChildMode', $child);

        $results = ChildActivityResult::where('child_profile_id', $child->id)
            ->with(['details', 'activity:id,title,kid_title,module_type,grade_band'])
            ->latest('calculated_at')
            ->limit(30)
            ->get();

        $logs = ChildActivityLog::where('child_profile_id', $child->id)
            ->latest('occurred_at')
            ->limit(30)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'results' => $results,
                'logs' => $logs,
            ],
        ]);
    }

    private function formatAttemptPayload(ChildActivityAttempt $attempt): array
    {
        $attempt->load([
            'activity:id,code,title,kid_title,module_type,grade_band,instructions,audio_intro_text,reward_stars,estimated_minutes',
            'answers:id,attempt_id,question_id,option_id',
        ]);

        // Security: Never expose is_correct, score_value, or mapped_interest_category_id!
        $questions = SdActivityQuestion::where('activity_id', $attempt->activity_id)
            ->where('is_active', true)
            ->with(['options:id,question_id,option_label,option_text,illustration_key,media_image_url,media_audio_url,sort_order'])
            ->orderBy('sort_order')
            ->get()
            ->map(static fn (SdActivityQuestion $q) => [
                'id' => $q->id,
                'skill_domain' => $q->skill_domain,
                'prompt_text' => $q->prompt_text,
                'question_format' => $q->question_format,
                'difficulty_level' => $q->difficulty_level,
                'illustration_key' => $q->illustration_key,
                'media_image_url' => $q->media_image_url,
                'media_audio_url' => $q->media_audio_url,
                'audio_transcript' => $q->audio_transcript,
                'hint_text' => $q->hint_text,
                'sort_order' => $q->sort_order,
                'options' => $q->options->map(static fn ($opt) => [
                    'id' => $opt->id,
                    'option_label' => $opt->option_label,
                    'option_text' => $opt->option_text,
                    'illustration_key' => $opt->illustration_key,
                    'media_image_url' => $opt->media_image_url,
                    'media_audio_url' => $opt->media_audio_url,
                    'sort_order' => $opt->sort_order,
                ])->values(),
            ]);

        return [
            'id' => $attempt->id,
            'child_profile_id' => $attempt->child_profile_id,
            'activity_id' => $attempt->activity_id,
            'activity' => $attempt->activity,
            'module_type' => $attempt->module_type,
            'grade_band' => $attempt->grade_band_snapshot,
            'status' => $attempt->status,
            'current_question_index' => $attempt->current_question_index,
            'questions' => $questions,
            'answers' => $attempt->answers->map(static fn ($a) => [
                'question_id' => $a->question_id,
                'option_id' => $a->option_id,
            ])->values(),
        ];
    }
}
