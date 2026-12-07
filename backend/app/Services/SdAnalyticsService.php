<?php

namespace App\Services;

use App\Models\AbilityBankQuestion;
use App\Models\AbilityBankSession;
use App\Models\AdminAuditLog;
use App\Models\Career;
use App\Models\ChildActivityAttempt;
use App\Models\ChildActivityResult;
use App\Models\ChildActivityResultDetail;
use App\Models\ChildCareerExploration;
use App\Models\ChildProfile;
use App\Models\HomeActivityTemplate;
use App\Models\InterestExplorationQuestion;
use App\Models\InterestExplorationSession;
use App\Models\ParentGuide;
use App\Models\PersonalityQuestion;
use App\Models\PersonalitySession;
use App\Models\SdActivity;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class SdAnalyticsService
{
    public function getDashboardStats(string $period = '30d'): array
    {
        $since = $this->resolvePeriodStart($period);

        $totalParents = User::where('role', User::ROLE_PARENT)->count();
        $activeParents = User::where('role', User::ROLE_PARENT)->where('status', User::STATUS_ACTIVE)->count();
        $totalChildren = ChildProfile::where('is_active', true)->count();

        $attemptsQuery = ChildActivityAttempt::query();
        if ($since) {
            $attemptsQuery->where('created_at', '>=', $since);
        }

        $totalAttempts = (clone $attemptsQuery)->count();
        $completedAttempts = (clone $attemptsQuery)->where('status', ChildActivityAttempt::STATUS_COMPLETED)->count();
        $interestCompleted = (clone $attemptsQuery)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->where('status', ChildActivityAttempt::STATUS_COMPLETED)
            ->count();
        $abilityCompleted = (clone $attemptsQuery)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->where('status', ChildActivityAttempt::STATUS_COMPLETED)
            ->count();

        $completionRate = $totalAttempts > 0 ? round(($completedAttempts / $totalAttempts) * 100, 1) : 0.0;

        $childrenByBand = ChildProfile::where('is_active', true)
            ->select('grade_band', DB::raw('COUNT(*) as total'))
            ->groupBy('grade_band')
            ->orderBy('grade_band')
            ->get();

        $childrenByGrade = ChildProfile::where('is_active', true)
            ->select('grade_level', DB::raw('COUNT(*) as total'))
            ->groupBy('grade_level')
            ->orderBy('grade_level')
            ->get();

        $interestDistribution = ChildActivityResultDetail::query()
            ->join('child_activity_results', 'child_activity_results.id', '=', 'child_activity_result_details.result_id')
            ->where('child_activity_results.module_type', SdActivity::MODULE_INTEREST)
            ->when($since, fn ($q) => $q->where('child_activity_results.calculated_at', '>=', $since))
            ->select(
                'child_activity_result_details.domain_code as code',
                'child_activity_result_details.domain_name as name',
                DB::raw('ROUND(AVG(child_activity_result_details.normalized_score), 1) as average_score'),
                DB::raw('SUM(CASE WHEN child_activity_result_details.rank = 1 THEN 1 ELSE 0 END) as dominant_count')
            )
            ->groupBy('child_activity_result_details.domain_code', 'child_activity_result_details.domain_name')
            ->orderByDesc('average_score')
            ->get();

        $abilityAverages = ChildActivityResultDetail::query()
            ->join('child_activity_results', 'child_activity_results.id', '=', 'child_activity_result_details.result_id')
            ->where('child_activity_results.module_type', SdActivity::MODULE_ABILITY)
            ->when($since, fn ($q) => $q->where('child_activity_results.calculated_at', '>=', $since))
            ->select(
                'child_activity_result_details.domain_code as code',
                'child_activity_result_details.domain_name as name',
                DB::raw('ROUND(AVG(child_activity_result_details.normalized_score), 1) as average_score'),
                DB::raw('COUNT(*) as sample_count')
            )
            ->groupBy('child_activity_result_details.domain_code', 'child_activity_result_details.domain_name')
            ->orderByDesc('average_score')
            ->get();

        $topFavoritedCareers = DB::table('child_favorite_careers')
            ->join('careers', 'careers.id', '=', 'child_favorite_careers.career_id')
            ->select(
                'careers.id',
                DB::raw('COALESCE(careers.kid_friendly_title, careers.title) as title'),
                'careers.category',
                DB::raw('COUNT(child_favorite_careers.id) as total_saved')
            )
            ->groupBy('careers.id', 'careers.kid_friendly_title', 'careers.title', 'careers.category')
            ->orderByDesc('total_saved')
            ->limit(8)
            ->get();

        $recentAdminActivities = AdminAuditLog::latest('created_at')
            ->limit(8)
            ->get()
            ->map(static fn (AdminAuditLog $log) => [
                'id' => $log->id,
                'actor_name' => $log->actor_name,
                'action' => $log->action,
                'entity_type' => $log->entity_type,
                'description' => $log->description,
                'created_at' => $log->created_at?->toIso8601String(),
            ]);

        $interest132Completed = InterestExplorationSession::where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->when($since, fn ($q) => $q->where('completed_at', '>=', $since))
            ->count();
        $personalityCompleted = PersonalitySession::where('status', PersonalitySession::STATUS_COMPLETED)
            ->when($since, fn ($q) => $q->where('completed_at', '>=', $since))
            ->count();
        $abilityBankCompleted = AbilityBankSession::where('status', AbilityBankSession::STATUS_COMPLETED)
            ->when($since, fn ($q) => $q->where('completed_at', '>=', $since))
            ->count();

        $topViewedCareers = DB::table('child_career_explorations')
            ->join('careers', 'careers.id', '=', 'child_career_explorations.career_id')
            ->select(
                'careers.id',
                DB::raw('COALESCE(careers.kid_friendly_title, careers.title) as title'),
                'careers.category',
                DB::raw('SUM(child_career_explorations.view_count) as total_views'),
                DB::raw('COUNT(DISTINCT child_career_explorations.child_profile_id) as unique_children')
            )
            ->groupBy('careers.id', 'careers.kid_friendly_title', 'careers.title', 'careers.category')
            ->orderByDesc('total_views')
            ->limit(8)
            ->get();

        $topExploredCategories = DB::table('child_career_explorations')
            ->join('careers', 'careers.id', '=', 'child_career_explorations.career_id')
            ->select(
                'careers.category',
                DB::raw('SUM(child_career_explorations.view_count) as total_views'),
                DB::raw('COUNT(DISTINCT careers.id) as unique_careers')
            )
            ->groupBy('careers.category')
            ->orderByDesc('total_views')
            ->limit(8)
            ->get();

        $totalCareerViews = (int) ChildCareerExploration::sum('view_count');
        $careersMapped11 = Career::where('is_active', true)->whereHas('interestExplorationDomains')->count();

        return [
            'period' => $period,
            'kpis' => [
                'total_parents' => $totalParents,
                'active_parents' => $activeParents,
                'total_children' => $totalChildren,
                'total_activities_available' => SdActivity::active()->count(),
                'total_attempts' => $totalAttempts,
                'completed_attempts' => $completedAttempts,
                'interest_completed' => $interestCompleted,
                'ability_completed' => $abilityCompleted,
                'interest_132_completed' => $interest132Completed,
                'personality_completed' => $personalityCompleted,
                'ability_bank_completed' => $abilityBankCompleted,
                'interest_132_questions' => InterestExplorationQuestion::where('is_active', true)->count(),
                'personality_questions' => PersonalityQuestion::where('is_active', true)->count(),
                'ability_bank_questions' => AbilityBankQuestion::count(),
                'ability_bank_active_questions' => AbilityBankQuestion::where('status', AbilityBankQuestion::STATUS_ACTIVE)->count(),
                'home_activity_templates' => HomeActivityTemplate::where('is_active', true)->count(),
                'kid_visible_careers' => Career::where('is_active', true)->where('is_kid_visible', true)->count(),
                'careers_mapped_11_domains' => $careersMapped11,
                'total_career_views' => $totalCareerViews,
                'completion_rate' => $completionRate,
                'published_guides' => ParentGuide::where('is_published', true)->count(),
            ],
            'children_by_band' => $childrenByBand,
            'children_by_grade' => $childrenByGrade,
            'interest_distribution' => $interestDistribution,
            'ability_averages' => $abilityAverages,
            'top_favorited_careers' => $topFavoritedCareers,
            'top_viewed_careers' => $topViewedCareers,
            'top_explored_categories' => $topExploredCategories,
            'activity_trend' => $this->getActivityTrend($period),
            'recent_admin_activities' => $recentAdminActivities,
        ];
    }

    private function resolvePeriodStart(string $period): ?Carbon
    {
        return match ($period) {
            '7d' => now()->subDays(7)->startOfDay(),
            '30d' => now()->subDays(30)->startOfDay(),
            '90d' => now()->subDays(90)->startOfDay(),
            default => null,
        };
    }

    private function getActivityTrend(string $period): array
    {
        $days = match ($period) {
            '7d' => 7,
            '90d' => 14,
            default => 10,
        };

        $startDate = now()->subDays($days - 1)->startOfDay();

        $parentRows = User::where('role', User::ROLE_PARENT)
            ->where('created_at', '>=', $startDate)
            ->select(DB::raw('DATE(created_at) as d'), DB::raw('COUNT(*) as total'))
            ->groupBy('d')
            ->pluck('total', 'd');

        $childRows = ChildProfile::where('created_at', '>=', $startDate)
            ->select(DB::raw('DATE(created_at) as d'), DB::raw('COUNT(*) as total'))
            ->groupBy('d')
            ->pluck('total', 'd');

        $resultRows = ChildActivityResult::where('calculated_at', '>=', $startDate)
            ->select(DB::raw('DATE(calculated_at) as d'), DB::raw('COUNT(*) as total'))
            ->groupBy('d')
            ->pluck('total', 'd');

        $buckets = [];
        for ($i = $days - 1; $i >= 0; $i--) {
            $date = now()->subDays($i)->format('Y-m-d');
            $buckets[] = [
                'date' => $date,
                'label' => now()->subDays($i)->format('d M'),
                'new_parents' => (int) ($parentRows[$date] ?? 0),
                'new_children' => (int) ($childRows[$date] ?? 0),
                'completed_activities' => (int) ($resultRows[$date] ?? 0),
            ];
        }

        return $buckets;
    }
}
