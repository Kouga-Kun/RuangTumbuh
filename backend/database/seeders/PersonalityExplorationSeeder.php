<?php

namespace Database\Seeders;

use App\Models\PersonalityDimension;
use App\Models\PersonalityQuestion;
use App\Models\PersonalityQuestionOption;
use App\Models\User;
use Illuminate\Database\Seeder;

class PersonalityExplorationSeeder extends Seeder
{
    public function run(): void
    {
        $adminId = User::where('role', User::ROLE_ADMIN)->value('id');
        $dims = $this->seedDimensions();
        $this->seedQuestions($dims, $adminId);
    }

    private function seedDimensions(): array
    {
        $rows = [
            [
                'code' => PersonalityDimension::CODE_SOCIAL,
                'name' => 'Preferensi Interaksi Sosial',
                'kid_label' => 'Cara Bermain & Berteman',
                'description' => 'Memahami situasi interaksi sosial yang terasa nyaman bagi anak — sendiri, kelompok kecil, kelompok besar, atau bergantung situasi.',
                'parent_note' => 'Preferensi kelompok kecil atau waktu sendiri tidak sama dengan rasa malu, kecemasan sosial, ataupun ketidakmampuan bersosialisasi.',
                'non_diagnostic_note' => 'Dimensi ini menggambarkan kenyamanan situasi interaksi saat ini, bukan diagnosis tipe kepribadian permanen.',
                'icon_key' => 'diversity_3',
                'color_hex' => '#2563EB',
                'sort_order' => 1,
            ],
            [
                'code' => PersonalityDimension::CODE_NEW_SITUATIONS,
                'name' => 'Cara Menghadapi Situasi Baru',
                'kid_label' => 'Saat Bertemu Hal Baru',
                'description' => 'Memahami bagaimana anak merespons tempat, kegiatan, atau pengalaman yang belum pernah dikenalnya.',
                'parent_note' => 'Mengamati terlebih dahulu, bertanya, meminta ditemani, maupun langsung mencoba sama-sama merupakan strategi adaptasi yang wajar.',
                'non_diagnostic_note' => 'Respons anak terhadap situasi baru dapat berubah seiring rasa aman, pengalaman, dan bertambahnya usia.',
                'icon_key' => 'explore',
                'color_hex' => '#0D9488',
                'sort_order' => 2,
            ],
            [
                'code' => PersonalityDimension::CODE_ACTIVITY_ENERGY,
                'name' => 'Preferensi Aktivitas dan Energi',
                'kid_label' => 'Kegiatan yang Bikin Nyaman',
                'description' => 'Memahami jenis aktivitas yang sering terasa menyenangkan dan nyaman bagi anak — tenang, aktif bergerak, praktik langsung, atau campuran.',
                'parent_note' => 'Aktivitas tenang tidak lebih pasif nilainya dibanding aktivitas bergerak; keduanya memberi manfaat perkembangan berbeda.',
                'non_diagnostic_note' => 'Pilihan aktivitas dipengaruhi pula oleh tingkat kelelahan, suasana hati, serta lingkungan saat itu.',
                'icon_key' => 'palette',
                'color_hex' => '#9333EA',
                'sort_order' => 3,
            ],
            [
                'code' => PersonalityDimension::CODE_INDEPENDENCE,
                'name' => 'Kemandirian dan Kerja Sama',
                'kid_label' => 'Belajar Mandiri & Bersama',
                'description' => 'Memahami cara anak menjalankan aktivitas secara mandiri maupun berkolaborasi bersama teman atau keluarga.',
                'parent_note' => 'Anak yang suka bekerja mandiri tetap dapat berkolaborasi, dan anak yang senang berkelompok juga dapat melatih kemandirian.',
                'non_diagnostic_note' => 'Preferensi ini menggambarkan kebiasaan belajar saat ini, bukan batas kemampuan kerja sama anak.',
                'icon_key' => 'handyman',
                'color_hex' => '#D97706',
                'sort_order' => 4,
            ],
            [
                'code' => PersonalityDimension::CODE_CHALLENGE,
                'name' => 'Respons terhadap Tantangan dan Proses Penyelesaian Masalah',
                'kid_label' => 'Saat Menemui Tantangan',
                'description' => 'Memahami cara anak menghadapi kesulitan, mengambil jeda, meminta petunjuk, dan melanjutkan kegiatan.',
                'parent_note' => 'Meminta petunjuk atau mengambil jeda singkat merupakan langkah regulasi yang sehat dalam proses belajar.',
                'non_diagnostic_note' => 'Bukan penilaian kecerdasan atau ketangguhan permanen; strategi anak berkembang lewat pendampingan.',
                'icon_key' => 'extension',
                'color_hex' => '#EA580C',
                'sort_order' => 5,
            ],
            [
                'code' => PersonalityDimension::CODE_EMOTION,
                'name' => 'Ekspresi Perasaan dan Kebutuhan Dukungan',
                'kid_label' => 'Cara Menyampaikan Perasaan',
                'description' => 'Memahami cara anak mengungkapkan perasaan dan mencari dukungan ketika menghadapi situasi senang maupun kurang nyaman.',
                'parent_note' => 'Setiap anak punya cara berbeda untuk merasa tenang dan didengar — lewat bercerita, menggambar, waktu tenang, atau ditemani.',
                'non_diagnostic_note' => 'Dimensi ini BUKAN alat untuk mendeteksi atau mendiagnosis gangguan emosional maupun kesehatan mental.',
                'icon_key' => 'favorite',
                'color_hex' => '#059669',
                'sort_order' => 6,
            ],
        ];

        $map = [];
        foreach ($rows as $row) {
            $dim = PersonalityDimension::updateOrCreate(
                ['code' => $row['code']],
                array_merge($row, ['is_active' => true])
            );
            $map[$dim->code] = $dim;
        }

        return $map;
    }

    private function seedQuestions(array $dims, ?int $adminId): void
    {
        $all = array_merge(
            $this->grade12Questions(),
            $this->grade34Questions(),
            $this->grade56Questions(),
        );

        foreach ($all as $idx => $q) {
            $dim = $dims[$q['dim']];
            $question = PersonalityQuestion::updateOrCreate(
                ['code' => $q['code']],
                [
                    'dimension_id' => $dim->id,
                    'grade_band' => $q['band'],
                    'prompt_text' => $q['prompt'],
                    'context_story' => $q['story'] ?? null,
                    'illustration_key' => $q['icon'] ?? $dim->icon_key,
                    'audio_transcript' => trim((! empty($q['story']) ? $q['story'].' ' : '').$q['prompt']),
                    'sort_order' => $q['order'] ?? ($idx + 1),
                    'is_active' => true,
                    'created_by' => $adminId,
                ]
            );

            $labels = ['A', 'B', 'C', 'D'];
            foreach ($q['options'] as $optIdx => $opt) {
                $label = $labels[$optIdx];
                PersonalityQuestionOption::updateOrCreate(
                    ['question_id' => $question->id, 'option_label' => $label],
                    [
                        'option_text' => $opt[0],
                        'tendency_code' => $opt[1],
                        'tendency_label' => PersonalityDimension::tendencyLabelFor($q['dim'], $opt[1]),
                        'behavior_summary' => $opt[2],
                        'social_spectrum_signal' => $opt[3] ?? null,
                        'illustration_key' => $opt[4] ?? null,
                        'sort_order' => $optIdx + 1,
                    ]
                );
            }
        }
    }

    /**
     * 12 pertanyaan khusus Kelas 1–2 SD (kalimat sangat sederhana, situasi sehari-hari, 2 per dimensi).
     * Option tuple: [text, tendency_code, behavior_summary, social_spectrum_signal|null, icon|null]
     */
    private function grade12Questions(): array
    {
        $S = PersonalityDimension::CODE_SOCIAL;
        $N = PersonalityDimension::CODE_NEW_SITUATIONS;
        $A = PersonalityDimension::CODE_ACTIVITY_ENERGY;
        $I = PersonalityDimension::CODE_INDEPENDENCE;
        $C = PersonalityDimension::CODE_CHALLENGE;
        $E = PersonalityDimension::CODE_EMOTION;

        return [
            [
                'code' => 'PERS_12_SOC_1', 'band' => '1-2', 'dim' => $S, 'order' => 1, 'icon' => 'diversity_3',
                'prompt' => 'Saat jam istirahat di sekolah, kamu biasanya paling senang bermain dengan siapa?',
                'options' => [
                    ['Bermain sendiri dulu sambil menggambar atau melihat buku.', 'quiet_solo', 'Memilih waktu bermain tenang secara mandiri saat istirahat.', 'introvert_leaning'],
                    ['Bermain bersama satu atau dua teman dekat saja.', 'small_group', 'Lebih nyaman berinteraksi bersama satu hingga dua teman dekat.', 'introvert_leaning'],
                    ['Bermain ramai-ramai bersama banyak teman di halaman.', 'social_group', 'Menikmati permainan bersama banyak teman di area ramai.', 'extrovert_leaning'],
                    ['Kadang sendiri, kadang ikut teman, tergantung permainannya.', 'situational_social', 'Pilihan teman bermain berubah sesuai jenis permainan saat itu.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_12_SOC_2', 'band' => '1-2', 'dim' => $S, 'order' => 2, 'icon' => 'diversity_3',
                'prompt' => 'Di acara ulang tahun teman yang ramai, hal apa yang paling kamu suka?',
                'options' => [
                    ['Duduk di tempat yang agak tenang sambil melihat suasana.', 'quiet_solo', 'Menyukai sudut yang lebih tenang ketika acara terasa ramai.', 'introvert_leaning'],
                    ['Mengobrol dan bermain dekat satu teman yang sudah dikenal.', 'small_group', 'Merasa nyaman saat bersama teman yang sudah dikenal akrab.', 'introvert_leaning'],
                    ['Ikut bernyanyi, menyapa banyak teman, dan bermain bersama.', 'social_group', 'Antusias menyapa dan bergabung pada suasana perayaan yang ramai.', 'extrovert_leaning'],
                    ['Bergabung sebentar lalu istirahat tenang kalau sudah capek.', 'situational_social', 'Menikmati suasana ramai sekaligus mengambil jeda saat diperlukan.', 'balanced'],
                ],
            ],
            [
                'code' => 'PERS_12_NEW_1', 'band' => '1-2', 'dim' => $N, 'order' => 3, 'icon' => 'explore',
                'prompt' => 'Ketika bermain di tempat baru, apa yang biasanya ingin kamu lakukan?',
                'options' => [
                    ['Melihat-lihat tempatnya terlebih dahulu sebelum main.', 'observe_first', 'Mengamati lingkungan baru terlebih dahulu sebelum ikut bermain.', null],
                    ['Langsung mencoba permainan yang kelihatan seru.', 'try_directly', 'Bersemangat langsung mencoba permainan baru yang menarik perhatian.', null],
                    ['Bertanya dulu kepada orang tua tentang cara mainnya.', 'ask_first', 'Mencari penjelasan singkat sebelum mulai mencoba hal baru.', null],
                    ['Meminta ditemani orang tua atau teman di awal bermain.', 'need_companion', 'Merasa lebih aman bila ditemani terlebih dahulu di tempat baru.', null],
                ],
            ],
            [
                'code' => 'PERS_12_NEW_2', 'band' => '1-2', 'dim' => $N, 'order' => 4, 'icon' => 'explore',
                'prompt' => 'Saat bertemu teman baru di taman, apa yang biasa kamu lakukan?',
                'options' => [
                    ['Tersenyum dan melihat dulu permainan apa yang ia mainkan.', 'observe_first', 'Mengamati permainan teman baru sebelum memulai percakapan.', null],
                    ['Langsung menyapa dan mengajaknya bermain bersama.', 'try_directly', 'Cepat berinisiatif menyapa saat bertemu teman baru.', null],
                    ['Menanyakan namanya atau nama mainan yang ia bawa.', 'ask_first', 'Memulai perkenalan lewat pertanyaan ringan tentang aktivitas.', null],
                    ['Menunggu dikenalkan oleh ibu, ayah, atau teman lain dulu.', 'need_companion', 'Nyaman dibantu perkenalan awal oleh orang yang sudah dikenal.', null],
                ],
            ],
            [
                'code' => 'PERS_12_ENE_1', 'band' => '1-2', 'dim' => $A, 'order' => 5, 'icon' => 'palette',
                'prompt' => 'Di hari libur di rumah, kegiatan mana yang paling membuatmu senang?',
                'options' => [
                    ['Mewarnai, menggambar, atau melihat buku cerita dengan tenang.', 'calm_focused', 'Menikmati kegiatan tenang seperti mewarnai atau membaca buku.', 'introvert_leaning'],
                    ['Lari-lari kecil, bermain bola, atau menari bersama.', 'active_movement', 'Menyukai aktivitas yang banyak melibatkan gerak tubuh aktif.', 'extrovert_leaning'],
                    ['Menyusun balok, bermain plastisin, atau menyiram tanaman.', 'hands_on_explore', 'Tertarik pada kegiatan eksplorasi langsung dengan tangan.', 'balanced'],
                    ['Bermain aktif sebentar, lalu istirahat sambil menggambar.', 'balanced_energy', 'Menikmati perpaduan antara aktivitas bergerak dan tenang.', 'balanced'],
                ],
            ],
            [
                'code' => 'PERS_12_ENE_2', 'band' => '1-2', 'dim' => $A, 'order' => 6, 'icon' => 'palette',
                'prompt' => 'Setelah pulang sekolah, kamu biasanya ingin melakukan apa?',
                'options' => [
                    ['Main sendiri di kamar atau sudut rumah yang tenang dulu.', 'calm_focused', 'Membutuhkan waktu tenang sepulang sekolah untuk memulihkan energi.', 'introvert_leaning'],
                    ['Langsung bercerita seru dan bermain bersama keluarga atau tetangga.', 'active_movement', 'Tetap bersemangat bercerita dan berinteraksi sepulang sekolah.', 'extrovert_leaning'],
                    ['Membuat prakarya kecil atau bermain mainan rakitan.', 'hands_on_explore', 'Senang mengisi waktu dengan kegiatan merakit atau mencoba benda.', 'balanced'],
                    ['Tergantung harinya — kalau lelah ingin tenang, kalau segar ingin main ramai.', 'balanced_energy', 'Kebutuhan aktivitas tenang atau ramai menyesuaikan kondisi lelah.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_12_IND_1', 'band' => '1-2', 'dim' => $I, 'order' => 7, 'icon' => 'handyman',
                'prompt' => 'Saat merapikan mainan di rumah, cara mana yang paling kamu suka?',
                'options' => [
                    ['Membereskannya sendiri sesuai caraku.', 'self_initiated', 'Senang memulai dan menata barang secara mandiri.', 'introvert_leaning'],
                    ['Membereskan bersama sambil mengobrol dan bercanda.', 'collaborative', 'Lebih bersemangat saat membereskan bersama-sama.', 'extrovert_leaning'],
                    ['Bagi tugas: aku masukkan balok, orang tua atau kakak rapikan buku.', 'share_tasks', 'Nyaman berbagi bagian tugas secara jelas bersama keluarga.', 'balanced'],
                    ['Kadang ingin sendiri, kadang senang dibantu kalau mainannya banyak.', 'guided_flexible', 'Fleksibel antara mandiri dan dibantu sesuai banyaknya pekerjaan.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_12_IND_2', 'band' => '1-2', 'dim' => $I, 'order' => 8, 'icon' => 'handyman',
                'prompt' => 'Saat membuat gambar atau kerajinan kertas, kamu lebih suka bagaimana?',
                'options' => [
                    ['Mengerjakan karyaku sendiri dari awal sampai selesai.', 'self_initiated', 'Fokus menikmati proses berkarya sendiri tanpa banyak gangguan.', 'introvert_leaning'],
                    ['Membuat satu karya besar bareng teman-teman.', 'collaborative', 'Antusias mengerjakan karya kolaboratif bersama teman.', 'extrovert_leaning'],
                    ['Duduk bersebelahan dan saling meminjam krayon atau stiker.', 'share_tasks', 'Nyaman berkarya berdampingan sambil berbagi alat dengan teman.', 'balanced'],
                    ['Tergantung tugasnya, kalau sulit senang ditemani.', 'guided_flexible', 'Menyesuaikan pilihan mandiri atau bersama sesuai tingkat tugas.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_12_CHG_1', 'band' => '1-2', 'dim' => $C, 'order' => 9, 'icon' => 'extension',
                'prompt' => 'Kalau keping puzzle yang kamu pasang belum cocok, apa yang biasa kamu lakukan?',
                'options' => [
                    ['Memutar dan mencoba keping lain sendiri sampai pas.', 'try_alternatives', 'Mencoba beberapa alternatif secara mandiri saat menemui kesulitan.', null],
                    ['Meminta petunjuk dari ibu, ayah, atau guru.', 'ask_guidance', 'Nyaman meminta bantuan atau arahan ketika keping belum cocok.', null],
                    ['Merapikan bagian pinggir dulu satu per satu.', 'break_into_steps', 'Memulai dari bagian yang lebih mudah dan bertahap.', null],
                    ['Berhenti sebentar untuk minum atau tarik napas, lalu coba lagi.', 'take_short_pause', 'Mengambil jeda singkat untuk menenangkan diri lalu melanjutkan.', null],
                ],
            ],
            [
                'code' => 'PERS_12_CHG_2', 'band' => '1-2', 'dim' => $C, 'order' => 10, 'icon' => 'extension',
                'prompt' => 'Jika menara balok yang kamu susun tiba-tiba jatuh, kamu biasanya bagaimana?',
                'options' => [
                    ['Langsung mencoba menyusun bentuk baru supaya lebih kuat.', 'try_alternatives', 'Mencoba cara susun berbeda ketika hasil sebelumnya terjatuh.', null],
                    ['Mengajak orang tua atau teman ikut membantu menyusun.', 'ask_guidance', 'Senang meminta dukungan saat membangun kembali bersama.', null],
                    ['Menyusun perlahan mulai dari dua balok paling bawah dulu.', 'break_into_steps', 'Menyelesaikan ulang secara bertahap dari dasar.', null],
                    ['Istirahat sebentar dulu sampai merasa siap menyusun lagi.', 'take_short_pause', 'Membutuhkan waktu jeda sejenak sebelum mencoba kembali.', null],
                ],
            ],
            [
                'code' => 'PERS_12_EMO_1', 'band' => '1-2', 'dim' => $E, 'order' => 11, 'icon' => 'favorite',
                'prompt' => 'Saat kamu merasa sedih atau kesal, apa yang paling membantumu merasa lebih baik?',
                'options' => [
                    ['Menceritakan perasaanku ke ibu, ayah, atau orang yang dipercaya.', 'share_verbally', 'Merasa lega saat menceritakan perasaannya secara lisan.', null],
                    ['Menggambar atau mewarnai sesuai perasaanku.', 'express_creatively', 'Lebih mudah mengekspresikan perasaan melalui gambar atau karya.', null],
                    ['Duduk tenang sebentar di tempat nyaman sampai tenang lagi.', 'calm_down_first', 'Membutuhkan waktu tenang sejenak sebelum berbicara.', null],
                    ['Memeluk atau meminta ditemani dulu tanpa banyak bicara.', 'seek_presence', 'Merasa nyaman dengan kehadiran dan pelukan orang terdekat.', null],
                ],
            ],
            [
                'code' => 'PERS_12_EMO_2', 'band' => '1-2', 'dim' => $E, 'order' => 12, 'icon' => 'favorite',
                'prompt' => 'Ketika kamu sangat senang karena berhasil melakukan sesuatu, bagaimana caramu menunjukkannya?',
                'options' => [
                    ['Langsung bercerita panjang ke keluarga di rumah.', 'share_verbally', 'Antusias membagikan kabar gembira lewat cerita lisan.', null],
                    ['Menunjukkan hasil gambar, tulisan, atau karyaku dengan bangga.', 'express_creatively', 'Menunjukkan rasa senang melalui karya yang berhasil dibuat.', null],
                    ['Tersenyum puas sambil menikmati keberhasilanku dengan tenang.', 'calm_down_first', 'Mengekspresikan rasa bangga dengan cara yang tenang.', null],
                    ['Mengajak orang terdekat merayakan atau tos bersama.', 'seek_presence', 'Senang berbagi momen gembira lewat kebersamaan hangat.', null],
                ],
            ],
        ];
    }

    /**
     * 12 pertanyaan khusus Kelas 3–4 SD (cerita pendek & situasi sehari-hari, 2 per dimensi).
     */
    private function grade34Questions(): array
    {
        $S = PersonalityDimension::CODE_SOCIAL;
        $N = PersonalityDimension::CODE_NEW_SITUATIONS;
        $A = PersonalityDimension::CODE_ACTIVITY_ENERGY;
        $I = PersonalityDimension::CODE_INDEPENDENCE;
        $C = PersonalityDimension::CODE_CHALLENGE;
        $E = PersonalityDimension::CODE_EMOTION;

        return [
            [
                'code' => 'PERS_34_SOC_1', 'band' => '3-4', 'dim' => $S, 'order' => 1, 'icon' => 'diversity_3',
                'story' => 'Hari ini sekolah mengadakan waktu bebas 30 menit di aula dan perpustakaan.',
                'prompt' => 'Pilihan suasana mana yang paling terasa nyaman untukmu?',
                'options' => [
                    ['Membaca buku atau menggambar sendiri di sudut perpustakaan yang tenang.', 'quiet_solo', 'Memilih suasana perpustakaan yang tenang untuk beraktivitas sendiri.', 'introvert_leaning'],
                    ['Bermain tebak-tebakan atau kartu bersama 1–2 teman akrab.', 'small_group', 'Menikmati interaksi hangat bersama satu hingga dua teman dekat.', 'introvert_leaning'],
                    ['Bergabung dalam permainan kelompok besar di aula yang ramai.', 'social_group', 'Bersemangat mengikuti permainan bersama banyak teman sekaligus.', 'extrovert_leaning'],
                    ['Bisa keduanya — tergantung siapa teman yang ikut dan suasana hatiku.', 'situational_social', 'Kenyamanan sosial menyesuaikan konteks teman dan suasana hati.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_34_SOC_2', 'band' => '3-4', 'dim' => $S, 'order' => 2, 'icon' => 'diversity_3',
                'story' => 'Di kelas sedang ada diskusi tentang topik hobi dan hewan favorit.',
                'prompt' => 'Biasanya bagaimana caramu ikut dalam obrolan tersebut?',
                'options' => [
                    ['Mendengarkan dulu dan memikirkan jawabanku sebelum menulis atau berbicara.', 'quiet_solo', 'Cenderung memikirkan gagasan terlebih dahulu sebelum menyampaikannya.', 'introvert_leaning'],
                    ['Lebih nyaman bercerita dulu ke teman sebangku atau kelompok kecil.', 'small_group', 'Lebih leluasa berbagi gagasan dalam kelompok kecil.', 'introvert_leaning'],
                    ['Senang langsung angkat tangan dan bercerita di depan banyak teman.', 'social_group', 'Antusias mengungkapkan ide langsung lewat percakapan kelas.', 'extrovert_leaning'],
                    ['Aktif bicara kalau topiknya kusukai, lebih banyak menyimak kalau baru tahu.', 'situational_social', 'Keaktifan berbicara sangat bergantung pada minat terhadap topik.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_34_NEW_1', 'band' => '3-4', 'dim' => $N, 'order' => 3, 'icon' => 'explore',
                'story' => 'Guru mengajakmu mengikuti kegiatan kelompok atau ekstrakurikuler yang belum pernah kamu ikuti.',
                'prompt' => 'Apa yang biasanya pertama kali kamu lakukan?',
                'options' => [
                    ['Mengamati cara kegiatannya berjalan terlebih dahulu.', 'observe_first', 'Mengamati alur kegiatan baru agar merasa paham sebelum bergabung.', null],
                    ['Langsung ikut mencoba di putaran pertama.', 'try_directly', 'Berani langsung ikut mencoba pengalaman kelompok yang baru.', null],
                    ['Bertanya kepada guru atau kakak pembina tentang aturannya.', 'ask_first', 'Menanyakan aturan dan detail kegiatan sebelum memulai.', null],
                    ['Mengajak satu teman yang kukenal agar bisa mengikuti bersama.', 'need_companion', 'Merasa lebih nyaman memulai kegiatan baru bersama teman.', null],
                ],
            ],
            [
                'code' => 'PERS_34_NEW_2', 'band' => '3-4', 'dim' => $N, 'order' => 4, 'icon' => 'explore',
                'story' => 'Keluargamu mendapat papan permainan (board game) baru yang belum pernah dimainkan.',
                'prompt' => 'Bagaimana caramu mengenal permainan itu?',
                'options' => [
                    ['Melihat anggota keluarga lain mencoba satu giliran dulu.', 'observe_first', 'Belajar aturan baru dengan memperhatikan contoh terlebih dahulu.', null],
                    ['Langsung melempar dadu dan belajar sambil bermain.', 'try_directly', 'Nyaman langsung bereksperimen sambil menjalankan permainan.', null],
                    ['Membaca buku petunjuk dan menanyakan aturan yang belum jelas.', 'ask_first', 'Memastikan pemahaman aturan lewat petunjuk dan pertanyaan.', null],
                    ['Main berpasangan dulu dengan ibu/ayah sebelum main sendiri.', 'need_companion', 'Lebih tenang memulai dengan pendampingan di babak awal.', null],
                ],
            ],
            [
                'code' => 'PERS_34_ENE_1', 'band' => '3-4', 'dim' => $A, 'order' => 5, 'icon' => 'palette',
                'story' => 'Akhir pekan ini kamu boleh memilih satu kegiatan seru selama satu jam.',
                'prompt' => 'Kegiatan mana yang paling menarik perhatianmu?',
                'options' => [
                    ['Menulis cerita pendek, membuat komik, atau membaca buku di tempat tenang.', 'calm_focused', 'Tertarik pada kegiatan tenang yang membutuhkan fokus kreatif.', 'introvert_leaning'],
                    ['Bersepeda, bermain tangkap bola, atau permainan gerak bersama teman.', 'active_movement', 'Berenergi saat mengikuti aktivitas fisik aktif bersama orang lain.', 'extrovert_leaning'],
                    ['Melakukan eksperimen dapur sederhana atau membuat miniatur dari kardus.', 'hands_on_explore', 'Menyukai eksplorasi langsung dan percobaan praktis.', 'balanced'],
                    ['Bergabung main gerak dulu, lalu melanjutkan membaca atau menggambar.', 'balanced_energy', 'Menyukai keseimbangan aktivitas aktif dan waktu tenang.', 'balanced'],
                ],
            ],
            [
                'code' => 'PERS_34_ENE_2', 'band' => '3-4', 'dim' => $A, 'order' => 6, 'icon' => 'palette',
                'story' => 'Kamu baru saja selesai mengikuti acara lomba atau karya wisata sekolah yang ramai sepanjang pagi.',
                'prompt' => 'Apa yang paling kamu butuhkan sesampainya di rumah?',
                'options' => [
                    ['Waktu tenang sendiri untuk istirahat, membaca, atau bermain tanpa ramai.', 'calm_focused', 'Membutuhkan waktu tenang setelah kegiatan sosial yang panjang.', 'introvert_leaning'],
                    ['Segera mengobrol seru atau bermain lagi bersama keluarga/teman.', 'active_movement', 'Tetap berenergi untuk bercerita dan berinteraksi setelah acara ramai.', 'extrovert_leaning'],
                    ['Melihat ulang foto/oleh-oleh dan membuat catatan atau gambar tentang acaranya.', 'hands_on_explore', 'Memproses pengalaman lewat aktivitas kreatif langsung.', 'balanced'],
                    ['Bercerita singkat dulu, baru setelah itu beristirahat dengan tenang.', 'balanced_energy', 'Memadukan berbagi cerita singkat dengan waktu istirahat pribadi.', 'balanced'],
                ],
            ],
            [
                'code' => 'PERS_34_IND_1', 'band' => '3-4', 'dim' => $I, 'order' => 7, 'icon' => 'handyman',
                'story' => 'Guru memberi tugas membuat poster menjaga kebersihan kelas.',
                'prompt' => 'Cara kerja seperti apa yang terasa paling pas untukmu?',
                'options' => [
                    ['Mengerjakan posterku sendiri agar bebas mengatur ide dan warna.', 'self_initiated', 'Nyaman mengatur gagasan dan langkah kerja secara mandiri.', 'introvert_leaning'],
                    ['Mengerjakan beramai-ramai supaya bisa saling tukar ide sambil mengobrol.', 'collaborative', 'Menikmati diskusi ramai dan kerja sama tim sejak awal.', 'extrovert_leaning'],
                    ['Bekerja berdua atau bertiga dengan pembagian tugas yang jelas (menggambar, menulis, mewarnai).', 'share_tasks', 'Efektif bekerja sama bila peran tiap anggota jelas.', 'balanced'],
                    ['Tergantung tugasnya — kadang seru sendiri, kadang lebih cepat bersama.', 'guided_flexible', 'Pilihan mandiri atau kelompok menyesuaikan jenis tugas.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_34_IND_2', 'band' => '3-4', 'dim' => $I, 'order' => 8, 'icon' => 'handyman',
                'story' => 'Kamu sedang menata ulang rak buku dan meja belajarmu di rumah.',
                'prompt' => 'Bagaimana biasanya kamu melakukannya?',
                'options' => [
                    ['Menata sendiri dulu, lalu memanggil orang tua untuk melihat hasilnya.', 'self_initiated', 'Berinisiatif menyelesaikan penataan secara mandiri.', 'introvert_leaning'],
                    ['Mengajak ibu, ayah, atau saudara menata bersama dari awal sampai selesai.', 'collaborative', 'Lebih senang mengerjakan aktivitas rumah bersama keluarga.', 'extrovert_leaning'],
                    ['Meminta saran singkat di awal, lalu melanjutkan bagianku sendiri.', 'share_tasks', 'Nyaman menerima arahan awal lalu melanjutkannya mandiri.', 'balanced'],
                    ['Bila barangnya sedikit kukerjakan sendiri, bila banyak aku minta bantuan.', 'guided_flexible', 'Memutuskan mandiri atau bekerja sama melihat beban tugas.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_34_CHG_1', 'band' => '3-4', 'dim' => $C, 'order' => 9, 'icon' => 'extension',
                'story' => 'Saat mengerjakan soal cerita matematika atau teka-teki, kamu menemui satu nomor yang membingungkan.',
                'prompt' => 'Langkah mana yang paling sering kamu pilih?',
                'options' => [
                    ['Mencoba coret-coret beberapa cara berbeda sampai menemukan jalan keluar.', 'try_alternatives', 'Aktif mencoba beberapa strategi berbeda saat menghadapi soal sulit.', null],
                    ['Bertanya kepada guru, orang tua, atau teman untuk mendapat petunjuk.', 'ask_guidance', 'Terbuka meminta petunjuk awal ketika menemui kebuntuan.', null],
                    ['Membaca ulang pelan-pelan dan mencatat apa yang diketahui dulu.', 'break_into_steps', 'Memecah soal menjadi bagian kecil agar lebih mudah dipahami.', null],
                    ['Melewati sebentar untuk istirahat/kerjakan nomor lain, lalu kembali lagi.', 'take_short_pause', 'Mengambil jeda atau berpindah sejenak sebelum mencoba kembali.', null],
                ],
            ],
            [
                'code' => 'PERS_34_CHG_2', 'band' => '3-4', 'dim' => $C, 'order' => 10, 'icon' => 'extension',
                'story' => 'Kamu membuat jembatan mini dari kertas, tetapi saat diuji jembatan itu melengkung.',
                'prompt' => 'Apa yang biasanya kamu lakukan berikutnya?',
                'options' => [
                    ['Mengubah lipatan kertas dan mengujinya lagi dengan ide baru.', 'try_alternatives', 'Memodifikasi desain secara mandiri setelah percobaan gagal.', null],
                    ['Berdiskusi dengan orang tua atau teman untuk mencari saran perbaikan.', 'ask_guidance', 'Mencari masukan untuk memperbaiki hasil percobaan.', null],
                    ['Memeriksa satu per satu bagian penyangga kiri, tengah, dan kanan.', 'break_into_steps', 'Mengecek sumber masalah secara runtut per bagian.', null],
                    ['Menarik napas dan beristirahat sebentar agar tidak kesal sebelum mencoba lagi.', 'take_short_pause', 'Mengelola rasa kurang puas dengan jeda singkat sebelum mengulang.', null],
                ],
            ],
            [
                'code' => 'PERS_34_EMO_1', 'band' => '3-4', 'dim' => $E, 'order' => 11, 'icon' => 'favorite',
                'story' => 'Hari ini terjadi hal di sekolah yang membuat hatimu kurang nyaman atau kecewa.',
                'prompt' => 'Cara mana yang paling terasa nyaman untukmu saat di rumah?',
                'options' => [
                    ['Langsung bercerita kepada ibu, ayah, atau orang yang kupercaya.', 'share_verbally', 'Nyaman meluapkan perasaan dengan bercerita langsung.', null],
                    ['Menggambar, menulis catatan kecil, atau membuat komik tentang perasaanku.', 'express_creatively', 'Menyalurkan emosi lewat media tulisan atau gambar.', null],
                    ['Menenangkan diri sendiri dulu beberapa saat, baru bercerita kalau sudah siap.', 'calm_down_first', 'Perlu jeda tenang pribadi sebelum membuka percakapan.', null],
                    ['Duduk dekat orang tua sambil ditemani melakukan kegiatan santai.', 'seek_presence', 'Merasa didukung lewat kehadiran hangat orang tua.', null],
                ],
            ],
            [
                'code' => 'PERS_34_EMO_2', 'band' => '3-4', 'dim' => $E, 'order' => 12, 'icon' => 'favorite',
                'story' => 'Besok kamu harus tampil membacakan puisi atau cerita di kelas dan kamu merasa sedikit gugup.',
                'prompt' => 'Dukungan apa yang biasanya paling kamu inginkan?',
                'options' => [
                    ['Mengobrol tentang rasa gugupku dan latihan bercerita di depan keluarga.', 'share_verbally', 'Mengurangi rasa gugup lewat dialog terbuka dan latihan bersama.', null],
                    ['Menulis catatan pengingat atau menghias kartu teks buatanku sendiri.', 'express_creatively', 'Mengelola rasa gugup dengan menyiapkan alat bantu visual/tulisan.', null],
                    ['Berlatih pelan-pelan sendiri dulu di tempat tenang sampai lebih siap.', 'calm_down_first', 'Membangun kesiapan melalui latihan mandiri di suasana tenang.', null],
                    ['Diminta tetap tenang, disemangati, dan ditemani orang tua sebelum berangkat.', 'seek_presence', 'Terbantu oleh dukungan emosional dan kata penyemangat orang terdekat.', null],
                ],
            ],
        ];
    }

    /**
     * 12 pertanyaan khusus Kelas 5–6 SD (skenario reflektif, tetap ramah anak, 2 per dimensi).
     */
    private function grade56Questions(): array
    {
        $S = PersonalityDimension::CODE_SOCIAL;
        $N = PersonalityDimension::CODE_NEW_SITUATIONS;
        $A = PersonalityDimension::CODE_ACTIVITY_ENERGY;
        $I = PersonalityDimension::CODE_INDEPENDENCE;
        $C = PersonalityDimension::CODE_CHALLENGE;
        $E = PersonalityDimension::CODE_EMOTION;

        return [
            [
                'code' => 'PERS_56_SOC_1', 'band' => '5-6', 'dim' => $S, 'order' => 1, 'icon' => 'diversity_3',
                'story' => 'Bayangkan kamu mendapat waktu luang di akhir minggu setelah pekan sekolah yang padat.',
                'prompt' => 'Cara mana yang biasanya paling membuat pikiranmu kembali segar?',
                'options' => [
                    ['Menghabiskan waktu sendiri dengan hobi tenang (membaca, menggambar, mendengarkan musik).', 'quiet_solo', 'Memulihkan energi dengan waktu pribadi dan hobi tenang.', 'introvert_leaning'],
                    ['Mengobrol santai atau bermain bersama satu hingga dua sahabat dekat.', 'small_group', 'Merasa paling nyaman mengisi energi bersama lingkar pertemanan kecil.', 'introvert_leaning'],
                    ['Berkumpul dan berkegiatan seru bersama rombongan teman atau keluarga besar.', 'social_group', 'Merasa bersemangat ketika berinteraksi dalam kelompok sosial yang ramai.', 'extrovert_leaning'],
                    ['Berbeda setiap minggu — kadang butuh sendiri, kadang ingin berkumpul ramai.', 'situational_social', 'Kebutuhan interaksi sosial fleksibel mengikuti kondisi dan situasi.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_56_SOC_2', 'band' => '5-6', 'dim' => $S, 'order' => 2, 'icon' => 'diversity_3',
                'story' => 'Dalam rapat diskusi panitia kecil acara kelas, semua siswa diminta memberi usulan ide.',
                'prompt' => 'Pola mana yang paling sering menggambarkan dirimu?',
                'options' => [
                    ['Menyusun ide dalam pikiran atau catatan dulu, lalu menyampaikan saat sudah matang.', 'quiet_solo', 'Menyukai waktu refleksi sebelum mengutarakan pendapat di forum.', 'introvert_leaning'],
                    ['Lebih nyaman bertukar ide dengan satu-dua teman dulu sebelum diusulkan ke kelas.', 'small_group', 'Lebih leluasa mematangkan gagasan dalam diskusi kelompok kecil.', 'introvert_leaning'],
                    ['Langsung berdiskusi aktif karena ide-ideku sering muncul saat berbicara bersama.', 'social_group', 'Mengembangkan gagasan secara aktif melalui percakapan kelompok.', 'extrovert_leaning'],
                    ['Sangat aktif saat bersama teman yang sudah akrab, lebih banyak mengamati di kelompok baru.', 'situational_social', 'Gaya partisipasi berbeda antara lingkungan akrab dan lingkungan baru.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_56_NEW_1', 'band' => '5-6', 'dim' => $N, 'order' => 3, 'icon' => 'explore',
                'story' => 'Kamu diundang mengikuti lokakarya (workshop) hobi baru yang pesertanya banyak berasal dari sekolah lain.',
                'prompt' => 'Bagaimana biasanya caramu menyesuaikan diri di 15 menit pertama?',
                'options' => [
                    ['Mengamati ruangan, jadwal, dan suasana peserta lain terlebih dahulu.', 'observe_first', 'Mengamati konteks lingkungan baru sebelum aktif berpartisipasi.', null],
                    ['Langsung berkenalan dengan peserta di sekitar dan mencoba bahan yang tersedia.', 'try_directly', 'Cepat berinisiatif menyapa dan mengeksplorasi lingkungan baru.', null],
                    ['Bertanya kepada mentor atau panitia agar tahu tahapan kegiatannya secara jelas.', 'ask_first', 'Mencari kejelasan informasi dan alur kegiatan terlebih dahulu.', null],
                    ['Berharap datang bersama teman atau diantar orang tua sampai suasana terasa nyaman.', 'need_companion', 'Merasa terbantu bila ada pendamping pada tahap awal adaptasi.', null],
                ],
            ],
            [
                'code' => 'PERS_56_NEW_2', 'band' => '5-6', 'dim' => $N, 'order' => 4, 'icon' => 'explore',
                'story' => 'Guru memperkenalkan aplikasi belajar atau cara presentasi baru yang belum pernah dipakai kelasmu.',
                'prompt' => 'Cara belajar awal mana yang paling kamu sukai?',
                'options' => [
                    ['Memperhatikan demonstrasi guru dari awal sampai akhir sebelum menyentuh tombol.', 'observe_first', 'Memahami hal baru dengan mengamati contoh lengkap lebih dahulu.', null],
                    ['Langsung mencoba mengeklik fitur-fiturnya untuk melihat apa yang terjadi.', 'try_directly', 'Belajar cepat melalui percobaan langsung (trial and error).', null],
                    ['Mencatat langkah penting dan bertanya bagian yang belum kupahami.', 'ask_first', 'Mengonfirmasi pemahaman dengan mencatat dan bertanya.', null],
                    ['Mencoba bareng teman sebangku supaya bisa saling mengecek.', 'need_companion', 'Nyaman mencoba alat baru secara berdampingan dengan teman.', null],
                ],
            ],
            [
                'code' => 'PERS_56_ENE_1', 'band' => '5-6', 'dim' => $A, 'order' => 5, 'icon' => 'palette',
                'story' => 'Sekolah membuka empat pilihan stan kegiatan pada acara hari kreativitas.',
                'prompt' => 'Stan mana yang kemungkinan besar paling membuatmu betah?',
                'options' => [
                    ['Stan pojok baca, ilustrasi, atau menulis cerita dengan suasana tenang.', 'calm_focused', 'Betah pada aktivitas reflektif dengan suasana tenang.', 'introvert_leaning'],
                    ['Stan permainan estafet tim, olahraga seru, atau drama panggung interaktif.', 'active_movement', 'Antusias pada kegiatan dinamis penuh gerak dan interaksi.', 'extrovert_leaning'],
                    ['Stan eksperimen sains mini, merakit maket, atau tantangan kerajinan langsung.', 'hands_on_explore', 'Menikmati aktivitas praktik langsung dan eksplorasi proyek.', 'balanced'],
                    ['Mengunjungi stan ramai dulu lalu pindah ke stan tenang agar seimbang.', 'balanced_energy', 'Sengaja menyeimbangkan pengalaman aktif dan suasana tenang.', 'balanced'],
                ],
            ],
            [
                'code' => 'PERS_56_ENE_2', 'band' => '5-6', 'dim' => $A, 'order' => 6, 'icon' => 'palette',
                'story' => 'Saat belajar di rumah untuk menyiapkan tugas presentasi.',
                'prompt' => 'Lingkungan belajar seperti apa yang paling membantumu berkonsentrasi?',
                'options' => [
                    ['Ruangan yang hening tanpa banyak gangguan agar fokus penuh.', 'calm_focused', 'Berkonsentrasi lebih baik di lingkungan belajar yang hening.', 'introvert_leaning'],
                    ['Belajar sambil diskusi suara lantang bersama teman atau keluarga.', 'active_movement', 'Terbantu memahami materi lewat diskusi aktif dan suara.', 'extrovert_leaning'],
                    ['Sambil membuat sketsa, mind-map, atau benda peraga dengan tangan.', 'hands_on_explore', 'Mudah memahami materi melalui visualisasi dan peraga langsung.', 'balanced'],
                    ['Kadang butuh hening saat membaca, lalu senang berdiskusi saat latihan bicara.', 'balanced_energy', 'Menyesuaikan suasana belajar dengan jenis tahap pengerjaan.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_56_IND_1', 'band' => '5-6', 'dim' => $I, 'order' => 7, 'icon' => 'handyman',
                'story' => 'Guru memberi proyek mini penelitian sederhana tentang lingkungan sekitar yang boleh dikerjakan mandiri atau berkelompok.',
                'prompt' => 'Pengaturan kerja mana yang terasa paling nyaman untukmu?',
                'options' => [
                    ['Mengerjakan secara mandiri supaya bisa mengatur ritme dan rencana sendiri.', 'self_initiated', 'Nyaman memegang kendali rencana dan ritme pengerjaan sendiri.', 'introvert_leaning'],
                    ['Berkelompok ramai supaya seru berdiskusi dan mempresentasikan bersama.', 'collaborative', 'Bersemangat menjalankan proyek bersama dalam tim aktif.', 'extrovert_leaning'],
                    ['Berkelompok kecil dengan pembagian peran jelas, lalu menggabungkan hasilnya.', 'share_tasks', 'Menyukai kolaborasi terstruktur dengan pembagian tugas adil.', 'balanced'],
                    ['Menyesuaikan topiknya — proyek bacaan enak sendiri, proyek lapangan enak bersama.', 'guided_flexible', 'Memilih kerja mandiri atau tim berdasarkan karakter proyek.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_56_IND_2', 'band' => '5-6', 'dim' => $I, 'order' => 8, 'icon' => 'handyman',
                'story' => 'Di rumah kamu sedang merencanakan satu proyek hobi kecil di akhir pekan.',
                'prompt' => 'Seberapa banyak kamu ingin melibatkan orang lain?',
                'options' => [
                    ['Merancang dan menyelesaikan sendiri, baru meminta pendapat setelah jadi.', 'self_initiated', 'Mandiri dalam merancang dan menuntaskan proyek pribadi.', 'introvert_leaning'],
                    ['Mengajak keluarga atau teman ikut merancang dan mengerjakannya dari awal.', 'collaborative', 'Senang melibatkan orang lain sebagai bagian seru dari proyek.', 'extrovert_leaning'],
                    ['Mengerjakan bagian utama sendiri, tetapi berbagi tugas untuk bagian tertentu.', 'share_tasks', 'Mampu menyeimbangkan peran pribadi dan kerja sama ringan.', 'balanced'],
                    ['Bisa sendiri atau bersama tergantung suasana hari itu.', 'guided_flexible', 'Fleksibel menerima keterlibatan orang lain sesuai situasi.', 'situational'],
                ],
            ],
            [
                'code' => 'PERS_56_CHG_1', 'band' => '5-6', 'dim' => $C, 'order' => 9, 'icon' => 'extension',
                'story' => 'Kamu mendapat tugas proyek sekolah yang terasa cukup menantang dan panjang.',
                'prompt' => 'Cara mana yang biasanya paling nyaman untukmu saat mengerjakannya?',
                'options' => [
                    ['Mencoba beberapa cara pemecahan secara mandiri terlebih dahulu.', 'try_alternatives', 'Mengeksplorasi beberapa alternatif solusi secara mandiri.', null],
                    ['Berdiskusi atau meminta petunjuk awal dari guru, teman, atau orang tua.', 'ask_guidance', 'Memanfaatkan diskusi dan arahan awal saat menghadapi tantangan.', null],
                    ['Membagi proyek menjadi daftar langkah-langkah kecil dan jadwal harian.', 'break_into_steps', 'Mengurai proyek besar menjadi tahapan terukur yang lebih ringan.', null],
                    ['Mengambil jeda sejenak saat pikiran penuh, lalu melanjutkan dengan segar.', 'take_short_pause', 'Mengatur ritme dengan jeda istirahat ketika merasa buntu.', null],
                ],
            ],
            [
                'code' => 'PERS_56_CHG_2', 'band' => '5-6', 'dim' => $C, 'order' => 10, 'icon' => 'extension',
                'story' => 'Hasil latihan atau proyek pertamamu belum sesuai dengan yang kamu harapkan.',
                'prompt' => 'Apa yang biasanya paling membantumu bangkit dan memperbaiki?',
                'options' => [
                    ['Mencari strategi baru dan langsung mencoba revisi sendiri.', 'try_alternatives', 'Responsif mencoba pendekatan berbeda untuk perbaikan.', null],
                    ['Meminta umpan balik spesifik agar tahu bagian mana yang bisa ditingkatkan.', 'ask_guidance', 'Terbuka terhadap masukan konkret sebagai bahan perbaikan.', null],
                    ['Menandai satu atau dua bagian kecil untuk diperbaiki lebih dulu.', 'break_into_steps', 'Memfokuskan perbaikan secara bertahap agar tidak terasa berat.', null],
                    ['Memberi diriku waktu istirahat dulu agar lebih jernih melihat kesalahannya.', 'take_short_pause', 'Menjaga kejernihan pikiran lewat jeda sebelum mengevaluasi.', null],
                ],
            ],
            [
                'code' => 'PERS_56_EMO_1', 'band' => '5-6', 'dim' => $E, 'order' => 11, 'icon' => 'favorite',
                'story' => 'Ketika sedang menghadapi perbedaan pendapat dengan teman atau merasa kewalahan dengan tugas.',
                'prompt' => 'Cara mana yang biasanya paling membantumu mengurai perasaan?',
                'options' => [
                    ['Berbicara terbuka dengan orang tua, guru, atau sahabat yang dipercaya.', 'share_verbally', 'Mengurai perasaan melalui percakapan dengan orang terpercaya.', null],
                    ['Menuliskannya di buku catatan, jurnal, atau menuangkannya lewat gambar/musik.', 'express_creatively', 'Mengekspresikan perasaan melalui tulisan, jurnal, atau seni.', null],
                    ['Menyendiri sebentar di tempat tenang untuk menata pikiran sebelum berbicara.', 'calm_down_first', 'Menenangkan diri dan memproses emosi secara reflektif lebih dulu.', null],
                    ['Meminta ditemani orang terdekat melakukan kegiatan santai hingga hatiku lebih ringan.', 'seek_presence', 'Merasa didukung oleh kehadiran tanpa tekanan dari orang terdekat.', null],
                ],
            ],
            [
                'code' => 'PERS_56_EMO_2', 'band' => '5-6', 'dim' => $E, 'order' => 12, 'icon' => 'favorite',
                'story' => 'Saat orang tua bertanya "Bagaimana perasaanmu hari ini?" setelah hari yang melelahkan.',
                'prompt' => 'Respons mana yang paling sering terasa cocok denganmu?',
                'options' => [
                    ['Senang langsung menceritakan kejadian yang membuatku senang maupun lelah.', 'share_verbally', 'Terbuka membagikan dinamika perasaan harian secara langsung.', null],
                    ['Kadang lebih mudah menunjukkannya lewat pesan singkat, tulisan, atau gambar.', 'express_creatively', 'Merasa lebih tepat menyampaikan perasaan lewat tulisan/visual.', null],
                    ['Menjawab singkat dulu, lalu bercerita lebih banyak setelah istirahat.', 'calm_down_first', 'Lebih siap berbagi cerita setelah mendapatkan jeda istirahat.', null],
                    ['Meminta duduk bersama atau makan camilan dulu supaya suasana lebih santai.', 'seek_presence', 'Nyaman membuka diri saat ditemani dalam suasana santai.', null],
                ],
            ],
        ];
    }
}
