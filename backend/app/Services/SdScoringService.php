<?php

namespace App\Services;

use App\Models\ChildActivityAttempt;
use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildActivityResultDetail;
use App\Models\InterestCategory;
use App\Models\SdActivity;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SdScoringService
{
    private const SKILL_LABELS = [
        'LITERACY' => 'Literasi & Bahasa',
        'NUMERACY' => 'Numerasi & Berhitung',
        'LOGIC' => 'Logika & Pola',
        'SPATIAL' => 'Spasial & Visual',
        'CREATIVITY' => 'Kreativitas',
    ];

    public function __construct(
        private readonly AchievementService $achievements,
        private readonly ParentRecommendationService $recommendations,
    ) {
    }

    public function evaluate(ChildActivityAttempt $attempt): array
    {
        $result = DB::transaction(function () use ($attempt): ChildActivityResult {
            $lockedAttempt = ChildActivityAttempt::whereKey($attempt->id)
                ->lockForUpdate()
                ->with([
                    'child',
                    'activity.questions.options.mappedInterestCategory',
                    'activity.questions.interestCategory',
                    'answers.option.mappedInterestCategory',
                ])
                ->firstOrFail();

            // Security: Block duplicate submission OR submission of abandoned attempts
            if ($lockedAttempt->status !== ChildActivityAttempt::STATUS_IN_PROGRESS || $lockedAttempt->result()->exists()) {
                throw ValidationException::withMessages([
                    'attempt' => ['Aktivitas ini sudah diselesaikan atau tidak lagi aktif.'],
                ]);
            }

            $activeQuestions = $lockedAttempt->activity->questions->where('is_active', true)->values();
            if ($activeQuestions->isEmpty()) {
                throw ValidationException::withMessages([
                    'activity' => ['Aktivitas ini belum memiliki pertanyaan aktif untuk dinilai.'],
                ]);
            }

            $answersByQ = $lockedAttempt->answers->keyBy('question_id');
            $missing = $activeQuestions->filter(static fn ($q) => ! $answersByQ->has($q->id))->count();

            if ($missing > 0) {
                throw ValidationException::withMessages([
                    'answers' => ["Masih ada {$missing} pertanyaan yang belum dijawab. Ayo lengkapi dulu ya!"],
                ]);
            }

            if ($lockedAttempt->module_type === SdActivity::MODULE_INTEREST) {
                $result = $this->scoreInterest($lockedAttempt, $activeQuestions, $answersByQ);
            } else {
                $result = $this->scoreAbility($lockedAttempt, $activeQuestions, $answersByQ);
            }

            $lockedAttempt->update([
                'status' => ChildActivityAttempt::STATUS_COMPLETED,
                'completed_at' => now(),
                'last_saved_at' => now(),
            ]);

            $lockedAttempt->child->increment('total_stars', $result->stars_earned);

            ChildActivityLog::create([
                'child_profile_id' => $lockedAttempt->child_profile_id,
                'event_type' => 'activity_completed',
                'title' => "Menyelesaikan {$lockedAttempt->activity->kid_title}",
                'subtitle' => "+{$result->stars_earned} bintang • {$lockedAttempt->activity->title}",
                'metadata' => [
                    'activity_id' => $lockedAttempt->activity_id,
                    'module_type' => $lockedAttempt->module_type,
                    'result_id' => $result->id,
                    'stars_earned' => $result->stars_earned,
                ],
                'occurred_at' => now(),
            ]);

            return $result->load('details', 'activity:id,code,title,kid_title,module_type,grade_band');
        });

        $child = $attempt->child()->firstOrFail();
        $newBadges = $this->achievements->evaluate($child);
        $this->recommendations->generateForChild($child);

        return [
            'result' => $result,
            'new_achievements' => $newBadges,
            'child_total_stars' => (int) $child->fresh()->total_stars,
        ];
    }

    private function scoreInterest(ChildActivityAttempt $attempt, $questions, $answersByQ): ChildActivityResult
    {
        $allCategories = InterestCategory::where('is_active', true)->get()->keyBy('id');
        $stats = [];
        foreach ($allCategories as $cat) {
            $stats[$cat->code] = [
                'code' => $cat->code,
                'name' => $cat->name,
                'kid_label' => $cat->kid_label,
                'description' => $cat->parent_explanation ?: $cat->description,
                'raw' => 0.0,
                'opportunities' => 0.0,
            ];
        }

        foreach ($questions as $q) {
            $weight = max(0.5, (float) $q->weight);
            $seenCatsInQ = [];
            foreach ($q->options as $opt) {
                $cat = $opt->mappedInterestCategory ?? $q->interestCategory;
                if ($cat && isset($stats[$cat->code]) && ! isset($seenCatsInQ[$cat->code])) {
                    $stats[$cat->code]['opportunities'] += 3.0 * $weight;
                    $seenCatsInQ[$cat->code] = true;
                }
            }

            $ans = $answersByQ->get($q->id);
            $selectedOpt = $ans?->option;
            $chosenCat = $selectedOpt?->mappedInterestCategory ?? $q->interestCategory;
            $earned = round(max(1, (int) ($selectedOpt?->score_value ?? 3)) * $weight, 2);

            if ($ans) {
                $ans->update(['earned_score' => $earned]);
            }
            if ($chosenCat && isset($stats[$chosenCat->code])) {
                $stats[$chosenCat->code]['raw'] += $earned;
            }
        }

        $scored = [];
        foreach ($stats as $code => $s) {
            $max = $s['opportunities'] > 0 ? $s['opportunities'] : 3.0;
            $norm = round(min(100.0, ($s['raw'] / $max) * 100.0), 1);
            $scored[] = [
                'code' => $code,
                'name' => $s['name'],
                'kid_label' => $s['kid_label'],
                'raw' => round($s['raw'], 2),
                'max' => round($max, 2),
                'norm' => $norm,
                'interpretation' => $s['description'],
            ];
        }

        usort($scored, static fn (array $a, array $b) => ($b['norm'] <=> $a['norm']) ?: ($b['raw'] <=> $a['raw']));
        $topTwo = array_slice($scored, 0, 2);
        $topKidLabels = implode(' dan ', array_map(static fn ($d) => $d['kid_label'], $topTwo));
        $topNames = implode(' & ', array_map(static fn ($d) => $d['name'], $topTwo));

        $stars = max(10, (int) $attempt->activity->reward_stars);
        $childName = $attempt->child->nickname;

        $result = ChildActivityResult::create([
            'attempt_id' => $attempt->id,
            'child_profile_id' => $attempt->child_profile_id,
            'activity_id' => $attempt->activity_id,
            'module_type' => $attempt->module_type,
            'activity_version' => $attempt->activity_version,
            'grade_band_snapshot' => $attempt->grade_band_snapshot,
            'stars_earned' => $stars,
            'overall_score' => count($topTwo) > 0 ? round(array_sum(array_column($topTwo, 'norm')) / count($topTwo), 1) : 100.0,
            'dominant_categories' => array_map(static fn ($d) => [
                'code' => $d['code'],
                'name' => $d['name'],
                'kid_label' => $d['kid_label'],
                'score' => $d['norm'],
            ], array_slice($scored, 0, 3)),
            'kid_feedback' => "Wah hebat sekali, {$childName}! Kamu tampak sangat bersemangat sebagai {$topKidLabels}! Kamu berhasil meraih {$stars} bintang!",
            'parent_summary' => "Berdasarkan eksplorasi {$attempt->activity->title}, minat utama {$childName} saat ini menonjol pada bidang {$topNames}. Gunakan hasil ini sebagai panduan eksplorasi kegiatan yang menyenangkan di rumah.",
            'interpretation' => [
                'top_kid_labels' => array_column($topTwo, 'kid_label'),
                'note' => 'Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.',
            ],
            'calculated_at' => now(),
        ]);

        foreach ($scored as $idx => $row) {
            ChildActivityResultDetail::create([
                'result_id' => $result->id,
                'domain_code' => $row['code'],
                'domain_name' => $row['name'],
                'raw_score' => $row['raw'],
                'max_score' => $row['max'],
                'normalized_score' => $row['norm'],
                'rank' => $idx + 1,
                'interpretation' => $row['interpretation'],
            ]);
        }

        return $result;
    }

    private function scoreAbility(ChildActivityAttempt $attempt, $questions, $answersByQ): ChildActivityResult
    {
        $domainStats = [];
        $totalEarned = 0.0;
        $totalMax = 0.0;
        $totalCorrect = 0;

        foreach ($questions as $q) {
            $code = $q->skill_domain ?: 'LOGIC';
            $weight = max(0.5, (float) $q->weight);

            if (! isset($domainStats[$code])) {
                $domainStats[$code] = [
                    'code' => $code,
                    'name' => self::SKILL_LABELS[$code] ?? $code,
                    'raw' => 0.0,
                    'max' => 0.0,
                    'correct' => 0,
                    'total' => 0,
                ];
            }

            $domainStats[$code]['max'] += $weight;
            $domainStats[$code]['total']++;
            $totalMax += $weight;

            $ans = $answersByQ->get($q->id);
            $selectedOpt = $ans?->option;
            $isCorrect = $selectedOpt !== null && (bool) $selectedOpt->is_correct;
            $earned = $isCorrect ? $weight : 0.0;

            if ($isCorrect) {
                $totalCorrect++;
                $domainStats[$code]['correct']++;
            }

            if ($ans) {
                $ans->update([
                    'is_correct' => $isCorrect,
                    'earned_score' => round($earned, 2),
                ]);
            }

            $domainStats[$code]['raw'] += $earned;
            $totalEarned += $earned;
        }

        $overall = $totalMax > 0 ? round(($totalEarned / $totalMax) * 100.0, 1) : 0.0;
        $baseStars = max(10, (int) $attempt->activity->reward_stars);
        // Always reward effort generously so SD children stay motivated!
        $stars = $overall >= 80 ? $baseStars : ($overall >= 50 ? (int) round($baseStars * 0.8) : (int) round($baseStars * 0.6));
        $stars = max(5, $stars);

        $scored = [];
        foreach ($domainStats as $s) {
            $norm = $s['max'] > 0 ? round(($s['raw'] / $s['max']) * 100.0, 1) : 0.0;
            $note = $norm >= 75
                ? "Kemampuan {$s['name']} sudah berkembang sangat baik."
                : ($norm >= 50
                    ? "Kemampuan {$s['name']} berada pada tahap berkembang baik dan bisa terus diasah."
                    : "Area {$s['name']} cocok diperkuat melalui permainan latihan santai bersama orang tua.");
            $scored[] = array_merge($s, ['norm' => $norm, 'interpretation' => $note]);
        }

        usort($scored, static fn (array $a, array $b) => $b['norm'] <=> $a['norm']);
        $top = $scored[0] ?? null;
        $childName = $attempt->child->nickname;

        $kidFeedback = $overall >= 75
            ? "Keren sekali, {$childName}! Kamu berhasil menjawab {$totalCorrect} dari {$questions->count()} teka-teki dan meraih {$stars} bintang!"
            : "Bagus sekali usahamu, {$childName}! Kamu menyelesaikan semua tantangan dan meraih {$stars} bintang. Ayo coba lagi lain waktu biar makin jago!";

        $parentSummary = "{$childName} menyelesaikan {$attempt->activity->title} dengan capaian {$overall}% ({$totalCorrect}/{$questions->count()} benar)."
            .($top ? " Kekuatan paling menonjol saat ini adalah {$top['name']} ({$top['norm']}%)." : '');

        $result = ChildActivityResult::create([
            'attempt_id' => $attempt->id,
            'child_profile_id' => $attempt->child_profile_id,
            'activity_id' => $attempt->activity_id,
            'module_type' => $attempt->module_type,
            'activity_version' => $attempt->activity_version,
            'grade_band_snapshot' => $attempt->grade_band_snapshot,
            'stars_earned' => $stars,
            'overall_score' => $overall,
            'dominant_categories' => array_map(static fn ($d) => [
                'code' => $d['code'],
                'name' => $d['name'],
                'score' => $d['norm'],
            ], array_slice($scored, 0, 2)),
            'kid_feedback' => $kidFeedback,
            'parent_summary' => $parentSummary,
            'interpretation' => [
                'total_questions' => $questions->count(),
                'total_correct' => $totalCorrect,
                'effort_badge' => $overall >= 80 ? 'Bintang Emas' : ($overall >= 50 ? 'Bintang Perak' : 'Bintang Semangat'),
            ],
            'calculated_at' => now(),
        ]);

        foreach ($scored as $idx => $row) {
            ChildActivityResultDetail::create([
                'result_id' => $result->id,
                'domain_code' => $row['code'],
                'domain_name' => $row['name'],
                'raw_score' => round($row['raw'], 2),
                'max_score' => round($row['max'], 2),
                'normalized_score' => $row['norm'],
                'rank' => $idx + 1,
                'interpretation' => $row['interpretation'],
            ]);
        }

        return $result;
    }
}
