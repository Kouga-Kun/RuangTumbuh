<?php

namespace App\Services;

use App\Models\AbilityBankSession;
use App\Models\Career;
use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildCareerExploration;
use App\Models\ChildProfile;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationDomainScore;
use App\Models\InterestExplorationSession;
use App\Models\PersonalityResult;
use App\Models\SdActivity;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Mesin Rekomendasi Profesi Personal & Eksplorasi Awal — Jelajahi Cita-citaku (MajorFit SD Kelas 1–6).
 *
 * Prinsip etis & metodologis:
 *  1. Transparan & dapat dijelaskan: setiap profesi membawa alasan ramah anak yang non-deterministik
 *     (TIDAK pernah mengklaim "kamu pasti cocok menjadi ...").
 *  2. NULL-safe: skor `unknown_not_tried` (NULL) dari Kenali Minatku TIDAK pernah dianggap 0.
 *  3. Anti-double-counting: kecocokan profesi dihitung dengan rata-rata terbobot
 *     (sum(w_d * s_d) / sum(w_d)), sehingga profesi dengan banyak tag tidak otomatis menang.
 *  4. Non-limiting: nilai akademik rendah TIDAK pernah mengurangi skor atau menyembunyikan profesi;
 *     data kepribadian hanya konteks pendukung kecil (maks 5%), bukan pembatas profesi.
 *  5. Diversitas 3 tingkat: high_match (4), adjacent_bridge (3), dan fresh_horizon (2) dari
 *     kategori berbeda, bebas duplikat.
 *  6. Jujur saat data minim: jika anak belum menyelesaikan eksplorasi minat yang memadai,
 *     sistem menyajikan mode `initial_exploration` dengan pemberitahuan eksplisit.
 */
class CareerRecommendationService
{
    public const DEFAULT_LIMIT = 9;

    public const SOURCE_WEIGHTS = [
        'kenali_minatku_132' => 0.42,
        'kenali_diriku_sd' => 0.24,
        'asah_kemampuanku_growth' => 0.12,
        'favorite_careers_affinity' => 0.10,
        'exploration_views_cue' => 0.07,
        'personality_context' => 0.05,
    ];

    public const DISCLAIMER = 'Rekomendasi profesi ini bersifat edukatif untuk mengajak anak mengenal beragam cita-cita, bukan penentu masa depan atau label permanen. Anak bebas mengeksplorasi semua 200 profesi dan berubah ketertarikan seiring waktu.';

    /**
     * Pemetaan 6 kategori Kenali Diriku SD ke 11 bidang eksplorasi minat (tanpa penggandaan).
     */
    private const LEGACY_CAT_TO_DOMAINS = [
        'NATURE' => ['ALM', 'INV'],
        'ART' => ['ART'],
        'LOGIC' => ['INV', 'DIG', 'CON'],
        'STORY' => ['BUD'],
        'SOCIAL' => ['SOC', 'KES', 'ENT'],
        'MAKER' => ['REA', 'OLA'],
    ];

    /**
     * Pemetaan domain/mata pelajaran Asah Kemampuanku ke 11 bidang minat (hanya sinyal positif ≥60%).
     */
    private const ABILITY_TO_DOMAINS = [
        'NUMERACY' => ['INV', 'CON', 'DIG'],
        'LITERACY' => ['BUD', 'SOC'],
        'LOGIC' => ['INV', 'DIG', 'REA'],
        'SPATIAL' => ['ART', 'REA'],
        'MATEMATIKA' => ['INV', 'CON', 'DIG'],
        'BAHASA INDONESIA' => ['BUD', 'SOC'],
        'BAHASA INGGRIS' => ['BUD', 'ENT'],
        'IPAS' => ['INV', 'ALM', 'KES'],
        'PENDIDIKAN PANCASILA' => ['SOC', 'CON'],
        'SENI BUDAYA' => ['ART', 'BUD'],
        'PJOK' => ['OLA', 'KES'],
        'TEKNOLOGI' => ['DIG', 'REA'],
    ];

    /**
     * Menghasilkan daftar rekomendasi profesi personal atau eksplorasi awal untuk profil anak.
     */
    public function recommendForChild(ChildProfile $child, int $limit = self::DEFAULT_LIMIT, int $rotationSeed = 0): array
    {
        $limit = max(3, min(15, $limit));
        $gradeBand = $child->grade_band ?: ChildProfile::resolveGradeBand((int) $child->grade_level);

        $domainsByCode = InterestExplorationDomain::where('is_active', true)
            ->orderBy('sort_order')
            ->get()
            ->keyBy('code');

        $careers = Career::where('is_active', true)
            ->where('is_kid_visible', true)
            ->with([
                'interestCategories:id,code,name,kid_label,color_hex',
                'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
            ])
            ->orderBy('id')
            ->get();

        $favoriteIds = $child->favoriteCareers()->pluck('careers.id')->all();
        $explorationsByCareer = $child->careerExplorations()
            ->get()
            ->keyBy('career_id');

        $signals = $this->collectSignals($child, $favoriteIds, $explorationsByCareer, $careers);
        $isPersonalized = $signals['is_personalized'];

        if ($careers->isEmpty()) {
            return $this->buildEmptyResponse($child, $gradeBand, $signals);
        }

        if (! $isPersonalized) {
            $selected = $this->selectInitialExploration($careers, $child, $favoriteIds, $explorationsByCareer, $limit, $rotationSeed);

            return [
                'mode' => 'initial_exploration',
                'is_personalized' => false,
                'grade_level' => (int) $child->grade_level,
                'grade_band' => $gradeBand,
                'headline' => 'Rekomendasi Eksplorasi Awal untuk '.($child->nickname ?: 'Kamu'),
                'notice' => 'Rekomendasi ini masih berupa eksplorasi awal dan belum sepenuhnya personal karena kegiatan Kenali Minatku atau Kenali Diriku belum diselesaikan. Yuk coba eksplorasi minat agar saran profesi makin selaras dengan ketertarikanmu!',
                'disclaimer' => self::DISCLAIMER,
                'top_interest_domains' => [],
                'unexplored_domains' => $domainsByCode->values()->take(4)->map(static fn ($d) => [
                    'code' => $d->code,
                    'short_name' => $d->short_name,
                    'kid_label' => $d->kid_label,
                    'color_hex' => $d->color_hex,
                ])->all(),
                'data_sources' => $signals['sources_meta'],
                'scoring_methodology' => $this->methodologySummary($signals['active_weights']),
                'items' => $selected,
            ];
        }

        // Hitung skor transparan & ternormalisasi untuk setiap profesi (anti-double-counting!)
        $scored = [];
        $activeWeights = $signals['active_weights'];

        foreach ($careers as $career) {
            $domainWeights = [];
            foreach ($career->interestExplorationDomains as $dom) {
                $domainWeights[$dom->code] = max(1, min(3, (int) ($dom->pivot?->relevance_weight ?? 2)));
            }

            $components = [];
            $weightedSum = 0.0;
            $weightTotal = 0.0;

            foreach (self::SOURCE_WEIGHTS as $sourceKey => $baseWeight) {
                if (! isset($activeWeights[$sourceKey])) {
                    continue;
                }
                $sourceScores = $signals['domain_vectors'][$sourceKey] ?? [];
                $match = $this->weightedDomainAverage($domainWeights, $sourceScores);
                if ($match === null) {
                    continue;
                }
                $components[$sourceKey] = round($match, 2);
                $weightedSum += $activeWeights[$sourceKey] * $match;
                $weightTotal += $activeWeights[$sourceKey];
            }

            $finalScore = $weightTotal > 0 ? round($weightedSum / $weightTotal, 2) : 0.0;

            // Temukan domain dengan kontribusi tertinggi (untuk penjelasan alasan yang jujur!)
            $matchedDomains = [];
            foreach ($domainWeights as $code => $rw) {
                $sMinat = $signals['domain_vectors']['kenali_minatku_132'][$code] ?? null;
                $sDiri = $signals['domain_vectors']['kenali_diriku_sd'][$code] ?? null;
                $primaryVal = $sMinat ?? $sDiri;
                if ($primaryVal !== null && $primaryVal >= 55) {
                    $domModel = $domainsByCode->get($code);
                    $matchedDomains[] = [
                        'code' => $code,
                        'name' => $domModel?->short_name ?? $code,
                        'kid_label' => $domModel?->kid_label ?? $code,
                        'color_hex' => $domModel?->color_hex ?? '#2563EB',
                        'score' => round($primaryVal, 1),
                        'relevance_weight' => $rw,
                    ];
                }
            }
            usort($matchedDomains, static fn ($a, $b) => ($b['score'] * $b['relevance_weight']) <=> ($a['score'] * $a['relevance_weight']));

            // Deterministik tie-breaker unik per anak + rotasi opsional agar saudara sekandung tidak identik
            $tieHash = (crc32($child->id.':'.$career->slug.':'.$rotationSeed) % 1000) / 10000.0;
            $isFav = in_array($career->id, $favoriteIds, true);
            $exploration = $explorationsByCareer->get($career->id);
            $hasUnexploredDomain = count(array_intersect(array_keys($domainWeights), $signals['unexplored_domain_codes'])) > 0;

            $scored[] = [
                'career' => $career,
                'score' => $finalScore,
                'sort_score' => $finalScore - ($isFav ? 8.0 : 0.0) + $tieHash, // prioritaskan penemuan baru yang belum difavoritkan
                'components' => $components,
                'matched_domains' => array_slice($matchedDomains, 0, 2),
                'domain_codes' => array_keys($domainWeights),
                'is_favorited' => $isFav,
                'exploration' => $exploration,
                'has_unexplored_domain' => $hasUnexploredDomain,
                'tie_hash' => $tieHash,
            ];
        }

        usort($scored, static fn ($a, $b) => $b['sort_score'] <=> $a['sort_score']);

        // Distribusi 3 tingkat (high_match / adjacent_bridge / fresh_horizon) dengan diversitas kategori!
        $highTarget = max(1, (int) round($limit * 0.45));   // 4 dari 9
        $bridgeTarget = max(1, (int) round($limit * 0.33)); // 3 dari 9
        $freshTarget = max(1, $limit - $highTarget - $bridgeTarget); // 2 dari 9

        $picked = [];
        $pickedIds = [];
        $categoryUsage = [];

        // Tier 1: High Match (maks 1 per kategori dulu, fallback maks 2)
        foreach ([1, 2] as $maxPerCat) {
            foreach ($scored as $entry) {
                if (count($picked) >= $highTarget) {
                    break 2;
                }
                $cid = $entry['career']->id;
                $cat = $entry['career']->category;
                if (isset($pickedIds[$cid]) || ($categoryUsage[$cat] ?? 0) >= $maxPerCat) {
                    continue;
                }
                $pickedIds[$cid] = true;
                $categoryUsage[$cat] = ($categoryUsage[$cat] ?? 0) + 1;
                $picked[] = $this->formatRecommendedCard($entry, 'high_match', $gradeBand, $signals, $domainsByCode);
            }
        }

        // Tier 2: Adjacent Bridge (kategori berbeda dari Tier 1, skor menengah/tinggi)
        $midCandidates = array_slice($scored, min(6, count($scored)));
        foreach ([1, 2] as $maxPerCat) {
            foreach (array_merge($midCandidates, $scored) as $entry) {
                if (count($picked) >= ($highTarget + $bridgeTarget)) {
                    break 2;
                }
                $cid = $entry['career']->id;
                $cat = $entry['career']->category;
                if (isset($pickedIds[$cid]) || ($categoryUsage[$cat] ?? 0) >= $maxPerCat) {
                    continue;
                }
                $pickedIds[$cid] = true;
                $categoryUsage[$cat] = ($categoryUsage[$cat] ?? 0) + 1;
                $picked[] = $this->formatRecommendedCard($entry, 'adjacent_bridge', $gradeBand, $signals, $domainsByCode);
            }
        }

        // Tier 3: Fresh Horizon (bidang/kategori yang belum banyak dieksplorasi atau masih NULL!)
        $freshPool = array_values(array_filter($scored, static fn ($e) => ! isset($pickedIds[$e['career']->id])));
        usort($freshPool, static function ($a, $b) use ($categoryUsage) {
            $aUsed = ($categoryUsage[$a['career']->category] ?? 0) > 0 ? 1 : 0;
            $bUsed = ($categoryUsage[$b['career']->category] ?? 0) > 0 ? 1 : 0;
            if ($aUsed !== $bUsed) {
                return $aUsed <=> $bUsed; // prioritaskan kategori baru!
            }
            $aUnexp = $a['has_unexplored_domain'] ? 0 : 1;
            $bUnexp = $b['has_unexplored_domain'] ? 0 : 1;
            if ($aUnexp !== $bUnexp) {
                return $aUnexp <=> $bUnexp; // prioritaskan domain belum dicoba (NULL)!
            }
            $aViewed = ($a['exploration']?->view_count ?? 0) === 0 ? 0 : 1;
            $bViewed = ($b['exploration']?->view_count ?? 0) === 0 ? 0 : 1;
            if ($aViewed !== $bViewed) {
                return $aViewed <=> $bViewed;
            }

            return $b['tie_hash'] <=> $a['tie_hash'];
        });

        foreach ($freshPool as $entry) {
            if (count($picked) >= $limit) {
                break;
            }
            $cid = $entry['career']->id;
            $cat = $entry['career']->category;
            if (isset($pickedIds[$cid])) {
                continue;
            }
            if (($categoryUsage[$cat] ?? 0) >= 1 && count($categoryUsage) < 14) {
                continue;
            }
            $pickedIds[$cid] = true;
            $categoryUsage[$cat] = ($categoryUsage[$cat] ?? 0) + 1;
            $picked[] = $this->formatRecommendedCard($entry, 'fresh_horizon', $gradeBand, $signals, $domainsByCode);
        }

        // Fallback fill if catalog smaller than limit
        if (count($picked) < $limit) {
            foreach ($freshPool as $entry) {
                if (count($picked) >= $limit) {
                    break;
                }
                $cid = $entry['career']->id;
                if (isset($pickedIds[$cid])) {
                    continue;
                }
                $pickedIds[$cid] = true;
                $picked[] = $this->formatRecommendedCard($entry, 'fresh_horizon', $gradeBand, $signals, $domainsByCode);
            }
        }

        $topInterestDomains = [];
        foreach (array_slice($signals['top_domains'], 0, 3) as $td) {
            $m = $domainsByCode->get($td['code']);
            if ($m) {
                $topInterestDomains[] = [
                    'code' => $m->code,
                    'short_name' => $m->short_name,
                    'kid_label' => $m->kid_label,
                    'color_hex' => $m->color_hex,
                    'score' => $td['score'],
                ];
            }
        }

        $unexploredList = [];
        foreach (array_slice($signals['unexplored_domain_codes'], 0, 4) as $uc) {
            $m = $domainsByCode->get($uc);
            if ($m) {
                $unexploredList[] = [
                    'code' => $m->code,
                    'short_name' => $m->short_name,
                    'kid_label' => $m->kid_label,
                    'color_hex' => $m->color_hex,
                ];
            }
        }

        return [
            'mode' => 'personalized',
            'is_personalized' => true,
            'grade_level' => (int) $child->grade_level,
            'grade_band' => $gradeBand,
            'headline' => 'Rekomendasi Profesi Pilihan untuk '.($child->nickname ?: 'Kamu'),
            'notice' => 'Disusun dari hasil eksplorasi minat dan aktivitasmu—sengaja memadukan profesi yang dekat dengan ketertarikanmu serta profesi baru dari bidang lain agar wawasanmu makin luas!',
            'disclaimer' => self::DISCLAIMER,
            'top_interest_domains' => $topInterestDomains,
            'unexplored_domains' => $unexploredList,
            'data_sources' => $signals['sources_meta'],
            'scoring_methodology' => $this->methodologySummary($activeWeights),
            'items' => $picked,
        ];
    }

    /**
     * Ringkasan riwayat eksplorasi profesi anak (untuk Child Mode & Parent Dashboard).
     * Sengaja memakai istilah hati-hati ("sering dieksplorasi" / "pernah dilihat"),
     * BUKAN menyimpulkan langsung sebagai minat pasti.
     */
    public function getExplorationSummary(ChildProfile $child): array
    {
        $explorations = ChildCareerExploration::where('child_profile_id', $child->id)
            ->with('career:id,slug,title,kid_friendly_title,category,illustration_key,is_active,is_kid_visible')
            ->orderByDesc('last_viewed_at')
            ->get()
            ->filter(static fn (ChildCareerExploration $e) => $e->career !== null)
            ->values();

        $totalViews = (int) $explorations->sum('view_count');
        $uniqueExplored = $explorations->count();
        $triedTotal = (int) $explorations->sum(
            static fn (ChildCareerExploration $e) => is_array($e->tried_activities) ? count($e->tried_activities) : 0
        );

        $mostViewed = $explorations
            ->sortByDesc('view_count')
            ->take(5)
            ->values()
            ->map(static fn (ChildCareerExploration $e) => [
                'career_id' => $e->career_id,
                'title' => $e->career->kid_friendly_title ?: $e->career->title,
                'category' => $e->career->category,
                'illustration_key' => $e->career->illustration_key ?: 'star',
                'view_count' => $e->view_count,
                'label' => $e->view_count >= 3 ? 'Sering dieksplorasi' : 'Pernah dilihat',
                'last_viewed_at' => $e->last_viewed_at?->toIso8601String(),
            ])
            ->all();

        $categoryMap = [];
        foreach ($explorations as $e) {
            $cat = $e->career->category;
            if (! isset($categoryMap[$cat])) {
                $categoryMap[$cat] = ['category' => $cat, 'unique_careers' => 0, 'total_views' => 0];
            }
            $categoryMap[$cat]['unique_careers']++;
            $categoryMap[$cat]['total_views'] += $e->view_count;
        }
        usort($categoryMap, static fn ($a, $b) => $b['total_views'] <=> $a['total_views']);

        $favorites = $child->favoriteCareers()
            ->withTrashed()
            ->get(['careers.id', 'careers.slug', 'careers.title', 'careers.kid_friendly_title', 'careers.category', 'careers.illustration_key', 'careers.is_active', 'careers.is_kid_visible'])
            ->map(static fn (Career $c) => [
                'id' => $c->id,
                'slug' => $c->slug,
                'title' => $c->kid_friendly_title ?: $c->title,
                'category' => $c->category,
                'illustration_key' => $c->illustration_key ?: 'star',
                'is_available' => (bool) ($c->is_active && $c->is_kid_visible && ! $c->trashed()),
            ])
            ->values()
            ->all();

        $totalCatalog = Career::where('is_active', true)->where('is_kid_visible', true)->count();

        return [
            'total_catalog_active' => $totalCatalog,
            'unique_careers_viewed' => $uniqueExplored,
            'total_views' => $totalViews,
            'favorites_count' => count($favorites),
            'tried_activities_count' => $triedTotal,
            'last_explored_at' => $explorations->first()?->last_viewed_at?->toIso8601String(),
            'most_viewed_careers' => $mostViewed,
            'top_explored_categories' => array_slice($categoryMap, 0, 5),
            'favorite_careers' => $favorites,
            'interpretation_note' => $uniqueExplored === 0
                ? 'Belum ada riwayat pembukaan detail profesi. Membuka profesi adalah cara seru mengenal berbagai pekerjaan baru.'
                : 'Profesi yang dibuka menunjukkan rasa ingin tahu ("pernah dilihat" / "sering dieksplorasi") dan tidak otomatis berarti anak sudah memutuskan minat tetap.',
        ];
    }

    /**
     * Kumpulkan 8 sumber sinyal data aktual milik profil anak (terisolasi per child_profile_id).
     */
    private function collectSignals(
        ChildProfile $child,
        array $favoriteIds,
        Collection $explorationsByCareer,
        Collection $careers
    ): array {
        $domainVectors = [];
        $sourcesMeta = [];
        $unexploredDomainCodes = [];

        // 1. Kenali Minatku (132 pertanyaan — 11 domain, NULL-safe!)
        $minatSessions = InterestExplorationSession::where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->count();

        $domainScoreRows = InterestExplorationDomainScore::where('child_profile_id', $child->id)
            ->orderByDesc('calculated_at')
            ->get()
            ->unique('domain_code');

        $minatVec = [];
        foreach ($domainScoreRows as $row) {
            if ($row->nullable_score !== null && $row->valid_answers_count > 0) {
                $minatVec[$row->domain_code] = (float) $row->nullable_score;
            } else {
                $unexploredDomainCodes[] = $row->domain_code;
            }
        }
        $hasMinat132 = $minatSessions > 0 && count($minatVec) >= 3;
        if ($hasMinat132) {
            $domainVectors['kenali_minatku_132'] = $minatVec;
        }
        $sourcesMeta[] = [
            'key' => 'kenali_minatku_132',
            'label' => 'Kenali Minatku (132 Pertanyaan)',
            'available' => $hasMinat132,
            'detail' => $hasMinat132
                ? "{$minatSessions} sesi selesai, ".count($minatVec).'/11 bidang punya skor valid (NULL tidak dihitung 0)'
                : 'Belum selesai',
        ];

        // 2. Kenali Diriku (aktivitas SD 6 kategori)
        $latestInterestSd = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        $diriAccum = [];
        if ($latestInterestSd && $latestInterestSd->details->isNotEmpty()) {
            foreach ($latestInterestSd->details as $det) {
                $code = strtoupper((string) $det->domain_code);
                $mapped = self::LEGACY_CAT_TO_DOMAINS[$code] ?? [];
                foreach ($mapped as $targetDom) {
                    $diriAccum[$targetDom][] = (float) $det->normalized_score;
                }
            }
        }
        $diriVec = [];
        foreach ($diriAccum as $dom => $vals) {
            $diriVec[$dom] = round(array_sum($vals) / count($vals), 2);
        }
        $hasDiriSd = $latestInterestSd !== null && count($diriVec) >= 2;
        if ($hasDiriSd) {
            $domainVectors['kenali_diriku_sd'] = $diriVec;
        }
        $sourcesMeta[] = [
            'key' => 'kenali_diriku_sd',
            'label' => 'Kenali Diriku (Aktivitas Minat SD)',
            'available' => $hasDiriSd,
            'detail' => $hasDiriSd ? 'Tersedia (aktivitas selesai)' : 'Belum selesai',
        ];

        // 3. Asah Kemampuanku (aktivitas SD + Bank Soal 600) — HANYA sinyal positif (≥60%), TIDAK pernah membatasi!
        $abilityAccum = [];
        $latestAbilitySd = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_ABILITY)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        if ($latestAbilitySd) {
            foreach ($latestAbilitySd->details as $det) {
                $score = (float) $det->normalized_score;
                // Nilai rendah = 0 (netral), TIDAK pernah negatif atau mengurangi kecocokan profesi
                $positiveCue = $score >= 60 ? min(100.0, (($score - 60.0) / 40.0) * 100.0) : 0.0;
                $mapped = self::ABILITY_TO_DOMAINS[strtoupper((string) $det->domain_code)] ?? [];
                foreach ($mapped as $d) {
                    $abilityAccum[$d][] = $positiveCue;
                }
            }
        }

        $recentBankSessions = AbilityBankSession::where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_COMPLETED)
            ->latest('completed_at')
            ->limit(5)
            ->get();

        foreach ($recentBankSessions as $bs) {
            $breakdown = is_array($bs->subject_breakdown) ? $bs->subject_breakdown : [];
            foreach ($breakdown as $subject => $info) {
                $pct = is_array($info)
                    ? (float) ($info['percentage'] ?? $info['accuracy'] ?? 0)
                    : (float) $info;
                $positiveCue = $pct >= 60 ? min(100.0, (($pct - 60.0) / 40.0) * 100.0) : 0.0;
                $mapped = self::ABILITY_TO_DOMAINS[strtoupper(trim((string) $subject))] ?? [];
                foreach ($mapped as $d) {
                    $abilityAccum[$d][] = $positiveCue;
                }
            }
        }

        $abilityVec = [];
        foreach ($abilityAccum as $d => $vals) {
            $avg = array_sum($vals) / count($vals);
            if ($avg > 0) {
                $abilityVec[$d] = round($avg, 2);
            }
        }
        $hasAbility = $abilityVec !== [];
        if ($hasAbility) {
            $domainVectors['asah_kemampuanku_growth'] = $abilityVec;
        }
        $sourcesMeta[] = [
            'key' => 'asah_kemampuanku_growth',
            'label' => 'Asah Kemampuanku (Sinyal Penguat Non-Pembatas)',
            'available' => $latestAbilitySd !== null || $recentBankSessions->isNotEmpty(),
            'detail' => ($latestAbilitySd !== null || $recentBankSessions->isNotEmpty())
                ? 'Digunakan sebagai sinyal penguat positif saja (nilai rendah tidak pernah mengunci profesi)'
                : 'Belum ada sesi selesai',
        ];

        // 4. Profesi Favorit Anak
        $favCounts = [];
        $careersById = $careers->keyBy('id');
        foreach ($favoriteIds as $fid) {
            $c = $careersById->get($fid);
            if (! $c) {
                continue;
            }
            foreach ($c->interestExplorationDomains as $dom) {
                $favCounts[$dom->code] = ($favCounts[$dom->code] ?? 0) + (int) ($dom->pivot?->relevance_weight ?? 2);
            }
        }
        $favVec = [];
        if ($favCounts !== []) {
            $maxF = max($favCounts);
            foreach ($favCounts as $code => $val) {
                $favVec[$code] = round(($val / $maxF) * 100, 2);
            }
            $domainVectors['favorite_careers_affinity'] = $favVec;
        }
        $sourcesMeta[] = [
            'key' => 'favorite_careers_affinity',
            'label' => 'Profesi Favorit Anak',
            'available' => count($favoriteIds) > 0,
            'detail' => count($favoriteIds).' profesi disimpan sebagai favorit',
        ];

        // 5. Riwayat Eksplorasi Profesi (pernah dilihat — dibatasi rendah agar tidak bias!)
        $viewCounts = [];
        foreach ($explorationsByCareer as $cid => $exp) {
            $c = $careersById->get($cid);
            if (! $c) {
                continue;
            }
            $capped = min(4, (int) $exp->view_count); // batasi maks 4 view per profesi
            foreach ($c->interestExplorationDomains as $dom) {
                $viewCounts[$dom->code] = ($viewCounts[$dom->code] ?? 0) + $capped;
            }
        }
        $viewVec = [];
        if ($viewCounts !== []) {
            $maxV = max($viewCounts);
            foreach ($viewCounts as $code => $val) {
                $viewVec[$code] = round(($val / $maxV) * 80, 2); // sengaja max 80 (hanya isyarat lihat)
            }
            $domainVectors['exploration_views_cue'] = $viewVec;
        }
        $sourcesMeta[] = [
            'key' => 'exploration_views_cue',
            'label' => 'Riwayat Profesi yang Pernah Dibuka',
            'available' => $explorationsByCareer->isNotEmpty(),
            'detail' => $explorationsByCareer->count().' profesi pernah dilihat (isyarat ringan)',
        ];

        // 6. Kenali Kepribadianku (KONTEKS TAMBAHAN SAJA — maks bobot 5%, tidak membatasi!)
        $latestPersonality = PersonalityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->first();
        $personalityNote = null;
        if ($latestPersonality) {
            $pattern = (string) $latestPersonality->social_pattern_code;
            $pVec = match ($pattern) {
                PersonalityResult::PATTERN_EXTROVERT => ['SOC' => 70.0, 'ENT' => 70.0, 'OLA' => 65.0],
                PersonalityResult::PATTERN_INTROVERT => ['INV' => 70.0, 'ART' => 70.0, 'DIG' => 65.0, 'CON' => 65.0],
                default => ['SOC' => 60.0, 'INV' => 60.0, 'ART' => 60.0, 'REA' => 60.0, 'ALM' => 60.0],
            };
            $domainVectors['personality_context'] = $pVec;
            $personalityNote = $pattern;
        }
        $sourcesMeta[] = [
            'key' => 'personality_context',
            'label' => 'Kenali Kepribadianku (Konteks Tambahan)',
            'available' => $latestPersonality !== null,
            'detail' => $latestPersonality
                ? 'Hanya sebagai konteks kenyamanan kecil (maks 5%), tidak membatasi pilihan profesi'
                : 'Belum selesai (opsional)',
        ];

        // 7. Riwayat aktivitas anak (metadata)
        $recentLogCount = ChildActivityLog::where('child_profile_id', $child->id)->count();
        $sourcesMeta[] = [
            'key' => 'activity_history',
            'label' => 'Riwayat Aktivitas & Kelompok Kelas',
            'available' => true,
            'detail' => "Kelas {$child->grade_level} SD (band {$child->grade_band}) • {$recentLogCount} catatan aktivitas",
        ];

        // Re-normalisasi bobot berdasarkan sumber yang benar-benar tersedia
        $rawActive = [];
        foreach (self::SOURCE_WEIGHTS as $k => $w) {
            if (isset($domainVectors[$k]) && $domainVectors[$k] !== []) {
                $rawActive[$k] = $w;
            }
        }
        $sumW = array_sum($rawActive);
        $activeWeights = [];
        if ($sumW > 0) {
            foreach ($rawActive as $k => $w) {
                $activeWeights[$k] = round($w / $sumW, 4);
            }
        }

        // Gabungkan top domain utama (Kenali Minatku diprioritaskan, lalu Kenali Diriku)
        $combinedInterest = [];
        $allCodes = array_merge(InterestExplorationDomain::RIASEC_CODES, InterestExplorationDomain::CONTEXT_CODES);
        foreach ($allCodes as $code) {
            $m = $minatVec[$code] ?? null;
            $d = $diriVec[$code] ?? null;
            if ($m !== null && $d !== null) {
                $combinedInterest[$code] = round(($m * 0.65) + ($d * 0.35), 1);
            } elseif ($m !== null) {
                $combinedInterest[$code] = round($m, 1);
            } elseif ($d !== null) {
                $combinedInterest[$code] = round($d, 1);
            } else {
                if (! in_array($code, $unexploredDomainCodes, true)) {
                    $unexploredDomainCodes[] = $code;
                }
            }
        }

        $topDomains = [];
        foreach ($combinedInterest as $code => $val) {
            $topDomains[] = ['code' => $code, 'score' => $val];
        }
        usort($topDomains, static fn ($a, $b) => $b['score'] <=> $a['score']);

        // Tambah domain skor paling bawah jika belum ada unexplored NULL
        if (count($unexploredDomainCodes) < 2 && count($topDomains) >= 4) {
            $lowest = array_slice($topDomains, -2);
            foreach ($lowest as $lw) {
                $unexploredDomainCodes[] = $lw['code'];
            }
        }

        // Personalisasi aktif HANYA jika ada data eksplorasi minat nyata (Kenali Minatku ATAU Kenali Diriku)
        $isPersonalized = $hasMinat132 || $hasDiriSd;

        return [
            'is_personalized' => $isPersonalized,
            'domain_vectors' => $domainVectors,
            'active_weights' => $activeWeights,
            'sources_meta' => $sourcesMeta,
            'top_domains' => $topDomains,
            'unexplored_domain_codes' => array_values(array_unique($unexploredDomainCodes)),
            'personality_pattern' => $personalityNote,
            'favorite_count' => count($favoriteIds),
            'viewed_count' => $explorationsByCareer->count(),
        ];
    }

    private function weightedDomainAverage(array $careerDomainWeights, array $sourceScores): ?float
    {
        if ($careerDomainWeights === [] || $sourceScores === []) {
            return null;
        }
        $num = 0.0;
        $den = 0.0;
        foreach ($careerDomainWeights as $code => $w) {
            if (! array_key_exists($code, $sourceScores) || $sourceScores[$code] === null) {
                continue;
            }
            $num += $w * (float) $sourceScores[$code];
            $den += $w;
        }

        return $den > 0 ? ($num / $den) : null;
    }

    private function selectInitialExploration(
        Collection $careers,
        ChildProfile $child,
        array $favoriteIds,
        Collection $explorationsByCareer,
        int $limit,
        int $rotationSeed
    ): array {
        $gradeBand = $child->grade_band ?: ChildProfile::resolveGradeBand((int) $child->grade_level);

        // Kelompokkan per kategori agar 9 rekomendasi awal berasal dari 9 kategori berbeda!
        $byCat = $careers->groupBy('category')->all();
        $catKeys = array_keys($byCat);
        sort($catKeys);

        // Rotasi ringan deterministik berbasis child_id + seed supaya beragam antarprofil anak
        $offset = count($catKeys) > 0 ? (($child->id * 3) + $rotationSeed) % count($catKeys) : 0;
        $orderedCats = array_merge(array_slice($catKeys, $offset), array_slice($catKeys, 0, $offset));

        $items = [];
        $pickedIds = [];
        $round = 0;

        while (count($items) < $limit && $round < 4) {
            foreach ($orderedCats as $cat) {
                if (count($items) >= $limit) {
                    break;
                }
                /** @var Collection $group */
                $group = $byCat[$cat]->values();
                if ($group->isEmpty()) {
                    continue;
                }
                // Prioritaskan profesi akrab anak (expansion_92 & core populer) dengan indeks deterministik
                $idx = (($child->id * 7) + ($rotationSeed * 5) + ($round * 3) + crc32($cat)) % $group->count();
                if ($idx < 0) {
                    $idx += $group->count();
                }
                /** @var Career $career */
                $career = $group->get($idx);
                if (! $career || isset($pickedIds[$career->id])) {
                    continue;
                }
                $pickedIds[$career->id] = true;
                $isFav = in_array($career->id, $favoriteIds, true);
                $exp = $explorationsByCareer->get($career->id);
                $card = $career->toChildCardArray($gradeBand, $isFav, $exp);
                $shortName = trim((string) preg_replace('/\s*\([^)]*\)/', '', $card['title']));

                $items[] = array_merge($card, [
                    'recommendation_tier' => 'initial_exploration',
                    'recommendation_tier_label' => 'Eksplorasi Awal',
                    'match_score' => null,
                    'matched_domains' => [],
                    'reason' => "Pilihan eksplorasi awal dari bidang {$career->category}. Karena kamu belum menyelesaikan eksplorasi minat, yuk kenalan dengan {$shortName} untuk memperluas wawasanmu!",
                    'score_components' => [],
                ]);
            }
            $round++;
        }

        return $items;
    }

    private function formatRecommendedCard(
        array $entry,
        string $tier,
        string $gradeBand,
        array $signals,
        Collection $domainsByCode
    ): array {
        /** @var Career $career */
        $career = $entry['career'];
        /** @var ChildCareerExploration|null $exp */
        $exp = $entry['exploration'];
        $card = $career->toChildCardArray($gradeBand, $entry['is_favorited'], $exp);
        $shortName = trim((string) preg_replace('/\s*\([^)]*\)/', '', $card['title']));

        $tierLabel = match ($tier) {
            'high_match' => 'Selaras Ketertarikanmu',
            'adjacent_bridge' => 'Variasi Menarik',
            default => 'Wawasan Bidang Baru',
        };

        $reason = $this->buildExplainableReason($shortName, $career, $tier, $entry, $signals, $domainsByCode);

        return array_merge($card, [
            'recommendation_tier' => $tier,
            'recommendation_tier_label' => $tierLabel,
            'match_score' => $entry['score'],
            'matched_domains' => $entry['matched_domains'],
            'reason' => $reason,
            'score_components' => $entry['components'],
        ]);
    }

    private function buildExplainableReason(
        string $shortName,
        Career $career,
        string $tier,
        array $entry,
        array $signals,
        Collection $domainsByCode
    ): string {
        $matched = $entry['matched_domains'];
        $components = $entry['components'];

        if ($tier === 'fresh_horizon') {
            $newDomCode = null;
            foreach ($entry['domain_codes'] as $dc) {
                if (in_array($dc, $signals['unexplored_domain_codes'], true)) {
                    $newDomCode = $dc;
                    break;
                }
            }
            $domLabel = $newDomCode ? ($domainsByCode->get($newDomCode)?->kid_label ?? $career->category) : $career->category;

            return "Selain bidang yang sudah kamu kenal, seru juga mencoba hal baru di area {$domLabel}! {$shortName} bisa menambah wawasanmu tentang dunia {$career->category}.";
        }

        if ($tier === 'adjacent_bridge') {
            if (! empty($matched)) {
                $first = mb_strtolower($matched[0]['kid_label']);

                return "Profesi {$shortName} memadukan unsur {$first} dengan pengalaman berbeda di bidang {$career->category}. Menarik untuk mulai kamu kenali!";
            }

            return "{$shortName} menawarkan cara baru mengeksplorasi bidang {$career->category} yang mungkin belum pernah kamu bayangkan sebelumnya.";
        }

        // Tier: high_match
        $parts = [];
        if (count($matched) >= 2) {
            $d1 = mb_strtolower($matched[0]['kid_label']);
            $d2 = mb_strtolower($matched[1]['kid_label']);
            $parts[] = "Kamu beberapa kali menunjukkan ketertarikan pada kegiatan {$d1} dan {$d2}.";
        } elseif (count($matched) === 1) {
            $d1 = mb_strtolower($matched[0]['kid_label']);
            $parts[] = "Dari eksplorasi minatmu, kamu tampak tertarik pada kegiatan {$d1}.";
        } else {
            $parts[] = "Berdasarkan aktivitas eksplorasimu, bidang {$career->category} tampak menarik untuk dijelajahi.";
        }

        if (($components['favorite_careers_affinity'] ?? 0) >= 60 && ! $entry['is_favorited']) {
            $parts[] = "Bidangnya juga berhubungan dengan cita-cita yang pernah kamu simpan di favorit.";
        } elseif (($components['asah_kemampuanku_growth'] ?? 0) >= 50) {
            $parts[] = "Latihan Asah Kemampuanku yang sudah kamu kerjakan turut mendukung rasa ingin tahumu di area ini.";
        } elseif (($entry['exploration']?->view_count ?? 0) >= 1) {
            $parts[] = 'Profesi ini juga pernah kamu lihat sebelumnya saat menjelajah.';
        }

        $parts[] = "Karena itu, {$shortName} dapat menjadi salah satu profesi menarik untuk kamu kenali.";

        return implode(' ', $parts);
    }

    private function methodologySummary(array $activeWeights): array
    {
        return [
            'base_weights' => self::SOURCE_WEIGHTS,
            'active_normalized_weights' => $activeWeights,
            'normalization' => 'Rata-rata terbobot per profesi (Σ w_d × s_d / Σ w_d) sehingga banyak tag tidak menggandakan skor; bobot sumber direnormalisasi hanya pada sumber yang tersedia.',
            'null_handling' => 'Jawaban "Belum tahu / belum pernah mencoba" (NULL) tidak dianggap 0 dan diprioritaskan pada slot Wawasan Bidang Baru.',
            'bias_protection' => 'Nilai akademik rendah tidak mengurangi skor profesi, kepribadian maksimal 5% sebagai konteks saja, riwayat lihat dibatasi rendah, dan hasil selalu dibagi ke 3 tingkat diversitas lintas kategori.',
        ];
    }

    private function buildEmptyResponse(ChildProfile $child, string $gradeBand, array $signals): array
    {
        return [
            'mode' => 'initial_exploration',
            'is_personalized' => false,
            'grade_level' => (int) $child->grade_level,
            'grade_band' => $gradeBand,
            'headline' => 'Belum Ada Profesi Aktif',
            'notice' => 'Saat ini belum ada profesi aktif yang tersedia pada katalog anak.',
            'disclaimer' => self::DISCLAIMER,
            'top_interest_domains' => [],
            'unexplored_domains' => [],
            'data_sources' => $signals['sources_meta'],
            'scoring_methodology' => $this->methodologySummary([]),
            'items' => [],
        ];
    }
}
