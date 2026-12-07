<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\ChildProgressReport;
use App\Models\ParentGuide;
use App\Models\ParentRecommendation;
use App\Models\SdActivity;
use App\Services\CareerRecommendationService;
use App\Services\ChildProgressReportService;
use App\Services\ParentRecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ParentDashboardController extends Controller
{
    public function __construct(
        private readonly ParentRecommendationService $recommendations,
        private readonly ChildProgressReportService $reports,
        private readonly CareerRecommendationService $careerRecommendations,
    ) {
    }

    public function dashboard(Request $request): JsonResponse
    {
        $user = $request->user()->load('parentProfile');
        $children = ChildProfile::where('parent_user_id', $user->id)
            ->where('is_active', true)
            ->withCount(['activityResults', 'achievements', 'favoriteCareers'])
            ->orderBy('id')
            ->get();

        $childCards = $children->map(function (ChildProfile $child) {
            $latestInterest = ChildActivityResult::where('child_profile_id', $child->id)
                ->where('module_type', SdActivity::MODULE_INTEREST)
                ->with('details')
                ->latest('calculated_at')
                ->first();

            $latestAbility = ChildActivityResult::where('child_profile_id', $child->id)
                ->where('module_type', SdActivity::MODULE_ABILITY)
                ->with('details')
                ->latest('calculated_at')
                ->first();

            $latestRec = ParentRecommendation::where('child_profile_id', $child->id)
                ->latest('generated_at')
                ->first();

            $lastLog = ChildActivityLog::where('child_profile_id', $child->id)
                ->latest('occurred_at')
                ->first();

            return [
                'id' => $child->id,
                'nickname' => $child->nickname,
                'full_name' => $child->full_name,
                'grade_level' => $child->grade_level,
                'grade_band' => $child->grade_band,
                'school_name' => $child->school_name,
                'avatar_code' => $child->avatar_code,
                'theme_color' => $child->theme_color,
                'audio_enabled' => $child->audio_enabled,
                'total_stars' => $child->total_stars,
                'activities_completed' => $child->activity_results_count,
                'achievements_count' => $child->achievements_count,
                'favorite_careers_count' => $child->favorite_careers_count,
                'latest_interest' => $latestInterest ? [
                    'id' => $latestInterest->id,
                    'dominant_categories' => $latestInterest->dominant_categories ?? [],
                    'parent_summary' => $latestInterest->parent_summary,
                    'calculated_at' => $latestInterest->calculated_at?->toIso8601String(),
                    'details' => $latestInterest->details,
                ] : null,
                'latest_ability' => $latestAbility ? [
                    'id' => $latestAbility->id,
                    'overall_score' => $latestAbility->overall_score,
                    'parent_summary' => $latestAbility->parent_summary,
                    'calculated_at' => $latestAbility->calculated_at?->toIso8601String(),
                    'details' => $latestAbility->details,
                ] : null,
                'latest_recommendation_summary' => $latestRec?->summary,
                'last_activity_at' => $lastLog?->occurred_at?->toIso8601String(),
                'last_activity_title' => $lastLog?->title,
            ];
        })->values();

        $childIds = $children->pluck('id')->all();
        $recentLogs = empty($childIds)
            ? collect()
            : ChildActivityLog::whereIn('child_profile_id', $childIds)
                ->with('child:id,nickname,avatar_code,grade_level')
                ->latest('occurred_at')
                ->limit(10)
                ->get()
                ->map(static fn (ChildActivityLog $l) => [
                    'id' => $l->id,
                    'child_id' => $l->child_profile_id,
                    'child_nickname' => $l->child?->nickname,
                    'event_type' => $l->event_type,
                    'title' => $l->title,
                    'subtitle' => $l->subtitle,
                    'occurred_at' => $l->occurred_at?->toIso8601String(),
                ]);

        $featuredGuides = ParentGuide::where('is_published', true)
            ->with('interestCategory:id,code,name,color_hex')
            ->latest('published_at')
            ->limit(4)
            ->get(['id', 'slug', 'title', 'summary', 'target_grade_band', 'interest_category_id', 'read_time_minutes', 'published_at']);

        return response()->json([
            'success' => true,
            'data' => [
                'parent' => [
                    'id' => $user->id,
                    'name' => $user->name,
                    'email' => $user->email,
                    'relationship_type' => $user->parentProfile?->relationship_type ?? 'orang_tua',
                    'has_pin' => $user->parentProfile?->has_pin ?? false,
                ],
                'summary' => [
                    'total_children' => $children->count(),
                    'total_stars_all_children' => (int) $children->sum('total_stars'),
                    'total_activities_completed' => (int) $children->sum('activity_results_count'),
                    'total_badges_unlocked' => (int) $children->sum('achievements_count'),
                ],
                'children' => $childCards,
                'recent_family_activities' => $recentLogs,
                'featured_guides' => $featuredGuides,
            ],
        ]);
    }

    public function childSummary(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $interestResults = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->with(['details', 'activity:id,title,kid_title,grade_band'])
            ->latest('calculated_at')
            ->limit(10)
            ->get();

        $abilityResults = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->with(['details', 'activity:id,title,kid_title,grade_band'])
            ->latest('calculated_at')
            ->limit(10)
            ->get();

        $homeActivityRecs = $this->recommendations->getOrEnsureHomeActivities($child);

        $latestRec = ParentRecommendation::where('child_profile_id', $child->id)
            ->latest('generated_at')
            ->first();

        if (! $latestRec && ($interestResults->isNotEmpty() || $abilityResults->isNotEmpty())) {
            $latestRec = $this->recommendations->generateForChild($child);
            $homeActivityRecs = $this->recommendations->getOrEnsureHomeActivities($child);
        }

        $reports = ChildProgressReport::where('child_profile_id', $child->id)
            ->latest('generated_at')
            ->limit(12)
            ->get();

        $logs = ChildActivityLog::where('child_profile_id', $child->id)
            ->latest('occurred_at')
            ->limit(25)
            ->get();

        $achievements = $child->achievements()->orderByDesc('child_achievements.unlocked_at')->get();
        $favoriteCareers = $child->favoriteCareers()
            ->get(['careers.id', 'careers.title', 'careers.kid_friendly_title', 'careers.category', 'careers.illustration_key']);

        return response()->json([
            'success' => true,
            'data' => [
                'child' => $child,
                'latest_interest' => $interestResults->first(),
                'latest_ability' => $abilityResults->first(),
                'interest_history' => $interestResults,
                'ability_history' => $abilityResults,
                'recommendation' => $latestRec,
                'home_activity_recommendations' => $homeActivityRecs,
                'reports' => $reports,
                'activity_logs' => $logs,
                'achievements' => $achievements,
                'favorite_careers' => $favoriteCareers,
                'career_exploration_stats' => $this->careerRecommendations->getExplorationSummary($child),
            ],
        ]);
    }

    public function careerExplorations(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $limit = max(3, min(12, (int) $request->query('limit', 6)));

        return response()->json([
            'success' => true,
            'data' => [
                'child' => $child->only(['id', 'nickname', 'grade_level', 'grade_band']),
                'summary' => $this->careerRecommendations->getExplorationSummary($child),
                'recommendations' => $this->careerRecommendations->recommendForChild($child, $limit),
            ],
        ]);
    }

    public function generateReport(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('update', $child);

        $validated = $request->validate([
            'days' => ['nullable', 'integer', 'min:7', 'max:180'],
        ]);

        $report = $this->reports->generate($child, (int) ($validated['days'] ?? 30));

        return response()->json([
            'success' => true,
            'message' => "Laporan perkembangan {$child->nickname} berhasil dibuat.",
            'data' => $report,
        ], 201);
    }

    public function refreshRecommendation(ChildProfile $child): JsonResponse
    {
        Gate::authorize('update', $child);

        $rec = $this->recommendations->generateForChild($child, true);
        if (! $rec) {
            return response()->json([
                'success' => false,
                'message' => "Belum ada hasil aktivitas untuk {$child->nickname}. Ajak anak menyelesaikan Kenali Diriku atau Asah Kemampuanku terlebih dahulu.",
            ], 422);
        }

        return response()->json([
            'success' => true,
            'message' => 'Rekomendasi pendampingan belajar berhasil diperbarui.',
            'data' => $rec,
            'home_activity_recommendations' => $this->recommendations->getOrEnsureHomeActivities($child),
        ], 201);
    }

    public function homeActivities(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        return response()->json([
            'success' => true,
            'data' => $this->recommendations->getOrEnsureHomeActivities($child),
        ]);
    }

    public function homeActivityDetail(ChildProfile $child, int $id): JsonResponse
    {
        Gate::authorize('view', $child);

        $item = $this->recommendations->getHomeActivityDetail($child, $id);

        return response()->json([
            'success' => true,
            'data' => $item->toApiArray(),
        ]);
    }

    public function refreshHomeActivities(ChildProfile $child): JsonResponse
    {
        Gate::authorize('update', $child);

        $payload = $this->recommendations->refreshHomeActivities($child, true);
        $latestRec = ParentRecommendation::where('child_profile_id', $child->id)
            ->latest('generated_at')
            ->first();

        $msg = $payload['is_initial_exploration']
            ? "Tujuh ide kegiatan eksplorasi awal untuk {$child->nickname} (Kelas {$child->grade_band} SD) berhasil diperbarui."
            : "Tujuh rekomendasi kegiatan personal untuk {$child->nickname} berhasil diperbarui.";

        return response()->json([
            'success' => true,
            'message' => $msg,
            'data' => $payload,
            'recommendation' => $latestRec,
        ], 201);
    }

    public function guides(Request $request): JsonResponse
    {
        $gradeBand = $request->query('grade_band');
        $categoryId = $request->query('interest_category_id');
        $search = trim((string) $request->query('search', ''));

        $guides = ParentGuide::where('is_published', true)
            ->with('interestCategory:id,code,name,color_hex')
            ->when($gradeBand && $gradeBand !== 'all', fn ($q) => $q->whereIn('target_grade_band', [$gradeBand, 'all']))
            ->when($categoryId, fn ($q) => $q->where('interest_category_id', (int) $categoryId))
            ->when($search !== '', fn ($q) => $q->where(fn ($sub) => $sub->where('title', 'like', "%{$search}%")->orWhere('summary', 'like', "%{$search}%")))
            ->latest('published_at')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $guides,
        ]);
    }

    public function guideDetail(int $id): JsonResponse
    {
        $guide = ParentGuide::where('is_published', true)
            ->with('interestCategory:id,code,name,color_hex')
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $guide,
        ]);
    }
}
