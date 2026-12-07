<?php

namespace App\Services;

use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\ChildProgressReport;
use App\Models\SdActivity;

class ChildProgressReportService
{
    public function generate(ChildProfile $child, int $days = 30): ChildProgressReport
    {
        $days = max(7, min(180, $days));
        $end = now()->toDateString();
        $start = now()->subDays($days)->toDateString();

        $resultsInPeriod = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('calculated_at', '>=', now()->subDays($days)->startOfDay())
            ->with('details')
            ->latest('calculated_at')
            ->get();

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

        $starsEarned = (int) $resultsInPeriod->sum('stars_earned');
        $completedCount = $resultsInPeriod->count();

        $interestSnapshot = $latestInterest ? [
            'result_id' => $latestInterest->id,
            'calculated_at' => $latestInterest->calculated_at?->toIso8601String(),
            'dominant_categories' => $latestInterest->dominant_categories ?? [],
            'details' => $latestInterest->details->map(static fn ($d) => [
                'code' => $d->domain_code,
                'name' => $d->domain_name,
                'score' => $d->normalized_score,
            ])->values()->all(),
        ] : null;

        $abilitySnapshot = $latestAbility ? [
            'result_id' => $latestAbility->id,
            'calculated_at' => $latestAbility->calculated_at?->toIso8601String(),
            'overall_score' => $latestAbility->overall_score,
            'details' => $latestAbility->details->map(static fn ($d) => [
                'code' => $d->domain_code,
                'name' => $d->domain_name,
                'score' => $d->normalized_score,
            ])->values()->all(),
        ] : null;

        $notes = [];
        if ($completedCount === 0) {
            $notes[] = "Dalam {$days} hari terakhir, {$child->nickname} belum menyelesaikan aktivitas baru. Ajak mencoba 1 aktivitas singkat di Child Mode minggu ini.";
        } else {
            $notes[] = "Dalam {$days} hari terakhir, {$child->nickname} (Kelas {$child->grade_level} SD) menyelesaikan {$completedCount} aktivitas dan mengumpulkan {$starsEarned} bintang.";
        }

        if ($latestInterest && ! empty($latestInterest->dominant_categories)) {
            $top = $latestInterest->dominant_categories[0]['name'] ?? '';
            if ($top) {
                $notes[] = "Minat paling dominan saat ini adalah {$top}.";
            }
        }
        if ($latestAbility) {
            $notes[] = "Capaian terbaru pada Asah Kemampuanku berada pada {$latestAbility->overall_score}%.";
        }

        $latestRec = $child->parentRecommendations()->latest('generated_at')->first();
        $actionItems = [];
        if ($latestRec && is_array($latestRec->home_activities)) {
            foreach (array_slice($latestRec->home_activities, 0, 2) as $act) {
                $actionItems[] = $act['activity'] ?? '';
            }
        }
        if ($latestRec && is_array($latestRec->learning_tips)) {
            foreach (array_slice($latestRec->learning_tips, 0, 2) as $tip) {
                $actionItems[] = $tip;
            }
        }
        $actionItems = array_values(array_filter($actionItems));
        if (empty($actionItems)) {
            $actionItems = [
                "Luangkan 15 menit eksplorasi bersama {$child->nickname} pada modul Kenali Diriku atau Jelajahi Cita-citaku.",
                'Beri pujian pada usaha dan rasa ingin tahu anak di setiap sesi belajar.',
            ];
        }

        return ChildProgressReport::create([
            'child_profile_id' => $child->id,
            'period_label' => "Laporan {$days} Hari Terakhir (".now()->format('d M Y').')',
            'period_start' => $start,
            'period_end' => $end,
            'grade_level_snapshot' => $child->grade_level,
            'activities_completed' => $completedCount,
            'stars_earned' => $starsEarned,
            'interest_snapshot' => $interestSnapshot,
            'ability_snapshot' => $abilitySnapshot,
            'growth_notes' => implode(' ', $notes),
            'parent_action_items' => $actionItems,
            'generated_at' => now(),
        ]);
    }
}
