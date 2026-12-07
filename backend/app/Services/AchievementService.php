<?php

namespace App\Services;

use App\Models\ChildActivityLog;
use App\Models\ChildProfile;
use App\Models\Achievement;
use Illuminate\Support\Facades\DB;

class AchievementService
{
    public function evaluate(ChildProfile $child): array
    {
        $unlockedNow = [];

        $existingIds = $child->achievements()->pluck('achievements.id')->all();
        $candidates = Achievement::where('is_active', true)
            ->whereNotIn('id', $existingIds)
            ->get();

        if ($candidates->isEmpty()) {
            return [];
        }

        $completedTotal = $child->activityResults()->count();
        $interestDone = $child->activityResults()->where('module_type', 'interest_exploration')->count();
        $abilityDone = $child->activityResults()->where('module_type', 'ability_challenge')->count();
        $favCareers = $child->favoriteCareers()->count();
        $starsTotal = (int) $child->fresh()->total_stars;

        foreach ($candidates as $ach) {
            $value = match ($ach->criteria_type) {
                'activities_completed' => $completedTotal,
                'interest_done' => $interestDone,
                'ability_done' => $abilityDone,
                'careers_favorited' => $favCareers,
                'stars_total' => $starsTotal,
                default => 0,
            };

            if ($value >= $ach->criteria_threshold) {
                $inserted = DB::table('child_achievements')->insertOrIgnore([
                    'child_profile_id' => $child->id,
                    'achievement_id' => $ach->id,
                    'unlocked_at' => now(),
                    'created_at' => now(),
                    'updated_at' => now(),
                ]);

                if ($inserted === 0) {
                    continue;
                }

                if ($ach->stars_bonus > 0) {
                    $child->increment('total_stars', $ach->stars_bonus);
                    $starsTotal += $ach->stars_bonus;
                }

                ChildActivityLog::create([
                    'child_profile_id' => $child->id,
                    'event_type' => 'badge_unlocked',
                    'title' => "Membuka Lencana: {$ach->title}",
                    'subtitle' => "+{$ach->stars_bonus} bintang bonus",
                    'metadata' => ['achievement_code' => $ach->code],
                    'occurred_at' => now(),
                ]);

                $unlockedNow[] = [
                    'id' => $ach->id,
                    'code' => $ach->code,
                    'title' => $ach->title,
                    'description' => $ach->description,
                    'icon_key' => $ach->icon_key,
                    'color_hex' => $ach->color_hex,
                    'stars_bonus' => $ach->stars_bonus,
                ];
            }
        }

        return $unlockedNow;
    }
}
