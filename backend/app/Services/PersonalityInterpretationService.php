<?php

namespace App\Services;

use App\Models\ChildActivityLog;
use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\PersonalityAnswer;
use App\Models\PersonalityDimension;
use App\Models\PersonalityQuestion;
use App\Models\PersonalityResult;
use App\Models\PersonalitySession;
use App\Models\SdActivity;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PersonalityInterpretationService
{
    public const QUESTIONS_PER_DIMENSION = 2;
    public const EXPECTED_SESSION_QUESTIONS = 12;

    /**
     * Mengambil 12 pertanyaan aktif sesuai kelompok kelas anak (2 per dimensi dari 6 dimensi).
     */
    public function selectSessionQuestions(string $gradeBand): Collection
    {
        $dimensions = PersonalityDimension::where('is_active', true)
            ->orderBy('sort_order')
            ->get();

        if ($dimensions->count() < 6) {
            throw ValidationException::withMessages([
                'dimensions' => ['Enam dimensi eksplorasi kepribadian belum aktif seluruhnya.'],
            ]);
        }

        $selected = collect();
        foreach ($dimensions as $dim) {
            $qs = PersonalityQuestion::where('dimension_id', $dim->id)
                ->where('grade_band', $gradeBand)
                ->where('is_active', true)
                ->with(['dimension:id,code,name,kid_label,icon_key,color_hex,non_diagnostic_note', 'options'])
                ->orderBy('sort_order')
                ->orderBy('id')
                ->limit(self::QUESTIONS_PER_DIMENSION)
                ->get();

            if ($qs->count() < self::QUESTIONS_PER_DIMENSION) {
                throw ValidationException::withMessages([
                    'questions' => ["Bank pertanyaan aktif untuk dimensi {$dim->name} pada kelas {$gradeBand} SD belum lengkap (minimal ".self::QUESTIONS_PER_DIMENSION.' pertanyaan).'],
                ]);
            }

            foreach ($qs as $q) {
                if ($q->options->count() < 3) {
                    throw ValidationException::withMessages([
                        'options' => ["Pertanyaan #{$q->id} belum memiliki minimal 3 pilihan jawaban."],
                    ]);
                }
                $selected->push($q);
            }
        }

        return $selected;
    }

    /**
     * Menyelesaikan sesi eksplorasi dalam transaksi database dengan penguncian baris.
     * - Tidak pernah menghasilkan ringkasan lengkap jika jawaban belum lengkap (HTTP 422).
     * - Mencegah penyelesaian sesi berulang / duplikat (HTTP 409/422).
     * - Tidak menghasilkan skor psikologis, persentase, label permanen, maupun hasil 'omnivert'.
     */
    public function submitAndInterpret(ChildProfile $child, PersonalitySession $session): PersonalityResult
    {
        return DB::transaction(function () use ($child, $session): PersonalityResult {
            $locked = PersonalitySession::where('id', $session->id)
                ->where('child_profile_id', $child->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === PersonalitySession::STATUS_COMPLETED) {
                abort(409, 'Sesi eksplorasi ini sudah diselesaikan sebelumnya. Mulai sesi baru bila ingin mengulang eksplorasi.');
            }

            if ($locked->status !== PersonalitySession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi eksplorasi ini tidak lagi aktif. Silakan mulai sesi baru.'],
                ]);
            }

            $expectedQuestionIds = array_values(array_map('intval', $locked->question_ids_snapshot ?? []));
            $expectedCount = count($expectedQuestionIds);
            if ($expectedCount === 0) {
                throw ValidationException::withMessages([
                    'session' => ['Daftar pertanyaan pada sesi ini tidak ditemukan.'],
                ]);
            }

            $answers = PersonalityAnswer::where('session_id', $locked->id)->get();
            $answeredByQuestionId = $answers->keyBy('question_id');

            $missingCount = 0;
            foreach ($expectedQuestionIds as $qid) {
                if (! $answeredByQuestionId->has($qid)) {
                    $missingCount++;
                }
            }

            if ($missingCount > 0) {
                throw ValidationException::withMessages([
                    'answers' => ["Eksplorasi belum selesai. Masih ada {$missingCount} pertanyaan yang belum dijawab, sehingga hasil lengkap belum dapat dibuat."],
                ]);
            }

            $dimensions = PersonalityDimension::orderBy('sort_order')->get()->keyBy('code');
            $dimensionsSummary = [];
            $comfortSituations = [];
            $parentSupportRecs = [];
            $kidHighlights = [];

            foreach ($dimensions as $dimCode => $dim) {
                $dimAnswers = $answers->where('dimension_code', $dimCode)->values();
                $interpreted = $this->interpretDimension($child, $dim, $dimAnswers);
                $dimensionsSummary[] = $interpreted;

                if (! empty($interpreted['comfort_conditions'][0])) {
                    $comfortSituations[] = $interpreted['comfort_conditions'][0];
                }
                if (! empty($interpreted['parent_support_tips'][0])) {
                    $parentSupportRecs[] = $interpreted['parent_support_tips'][0];
                }
                if (! empty($interpreted['kid_highlight'])) {
                    $kidHighlights[] = $interpreted['kid_highlight'];
                }
            }

            // Interpretasi spektrum interaksi sosial (TANPA persentase, TANPA label permanen, TANPA 'omnivert')
            $socialOverview = $this->interpretSocialSpectrum($child, $answers);

            // Ringkasan umum untuk orang tua
            $parentGeneralSummary = $this->buildParentGeneralSummary($child, $dimensionsSummary, $socialOverview);

            // Konten ramah anak (STRICT: nol istilah introvert/ekstrovert/ambivert/omnivert, nol persen)
            $newSitSummary = collect($dimensionsSummary)->firstWhere('code', PersonalityDimension::CODE_NEW_SITUATIONS);
            $kidNewSituationNote = $newSitSummary['kid_note']
                ?? 'Saat bertemu tempat atau permainan baru, kamu punya caramu sendiri untuk mulai merasa nyaman!';

            $kidSummary = $this->buildKidSummary($child, $dimensionsSummary);
            $kidSuggestions = $this->buildKidActivitySuggestions($child->grade_band, $answers);

            // Informasi pendukung opsional lintas modul (hanya membaca — TIDAK mengubah hasil minat/kemampuan)
            $supportiveContextNotes = $this->buildSupportiveContextNotes($child, $socialOverview['pattern_code'], $answers);

            $now = now();
            $locked->update([
                'status' => PersonalitySession::STATUS_COMPLETED,
                'completed_at' => $now,
                'last_saved_at' => $now,
            ]);

            $result = PersonalityResult::create([
                'session_id' => $locked->id,
                'child_profile_id' => $child->id,
                'grade_level_snapshot' => $locked->grade_level_snapshot,
                'grade_band_snapshot' => $locked->grade_band_snapshot,
                'answered_count' => $answers->count(),
                'expected_count' => $expectedCount,
                'kid_title' => 'Yuk, Kenali Kebiasaan dan Dirimu!',
                'kid_summary' => $kidSummary,
                'kid_comfort_highlights' => array_slice(array_values(array_unique($kidHighlights)), 0, 5),
                'kid_new_situation_note' => $kidNewSituationNote,
                'kid_activity_suggestions' => $kidSuggestions,
                'parent_general_summary' => $parentGeneralSummary,
                'social_pattern_code' => $socialOverview['pattern_code'],
                'social_pattern_headline' => $socialOverview['headline'],
                'social_pattern_explanation' => $socialOverview['explanation'],
                'social_pattern_educational_note' => $socialOverview['educational_note'],
                'dimensions_summary' => array_map(static function (array $d) {
                    unset($d['kid_highlight'], $d['kid_note']);

                    return $d;
                }, $dimensionsSummary),
                'comfort_situations' => array_values(array_unique($comfortSituations)),
                'parent_support_recommendations' => array_values(array_unique($parentSupportRecs)),
                'supportive_context_notes' => $supportiveContextNotes,
                'disclaimer' => PersonalityResult::STANDARD_DISCLAIMER,
                'calculated_at' => $now,
            ]);

            ChildActivityLog::create([
                'child_profile_id' => $child->id,
                'event_type' => 'personality_exploration_completed',
                'title' => 'Menyelesaikan Kenali Kepribadianku',
                'subtitle' => "Mengisi {$answers->count()} pertanyaan refleksi kebiasaan (Kelas {$locked->grade_level_snapshot} SD)",
                'metadata' => [
                    'personality_session_id' => $locked->id,
                    'personality_result_id' => $result->id,
                    'grade_band' => $locked->grade_band_snapshot,
                ],
                'occurred_at' => $now,
            ]);

            return $result;
        });
    }

    /**
     * Interpretasi 6 dimensi berbasis pola jawaban nyata (tanpa angka/persentase).
     */
    private function interpretDimension(ChildProfile $child, PersonalityDimension $dim, Collection $answers): array
    {
        $name = $child->nickname;
        $behaviors = $answers->pluck('behavior_summary_snapshot')->filter()->values()->all();
        $tendencies = $answers->pluck('tendency_code_snapshot')->filter()->values()->all();
        $uniqueTendencies = array_values(array_unique($tendencies));
        $primary = $tendencies[0] ?? null;
        $isConsistent = count($tendencies) >= 2 && count($uniqueTendencies) === 1;
        $isSituational = ! $isConsistent || in_array($primary, ['situational_social', 'balanced_energy', 'guided_flexible'], true);

        $copy = $this->dimensionCopy($dim->code, $primary, $isConsistent, $uniqueTendencies, $name);

        return [
            'code' => $dim->code,
            'name' => $dim->name,
            'kid_label' => $dim->kid_label,
            'icon_key' => $dim->icon_key,
            'color_hex' => $dim->color_hex,
            'answer_count' => $answers->count(),
            'is_situational' => $isSituational,
            'observed_tendency_labels' => $answers->pluck('tendency_label_snapshot')->unique()->values()->all(),
            'tendency_summary' => $copy['summary'],
            'observed_behaviors' => $behaviors,
            'comfort_conditions' => $copy['comfort'],
            'parent_support_tips' => $copy['tips'],
            'non_diagnostic_note' => $dim->non_diagnostic_note,
            'kid_highlight' => $copy['kid_highlight'],
            'kid_note' => $copy['kid_note'] ?? null,
        ];
    }

    /**
     * Mekanisme transparan untuk gambaran preferensi interaksi sosial.
     * PENTING:
     * - Tidak pernah menetapkan 'omnivert' sebagai hasil otomatis.
     * - Tidak pernah menggunakan persentase atau label permanen.
     * - Menggabungkan sinyal dari SOCIAL_INTERACTION, ACTIVITY_ENERGY, dan INDEPENDENCE_TEAMWORK
     *   agar satu perilaku tunggal tidak dianggap bukti pasti.
     */
    private function interpretSocialSpectrum(ChildProfile $child, Collection $answers): array
    {
        $name = $child->nickname;
        $socialAnswers = $answers->where('dimension_code', PersonalityDimension::CODE_SOCIAL);
        $crossAnswers = $answers->whereIn('dimension_code', [
            PersonalityDimension::CODE_SOCIAL,
            PersonalityDimension::CODE_ACTIVITY_ENERGY,
            PersonalityDimension::CODE_INDEPENDENCE,
        ]);

        $socialCounts = $this->countSignals($socialAnswers);
        $totalCounts = $this->countSignals($crossAnswers);

        $answeredSignalTotal = $totalCounts['introvert_leaning']
            + $totalCounts['extrovert_leaning']
            + $totalCounts['balanced']
            + $totalCounts['situational'];

        // 1. Jika data sinyal belum mencukupi (< 3 jawaban bersinyal atau < 2 jawaban interaksi sosial)
        if ($socialAnswers->count() < 2 || $answeredSignalTotal < 3) {
            return [
                'pattern_code' => PersonalityResult::PATTERN_INSUFFICIENT,
                'headline' => 'Pola belum dapat digambarkan secara memadai',
                'explanation' => "Berdasarkan jawaban saat ini, data untuk menggambarkan preferensi interaksi sosial {$name} masih terbatas. Orang tua dapat mengajak anak bereksplorasi kembali di lain waktu dan mengamati kesehariannya di berbagai situasi.",
                'educational_note' => 'RuangTumbuh tidak memaksakan setiap anak memperoleh istilah introvert, ekstrovert, ataupun ambivert ketika pola jawaban belum memadai.',
            ];
        }

        // 2. Preferensi yang berubah sesuai situasi (konteks berbeda) — BUKAN label omnivert!
        $socialHasContrast = $socialCounts['introvert_leaning'] >= 1 && $socialCounts['extrovert_leaning'] >= 1;
        if ($totalCounts['situational'] >= 2 || ($socialCounts['situational'] >= 1 && $socialHasContrast) || ($socialCounts['situational'] === 2)) {
            return [
                'pattern_code' => PersonalityResult::PATTERN_SITUATIONAL,
                'headline' => 'Preferensi yang berubah sesuai situasi dan suasana',
                'explanation' => "Pada beberapa situasi, {$name} terlihat menyesuaikan cara berinteraksi dengan jenis kegiatan, siapa teman yang hadir, serta tingkat energinya. Berdasarkan jawaban saat ini, kenyamanan anak berbeda antara satu konteks dengan konteks lainnya — dan hal ini sangat wajar pada usia SD.",
                'educational_note' => 'Pola ini cukup dipahami sebagai preferensi yang bergantung pada situasi tanpa perlu memaksakan satu istilah khusus. Anda dapat membaca penjelasan spektrum dan konteks istilah populer pada materi edukasi orang tua.',
            ];
        }

        // 3. Kecenderungan introvert (hanya bila konsisten lintas beberapa jawaban)
        $consistentIntrovert = $socialCounts['extrovert_leaning'] === 0
            && (
                ($socialCounts['introvert_leaning'] >= 1 && $totalCounts['introvert_leaning'] >= 4)
                || ($socialCounts['introvert_leaning'] === 2 && $totalCounts['introvert_leaning'] >= 3 && $totalCounts['extrovert_leaning'] === 0)
            );
        if ($consistentIntrovert) {
            return [
                'pattern_code' => PersonalityResult::PATTERN_INTROVERT,
                'headline' => 'Cenderung nyaman dengan suasana tenang, aktivitas mandiri, atau kelompok kecil',
                'explanation' => "Berdasarkan beberapa jawaban saat ini, {$name} cenderung menunjukkan kenyamanan dalam suasana yang tidak terlalu ramai, aktivitas mandiri, atau bermain bersama satu hingga dua teman dekat. Preferensi ini bukan berarti anak pemalu atau tidak suka berteman, dan dapat berubah bergantung situasi.",
                'educational_note' => 'Preferensi ini memiliki gambaran yang sering diasosiasikan dengan kecenderungan introvert pada spektrum interaksi sosial. Namun, hasil ini bukan penetapan tipe kepribadian permanen maupun diagnosis.',
            ];
        }

        // 4. Kecenderungan ekstrovert (hanya bila konsisten lintas beberapa jawaban)
        $consistentExtrovert = $socialCounts['introvert_leaning'] === 0
            && (
                ($socialCounts['extrovert_leaning'] >= 1 && $totalCounts['extrovert_leaning'] >= 4)
                || ($socialCounts['extrovert_leaning'] === 2 && $totalCounts['extrovert_leaning'] >= 3 && $totalCounts['introvert_leaning'] === 0)
            );
        if ($consistentExtrovert) {
            return [
                'pattern_code' => PersonalityResult::PATTERN_EXTROVERT,
                'headline' => 'Cenderung menikmati interaksi sosial dan aktivitas bersama',
                'explanation' => "Berdasarkan beberapa jawaban saat ini, {$name} cenderung menunjukkan antusiasme saat berinteraksi, bercerita, dan mengikuti kegiatan kelompok bersama teman atau keluarga. Anak tetap membutuhkan waktu istirahat tenang serta latihan mendengarkan secara seimbang.",
                'educational_note' => 'Preferensi ini memiliki gambaran yang sering diasosiasikan dengan kecenderungan ekstrovert pada spektrum interaksi sosial. Namun, hasil ini bukan penetapan tipe kepribadian permanen maupun diagnosis.',
            ];
        }

        // 5. Kecenderungan campuran / ambivert (menikmati sisi sosial sekaligus mandiri)
        $hasMixedSides = ($totalCounts['introvert_leaning'] >= 2 && $totalCounts['extrovert_leaning'] >= 2)
            || $socialHasContrast
            || ($totalCounts['balanced'] >= 2 && ($totalCounts['introvert_leaning'] >= 1 || $totalCounts['extrovert_leaning'] >= 1));
        if ($hasMixedSides) {
            return [
                'pattern_code' => PersonalityResult::PATTERN_AMBIVERT,
                'headline' => 'Cenderung menunjukkan kombinasi kenyamanan sosial dan aktivitas mandiri',
                'explanation' => "Pada beberapa situasi, {$name} terlihat menikmati kegiatan bersama teman-teman, sementara pada kesempatan lain anak juga nyaman melakukan aktivitas secara mandiri atau dalam suasana lebih tenang. Pola ini menunjukkan bahwa anak mungkin membutuhkan keseimbangan antara waktu sosial dan waktu pribadi.",
                'educational_note' => 'Preferensi ini memiliki gambaran yang sering diasosiasikan dengan konsep ambivert di area tengah spektrum. Namun, hasil ini bukan penetapan tipe kepribadian permanen dan dapat berubah bergantung situasi.',
            ];
        }

        // 6. Jika masih beragam/belum membentuk pola konsisten
        return [
            'pattern_code' => PersonalityResult::PATTERN_INSUFFICIENT,
            'headline' => 'Pola belum dapat digambarkan secara memadai',
            'explanation' => "Berdasarkan jawaban saat ini, pilihan {$name} menunjukkan variasi yang masih tersebar sehingga belum membentuk satu kecenderungan dominan. Preferensi anak dapat terus diamati lintas waktu dan konteks tanpa perlu memasukkannya ke dalam satu istilah tertentu.",
            'educational_note' => 'Keragaman jawaban adalah hal yang alami pada masa pertumbuhan anak usia SD.',
        ];
    }

    private function countSignals(Collection $answers): array
    {
        $counts = [
            'introvert_leaning' => 0,
            'extrovert_leaning' => 0,
            'balanced' => 0,
            'situational' => 0,
        ];

        foreach ($answers as $ans) {
            $sig = $ans->social_signal_snapshot;
            if ($sig && array_key_exists($sig, $counts)) {
                $counts[$sig]++;
            }
        }

        return $counts;
    }

    private function buildParentGeneralSummary(ChildProfile $child, array $dims, array $social): string
    {
        $name = $child->nickname;
        $grade = $child->grade_level;

        $socialText = mb_strtolower($social['headline']);
        $newSit = collect($dims)->firstWhere('code', PersonalityDimension::CODE_NEW_SITUATIONS);
        $challenge = collect($dims)->firstWhere('code', PersonalityDimension::CODE_CHALLENGE);

        $parts = [
            "Berdasarkan jawaban saat ini, {$name} (Kelas {$grade} SD) menunjukkan gambaran preferensi interaksi sosial yang {$socialText}.",
        ];

        if (! empty($newSit['observed_tendency_labels'][0])) {
            $lbl = mb_strtolower($newSit['observed_tendency_labels'][0]);
            $parts[] = "Saat menghadapi situasi baru, anak cenderung menunjukkan pola {$lbl}.";
        }
        if (! empty($challenge['observed_tendency_labels'][0])) {
            $lbl = mb_strtolower($challenge['observed_tendency_labels'][0]);
            $parts[] = "Ketika menemui tantangan, {$name} mungkin lebih nyaman dengan cara {$lbl}.";
        }
        $parts[] = 'Seluruh gambaran ini bersifat eksploratif untuk membantu pendampingan sehari-hari dan dapat berubah seiring usia, pengalaman, serta situasi.';

        return implode(' ', $parts);
    }

    /**
     * Ringkasan ramah anak — dijamin bebas istilah psikologi (tanpa introvert/ekstrovert/ambivert/omnivert) & tanpa persen.
     */
    private function buildKidSummary(ChildProfile $child, array $dims): string
    {
        $name = $child->nickname;
        $band = $child->grade_band;

        if ($band === '1-2') {
            return "Hore, terima kasih sudah bercerita tentang dirimu, {$name}! Dari jawabanmu hari ini, kamu punya cara bermain, belajar, dan mencari rasa nyaman yang keren. Setiap anak boleh punya kebiasaan berbeda-beda!";
        }
        if ($band === '3-4') {
            return "Hebat, {$name}! Kamu baru saja menyelesaikan perjalanan mengenali kebiasaanmu sendiri. Jawabanmu menunjukkan hal-hal yang membuatmu nyaman saat bermain, bertemu hal baru, dan menghadapi tantangan hari ini.";
        }

        return "Terima kasih sudah berefleksi dengan jujur, {$name}! Dari pilihanmu hari ini, terlihat beberapa kebiasaan yang membuatmu paling nyaman saat beraktivitas, bekerja sama, dan menyelesaikan proyek. Ingat, preferensi ini wajar berubah sesuai pengalaman dan situasimu.";
    }

    private function buildKidActivitySuggestions(string $gradeBand, Collection $answers): array
    {
        $suggestions = [];
        $tendencies = $answers->pluck('tendency_code_snapshot')->all();

        if (in_array('quiet_solo', $tendencies, true) || in_array('calm_focused', $tendencies, true)) {
            $suggestions[] = $gradeBand === '1-2'
                ? 'Buat pojok gambar atau baca buku favoritmu di tempat yang tenang di rumah.'
                : 'Coba sediakan waktu tenang untuk proyek gambar, membaca, atau menulis catatan seru.';
        }
        if (in_array('social_group', $tendencies, true) || in_array('collaborative', $tendencies, true)) {
            $suggestions[] = 'Ajak keluarga atau teman bermain tebak-tebakan, puzzle bersama, atau papan permainan seru.';
        }
        if (in_array('observe_first', $tendencies, true) || in_array('ask_first', $tendencies, true)) {
            $suggestions[] = 'Saat mencoba hal baru, boleh kok melihat contoh atau bertanya dulu sampai kamu merasa siap!';
        }
        if (in_array('express_creatively', $tendencies, true)) {
            $suggestions[] = 'Gunakan buku gambar atau catatan harian kecil untuk menuangkan cerita dan perasaanmu.';
        }

        $defaults = [
            'Ceritakan satu hal paling seru yang kamu sukai hari ini kepada orang tua.',
            'Coba satu permainan mandiri dan satu permainan bersama keluarga di akhir pekan.',
            'Jelajahi kembali modul Kenali Diriku atau Cita-citaku untuk menemukan inspirasi baru!',
        ];

        foreach ($defaults as $d) {
            if (count($suggestions) >= 3) {
                break;
            }
            $suggestions[] = $d;
        }

        return array_slice(array_values(array_unique($suggestions)), 0, 4);
    }

    /**
     * Hubungan lintas modul HANYA sebagai informasi pendukung (Section 12).
     * Tidak pernah memodifikasi hasil minat/kemampuan dan tidak menyimpulkan profesi/kemampuan anak.
     */
    private function buildSupportiveContextNotes(ChildProfile $child, string $socialPatternCode, Collection $answers): array
    {
        $latestInterest = ChildActivityResult::where('child_profile_id', $child->id)
            ->where('module_type', SdActivity::MODULE_INTEREST)
            ->latest('calculated_at')
            ->first();

        if (! $latestInterest || empty($latestInterest->dominant_categories)) {
            return [];
        }

        $topCatName = $latestInterest->dominant_categories[0]['name'] ?? null;
        if (! $topCatName) {
            return [];
        }

        $tendencies = $answers->pluck('tendency_code_snapshot')->all();
        $prefersSolo = $socialPatternCode === PersonalityResult::PATTERN_INTROVERT
            || in_array('self_initiated', $tendencies, true);
        $prefersGroup = $socialPatternCode === PersonalityResult::PATTERN_EXTROVERT
            || in_array('collaborative', $tendencies, true);

        if ($prefersSolo) {
            return [
                "Informasi pendukung (terpisah dari skor minat): Pada hasil Kenali Diriku sebelumnya, {$child->nickname} sempat menunjukkan ketertarikan pada bidang {$topCatName}. Orang tua dapat menawarkan variasi kegiatan {$topCatName} yang dilakukan secara mandiri atau dalam kelompok kecil yang nyaman — tanpa membatasi pilihan profesi maupun kegiatan kelompok.",
            ];
        }
        if ($prefersGroup) {
            return [
                "Informasi pendukung (terpisah dari skor minat): Pada hasil Kenali Diriku sebelumnya, {$child->nickname} sempat menunjukkan ketertarikan pada bidang {$topCatName}. Kegiatan {$topCatName} bersama keluarga atau teman dapat menjadi salah satu cara eksplorasi yang menyenangkan, sambil tetap memberi ruang aktivitas tenang.",
            ];
        }

        return [
            "Informasi pendukung (terpisah dari skor minat): Pada hasil Kenali Diriku sebelumnya, {$child->nickname} sempat menunjukkan ketertarikan pada bidang {$topCatName}. Orang tua dapat memadukan kegiatan {$topCatName} secara mandiri maupun bersama sesuai kenyamanan anak saat itu.",
        ];
    }

    private function dimensionCopy(
        string $dimCode,
        ?string $primary,
        bool $isConsistent,
        array $uniqueTendencies,
        string $name,
    ): array {
        if (! $isConsistent && count($uniqueTendencies) >= 2) {
            $l1 = mb_strtolower(PersonalityDimension::tendencyLabelFor($dimCode, $uniqueTendencies[0]));
            $l2 = mb_strtolower(PersonalityDimension::tendencyLabelFor($dimCode, $uniqueTendencies[1]));

            return match ($dimCode) {
                PersonalityDimension::CODE_SOCIAL => [
                    'summary' => "Pada beberapa situasi, {$name} terlihat {$l1}, sementara pada kesempatan lain juga {$l2}. Preferensi interaksi ini tampak fleksibel dan dapat berubah bergantung situasi.",
                    'comfort' => ['Kesempatan memilih antara aktivitas tenang/kelompok kecil dan bermain bersama sesuai suasana.'],
                    'tips' => ['Hargai perbedaan kenyamanan sosial anak di tiap situasi tanpa memaksakan satu pola interaksi.'],
                    'kid_highlight' => 'Kamu bisa menikmati waktu bermain bersama teman maupun waktu tenang sendiri sesuai suasana!',
                ],
                PersonalityDimension::CODE_NEW_SITUATIONS => [
                    'summary' => "Saat menghadapi hal baru, {$name} cenderung menyesuaikan langkahnya — kadang {$l1} dan di kesempatan lain {$l2}.",
                    'comfort' => ['Gambaran singkat mengenai kegiatan baru sebelum dimulai dan kebebasan menyesuaikan ritme.'],
                    'tips' => ['Jelaskan situasi baru secara ramah dan tanyakan dukungan apa yang membuat anak merasa paling nyaman.'],
                    'kid_highlight' => 'Saat bertemu hal baru, kamu punya beberapa cara berbeda untuk mulai merasa nyaman.',
                    'kid_note' => 'Kadang kamu suka melihat atau bertanya dulu, kadang juga siap mencoba — keduanya sama-sama cara belajar yang baik!',
                ],
                PersonalityDimension::CODE_ACTIVITY_ENERGY => [
                    'summary' => "Berdasarkan jawaban saat ini, {$name} menunjukkan minat pada variasi kegiatan — memadukan {$l1} dan {$l2}.",
                    'comfort' => ['Jadwal harian yang seimbang antara aktivitas aktif bergerak dan waktu tenang.'],
                    'tips' => ['Sediakan pilihan aktivitas aktif dan tenang secara bergantian sesuai tingkat energi anak hari itu.'],
                    'kid_highlight' => 'Kamu menikmati berbagai macam kegiatan, baik yang seru bergerak maupun yang santai dan tenang!',
                ],
                PersonalityDimension::CODE_INDEPENDENCE => [
                    'summary' => "Dalam menyelesaikan kegiatan, {$name} cenderung fleksibel antara {$l1} dan {$l2} bergantung pada jenis aktivitasnya.",
                    'comfort' => ['Ruang mencoba sendiri disertai kejelasan bahwa bantuan atau kerja sama selalu terbuka.'],
                    'tips' => ['Tawarkan keseimbangan antara tugas mandiri sederhana dan proyek bersama keluarga/teman.'],
                    'kid_highlight' => 'Kamu nyaman mencoba sendiri maupun bekerja sama dengan orang lain saat dibutuhkan.',
                ],
                PersonalityDimension::CODE_CHALLENGE => [
                    'summary' => "Ketika menghadapi kesulitan, {$name} tampak menggunakan lebih dari satu strategi, yaitu {$l1} dan {$l2}.",
                    'comfort' => ['Suasana belajar yang sabar dan menghargai proses mencoba ulang tanpa tekanan.'],
                    'tips' => ['Apresiasi strategi pemecahan masalah anak dan beri petunjuk bertahap hanya ketika diperlukan.'],
                    'kid_highlight' => 'Saat menemui teka-teki sulit, kamu tahu berbagai cara untuk tetap mencoba dengan tenang!',
                ],
                default => [
                    'summary' => "Dalam menyampaikan perasaan, {$name} terlihat memadukan beberapa cara, yaitu {$l1} dan {$l2} sesuai keadaannya.",
                    'comfort' => ['Ruang aman di rumah untuk mengekspresikan perasaan tanpa dihakimi.'],
                    'tips' => ['Sediakan pilihan cara berekspresi (obrolan santai, menggambar, atau jeda tenang) dan dengarkan dengan empati.'],
                    'kid_highlight' => 'Kamu punya caramu sendiri untuk bercerita dan membuat hatimu kembali tenang.',
                ],
            };
        }

        // Konsisten pada satu kecenderungan utama
        return match ("{$dimCode}:{$primary}") {
            'SOCIAL_INTERACTION:quiet_solo' => [
                'summary' => "Berdasarkan jawaban saat ini, {$name} cenderung merasa nyaman dengan suasana tenang dan aktivitas mandiri. Preferensi ini bukan berarti anak tidak suka berteman dan dapat berubah bergantung situasi.",
                'comfort' => ['Suasana tidak terlalu ramai dan jeda waktu tenang setelah aktivitas panjang.'],
                'tips' => ['Hormati kebutuhan waktu tenang anak sambil tetap menawarkan pengalaman sosial ringan secara bertahap.'],
                'kid_highlight' => 'Kamu menikmati suasana yang tenang dan fokus saat melakukan kegiatan favoritmu sendiri.',
            ],
            'SOCIAL_INTERACTION:small_group' => [
                'summary' => "{$name} tampak lebih nyaman memulai interaksi melalui kelompok kecil bersama satu atau dua teman dekat. Preferensi ini berbeda dengan sifat pemalu dan dapat berubah sesuai lingkungan.",
                'comfort' => ['Bermain atau berdiskusi bersama satu hingga dua teman yang sudah akrab.'],
                'tips' => ['Berikan kesempatan bermain dalam kelompok kecil sebelum mengikuti kegiatan kelompok yang lebih besar.'],
                'kid_highlight' => 'Kamu merasa seru dan akrab saat bermain bersama satu atau dua teman dekat.',
            ],
            'SOCIAL_INTERACTION:social_group' => [
                'summary' => "Berdasarkan jawaban saat ini, {$name} cenderung menikmati suasana ramai, berbagi cerita, dan kegiatan bersama banyak teman.",
                'comfort' => ['Aktivitas kelompok yang positif, interaktif, dan memberi ruang bercerita.'],
                'tips' => ['Fasilitasi kegiatan kelompok sekaligus ajak anak melatih mendengarkan giliran teman serta waktu istirahat tenang.'],
                'kid_highlight' => 'Kamu bersemangat bermain, mengobrol, dan melakukan kegiatan seru bersama banyak teman!',
            ],
            'SOCIAL_INTERACTION:situational_social' => [
                'summary' => "Kenyamanan interaksi sosial {$name} terlihat bergantung pada situasi, jenis permainan, dan orang-orang di sekitarnya.",
                'comfort' => ['Fleksibilitas memilih ikut ramai atau beristirahat tenang sesuai kondisi hari itu.'],
                'tips' => ['Perhatikan konteks yang membuat anak nyaman dan hindari menuntut perilaku sosial yang selalu sama.'],
                'kid_highlight' => 'Kamu pintar menyesuaikan diri — kadang suka main ramai, kadang nyaman main santai!',
            ],
            'NEW_SITUATIONS:observe_first' => [
                'summary' => "{$name} cenderung membutuhkan waktu untuk mengamati situasi baru terlebih dahulu sebelum ikut berpartisipasi.",
                'comfort' => ['Waktu adaptasi singkat untuk melihat suasana baru tanpa didesak langsung bergabung.'],
                'tips' => ['Perkenalkan kegiatan baru secara bertahap, beri gambaran alurnya, dan izinkan anak mengamati dulu hingga siap.'],
                'kid_highlight' => 'Kamu teliti melihat dan mengenal tempat baru terlebih dahulu sebelum mulai bermain.',
                'kid_note' => 'Saat bertemu hal baru, kamu suka mengamati dulu supaya makin paham dan nyaman!',
            ],
            'NEW_SITUATIONS:try_directly' => [
                'summary' => "Berdasarkan jawaban saat ini, {$name} cenderung bersemangat langsung mencoba pengalaman atau permainan baru.",
                'comfort' => ['Kesempatan eksplorasi aman dengan aturan keselamatan yang jelas sejak awal.'],
                'tips' => ['Dukung antusiasme mencoba hal baru sambil mengingatkan langkah aman dan persiapan singkat sebelum mulai.'],
                'kid_highlight' => 'Kamu berani dan antusias saat mencoba permainan atau pengalaman baru!',
                'kid_note' => 'Saat bertemu hal baru, kamu biasanya bersemangat untuk langsung mencoba!',
            ],
            'NEW_SITUATIONS:ask_first' => [
                'summary' => "{$name} cenderung ingin memahami aturan atau cara kerja situasi baru dengan bertanya terlebih dahulu sebelum memulai.",
                'comfort' => ['Penjelasan langkah dan aturan kegiatan yang jelas sebelum aktivitas berlangsung.'],
                'tips' => ['Sambut pertanyaan anak dengan sabar dan jelaskan apa yang akan terjadi di tempat atau kegiatan baru.'],
                'kid_highlight' => 'Kamu suka bertanya supaya tahu aturan dan cara seru sebelum mulai bermain.',
                'kid_note' => 'Saat bertemu hal baru, bertanya dulu membantumu merasa makin yakin dan siap!',
            ],
            'NEW_SITUATIONS:need_companion' => [
                'summary' => "Pada awal menghadapi pengalaman baru, {$name} mungkin lebih nyaman ketika ditemani orang tua atau teman yang sudah dikenal.",
                'comfort' => ['Kehadiran pendamping hangat pada menit-menit awal di lingkungan baru.'],
                'tips' => ['Dampingi anak di awal kegiatan baru, lalu beri ruang mandiri perlahan saat anak mulai merasa nyaman.'],
                'kid_highlight' => 'Memulai hal baru terasa lebih hangat dan seru saat ditemani orang terdekat dulu.',
                'kid_note' => 'Ditemani sebentar di awal tempat baru membantumu merasa lebih tenang sebelum ikut bermain!',
            ],
            'ACTIVITY_ENERGY:calm_focused' => [
                'summary' => "{$name} cenderung tertarik pada aktivitas yang tenang dan membutuhkan ketekunan seperti menggambar, membaca, atau menyusun karya.",
                'comfort' => ['Area bermain/belajar yang nyaman, rapi, dan tidak terlalu bising.'],
                'tips' => ['Sediakan bahan aktivitas tenang yang beragam sekaligus ajak melakukan gerak fisik ringan yang menyenangkan.'],
                'kid_highlight' => 'Kamu menikmati kegiatan tenang yang asyik seperti menggambar, membaca, atau berkarya.',
            ],
            'ACTIVITY_ENERGY:active_movement' => [
                'summary' => "{$name} menunjukkan ketertarikan pada aktivitas yang melibatkan banyak gerakan, energi aktif, dan interaksi dinamis.",
                'comfort' => ['Ruang aman untuk bergerak aktif diikuti waktu pendinginan yang teratur.'],
                'tips' => ['Sediakan kegiatan aktif yang memiliki tujuan bermain/belajar, lalu imbangi dengan rutinitas istirahat tenang.'],
                'kid_highlight' => 'Kamu penuh semangat saat mengikuti kegiatan yang banyak bergerak dan seru!',
            ],
            'ACTIVITY_ENERGY:hands_on_explore' => [
                'summary' => "Berdasarkan jawaban saat ini, {$name} terlihat menyukai aktivitas eksplorasi langsung dengan tangan seperti merakit, percobaan, atau prakarya.",
                'comfort' => ['Kesempatan belajar lewat praktik langsung menggunakan benda nyata yang aman.'],
                'tips' => ['Libatkan anak dalam proyek prakarya, eksperimen dapur aman, atau permainan konstruksi di rumah.'],
                'kid_highlight' => 'Kamu suka mencoba langsung dengan tanganmu — seperti merakit, berkarya, dan bereksperimen!',
            ],
            'ACTIVITY_ENERGY:balanced_energy' => [
                'summary' => "{$name} cenderung menikmati kombinasi seimbang antara aktivitas aktif bergerak dan aktivitas tenang.",
                'comfort' => ['Variasi aktivitas harian agar tidak terlalu monoton ataupun terlalu melelahkan.'],
                'tips' => ['Susun variasi kegiatan aktif dan tenang bersama anak sesuai suasana dan energinya.'],
                'kid_highlight' => 'Kamu suka memadukan permainan yang aktif dan waktu santai yang tenang!',
            ],
            'INDEPENDENCE_TEAMWORK:self_initiated' => [
                'summary' => "Dalam beberapa kegiatan, {$name} terlihat nyaman memulai dan menyelesaikan aktivitas secara mandiri sesuai ritmenya sendiri.",
                'comfort' => ['Kepercayaan dan ruang menyelesaikan tugas tanpa terlalu sering diintervensi.'],
                'tips' => ['Berikan tugas mandiri sesuai usia sambil tetap membuka kesempatan kerja sama yang menyenangkan.'],
                'kid_highlight' => 'Kamu senang mencoba dan menuntaskan kegiatan dengan caramu sendiri!',
            ],
            'INDEPENDENCE_TEAMWORK:collaborative' => [
                'summary' => "{$name} cenderung antusias menjalankan tugas dan permainan secara bersama-sama dengan teman atau anggota keluarga.",
                'comfort' => ['Proyek kolaboratif yang hangat dengan ruang saling bertukar ide.'],
                'tips' => ['Ajak anak dalam proyek keluarga sekaligus latih menyelesaikan satu-dua bagian kecil secara mandiri.'],
                'kid_highlight' => 'Kamu senang bekerja sama dan saling bertukar ide dengan teman atau keluarga!',
            ],
            'INDEPENDENCE_TEAMWORK:share_tasks' => [
                'summary' => "{$name} tampak nyaman bekerja sama ketika pembagian tugas dan perannya jelas.",
                'comfort' => ['Kesepakatan pembagian peran yang adil sebelum proyek kelompok dimulai.'],
                'tips' => ['Saat berkegiatan bersama, bantu menyepakati bagian tugas masing-masing agar anak merasa tenang dan fokus.'],
                'kid_highlight' => 'Kamu hebat saat berbagi tugas dengan rapi bersama orang lain!',
            ],
            'INDEPENDENCE_TEAMWORK:guided_flexible' => [
                'summary' => "Pilihan {$name} untuk bekerja mandiri atau bersama terlihat menyesuaikan tingkat kesulitan dan banyaknya kegiatan.",
                'comfort' => ['Kebebasan memulai sendiri dengan kepastian boleh meminta bantuan saat diperlukan.'],
                'tips' => ['Berikan dukungan proporsional — biarkan anak mencoba dulu, lalu bantu seperlunya.'],
                'kid_highlight' => 'Kamu tahu kapan ingin mengerjakan sendiri dan kapan asyik dikerjakan bersama.',
            ],
            'CHALLENGE_RESPONSE:try_alternatives' => [
                'summary' => "Ketika menghadapi tantangan, {$name} cenderung mencoba beberapa cara lain secara mandiri untuk menemukan jalan keluar.",
                'comfort' => ['Kebebasan bereksperimen tanpa takut dianggap salah saat percobaan pertama belum berhasil.'],
                'tips' => ['Apresiasi kegigihan anak mencoba berbagai cara dan hindari langsung mengambil alih saat ia sedang berpikir.'],
                'kid_highlight' => 'Saat menemui tantangan, kamu senang mencoba berbagai ide lain sampai ketemu caranya!',
            ],
            'CHALLENGE_RESPONSE:ask_guidance' => [
                'summary' => "Ketika menghadapi tantangan, {$name} cenderung membutuhkan petunjuk awal atau diskusi sebelum melanjutkan.",
                'comfort' => ['Arahan bertahap yang ramah dan contoh kecil sebagai pemantik.'],
                'tips' => ['Berikan petunjuk bertahap (pertanyaan pemandu) tanpa langsung mengerjakan seluruh tugas untuk anak.'],
                'kid_highlight' => 'Kamu berani bertanya dan mencari petunjuk ketika menemui soal atau tugas yang menantang!',
            ],
            'CHALLENGE_RESPONSE:break_into_steps' => [
                'summary' => "{$name} terlihat nyaman mengurai tantangan menjadi langkah-langkah kecil agar lebih mudah diselesaikan satu per satu.",
                'comfort' => ['Daftar langkah singkat yang terurut jelas pada tugas yang cukup panjang.'],
                'tips' => ['Bantu anak membuat checklist kecil 3–4 langkah untuk proyek besar agar terasa ringan.'],
                'kid_highlight' => 'Kamu rapi memecah tugas besar menjadi langkah-langkah kecil satu per satu!',
            ],
            'CHALLENGE_RESPONSE:take_short_pause' => [
                'summary' => "Saat menemui kesulitan, {$name} cenderung mengambil jeda singkat untuk menenangkan diri sebelum mencoba kembali.",
                'comfort' => ['Izin istirahat sebentar (minum/tarik napas) tanpa dianggap menyerah.'],
                'tips' => ['Hormati kebutuhan jeda singkat anak lalu ajak kembali mencoba dengan suasana yang segar.'],
                'kid_highlight' => 'Kamu pandai istirahat sebentar agar pikiran kembali segar sebelum mencoba lagi!',
            ],
            'EMOTION_EXPRESSION:share_verbally' => [
                'summary' => "Berdasarkan jawaban saat ini, {$name} cenderung nyaman mengungkapkan perasaannya dengan bercerita kepada orang yang dipercaya.",
                'comfort' => ['Pendengar yang hangat, sabar, dan tidak langsung memotong cerita anak.'],
                'tips' => ['Luangkan waktu khusus 10–15 menit sehari untuk mendengarkan cerita anak tanpa gangguan gawai.'],
                'kid_highlight' => 'Kamu nyaman berbagi cerita tentang perasaanmu kepada orang yang kamu percaya.',
            ],
            'EMOTION_EXPRESSION:express_creatively' => [
                'summary' => "{$name} tampak lebih mudah mengungkapkan perasaan melalui kegiatan kreatif seperti menggambar, menulis, atau menunjukkan karya.",
                'comfort' => ['Ketersediaan kertas gambar, buku catatan, atau media ekspresi sederhana di rumah.'],
                'tips' => ['Sediakan buku gambar/jurnal santai dan ajak berdiskusi lembut tentang karya yang anak buat.'],
                'kid_highlight' => 'Kamu bisa menyampaikan cerita dan perasaanmu lewat gambar, tulisan, atau karya seru!',
            ],
            'EMOTION_EXPRESSION:calm_down_first' => [
                'summary' => "{$name} cenderung membutuhkan waktu tenang sejenak untuk menata perasaannya sebelum siap bercerita.",
                'comfort' => ['Ruang tenang tanpa desakan untuk langsung menjelaskan saat sedang lelah atau kesal.'],
                'tips' => ['Beri anak jeda menenangkan diri terlebih dahulu, lalu sampaikan bahwa orang tua siap mendengar kapan pun ia siap.'],
                'kid_highlight' => 'Kamu tahu cara memberi waktu tenang untuk dirimu sendiri sampai hatimu terasa nyaman lagi.',
            ],
            default => [
                'summary' => "{$name} terlihat merasa lebih tenang dan didukung ketika ditemani orang terdekat saat menghadapi situasi sulit atau senang.",
                'comfort' => ['Kehadiran hangat, pelukan, atau kegiatan santai bersama orang tua tanpa banyak tuntutan.'],
                'tips' => ['Hadir menemani anak dengan sikap tenang dan hangat sebelum masuk ke pembahasan solusi.'],
                'kid_highlight' => 'Kebersamaan hangat dengan keluarga membuatmu merasa nyaman dan bersemangat!',
            ],
        };
    }
}
