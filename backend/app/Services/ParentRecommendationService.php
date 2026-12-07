<?php

namespace App\Services;

use App\Models\Career;
use App\Models\ChildActivityAnswer;
use App\Models\ChildActivityAttempt;
use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildHomeActivityRecommendation;
use App\Models\ChildProfile;
use App\Models\HomeActivityTemplate;
use App\Models\InterestCategory;
use App\Models\InterestExplorationAnswer;
use App\Models\InterestExplorationDomainScore;
use App\Models\InterestExplorationSession;
use App\Models\ParentRecommendation;
use App\Models\SdActivity;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class ParentRecommendationService
{
    public const TARGET_ACTIVITY_COUNT = 7;

    /**
     * Minimal jumlah jawaban selesai agar rekomendasi tidak pernah ditentukan hanya dari satu jawaban.
     */
    public const MIN_ANSWERS_FOR_PERSONALIZATION = 3;

    private const ABILITY_TIPS = [
        'NUMERACY' => 'Latih berhitung melalui situasi nyata seperti menghitung kembalian, mengukur bahan kue, dan permainan kartu angka.',
        'LITERACY' => 'Biasakan diskusi singkat setelah membaca cerita: tanyakan tokoh favorit, pesan cerita, dan kosakata baru.',
        'LOGIC' => 'Ajak anak memecahkan teka-teki pola langkah demi langkah dan tanyakan "bagaimana cara kamu menemukan jawabannya?".',
        'SPATIAL' => 'Stimulasi kepekaan bentuk dan ruang lewat puzzle, origami, tangram, dan membaca peta sederhana saat bepergian.',
    ];

    private const GENERAL_DISCLAIMER = 'Rekomendasi kegiatan ini bersifat panduan stimulasi dan eksplorasi perkembangan usia dini, bukan diagnosis bakat, label permanen, maupun jaminan profesi tertentu.';

    /**
     * Membuat atau memperbarui ParentRecommendation lengkap beserta 7 baris
     * ChildHomeActivityRecommendation apabila anak sudah memiliki minimal 1 hasil aktivitas.
     * Mengembalikan null jika anak belum memiliki hasil aktivitas sama sekali (tidak mengarang data).
     */
    public function generateForChild(ChildProfile $child, bool $rotateVariants = false): ?ParentRecommendation
    {
        $signal = $this->collectChildSignals($child);

        if (! $signal['latest_interest'] && ! $signal['latest_ability'] && ($signal['interest_132_sessions_count'] ?? 0) === 0) {
            return null;
        }

        $latestInterest = $signal['latest_interest'];
        $latestAbility = $signal['latest_ability'];
        $band = $child->grade_band;
        $isInitial = ! $signal['is_sufficient_for_personalization'];

        $learningTips = [];
        if ($latestAbility && ! empty($signal['ability_ranked'])) {
            $strongest = $signal['ability_ranked'][0];
            $learningTips[] = "Pada aktivitas Asah Kemampuanku terbaru, {$child->nickname} menunjukkan capaian yang baik pada {$strongest['domain_name']} (skor {$strongest['score']}%). Apresiasi ketekunannya dan berikan tantangan bertahap yang menyenangkan.";

            $lowest = $signal['ability_ranked'][count($signal['ability_ranked']) - 1];
            if ($lowest['domain_code'] !== $strongest['domain_code'] && isset(self::ABILITY_TIPS[$lowest['domain_code']])) {
                $learningTips[] = "Area {$lowest['domain_name']} ({$lowest['score']}%) dapat terus dieksplorasi secara santai: ".self::ABILITY_TIPS[$lowest['domain_code']];
            }
        }

        if (empty($learningTips)) {
            $learningTips[] = "Dampingi {$child->nickname} mencoba modul Asah Kemampuanku agar gambaran area kemampuan yang dapat dieksplorasi makin lengkap.";
            $learningTips[] = 'Fokus pada proses, kenyamanan, dan rasa ingin tahu anak, bukan membandingkan skor dengan anak lain.';
        }

        if ($isInitial) {
            $learningTips[] = "Karena jumlah jawaban selesai masih {$signal['total_completed_answers']} (di bawah batas minimal ".self::MIN_ANSWERS_FOR_PERSONALIZATION." jawaban), 7 ide kegiatan rumah saat ini disajikan sebagai eksplorasi awal umum sesuai kelas {$child->grade_level} SD.";
        }

        // Suggest kid-friendly careers matched to dominant interest categories & grade level
        $topCodes = array_column(array_slice($signal['interest_ranked'], 0, 2), 'code');
        $careerQuery = Career::where('is_active', true)
            ->where('is_kid_visible', true)
            ->where('min_grade_level', '<=', max(2, $child->grade_level));

        if (! empty($topCodes) && ! $isInitial) {
            $careerQuery->whereHas('interestCategories', fn ($q) => $q->whereIn('code', $topCodes));
        }

        $suggestedCareers = $careerQuery->limit(4)->get()->map(static fn (Career $c) => [
            'id' => $c->id,
            'title' => $c->kid_friendly_title ?: $c->title,
            'category' => $c->category,
            'illustration_key' => $c->illustration_key,
            'description' => $c->kid_friendly_description ?: $c->description,
        ])->values()->all();

        $summaryParts = [];
        if ($isInitial) {
            $summaryParts[] = "Data jawaban {$child->nickname} (Kelas {$child->grade_level} SD) saat ini masih terbatas ({$signal['total_completed_answers']} jawaban selesai). Agar rekomendasi tidak ditentukan hanya dari sedikit jawaban, ide kegiatan ditampilkan sebagai eksplorasi awal sesuai kelompok kelas {$band} SD.";
        } else {
            if (! empty($signal['interest_ranked'])) {
                $topNames = array_map(static fn ($d) => $d['name'], array_slice($signal['interest_ranked'], 0, 2));
                $summaryParts[] = "Berdasarkan {$signal['interest_answer_count']} jawaban Kenali Diriku, ketertarikan {$child->nickname} (Kelas {$child->grade_level} SD) saat ini paling banyak mengarah pada ".implode(' dan ', array_filter($topNames)).'.';
            }
            if ($latestAbility) {
                $summaryParts[] = "Pada tantangan Asah Kemampuanku terbaru ({$signal['ability_answer_count']} jawaban), {$child->nickname} meraih capaian {$latestAbility->overall_score}% dengan {$latestAbility->stars_earned} bintang.";
            }
            $summaryParts[] = 'Tujuh ide kegiatan di bawah disusun dengan memprioritaskan bidang ketertarikan anak sekaligus tetap memberi variasi lintas 7 kategori perkembangan.';
        }
        $summaryParts[] = self::GENERAL_DISCLAIMER;

        $dataSourcesPayload = $this->formatDataSources($child, $signal);
        $generatedAt = now();

        return DB::transaction(function () use (
            $child,
            $latestInterest,
            $latestAbility,
            $band,
            $isInitial,
            $summaryParts,
            $learningTips,
            $suggestedCareers,
            $dataSourcesPayload,
            $signal,
            $rotateVariants,
            $generatedAt
        ): ParentRecommendation {
            $rec = ParentRecommendation::create([
                'child_profile_id' => $child->id,
                'source_interest_result_id' => $latestInterest?->id,
                'source_ability_result_id' => $latestAbility?->id,
                'grade_band_snapshot' => $band,
                'is_initial_exploration' => $isInitial,
                'summary' => implode(' ', $summaryParts),
                'home_activities' => [],
                'learning_tips' => $learningTips,
                'suggested_careers' => $suggestedCareers,
                'data_sources' => $dataSourcesPayload,
                'generated_at' => $generatedAt,
            ]);

            $items = $this->persistSevenHomeActivities(
                child: $child,
                signal: $signal,
                parentRecommendation: $rec,
                rotateVariants: $rotateVariants,
                generatedAt: $generatedAt,
            );

            $rec->update([
                'home_activities' => $items->map(static fn (ChildHomeActivityRecommendation $item) => $item->toApiArray())->values()->all(),
            ]);

            return $rec->fresh();
        });
    }

    /**
     * Mengambil 7 rekomendasi ide kegiatan rumah terbaru untuk profil anak tertentu.
     * - Jika anak sudah punya data cukup (>= 3 jawaban selesai), menghasilkan mode 'personalized'.
     * - Jika data belum mencukupi / kosong, tetap menghasilkan tepat 7 kegiatan mode 'initial_exploration'
     *   yang sesuai kelompok kelas anak dan berlabel eksplisit Eksplorasi Awal (tanpa mengarang hasil).
     */
    public function getOrEnsureHomeActivities(ChildProfile $child): array
    {
        $signal = $this->collectChildSignals($child);
        $expectedMode = $signal['is_sufficient_for_personalization']
            ? ChildHomeActivityRecommendation::MODE_PERSONALIZED
            : ChildHomeActivityRecommendation::MODE_INITIAL_EXPLORATION;

        $latestBatch = $this->fetchLatestBatch($child);
        $needsRegeneration = false;

        if ($latestBatch->isEmpty()) {
            $needsRegeneration = true;
        } else {
            $availableTemplatesCount = HomeActivityTemplate::where('is_active', true)->count();
            $expectedCount = min(self::TARGET_ACTIVITY_COUNT, $availableTemplatesCount);
            $first = $latestBatch->first();

            if ($expectedCount > 0 && $latestBatch->count() !== $expectedCount) {
                $needsRegeneration = true;
            } elseif ($first->grade_band_snapshot !== $child->grade_band || $first->grade_level_snapshot !== (int) $child->grade_level) {
                $needsRegeneration = true;
            } elseif ($first->recommendation_mode !== $expectedMode) {
                $needsRegeneration = true;
            } elseif ($signal['latest_result_at'] && $first->generated_at && $signal['latest_result_at']->gt($first->generated_at)) {
                $needsRegeneration = true;
            } else {
                $batchTemplateIds = $latestBatch->pluck('template_id')->filter()->unique()->values()->all();
                if (! empty($batchTemplateIds)) {
                    $stillActiveCount = HomeActivityTemplate::whereIn('id', $batchTemplateIds)
                        ->where('is_active', true)
                        ->count();
                    if ($stillActiveCount < count($batchTemplateIds)) {
                        $needsRegeneration = true;
                    }
                }
            }
        }

        if ($needsRegeneration) {
            if ($signal['latest_interest'] || $signal['latest_ability']) {
                $latestRec = ParentRecommendation::where('child_profile_id', $child->id)
                    ->latest('generated_at')
                    ->first();

                // Jika ParentRecommendation lama belum punya 7 item detail, sinkronkan ulang secara konsisten
                $hasLegacyShortFormat = ! $latestRec
                    || ! is_array($latestRec->home_activities)
                    || count($latestRec->home_activities) < self::TARGET_ACTIVITY_COUNT
                    || ! isset($latestRec->home_activities[0]['steps']);

                if ($hasLegacyShortFormat || $latestBatch->isEmpty() || ($signal['latest_result_at'] && $latestRec->generated_at && $signal['latest_result_at']->gt($latestRec->generated_at))) {
                    $this->generateForChild($child, false);
                } else {
                    $this->persistSevenHomeActivities($child, $signal, $latestRec, false, now());
                }
            } else {
                $this->persistSevenHomeActivities($child, $signal, null, false, now());
            }

            $latestBatch = $this->fetchLatestBatch($child);
        }

        return $this->formatHomeActivitiesEnvelope($child, $latestBatch, $signal);
    }

    /**
     * Memperbarui 7 ide kegiatan rumah (merotasi variasi antar-batch bila tersedia di bank kegiatan).
     * Bekerja baik untuk anak yang sudah punya hasil aktivitas maupun anak dalam mode Eksplorasi Awal.
     */
    public function refreshHomeActivities(ChildProfile $child, bool $rotateVariants = true): array
    {
        $signal = $this->collectChildSignals($child);

        if ($signal['latest_interest'] || $signal['latest_ability']) {
            $this->generateForChild($child, $rotateVariants);
        } else {
            $this->persistSevenHomeActivities($child, $signal, null, $rotateVariants, now());
        }

        $latestBatch = $this->fetchLatestBatch($child);

        return $this->formatHomeActivitiesEnvelope($child, $latestBatch, $signal);
    }

    /**
     * Mengambil detail satu item rekomendasi kegiatan milik anak (strict ownership by child_profile_id).
     */
    public function getHomeActivityDetail(ChildProfile $child, int $recommendationItemId): ChildHomeActivityRecommendation
    {
        return ChildHomeActivityRecommendation::where('child_profile_id', $child->id)
            ->findOrFail($recommendationItemId);
    }

    private function fetchLatestBatch(ChildProfile $child): Collection
    {
        $latestRow = ChildHomeActivityRecommendation::where('child_profile_id', $child->id)
            ->latest('generated_at')
            ->latest('id')
            ->first(['batch_key']);

        if (! $latestRow) {
            return collect();
        }

        return ChildHomeActivityRecommendation::where('child_profile_id', $child->id)
            ->where('batch_key', $latestRow->batch_key)
            ->orderBy('rank_order')
            ->get();
    }

    private function persistSevenHomeActivities(
        ChildProfile $child,
        array $signal,
        ?ParentRecommendation $parentRecommendation,
        bool $rotateVariants,
        \Illuminate\Support\Carbon $generatedAt,
    ): Collection {
        $previousTemplateIds = [];
        if ($rotateVariants) {
            $previousBatch = $this->fetchLatestBatch($child);
            $previousTemplateIds = $previousBatch->pluck('template_id')->filter()->values()->all();
        }

        $selected = $this->selectSevenTemplates($child, $signal, $previousTemplateIds);
        $mode = $signal['is_sufficient_for_personalization']
            ? ChildHomeActivityRecommendation::MODE_PERSONALIZED
            : ChildHomeActivityRecommendation::MODE_INITIAL_EXPLORATION;

        $dataSources = $this->formatDataSources($child, $signal);
        $batchKey = (string) Str::uuid();
        $created = collect();

        foreach ($selected as $idx => $entry) {
            /** @var HomeActivityTemplate $tpl */
            $tpl = $entry['template'];
            $score = $entry['score'];
            $priorityLabel = $entry['priority_label'];
            $reason = $this->buildReason($child, $tpl, $signal, $entry);

            $itemSources = array_merge($dataSources, [
                'matched_interest_codes' => $entry['matched_interest_codes'],
                'matched_skill_domains' => $entry['matched_skill_domains'],
                'template_code' => $tpl->code,
            ]);

            $row = ChildHomeActivityRecommendation::create([
                'parent_recommendation_id' => $parentRecommendation?->id,
                'child_profile_id' => $child->id,
                'template_id' => $tpl->id,
                'rank_order' => $idx + 1,
                'recommendation_mode' => $mode,
                'priority_label' => $priorityLabel,
                'priority_score' => round($score, 2),
                'category_code' => $tpl->category_code,
                'category_name' => $tpl->category_name ?: HomeActivityTemplate::categoryNameFor($tpl->category_code),
                'title' => $tpl->title,
                'reason' => $reason,
                'potentials_explored' => array_values($tpl->potentials_explored ?? []),
                'benefit_explanation' => $tpl->benefit_explanation,
                'materials' => array_values($tpl->materials ?? []),
                'steps' => array_values($tpl->steps ?? []),
                'duration_label' => $tpl->duration_label,
                'parent_role' => array_values($tpl->parent_role ?? []),
                'observation_points' => array_values($tpl->observation_points ?? []),
                'observation_disclaimer' => ChildHomeActivityRecommendation::OBSERVATION_DISCLAIMER,
                'safety_notes' => $tpl->safety_notes,
                'grade_level_snapshot' => (int) $child->grade_level,
                'grade_band_snapshot' => $child->grade_band,
                'data_sources' => $itemSources,
                'batch_key' => $batchKey,
                'generated_at' => $generatedAt,
            ]);

            $created->push($row);
        }

        return $created;
    }

    /**
     * Memilih tepat 7 kegiatan (1 per kategori utama apabila tersedia, agar variasi bidang
     * perkembangan selalu terjaga) lalu mengurutkannya berdasarkan skor prioritas personal anak.
     */
    private function selectSevenTemplates(ChildProfile $child, array $signal, array $previousTemplateIds): array
    {
        $band = $child->grade_band;
        $allActive = HomeActivityTemplate::where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        if ($allActive->isEmpty()) {
            return [];
        }

        $chosen = [];
        $usedIds = [];

        foreach (HomeActivityTemplate::categoryCodes() as $catIndex => $catCode) {
            $bandPool = $allActive->where('category_code', $catCode)->where('grade_band', $band)->values();
            if ($bandPool->isEmpty()) {
                // Fallback halus hanya jika admin menonaktifkan semua template kategori pada grade_band ini
                $bandPool = $allActive->where('category_code', $catCode)->values();
            }
            if ($bandPool->isEmpty()) {
                continue;
            }

            $scoredCandidates = $bandPool->map(function (HomeActivityTemplate $tpl) use ($child, $signal, $previousTemplateIds, $catIndex) {
                return $this->scoreTemplate($tpl, $child, $signal, $previousTemplateIds, $catIndex);
            })->sortByDesc('selection_score')->values();

            $best = $scoredCandidates->first();
            $chosen[] = $best;
            $usedIds[] = $best['template']->id;
        }

        // Jika suatu kategori tidak memiliki template aktif, lengkapi hingga 7 dari kategori aktif lain pada grade_band sama
        if (count($chosen) < self::TARGET_ACTIVITY_COUNT) {
            $remainingSameBand = $allActive
                ->where('grade_band', $band)
                ->reject(static fn (HomeActivityTemplate $t) => in_array($t->id, $usedIds, true))
                ->values();

            $remainingOther = $allActive
                ->reject(static fn (HomeActivityTemplate $t) => $t->grade_band === $band || in_array($t->id, $usedIds, true))
                ->values();

            foreach ($remainingSameBand->concat($remainingOther) as $tpl) {
                if (count($chosen) >= self::TARGET_ACTIVITY_COUNT) {
                    break;
                }
                $chosen[] = $this->scoreTemplate($tpl, $child, $signal, $previousTemplateIds, count($chosen));
                $usedIds[] = $tpl->id;
            }
        }

        // Urutkan final: pada mode personalized, prioritas tertinggi tampil paling atas (#1..#7)
        if ($signal['is_sufficient_for_personalization']) {
            usort($chosen, static function (array $a, array $b): int {
                $cmp = $b['score'] <=> $a['score'];
                if ($cmp !== 0) {
                    return $cmp;
                }

                return $a['cat_index'] <=> $b['cat_index'];
            });
        } else {
            usort($chosen, static fn (array $a, array $b): int => $a['cat_index'] <=> $b['cat_index']);
        }

        return array_slice($chosen, 0, self::TARGET_ACTIVITY_COUNT);
    }

    private function scoreTemplate(
        HomeActivityTemplate $tpl,
        ChildProfile $child,
        array $signal,
        array $previousTemplateIds,
        int $catIndex,
    ): array {
        $isPersonalized = $signal['is_sufficient_for_personalization'];
        $isRepeat = in_array($tpl->id, $previousTemplateIds, true);
        $tplInterests = $tpl->primary_interest_codes ?: (HomeActivityTemplate::CATEGORIES[$tpl->category_code]['default_interests'] ?? []);
        $tplSkills = $tpl->primary_skill_domains ?: (HomeActivityTemplate::CATEGORIES[$tpl->category_code]['default_skills'] ?? []);

        if (! $isPersonalized) {
            $base = 50.0 - ($catIndex * 0.5);
            // Pemilihan varian stabil per anak, dan berotasi jika parent menekan "Perbarui Rekomendasi"
            $variantBias = (($child->id + $catIndex) % 2 === ($tpl->sort_order % 2)) ? 1.0 : 0.0;
            $selectionScore = $base + $variantBias - ($isRepeat ? 10.0 : 0.0) - ($tpl->sort_order * 0.05);

            return [
                'template' => $tpl,
                'score' => $base,
                'selection_score' => $selectionScore,
                'cat_index' => $catIndex,
                'priority_label' => 'Eksplorasi Awal',
                'reason_type' => 'initial_exploration',
                'matched_interest_codes' => [],
                'matched_skill_domains' => [],
                'top_matched_interest' => null,
                'matched_strong_skill' => null,
                'matched_growth_skill' => null,
            ];
        }

        $interestMap = $signal['interest_scores']; // code => ['code','name','score','pick_count']
        $topTwoInterestCodes = array_column(array_slice($signal['interest_ranked'], 0, 2), 'code');

        $matchedInterests = [];
        $weightedInterestSum = 0.0;
        $weightSum = 0.0;
        foreach (array_values($tplInterests) as $idx => $code) {
            if (! isset($interestMap[$code])) {
                continue;
            }
            $w = $idx === 0 ? 1.0 : 0.45;
            $item = $interestMap[$code];
            $weightedInterestSum += ($item['score'] * $w);
            $weightSum += $w;
            $matchedInterests[] = $item;
        }
        usort($matchedInterests, static fn ($a, $b) => $b['score'] <=> $a['score']);
        $topMatchedInterest = $matchedInterests[0] ?? null;

        $interestComponent = $weightSum > 0 ? ($weightedInterestSum / $weightSum) : 30.0;
        $pickBonus = $topMatchedInterest ? min(15.0, ($topMatchedInterest['pick_count'] ?? 0) * 3.0) : 0.0;
        $topInterestBonus = ($topMatchedInterest && in_array($topMatchedInterest['code'], $topTwoInterestCodes, true))
            ? ($topMatchedInterest['code'] === ($topTwoInterestCodes[0] ?? null) ? 18.0 : 10.0)
            : 0.0;

        // Ability domain match (strongest & growth/exploratory)
        $strongestSkill = $signal['strongest_ability'];
        $growthSkill = $signal['growth_ability'];
        $matchedStrong = ($strongestSkill && in_array($strongestSkill['domain_code'], $tplSkills, true)) ? $strongestSkill : null;
        $matchedGrowth = ($growthSkill && in_array($growthSkill['domain_code'], $tplSkills, true)) ? $growthSkill : null;

        $abilityComponent = 0.0;
        $matchedSkillDomains = [];
        if ($matchedStrong) {
            $abilityComponent += 16.0;
            $matchedSkillDomains[] = $matchedStrong['domain_code'];
        }
        if ($matchedGrowth) {
            $abilityComponent += 14.0;
            if (! in_array($matchedGrowth['domain_code'], $matchedSkillDomains, true)) {
                $matchedSkillDomains[] = $matchedGrowth['domain_code'];
            }
        }

        // Gentle boost jika kategori profesi favorit anak selaras (tidak mendominasi skor utama)
        $favBonus = 0.0;
        foreach ($tplInterests as $code) {
            if (in_array($code, $signal['favorite_career_interest_codes'], true)) {
                $favBonus = 4.0;
                break;
            }
        }

        // Bonus relevansi ringan untuk variasi dalam kategori yang sama (variant 1 vs 2)
        $secondaryInterestTie = 0.0;
        if (count($tplInterests) > 1) {
            $secCode = $tplInterests[1];
            $secondaryInterestTie = isset($interestMap[$secCode]) ? ($interestMap[$secCode]['score'] * 0.08) : 0.0;
        }

        $score = min(100.0, ($interestComponent * 0.62) + $pickBonus + $topInterestBonus + $abilityComponent + $favBonus);
        $selectionScore = $score + $secondaryInterestTie - ($isRepeat ? 14.0 : 0.0) - ($tpl->sort_order * 0.05);

        // Tentukan label & tipe alasan secara jujur berdasarkan sinyal terkuat
        if ($topMatchedInterest && in_array($topMatchedInterest['code'], $topTwoInterestCodes, true) && $topMatchedInterest['score'] >= 40) {
            $priorityLabel = 'Prioritas Minat Utama';
            $reasonType = 'interest_primary';
        } elseif ($matchedGrowth && $growthSkill['score'] < 75) {
            $priorityLabel = 'Area Eksplorasi Kemampuan';
            $reasonType = 'ability_growth';
        } elseif ($matchedStrong) {
            $priorityLabel = 'Penguatan Kemampuan';
            $reasonType = 'ability_strong';
        } elseif ($topMatchedInterest && $topMatchedInterest['score'] >= 50) {
            $priorityLabel = 'Selaras Ketertarikan';
            $reasonType = 'interest_secondary';
        } else {
            $priorityLabel = 'Eksplorasi Variatif';
            $reasonType = 'balanced_variety';
        }

        return [
            'template' => $tpl,
            'score' => $score,
            'selection_score' => $selectionScore,
            'cat_index' => $catIndex,
            'priority_label' => $priorityLabel,
            'reason_type' => $reasonType,
            'matched_interest_codes' => array_values(array_map(static fn ($m) => $m['code'], $matchedInterests)),
            'matched_skill_domains' => $matchedSkillDomains,
            'top_matched_interest' => $topMatchedInterest,
            'matched_strong_skill' => $matchedStrong,
            'matched_growth_skill' => $matchedGrowth,
        ];
    }

    private function buildReason(ChildProfile $child, HomeActivityTemplate $tpl, array $signal, array $entry): string
    {
        $name = $child->nickname;
        $grade = $child->grade_level;
        $band = $child->grade_band;
        $potentialsSnippet = implode(', ', array_slice($tpl->potentials_explored ?? [], 0, 3));
        $potentialsLower = mb_strtolower($potentialsSnippet ?: 'berbagai potensi dasar');

        if ($entry['reason_type'] === 'initial_exploration') {
            $ans = $signal['total_completed_answers'];
            $prefix = $ans === 0
                ? "Data aktivitas {$name} (Kelas {$grade} SD) belum tersedia, sehingga rekomendasi ini ditampilkan sebagai eksplorasi awal umum untuk kelompok kelas {$band} SD. "
                : "Saat ini baru tersedia {$ans} jawaban selesai dari {$name} (minimal ".self::MIN_ANSWERS_FOR_PERSONALIZATION." jawaban agar personalisasi tidak bergantung pada satu jawaban), sehingga kegiatan ini ditampilkan sebagai eksplorasi awal umum kelas {$band} SD. ";

            return $prefix.$tpl->default_reason;
        }

        $topInt = $entry['top_matched_interest'];
        $strongSkill = $entry['matched_strong_skill'];
        $growthSkill = $entry['matched_growth_skill'];

        if ($entry['reason_type'] === 'interest_primary' && $topInt) {
            $pickText = ($topInt['pick_count'] ?? 0) > 0
                ? " (skor {$topInt['score']}%, dipilih {$topInt['pick_count']} kali pada {$signal['interest_answer_count']} jawaban Kenali Diriku)"
                : " (skor {$topInt['score']}% pada {$signal['interest_result_count']} sesi Kenali Diriku)";

            $extraSkill = '';
            if ($strongSkill) {
                $extraSkill = " Selain itu, bidang {$strongSkill['domain_name']} ({$strongSkill['score']}%) pada Asah Kemampuanku turut selaras dengan kegiatan ini.";
            } elseif ($growthSkill && $growthSkill['score'] < 75) {
                $extraSkill = " Kegiatan ini juga memberi ruang santai untuk terus mengeksplorasi {$growthSkill['domain_name']} ({$growthSkill['score']}%).";
            }

            return "{$name} saat ini menunjukkan ketertarikan menonjol pada bidang {$topInt['name']}{$pickText}. Oleh karena itu, kegiatan \"{$tpl->title}\" direkomendasikan sebagai kesempatan mengeksplorasi {$potentialsLower} sesuai usia kelas {$grade} SD.{$extraSkill}";
        }

        if ($entry['reason_type'] === 'ability_growth' && $growthSkill) {
            return "Berdasarkan hasil Asah Kemampuanku ({$signal['ability_answer_count']} jawaban), bidang {$growthSkill['domain_name']} ({$growthSkill['score']}%) merupakan area yang dapat terus dieksplorasi secara bertahap bersama {$name}. Kegiatan \"{$tpl->title}\" memberikan pengalaman belajar santai di rumah untuk melatih {$potentialsLower} tanpa terasa seperti ujian.";
        }

        if ($entry['reason_type'] === 'ability_strong' && $strongSkill) {
            return "Pada tantangan Asah Kemampuanku ({$signal['ability_answer_count']} jawaban), {$name} tampak nyaman dan menonjol pada bidang {$strongSkill['domain_name']} (skor {$strongSkill['score']}%). Kegiatan \"{$tpl->title}\" direkomendasikan untuk menyalurkan ketekunan serta memberi pengalaman eksplorasi {$potentialsLower} pada jenjang kelas {$grade} SD.";
        }

        if ($entry['reason_type'] === 'interest_secondary' && $topInt) {
            return "Selain ketertarikan utamanya, {$name} juga memperlihatkan rasa ingin tahu pada {$topInt['name']} (skor {$topInt['score']}%). Kegiatan \"{$tpl->title}\" dapat menjadi variasi menyenangkan di rumah untuk mengeksplorasi {$potentialsLower}.";
        }

        // balanced_variety: menjaga keragaman 7 kategori perkembangan secara transparan
        $dominantNames = array_map(static fn ($d) => $d['name'], array_slice($signal['interest_ranked'], 0, 2));
        if (! empty($dominantNames)) {
            $domStr = implode(' dan ', $dominantNames);

            return "Meskipun ketertarikan {$name} saat ini lebih banyak tampak pada {$domStr}, MajorFit tetap menyajikan kategori {$tpl->category_name} agar anak mendapat kesempatan eksplorasi yang seimbang. Kegiatan ini membantu mengenalkan {$potentialsLower} sesuai tahap kelas {$grade} SD.";
        }

        return "Berdasarkan riwayat {$signal['completed_results_count']} aktivitas selesai milik {$name} di kelas {$grade} SD, kegiatan pada kategori {$tpl->category_name} ini disarankan untuk memperkaya variasi pengalaman eksplorasi {$potentialsLower} di rumah.";
    }

    /**
     * Mengumpulkan sinyal aktual HANYA milik $child->id (isolasi ketat antar-anak).
     */
    private function collectChildSignals(ChildProfile $child): array
    {
        $interestResults = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->with('details')
            ->latest('calculated_at')
            ->limit(5)
            ->get();

        $abilityResults = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->with('details')
            ->latest('calculated_at')
            ->limit(5)
            ->get();

        $latestInterest = $interestResults->first();
        $latestAbility = $abilityResults->first();

        // Hitung jawaban aktual pada attempt yang benar-benar selesai milik anak ini
        $completedAttemptIds = ChildActivityAttempt::where('child_profile_id', $child->id)
            ->where('status', ChildActivityAttempt::STATUS_COMPLETED)
            ->pluck('id', 'module_type');

        $interestAttemptIds = ChildActivityAttempt::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->where('status', ChildActivityAttempt::STATUS_COMPLETED)
            ->pluck('id')
            ->all();

        $abilityAttemptIds = ChildActivityAttempt::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->where('status', ChildActivityAttempt::STATUS_COMPLETED)
            ->pluck('id')
            ->all();

        $interestAnswerCount = empty($interestAttemptIds)
            ? 0
            : ChildActivityAnswer::whereIn('attempt_id', $interestAttemptIds)->count();

        $abilityAnswerCount = empty($abilityAttemptIds)
            ? 0
            : ChildActivityAnswer::whereIn('attempt_id', $abilityAttemptIds)->count();

        $totalCompletedAnswers = $interestAnswerCount + $abilityAnswerCount;

        // Frekuensi kategori minat yang paling sering dipilih dari child_activity_answers
        $pickCountsByCode = [];
        if (! empty($interestAttemptIds)) {
            $categoryCodeById = InterestCategory::pluck('code', 'id')->all();
            $rows = ChildActivityAnswer::whereIn('attempt_id', $interestAttemptIds)
                ->join('sd_activity_options', 'sd_activity_options.id', '=', 'child_activity_answers.option_id')
                ->whereNotNull('sd_activity_options.mapped_interest_category_id')
                ->selectRaw('sd_activity_options.mapped_interest_category_id as cat_id, COUNT(*) as total')
                ->groupBy('sd_activity_options.mapped_interest_category_id')
                ->get();

            foreach ($rows as $row) {
                $code = $categoryCodeById[$row->cat_id] ?? null;
                if ($code) {
                    $pickCountsByCode[$code] = (int) $row->total;
                }
            }
        }

        // Agregasi skor minat berbobot resensi (maks 5 hasil terbaru agar tidak bergantung 1 sesi lama saja)
        $interestAccum = [];
        $weights = [1.0, 0.7, 0.5, 0.35, 0.25];
        foreach ($interestResults->values() as $idx => $res) {
            $w = $weights[$idx] ?? 0.2;
            foreach ($res->details as $detail) {
                $code = $detail->domain_code;
                if (! isset($interestAccum[$code])) {
                    $interestAccum[$code] = [
                        'code' => $code,
                        'name' => $detail->domain_name,
                        'sum' => 0.0,
                        'wsum' => 0.0,
                    ];
                }
                $interestAccum[$code]['sum'] += ((float) $detail->normalized_score * $w);
                $interestAccum[$code]['wsum'] += $w;
            }
        }

        // Integrasi Kenali Minatku (132 pertanyaan) — 1 bidang utama per soal, tanpa penggandaan nilai!
        $interest132CompletedIds = InterestExplorationSession::where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->pluck('id')
            ->all();
        $interest132SessionsCount = count($interest132CompletedIds);
        $interest132ValidAnswers = empty($interest132CompletedIds)
            ? 0
            : InterestExplorationAnswer::whereIn('session_id', $interest132CompletedIds)
                ->whereNotNull('response_score')
                ->count();
        $latestInterest132At = empty($interest132CompletedIds)
            ? null
            : InterestExplorationSession::whereIn('id', $interest132CompletedIds)->max('completed_at');

        if ($interest132SessionsCount > 0) {
            $categoryNameByCode = InterestCategory::pluck('name', 'code')->all();
            $readyDomainScores = InterestExplorationDomainScore::where('child_profile_id', $child->id)
                ->where('grade_band', $child->grade_band)
                ->where('can_show_tendency', true)
                ->whereNotNull('interest_score')
                ->with('domain:id,code,short_name,mapped_home_interest_code')
                ->get();

            // Rata-ratakan per mapped_home_interest_code agar tidak menggandakan bobot skor
            $groupedMapped = [];
            foreach ($readyDomainScores as $ds) {
                $mappedCode = $ds->domain?->mapped_home_interest_code;
                if (! $mappedCode) {
                    continue;
                }
                $groupedMapped[$mappedCode]['scores'][] = (float) $ds->nullable_score;
                $groupedMapped[$mappedCode]['valid'] = ($groupedMapped[$mappedCode]['valid'] ?? 0) + (int) $ds->valid_answers_count;
            }

            foreach ($groupedMapped as $code => $grp) {
                $avgScore = array_sum($grp['scores']) / max(1, count($grp['scores']));
                $w = 0.85;
                if (! isset($interestAccum[$code])) {
                    $interestAccum[$code] = [
                        'code' => $code,
                        'name' => $categoryNameByCode[$code] ?? $code,
                        'sum' => 0.0,
                        'wsum' => 0.0,
                    ];
                }
                $interestAccum[$code]['sum'] += ($avgScore * $w);
                $interestAccum[$code]['wsum'] += $w;
                $pickCountsByCode[$code] = ($pickCountsByCode[$code] ?? 0) + $grp['valid'];
            }

            $interestAnswerCount += $interest132ValidAnswers;
            $totalCompletedAnswers = $interestAnswerCount + $abilityAnswerCount;
        }

        $interestScores = [];
        foreach ($interestAccum as $code => $acc) {
            $interestScores[$code] = [
                'code' => $code,
                'name' => $acc['name'],
                'score' => $acc['wsum'] > 0 ? round($acc['sum'] / $acc['wsum'], 1) : 0.0,
                'pick_count' => $pickCountsByCode[$code] ?? 0,
            ];
        }

        // Fallback jika hasil minat lama hanya punya dominant_categories tanpa details
        if (empty($interestScores) && $latestInterest && is_array($latestInterest->dominant_categories)) {
            foreach ($latestInterest->dominant_categories as $dom) {
                $code = $dom['code'] ?? null;
                if ($code) {
                    $interestScores[$code] = [
                        'code' => $code,
                        'name' => $dom['name'] ?? $code,
                        'score' => round((float) ($dom['score'] ?? 0), 1),
                        'pick_count' => $pickCountsByCode[$code] ?? 0,
                    ];
                }
            }
        }

        $interestRanked = array_values($interestScores);
        usort($interestRanked, static function ($a, $b) {
            $cmp = $b['score'] <=> $a['score'];

            return $cmp !== 0 ? $cmp : ($b['pick_count'] <=> $a['pick_count']);
        });

        // Agregasi kemampuan (dari hasil Asah Kemampuanku terbaru / berbobot resensi)
        $abilityAccum = [];
        foreach ($abilityResults->values() as $idx => $res) {
            $w = $weights[$idx] ?? 0.2;
            foreach ($res->details as $detail) {
                $code = $detail->domain_code;
                if (! isset($abilityAccum[$code])) {
                    $abilityAccum[$code] = [
                        'domain_code' => $code,
                        'domain_name' => $detail->domain_name,
                        'sum' => 0.0,
                        'wsum' => 0.0,
                    ];
                }
                $abilityAccum[$code]['sum'] += ((float) $detail->normalized_score * $w);
                $abilityAccum[$code]['wsum'] += $w;
            }
        }

        $abilityRanked = [];
        foreach ($abilityAccum as $acc) {
            $abilityRanked[] = [
                'domain_code' => $acc['domain_code'],
                'domain_name' => $acc['domain_name'],
                'score' => $acc['wsum'] > 0 ? round($acc['sum'] / $acc['wsum'], 1) : 0.0,
            ];
        }
        usort($abilityRanked, static fn ($a, $b) => $b['score'] <=> $a['score']);

        $strongestAbility = $abilityRanked[0] ?? null;
        $growthAbility = count($abilityRanked) > 1 ? $abilityRanked[count($abilityRanked) - 1] : null;
        if ($growthAbility && $strongestAbility && $growthAbility['domain_code'] === $strongestAbility['domain_code']) {
            $growthAbility = null;
        }

        // Kategori minat dari profesi favorit anak (hanya tie-breaker ringan)
        $favoriteCareerInterestCodes = $child->favoriteCareers()
            ->with('interestCategories:id,code')
            ->get()
            ->flatMap(static fn (Career $c) => $c->interestCategories->pluck('code'))
            ->unique()
            ->values()
            ->all();

        $activityLogsCount = ChildActivityLog::where('child_profile_id', $child->id)->count();
        $completedResultsCount = $interestResults->count() + $abilityResults->count() + $interest132SessionsCount;

        // Jika hasil dibuat langsung oleh seeder lama tanpa row child_activity_answers, cek jumlah detail >= 3 hanya jika attempt tidak ada
        $hasResultWithoutAnswers = $completedResultsCount > 0 && $completedAttemptIds->isEmpty() && $interest132SessionsCount === 0
            && (($latestInterest?->details->count() ?? 0) + ($latestAbility?->details->count() ?? 0) >= self::MIN_ANSWERS_FOR_PERSONALIZATION);

        $isSufficient = $completedResultsCount > 0
            && ($totalCompletedAnswers >= self::MIN_ANSWERS_FOR_PERSONALIZATION || $hasResultWithoutAnswers);

        $latestResultAt = null;
        if ($latestInterest?->calculated_at && $latestAbility?->calculated_at) {
            $latestResultAt = $latestInterest->calculated_at->gt($latestAbility->calculated_at)
                ? $latestInterest->calculated_at
                : $latestAbility->calculated_at;
        } else {
            $latestResultAt = $latestInterest?->calculated_at ?? $latestAbility?->calculated_at;
        }
        if ($latestInterest132At !== null) {
            $parsed132 = \Illuminate\Support\Carbon::parse($latestInterest132At);
            if ($latestResultAt === null || $parsed132->gt($latestResultAt)) {
                $latestResultAt = $parsed132;
            }
        }

        return [
            'latest_interest' => $latestInterest,
            'latest_ability' => $latestAbility,
            'interest_result_count' => $interestResults->count(),
            'interest_132_sessions_count' => $interest132SessionsCount,
            'interest_132_valid_answers' => $interest132ValidAnswers,
            'ability_result_count' => $abilityResults->count(),
            'completed_results_count' => $completedResultsCount,
            'interest_answer_count' => $interestAnswerCount,
            'ability_answer_count' => $abilityAnswerCount,
            'total_completed_answers' => $totalCompletedAnswers,
            'interest_scores' => $interestScores,
            'interest_ranked' => $interestRanked,
            'pick_counts_by_code' => $pickCountsByCode,
            'ability_ranked' => $abilityRanked,
            'strongest_ability' => $strongestAbility,
            'growth_ability' => $growthAbility,
            'favorite_career_interest_codes' => $favoriteCareerInterestCodes,
            'activity_logs_count' => $activityLogsCount,
            'is_sufficient_for_personalization' => $isSufficient,
            'latest_result_at' => $latestResultAt,
        ];
    }

    private function formatDataSources(ChildProfile $child, array $signal): array
    {
        $isSufficient = $signal['is_sufficient_for_personalization'];
        $summaryLabels = [
            "Jenjang: Kelas {$child->grade_level} SD (Kelompok {$child->grade_band})",
        ];

        if ($signal['latest_interest']) {
            $topInt = array_slice($signal['interest_ranked'], 0, 2);
            $names = implode(' & ', array_column($topInt, 'name'));
            $summaryLabels[] = "Kenali Diriku (#{$signal['latest_interest']->id}, {$signal['interest_answer_count']} jawaban".($names !== '' ? ": {$names}" : '').')';
        }
        if (($signal['interest_132_sessions_count'] ?? 0) > 0) {
            $summaryLabels[] = "Kenali Minatku 132 ({$signal['interest_132_sessions_count']} sesi, {$signal['interest_132_valid_answers']} respons bernilai)";
        }
        if ($signal['latest_ability']) {
            $summaryLabels[] = "Asah Kemampuanku (#{$signal['latest_ability']->id}, {$signal['ability_answer_count']} jawaban, capaian {$signal['latest_ability']->overall_score}%)";
        }
        if (! $isSufficient) {
            $summaryLabels[] = 'Status: Eksplorasi Awal (data jawaban selesai belum mencapai minimal '.self::MIN_ANSWERS_FOR_PERSONALIZATION.' jawaban)';
        }

        return [
            'mode' => $isSufficient
                ? ChildHomeActivityRecommendation::MODE_PERSONALIZED
                : ChildHomeActivityRecommendation::MODE_INITIAL_EXPLORATION,
            'grade_level' => (int) $child->grade_level,
            'grade_band' => $child->grade_band,
            'has_interest_data' => $signal['latest_interest'] !== null || (($signal['interest_132_sessions_count'] ?? 0) > 0),
            'has_interest_132_data' => ($signal['interest_132_sessions_count'] ?? 0) > 0,
            'interest_132_sessions_used' => (int) ($signal['interest_132_sessions_count'] ?? 0),
            'interest_132_valid_answers_used' => (int) ($signal['interest_132_valid_answers'] ?? 0),
            'has_ability_data' => $signal['latest_ability'] !== null,
            'latest_interest_result_id' => $signal['latest_interest']?->id,
            'latest_interest_at' => $signal['latest_interest']?->calculated_at?->toIso8601String(),
            'latest_ability_result_id' => $signal['latest_ability']?->id,
            'latest_ability_at' => $signal['latest_ability']?->calculated_at?->toIso8601String(),
            'interest_results_used' => $signal['interest_result_count'],
            'ability_results_used' => $signal['ability_result_count'],
            'interest_answers_used' => $signal['interest_answer_count'],
            'ability_answers_used' => $signal['ability_answer_count'],
            'total_completed_answers' => $signal['total_completed_answers'],
            'min_answers_required' => self::MIN_ANSWERS_FOR_PERSONALIZATION,
            'top_interest_categories' => array_slice($signal['interest_ranked'], 0, 3),
            'strongest_ability_domain' => $signal['strongest_ability'],
            'exploratory_ability_domain' => $signal['growth_ability'],
            'favorite_careers_interest_hints' => $signal['favorite_career_interest_codes'],
            'activity_logs_count' => $signal['activity_logs_count'],
            'labels' => $summaryLabels,
        ];
    }

    private function formatHomeActivitiesEnvelope(ChildProfile $child, Collection $batch, array $signal): array
    {
        $first = $batch->first();
        $isInitial = $first
            ? $first->recommendation_mode === ChildHomeActivityRecommendation::MODE_INITIAL_EXPLORATION
            : ! $signal['is_sufficient_for_personalization'];

        $notice = $isInitial
            ? "Belum terdapat data aktivitas yang mencukupi untuk {$child->nickname} (saat ini {$signal['total_completed_answers']} jawaban selesai; minimal ".self::MIN_ANSWERS_FOR_PERSONALIZATION." jawaban). Tujuh ide kegiatan di bawah merupakan rekomendasi eksplorasi awal umum untuk Kelas {$child->grade_band} SD — bukan hasil analisis minat atau kemampuan aktual."
            : "Tujuh ide kegiatan berikut disusun berdasarkan hasil aktivitas {$child->nickname} di Kelas {$child->grade_level} SD (diurutkan dari prioritas ketertarikan & penguatan kemampuan, dengan variasi lintas 7 kategori perkembangan).";

        return [
            'child_id' => $child->id,
            'child_nickname' => $child->nickname,
            'grade_level' => (int) $child->grade_level,
            'grade_band' => $child->grade_band,
            'count' => $batch->count(),
            'mode' => $isInitial
                ? ChildHomeActivityRecommendation::MODE_INITIAL_EXPLORATION
                : ChildHomeActivityRecommendation::MODE_PERSONALIZED,
            'is_initial_exploration' => $isInitial,
            'badge_label' => $isInitial
                ? 'Eksplorasi Awal (Umum Jenjang Kelas)'
                : 'Personal Berdasarkan Aktivitas Anak',
            'notice' => $notice,
            'disclaimer' => self::GENERAL_DISCLAIMER,
            'observation_disclaimer' => ChildHomeActivityRecommendation::OBSERVATION_DISCLAIMER,
            'data_sources' => $this->formatDataSources($child, $signal),
            'generated_at' => $first?->generated_at?->toIso8601String(),
            'items' => $batch->map(static fn (ChildHomeActivityRecommendation $item) => $item->toApiArray())->values()->all(),
        ];
    }
}
