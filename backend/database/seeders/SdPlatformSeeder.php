<?php

namespace Database\Seeders;

use App\Models\Achievement;
use App\Models\InterestCategory;
use App\Models\ParentGuide;
use App\Models\SdActivity;
use App\Models\SdActivityOption;
use App\Models\SdActivityQuestion;
use App\Models\SystemSetting;
use App\Models\User;
use Illuminate\Database\Seeder;

class SdPlatformSeeder extends Seeder
{
    public function run(): void
    {
        $adminId = User::where('role', User::ROLE_ADMIN)->value('id');

        $this->seedSettings($adminId);
        $categories = $this->seedInterestCategories();
        $this->seedActivities($categories, $adminId);
        $this->seedAchievements();
        $this->seedParentGuides($categories, $adminId);
    }

    private function seedSettings(?int $adminId): void
    {
        $settings = [
            'platform_name' => [
                'value' => ['text' => 'RuangTumbuh'],
                'group' => 'general',
                'description' => 'Nama resmi platform RuangTumbuh SD',
            ],
            'support_email' => [
                'value' => ['text' => 'halo@ruangtumbuh.id'],
                'group' => 'general',
                'description' => 'Email dukungan resmi untuk orang tua dan pendamping',
            ],
            'recommendation_disclaimer' => [
                'value' => ['text' => 'Hasil eksplorasi minat, kemampuan, kepribadian, dan rekomendasi kegiatan di RuangTumbuh bersifat edukatif dan suportif untuk membantu orang tua mendampingi perkembangan anak SD kelas 1–6, bukan merupakan diagnosis klinis ataupun penentuan akhir masa depan anak.'],
                'group' => 'recommendations',
                'description' => 'Disclaimer edukatif pada hasil eksplorasi dan rekomendasi RuangTumbuh SD',
            ],
            'allow_parent_registration' => [
                'value' => ['enabled' => true],
                'group' => 'auth',
                'description' => 'Mengizinkan pendaftaran mandiri akun orang tua/wali',
            ],
            'require_parent_pin_for_exit' => [
                'value' => ['enabled' => true],
                'group' => 'child_safety',
                'description' => 'Wajibkan verifikasi PIN Orang Tua saat keluar dari Child Mode',
            ],
            'parent_consent_policy_version' => [
                'value' => ['version' => '1.0'],
                'group' => 'privacy',
                'description' => 'Versi kebijakan persetujuan orang tua & perlindungan data anak',
            ],
        ];

        foreach ($settings as $key => $cfg) {
            SystemSetting::updateOrCreate(
                ['key' => $key],
                [
                    'value' => $cfg['value'],
                    'group' => $cfg['group'],
                    'description' => $cfg['description'],
                    'updated_by' => $adminId,
                ]
            );
        }
    }

    private function seedInterestCategories(): array
    {
        $data = [
            [
                'code' => 'NATURE',
                'name' => 'Alam, Sains & Eksplorasi',
                'kid_label' => 'Penjelajah Alam & Sains',
                'description' => 'Suka mengamati hewan, tumbuhan, benda langit, dan mencoba percobaan sains sederhana.',
                'parent_explanation' => 'Anak menunjukkan rasa ingin tahu tinggi terhadap cara kerja alam, makhluk hidup, dan eksperimen sebab-akibat. Cocok distimulasi dengan kegiatan observasi taman, ensiklopedia sains, dan eksperimen aman di rumah.',
                'icon_key' => 'science',
                'color_hex' => '#0D9488',
                'sort_order' => 1,
            ],
            [
                'code' => 'ART',
                'name' => 'Seni, Desain & Kreativitas',
                'kid_label' => 'Seniman & Kreator Cilik',
                'description' => 'Gemar menggambar, mewarnai, bermusik, menghias, dan menciptakan karya imajinatif.',
                'parent_explanation' => 'Anak mengekspresikan ide secara kuat lewat visual, warna, musik, atau cerita imajinatif. Dukung dengan kebebasan berkarya tanpa terpaku pada hasil yang harus sempurna.',
                'icon_key' => 'palette',
                'color_hex' => '#9333EA',
                'sort_order' => 2,
            ],
            [
                'code' => 'LOGIC',
                'name' => 'Logika, Angka & Teknologi',
                'kid_label' => 'Detektif Angka & Logika',
                'description' => 'Menyukai teka-teki, permainan pola, berhitung seru, robot, dan cara kerja komputer.',
                'parent_explanation' => 'Anak senang menemukan pola, memecahkan teka-teki berurutan, dan memahami aturan permainan. Stimulasi dengan board game strategi, puzzle logika, dan coding unplugged ramah anak.',
                'icon_key' => 'calculate',
                'color_hex' => '#2563EB',
                'sort_order' => 3,
            ],
            [
                'code' => 'STORY',
                'name' => 'Bahasa, Cerita & Komunikasi',
                'kid_label' => 'Pencerita & Penulis Hebat',
                'description' => 'Senang membaca buku cerita, mengarang kisah seru, bermain peran, dan tampil berbicara.',
                'parent_explanation' => 'Anak memiliki ketertarikan kuat pada kata-kata, imajinasi naratif, dan menyampaikan gagasan. Dukung melalui membaca nyaring bersama, buku cerita bergambar, dan diskusi terbuka.',
                'icon_key' => 'menu_book',
                'color_hex' => '#EA580C',
                'sort_order' => 4,
            ],
            [
                'code' => 'SOCIAL',
                'name' => 'Kepedulian Sosial & Kerja Sama',
                'kid_label' => 'Sahabat Peduli & Pemimpin',
                'description' => 'Suka membantu teman, merawat hewan/orang lain, bermain berkelompok, dan mengajak kerja sama.',
                'parent_explanation' => 'Anak menunjukkan empati sosial, kepekaan terhadap perasaan sekitar, dan senang berkolaborasi. Ajak terlibat dalam proyek kelompok, kegiatan berbagi, dan permainan peran tim.',
                'icon_key' => 'diversity_3',
                'color_hex' => '#10B981',
                'sort_order' => 5,
            ],
            [
                'code' => 'MAKER',
                'name' => 'Prakarya, Bangunan & Gerak',
                'kid_label' => 'Perakit & Pembuat Karya',
                'description' => 'Suka menyusun balok/Lego, membuat prakarya tangan, merakit benda, dan aktivitas fisik aktif.',
                'parent_explanation' => 'Anak belajar paling efektif melalui praktik langsung (*hands-on*), merakit, membangun model, dan aktivitas kinestetik. Sediakan balok susun, bahan daur ulang prakarya, atau aktivitas olahraga terarah.',
                'icon_key' => 'construction',
                'color_hex' => '#D97706',
                'sort_order' => 6,
            ],
        ];

        $map = [];
        foreach ($data as $row) {
            $cat = InterestCategory::updateOrCreate(['code' => $row['code']], array_merge($row, ['is_active' => true]));
            $map[$cat->code] = $cat;
        }

        return $map;
    }

    private function seedActivities(array $cats, ?int $adminId): void
    {
        // ============================================================
        // 1. KENALI DIRIKU — KELAS 1–2 (Bahasa sederhana, audio, 2 pilihan besar)
        // ============================================================
        $int12 = SdActivity::updateOrCreate(
            ['code' => 'SD_KENALI_DIRI_12', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_INTEREST,
                'grade_band' => '1-2',
                'title' => 'Kenali Diriku (Kelas 1–2 SD)',
                'kid_title' => 'Ayo Pilih yang Paling Kamu Suka!',
                'description' => 'Eksplorasi minat awal untuk kelas 1–2 SD menggunakan pilihan bergambar dan narasi audio sederhana.',
                'instructions' => 'Dengarkan atau baca pertanyaan singkat, lalu tekan gambar kegiatan yang paling membuatmu senang!',
                'audio_intro_text' => 'Halo teman hebat! Ayo kita main tebak kesukaan. Tidak ada jawaban salah, pilih saja yang paling kamu suka ya!',
                'illustration_key' => 'sparkle_kids',
                'estimated_minutes' => 4,
                'reward_stars' => 15,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($int12->questions()->count() === 0) {
            $items12 = [
                ['Hari Minggu cerah! Kamu paling suka main apa?', 'nature_vs_art', [['Mengamati kupu-kupu & tanaman di taman', 'NATURE', 'eco'], ['Menggambar & mewarnai pelangi', 'ART', 'brush']]],
                ['Kalau mendapat kotak mainan baru, kamu pilih yang mana?', 'logic_vs_maker', [['Main puzzle susun angka & bentuk', 'LOGIC', 'extension'], ['Merakit balok jadi rumah & jembatan', 'MAKER', 'toys']]],
                ['Saat waktu istirahat di sekolah, kamu lebih suka...', 'story_vs_social', [['Membaca buku cerita bergambar', 'STORY', 'auto_stories'], ['Bermain bersama & membantu teman', 'SOCIAL', 'groups']]],
                ['Mana kegiatan di rumah yang paling seru buatmu?', 'nature_vs_maker', [['Mencoba percobaan air & warna', 'NATURE', 'science'], ['Membuat mainan dari kardus bekas', 'MAKER', 'handyman']]],
                ['Kalau diajak ikut klub seru di sekolah, kamu pilih...', 'art_vs_story', [['Klub melukis & bernyanyi', 'ART', 'music_note'], ['Klub mendongeng & membaca cerita', 'STORY', 'record_voice_over']]],
                ['Mana permainan yang ingin kamu mainkan sekarang?', 'logic_vs_social', [['Tebak pola gambar & angka seru', 'LOGIC', 'calculate'], ['Main dokter-dokteran & merawat boneka', 'SOCIAL', 'medical_services']]],
            ];

            foreach ($items12 as $idx => [$prompt, $illus, $opts]) {
                $q = SdActivityQuestion::create([
                    'activity_id' => $int12->id,
                    'prompt_text' => $prompt,
                    'question_format' => 'picture_choice',
                    'difficulty_level' => 'easy',
                    'illustration_key' => $illus,
                    'audio_transcript' => $prompt,
                    'weight' => 1.0,
                    'sort_order' => $idx + 1,
                    'is_active' => true,
                ]);
                foreach ($opts as $oIdx => [$text, $catCode, $optIllus]) {
                    SdActivityOption::create([
                        'question_id' => $q->id,
                        'option_label' => $oIdx === 0 ? 'A' : 'B',
                        'option_text' => $text,
                        'illustration_key' => $optIllus,
                        'score_value' => 3,
                        'is_correct' => false,
                        'mapped_interest_category_id' => $cats[$catCode]->id,
                        'sort_order' => $oIdx + 1,
                    ]);
                }
            }
        }

        // ============================================================
        // 2. KENALI DIRIKU — KELAS 3–4 (Cerita & permainan 3 pilihan)
        // ============================================================
        $int34 = SdActivity::updateOrCreate(
            ['code' => 'SD_KENALI_DIRI_34', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_INTEREST,
                'grade_band' => '3-4',
                'title' => 'Kenali Diriku (Kelas 3–4 SD)',
                'kid_title' => 'Petualangan Hobi & Bakatku',
                'description' => 'Permainan cerita ringan untuk mengenali kecenderungan minat siswa kelas 3–4 SD.',
                'instructions' => 'Bayangkan kamu berada di setiap cerita petualangan ini, lalu pilih peran atau kegiatan yang paling seru menurutmu!',
                'audio_intro_text' => 'Selamat datang di Petualangan Hobi dan Bakatku! Pilih kegiatan yang paling membuatmu bersemangat.',
                'illustration_key' => 'compass_adventure',
                'estimated_minutes' => 6,
                'reward_stars' => 20,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($int34->questions()->count() === 0) {
            $items34 = [
                ['Sekolahmu mengadakan Festival Karya! Tugas mana yang paling ingin kamu ambil?', [
                    ['Menyiapkan eksperimen gunung berapi mini', 'NATURE', 'science'],
                    ['Mendesain poster & menghias panggung festival', 'ART', 'palette'],
                    ['Menjadi pemandu acara & menyambut tamu', 'STORY', 'mic'],
                ]],
                ['Kamu menemukan jam dinding rusak di rumah. Apa yang biasanya membuatmu penasaran?', [
                    ['Membongkar dan melihat cara roda giginya berputar', 'MAKER', 'build'],
                    ['Mencari pola gerakannya dan menghitung putaran jarum', 'LOGIC', 'calculate'],
                    ['Mengarang cerita tentang jam ajaib penjelajah waktu', 'STORY', 'menu_book'],
                ]],
                ['Saat kerja kelompok di kelas, peran mana yang paling cocok denganmu?', [
                    ['Membantu teman yang kesulitan agar semua kompak', 'SOCIAL', 'diversity_3'],
                    ['Membuat gambar dan warna agar tugas terlihat keren', 'ART', 'brush'],
                    ['Menyusun langkah kerja & menghitung bagian tiap anggota', 'LOGIC', 'fact_check'],
                ]],
                ['Kalau boleh berkunjung ke satu tempat akhir pekan ini, kamu pilih...', [
                    ['Kebun binatang atau planetarium bintang', 'NATURE', 'public'],
                    ['Bengkel robotika & pameran Lego raksasa', 'MAKER', 'precision_manufacturing'],
                    ['Perpustakaan cerita & studio radio anak', 'STORY', 'auto_stories'],
                ]],
                ['Di waktu luang, permainan mana yang paling bikin kamu lupa waktu?', [
                    ['Permainan teka-teki logika, catur, atau coding anak', 'LOGIC', 'extension'],
                    ['Membuat kerajinan tanah liat, origami, atau miniatur rumah', 'MAKER', 'construction'],
                    ['Bermain peran menjadi guru, dokter, atau ketua tim', 'SOCIAL', 'volunteer_activism'],
                ]],
                ['Jika kamu punya taman rahasia sendiri, hal pertama yang kamu lakukan adalah...', [
                    ['Menanam berbagai bibit bunga dan mencatat pertumbuhannya', 'NATURE', 'eco'],
                    ['Melukis batu hias warna-warni untuk mempercantik taman', 'ART', 'palette'],
                    ['Mengundang teman-teman untuk berkemah & bermain bersama', 'SOCIAL', 'groups'],
                ]],
            ];

            foreach ($items34 as $idx => [$prompt, $opts]) {
                $q = SdActivityQuestion::create([
                    'activity_id' => $int34->id,
                    'prompt_text' => $prompt,
                    'question_format' => 'story_choice',
                    'difficulty_level' => 'medium',
                    'audio_transcript' => $prompt,
                    'weight' => 1.0,
                    'sort_order' => $idx + 1,
                    'is_active' => true,
                ]);
                $labels = ['A', 'B', 'C'];
                foreach ($opts as $oIdx => [$text, $catCode, $optIllus]) {
                    SdActivityOption::create([
                        'question_id' => $q->id,
                        'option_label' => $labels[$oIdx],
                        'option_text' => $text,
                        'illustration_key' => $optIllus,
                        'score_value' => 3,
                        'is_correct' => false,
                        'mapped_interest_category_id' => $cats[$catCode]->id,
                        'sort_order' => $oIdx + 1,
                    ]);
                }
            }
        }

        // ============================================================
        // 3. KENALI DIRIKU — KELAS 5–6 (Eksplorasi minat lebih mendalam)
        // ============================================================
        $int56 = SdActivity::updateOrCreate(
            ['code' => 'SD_KENALI_DIRI_56', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_INTEREST,
                'grade_band' => '5-6',
                'title' => 'Kenali Diriku (Kelas 5–6 SD)',
                'kid_title' => 'Peta Minat & Potensiku',
                'description' => 'Eksplorasi minat lebih mendalam untuk siswa kelas 5–6 SD mencakup 6 kategori minat utama.',
                'instructions' => 'Baca setiap situasi proyek atau kegiatan, lalu pilih aktivitas yang paling mencerminkan dirimu!',
                'audio_intro_text' => 'Ayo temukan peta minat dan potensimu di kelas 5 dan 6! Pilih kegiatan yang paling membuatmu tertantang dan gembira.',
                'illustration_key' => 'map_explorer',
                'estimated_minutes' => 8,
                'reward_stars' => 25,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($int56->questions()->count() === 0) {
            $items56 = [
                ['Sekolah mengadakan proyek "Kota Masa Depan Ramah Lingkungan". Bagian mana yang paling ingin kamu kerjakan?', [
                    ['Meneliti energi surya dan cara daur ulang air hujan', 'NATURE', 'science'],
                    ['Merancang maket bangunan kota dari bahan prakarya', 'MAKER', 'architecture'],
                    ['Mendesain logo, ilustrasi poster, dan tampilan presentasi', 'ART', 'palette'],
                ]],
                ['Saat mengikuti ekstrakurikuler pilihan, mana yang paling ingin kamu daftar?', [
                    ['Klub Robotika, Matematika Seru, atau Pemrograman Scratch', 'LOGIC', 'code'],
                    ['Klub Jurnalistik Sekolah, Debat Cilik, atau Penulis Cerpen', 'STORY', 'edit_note'],
                    ['Dokter Kecil, Pramuka Penggalang, atau Aksi Sosial Sekolah', 'SOCIAL', 'health_and_safety'],
                ]],
                ['Kamu mendapat tantangan membuat konten edukasi untuk adik kelas. Format apa yang paling kamu sukai?', [
                    ['Membuat komik ilustrasi atau animasi pendek penuh warna', 'ART', 'draw'],
                    ['Menulis naskah cerita menarik dan membawakannya sebagai presenter', 'STORY', 'record_voice_over'],
                    ['Membuat kuis interaktif logika dan teka-teki berhitung', 'LOGIC', 'quiz'],
                ]],
                ['Dalam sebuah lomba tim antar-sekolah, kekuatan utamamu biasanya ada di...', [
                    ['Menyusun strategi, membagi peran, dan menyemangati anggota tim', 'SOCIAL', 'groups'],
                    ['Menganalisis aturan lomba dan mencari cara paling efisien menang', 'LOGIC', 'analytics'],
                    ['Merakit alat peraga dan memperbaiki detail teknis dengan rapi', 'MAKER', 'handyman'],
                ]],
                ['Video dokumenter atau buku pengetahuan mana yang paling sering menarik perhatianmu?', [
                    ['Rahasia lautan dalam, hewan langka, dan luar angkasa', 'NATURE', 'travel_explore'],
                    ['Cara membuat film animasi, musik, dan desain bangunan unik', 'ART', 'movie_creation'],
                    ['Kisah tokoh inspiratif dunia dan cara membantu masyarakat', 'SOCIAL', 'volunteer_activism'],
                ]],
                ['Jika kamu bisa membuat proyek akhir pekan sendiri, proyek mana yang paling seru?', [
                    ['Membangun rumah burung atau jembatan stik es krim yang kokoh', 'MAKER', 'construction'],
                    ['Mengamati pertumbuhan kecambah dengan variasi cahaya & mencatat hasilnya', 'NATURE', 'biotech'],
                    ['Membuat majalah dinding atau podcast cerita bersama sahabat', 'STORY', 'newspaper'],
                ]],
            ];

            foreach ($items56 as $idx => [$prompt, $opts]) {
                $q = SdActivityQuestion::create([
                    'activity_id' => $int56->id,
                    'prompt_text' => $prompt,
                    'question_format' => 'story_choice',
                    'difficulty_level' => 'medium',
                    'audio_transcript' => $prompt,
                    'weight' => 1.0,
                    'sort_order' => $idx + 1,
                    'is_active' => true,
                ]);
                $labels = ['A', 'B', 'C'];
                foreach ($opts as $oIdx => [$text, $catCode, $optIllus]) {
                    SdActivityOption::create([
                        'question_id' => $q->id,
                        'option_label' => $labels[$oIdx],
                        'option_text' => $text,
                        'illustration_key' => $optIllus,
                        'score_value' => 3,
                        'is_correct' => false,
                        'mapped_interest_category_id' => $cats[$catCode]->id,
                        'sort_order' => $oIdx + 1,
                    ]);
                }
            }
        }

        // ============================================================
        // 4. ASAH KEMAMPUANKU — KELAS 1–2 (Permainan singkat, 3 pilihan, hint & audio)
        // ============================================================
        $abl12 = SdActivity::updateOrCreate(
            ['code' => 'SD_ASAH_KEMAMPUAN_12', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_ABILITY,
                'grade_band' => '1-2',
                'title' => 'Asah Kemampuanku (Kelas 1–2 SD)',
                'kid_title' => 'Tantangan Ceria Bintang Cilik',
                'description' => 'Permainan singkat literasi, berhitung dasar, pola gambar, dan bentuk ruang untuk kelas 1–2 SD.',
                'instructions' => 'Selesaikan setiap teka-teki dengan santai. Kamu boleh memakai tombol Bantuan atau dengarkan suaranya!',
                'audio_intro_text' => 'Ayo main Tantangan Ceria! Kerjakan pelan-pelan dan kumpulkan bintang sebanyak-banyaknya!',
                'illustration_key' => 'puzzle_stars',
                'estimated_minutes' => 5,
                'reward_stars' => 15,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($abl12->questions()->count() === 0) {
            $qs12 = [
                ['NUMERACY', 'Rafi punya 5 apel merah. Ibu memberinya 3 apel lagi. Berapa jumlah apel Rafi sekarang?', 'Hitung maju 3 langkah setelah angka 5.', [['A', '7 apel', false], ['B', '8 apel', true], ['C', '9 apel', false]]],
                ['NUMERACY', 'Di taman ada 10 kupu-kupu. Lalu 4 kupu-kupu terbang pergi. Berapa yang tersisa?', 'Kurangi 10 dengan 4 pelan-pelan ya.', [['A', '6 kupu-kupu', true], ['B', '5 kupu-kupu', false], ['C', '7 kupu-kupu', false]]],
                ['LOGIC', 'Lihat polanya: 🍎 🍌 🍎 🍌 🍎 ... Buah apa yang datang berikutnya?', 'Perhatikan buah yang bergantian satu demi satu.', [['A', '🍎 Apel', false], ['B', '🍌 Pisang', true], ['C', '🍇 Anggur', false]]],
                ['LITERACY', 'Hewan apa yang berkaki empat, suka makan wortel, dan bertelinga panjang?', 'Pikirkan hewan lucu yang suka melompat.', [['A', 'Kelinci', true], ['B', 'Ikan', false], ['C', 'Burung', false]]],
                ['SPATIAL', 'Bentuk apa yang memiliki 3 sisi dan 3 sudut seperti atap rumah?', 'Hitung sisinya: satu, dua, tiga!', [['A', 'Lingkaran', false], ['B', 'Segitiga', true], ['C', 'Persegi', false]]],
                ['LITERACY', 'Lawan kata dari "BESAR" adalah...', 'Kalau gajah besar, maka semut itu...', [['A', 'Panjang', false], ['B', 'Tinggi', false], ['C', 'Kecil', true]]],
            ];
            $this->insertAbilityQuestions($abl12, $qs12, 'easy');
        }

        // ============================================================
        // 5. ASAH KEMAMPUANKU — KELAS 3–4 (Teka-teki & tantangan edukatif)
        // ============================================================
        $abl34 = SdActivity::updateOrCreate(
            ['code' => 'SD_ASAH_KEMAMPUAN_34', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_ABILITY,
                'grade_band' => '3-4',
                'title' => 'Asah Kemampuanku (Kelas 3–4 SD)',
                'kid_title' => 'Misi Teka-Teki Juara',
                'description' => 'Tantangan logika pola, numerasi terapan, pemahaman bacaan, dan spasial untuk kelas 3–4 SD.',
                'instructions' => 'Pecahkan 8 teka-teki seru di bawah ini untuk membuka bintang dan melihat kekuatan belajarmu!',
                'audio_intro_text' => 'Siap menjalankan Misi Teka-Teki Juara? Baca setiap soal dengan teliti dan gunakan petunjuk jika perlu.',
                'illustration_key' => 'brain_quest',
                'estimated_minutes' => 8,
                'reward_stars' => 20,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($abl34->questions()->count() === 0) {
            $qs34 = [
                ['NUMERACY', 'Alya menabung Rp 4.000 setiap hari selama 6 hari. Berapa total tabungan Alya?', 'Kalikan 4.000 dengan 6.', [['A', 'Rp 20.000', false], ['B', 'Rp 24.000', true], ['C', 'Rp 28.000', false], ['D', 'Rp 18.000', false]]],
                ['NUMERACY', 'Ada 36 kelereng yang dibagikan sama banyak ke 4 anak. Berapa kelereng tiap anak?', '36 dibagi 4 sama dengan...', [['A', '8 kelereng', false], ['B', '9 kelereng', true], ['C', '10 kelereng', false], ['D', '6 kelereng', false]]],
                ['LOGIC', 'Lanjutkan deret bilangan berikut: 3, 6, 9, 12, ...', 'Setiap langkah bertambah 3.', [['A', '14', false], ['B', '15', true], ['C', '16', false], ['D', '18', false]]],
                ['LOGIC', 'Semua burung punya sayap. Elang adalah burung. Maka kesimpulan yang benar adalah...', 'Hubungkan kalimat pertama dan kedua.', [['A', 'Elang punya sayap', true], ['B', 'Elang tidak bisa terbang', false], ['C', 'Semua hewan bersayap adalah elang', false], ['D', 'Elang hidup di air', false]]],
                ['LITERACY', 'Bacalah: "Bima selalu menyiram tanaman setiap pagi agar daunnya tetap segar dan hijau." Mengapa Bima menyiram tanaman setiap pagi?', 'Cari kata "agar" pada kalimat.', [['A', 'Agar tanamannya cepat layu', false], ['B', 'Agar daunnya tetap segar dan hijau', true], ['C', 'Karena disuruh tetangga', false], ['D', 'Agar tanahnya kering', false]]],
                ['LITERACY', 'Kata yang memiliki arti sama (sinonim) dengan "GEMBIRA" adalah...', 'Cari kata yang maknanya senang.', [['A', 'Sedih', false], ['B', 'Marah', false], ['C', 'Bahagia', true], ['D', 'Lelah', false]]],
                ['SPATIAL', 'Sebuah kubus (seperti dadu) memiliki berapa banyak sisi berbentuk persegi?', 'Bayangkan dadu: atas, bawah, depan, belakang, kiri, kanan.', [['A', '4 sisi', false], ['B', '6 sisi', true], ['C', '8 sisi', false], ['D', '12 sisi', false]]],
                ['SPATIAL', 'Jika kamu menghadap ke UTARA lalu berputar seperempat lingkaran ke kanan, kamu menghadap ke arah...', 'Ingat arah mata angin: Utara di atas, Timur di kanan.', [['A', 'Barat', false], ['B', 'Selatan', false], ['C', 'Timur', true], ['D', 'Tenggara', false]]],
            ];
            $this->insertAbilityQuestions($abl34, $qs34, 'medium');
        }

        // ============================================================
        // 6. ASAH KEMAMPUANKU — KELAS 5–6 (Tantangan lebih kompleks)
        // ============================================================
        $abl56 = SdActivity::updateOrCreate(
            ['code' => 'SD_ASAH_KEMAMPUAN_56', 'version' => 1],
            [
                'module_type' => SdActivity::MODULE_ABILITY,
                'grade_band' => '5-6',
                'title' => 'Asah Kemampuanku (Kelas 5–6 SD)',
                'kid_title' => 'Arena Tantangan Potensi Hebat',
                'description' => 'Tantangan literasi analitis, numerasi pecahan/persen, penalaran logis, dan visual spasial kelas 5–6 SD.',
                'instructions' => 'Tantang dirimu menyelesaikan 8 soal pemecahan masalah ini. Hasilnya membantu orang tua dan dirimu memahami kekuatan belajarmu!',
                'audio_intro_text' => 'Selamat datang di Arena Tantangan Potensi Hebat! Kerjakan dengan fokus dan nikmati setiap teka-tekinya.',
                'illustration_key' => 'rocket_challenge',
                'estimated_minutes' => 10,
                'reward_stars' => 25,
                'is_active' => true,
                'created_by' => $adminId,
            ]
        );

        if ($abl56->questions()->count() === 0) {
            $qs56 = [
                ['NUMERACY', 'Sebuah buku cerita seharga Rp 50.000 mendapat diskon 20%. Berapa harga yang harus dibayar?', '20% dari 50.000 adalah 10.000, lalu kurangkan dari harga awal.', [['A', 'Rp 35.000', false], ['B', 'Rp 40.000', true], ['C', 'Rp 42.000', false], ['D', 'Rp 45.000', false]]],
                ['NUMERACY', 'Kereta melaju dengan kecepatan tetap 60 km/jam selama 2,5 jam. Berapa jarak yang ditempuh?', 'Jarak = Kecepatan × Waktu (60 × 2,5).', [['A', '120 km', false], ['B', '140 km', false], ['C', '150 km', true], ['D', '180 km', false]]],
                ['LOGIC', 'Perhatikan pola bilangan: 2, 4, 8, 16, 32, ... Angka selanjutnya adalah...', 'Setiap angka dikalikan 2.', [['A', '48', false], ['B', '56', false], ['C', '64', true], ['D', '72', false]]],
                ['LOGIC', 'Dafa lebih tinggi dari Bima. Sinta lebih tinggi dari Dafa. Siapakah yang paling pendek?', 'Urutkan dari yang tertinggi: Sinta > Dafa > Bima.', [['A', 'Dafa', false], ['B', 'Sinta', false], ['C', 'Bima', true], ['D', 'Sama tinggi', false]]],
                ['LITERACY', 'Bacalah: "Energi matahari bersifat terbarukan karena tersedia melimpah dan tidak menghasilkan asap polusi." Ide pokok kalimat tersebut adalah...', 'Temukan pesan utama yang dijelaskan kalimat.', [['A', 'Matahari hanya terbit saat siang hari', false], ['B', 'Keunggulan energi matahari sebagai energi bersih dan terbarukan', true], ['C', 'Cara membuat panel surya di sekolah', false], ['D', 'Polusi udara berasal dari hujan', false]]],
                ['LITERACY', 'Analogi kata — DOKTER : RUMAH SAKIT = GURU : ...', 'Hubungannya adalah profesi dan tempat utama berkarya.', [['A', 'Pasar', false], ['B', 'Sekolah', true], ['C', 'Bandara', false], ['D', 'Stasiun', false]]],
                ['SPATIAL', 'Sebuah persegi panjang memiliki panjang 12 cm dan lebar 5 cm. Berapa luasnya?', 'Luas persegi panjang = panjang × lebar.', [['A', '34 cm²', false], ['B', '60 cm²', true], ['C', '48 cm²', false], ['D', '72 cm²', false]]],
                ['SPATIAL', 'Sebuah kertas persegi dilipat menjadi dua sama besar, lalu dilipat dua lagi. Jika dibuka kembali, ada berapa bagian lipatan yang terbentuk?', 'Setiap lipatan menggandakan jumlah bagian (2 × 2).', [['A', '2 bagian', false], ['B', '3 bagian', false], ['C', '4 bagian', true], ['D', '6 bagian', false]]],
            ];
            $this->insertAbilityQuestions($abl56, $qs56, 'hard');
        }
    }

    private function insertAbilityQuestions(SdActivity $activity, array $rows, string $difficulty): void
    {
        foreach ($rows as $idx => [$domain, $prompt, $hint, $options]) {
            $q = SdActivityQuestion::create([
                'activity_id' => $activity->id,
                'skill_domain' => $domain,
                'prompt_text' => $prompt,
                'question_format' => 'puzzle_mcq',
                'difficulty_level' => $difficulty,
                'audio_transcript' => $prompt,
                'hint_text' => $hint,
                'weight' => 1.0,
                'sort_order' => $idx + 1,
                'is_active' => true,
            ]);
            foreach ($options as $oIdx => [$label, $text, $isCorrect]) {
                SdActivityOption::create([
                    'question_id' => $q->id,
                    'option_label' => $label,
                    'option_text' => $text,
                    'score_value' => $isCorrect ? 1 : 0,
                    'is_correct' => $isCorrect,
                    'sort_order' => $oIdx + 1,
                ]);
            }
        }
    }

    private function seedAchievements(): void
    {
        $items = [
            ['code' => 'FIRST_STEP', 'title' => 'Langkah Pertama', 'description' => 'Menyelesaikan aktivitas pertamamu di RuangTumbuh!', 'icon_key' => 'stars', 'color_hex' => '#F1B332', 'criteria_type' => 'activities_completed', 'criteria_threshold' => 1, 'stars_bonus' => 5],
            ['code' => 'INTEREST_EXPLORER', 'title' => 'Penjelajah Diriku', 'description' => 'Menyelesaikan eksplorasi Kenali Diriku.', 'icon_key' => 'explore', 'color_hex' => '#0D9488', 'criteria_type' => 'interest_done', 'criteria_threshold' => 1, 'stars_bonus' => 10],
            ['code' => 'ABILITY_HERO', 'title' => 'Jagoan Teka-Teki', 'description' => 'Menyelesaikan tantangan Asah Kemampuanku.', 'icon_key' => 'emoji_events', 'color_hex' => '#2563EB', 'criteria_type' => 'ability_done', 'criteria_threshold' => 1, 'stars_bonus' => 10],
            ['code' => 'DREAM_STARTER', 'title' => 'Pemimpi Cilik', 'description' => 'Menyimpan cita-cita pertamamu ke daftar favorit.', 'icon_key' => 'favorite', 'color_hex' => '#EC4899', 'criteria_type' => 'careers_favorited', 'criteria_threshold' => 1, 'stars_bonus' => 5],
            ['code' => 'DREAM_COLLECTOR', 'title' => 'Kolektor Cita-Cita', 'description' => 'Menjelajahi dan menyimpan 3 cita-cita impian!', 'icon_key' => 'workspace_premium', 'color_hex' => '#9333EA', 'criteria_type' => 'careers_favorited', 'criteria_threshold' => 3, 'stars_bonus' => 10],
            ['code' => 'ACTIVE_LEARNER', 'title' => 'Rajin Berpetualang', 'description' => 'Menyelesaikan minimal 3 aktivitas seru di RuangTumbuh.', 'icon_key' => 'local_fire_department', 'color_hex' => '#EA580C', 'criteria_type' => 'activities_completed', 'criteria_threshold' => 3, 'stars_bonus' => 15],
            ['code' => 'STAR_RISING', 'title' => 'Bintang Cemerlang', 'description' => 'Mengumpulkan 30 bintang pencapaian!', 'icon_key' => 'auto_awesome', 'color_hex' => '#D97706', 'criteria_type' => 'stars_total', 'criteria_threshold' => 30, 'stars_bonus' => 10],
            ['code' => 'STAR_CHAMPION', 'title' => 'Juara Potensi', 'description' => 'Mengumpulkan 60 bintang pencapaian!', 'icon_key' => 'military_tech', 'color_hex' => '#10B981', 'criteria_type' => 'stars_total', 'criteria_threshold' => 60, 'stars_bonus' => 15],
        ];

        foreach ($items as $row) {
            Achievement::updateOrCreate(['code' => $row['code']], array_merge($row, ['is_active' => true]));
        }
    }

    private function seedParentGuides(array $cats, ?int $adminId): void
    {
        $guides = [
            [
                'slug' => 'mengenali-minat-anak-kelas-1-2-tanpa-tekanan',
                'title' => 'Mengenali Minat Anak Kelas 1–2 SD Melalui Bermain Tanpa Tekanan',
                'summary' => 'Panduan praktis bagi orang tua mengamati rasa ingin tahu alami anak usia 6–8 tahun tanpa melabeli bakat terlalu dini.',
                'target_grade_band' => '1-2',
                'interest_category_id' => $cats['ART']->id,
                'read_time_minutes' => 4,
                'content_markdown' => "## Mengapa Usia Kelas 1–2 Fokus pada Eksplorasi?\n\nPada usia 6–8 tahun, minat anak masih sangat cair dan berkembang melalui permainan. Tugas utama orang tua bukanlah menentukan profesi masa depan secara kaku, melainkan menyediakan ruang aman untuk mencoba berbagai hal.\n\n### 3 Langkah Pendampingan di Rumah\n1. **Amati kegiatan yang membuat anak lupa waktu** — apakah saat menyusun balok, menggambar, mendengarkan cerita, atau mengamati serangga di halaman.\n2. **Puji proses dan usaha, bukan hanya hasil** — gunakan kalimat seperti *\"Mama suka melihat kamu tekun mencoba menyusun menara ini\"*.\n3. **Gunakan obrolan santai 10 menit sebelum tidur** — tanyakan bagian paling seru dari hari mereka.",
            ],
            [
                'slug' => 'stimulasi-literasi-numerasi-menyenangkan-kelas-1-2',
                'title' => 'Stimulasi Literasi & Numerasi Menyenangkan untuk Anak Kelas 1–2',
                'summary' => 'Cara melatih kecintaan membaca dan berhitung lewat rutinitas harian seperti memasak bersama dan membaca nyaring.',
                'target_grade_band' => '1-2',
                'interest_category_id' => $cats['STORY']->id,
                'read_time_minutes' => 5,
                'content_markdown' => "## Belajar Literasi & Berhitung Tanpa Terasa Seperti Ujian\n\nAnak kelas 1–2 belajar paling baik saat merasa aman dan gembira.\n\n### Aktivitas Sederhana Sehari-hari\n- **Membaca Nyaring (Read Aloud) 15 Menit:** Tunjuk gambar, ubah suara tokoh, dan ajak anak menebak kelanjutan cerita.\n- **Berhitung di Dapur atau Pasar:** Minta anak menghitung 5 buah jeruk atau mengelompokkan sendok berdasarkan ukuran.\n- **Permainan Tebak Pola:** Susun buah atau mainan bergantian (merah–biru–merah) lalu minta anak meneruskan.",
            ],
            [
                'slug' => 'mendampingi-rasa-ingin-tahu-sains-anak-kelas-1-2',
                'title' => 'Menjawab Pertanyaan "Kenapa?" dan Menumbuhkan Minat Sains Sejak Dini',
                'summary' => 'Tips menghadapi puluhan pertanyaan anak dengan pendekatan eksperimen sederhana di rumah.',
                'target_grade_band' => '1-2',
                'interest_category_id' => $cats['NATURE']->id,
                'read_time_minutes' => 4,
                'content_markdown' => "## Pertanyaan 'Kenapa?' Adalah Tanda Otak Ilmuwan Bekerja\n\nSaat anak bertanya mengapa langit biru atau es mencair, ajak mereka menebak dulu: *\"Menurut kamu kenapa ya? Ayo kita cari tahu bersama!\"*\n\n### Ide Eksperimen Aman\n- Mengamati benda terapung dan tenggelam di baskom air.\n- Menanam kacang hijau di kapas basah dan menggambar pertumbuhannya tiap hari.",
            ],
            [
                'slug' => 'mengembangkan-logika-dan-problem-solving-kelas-3-4',
                'title' => 'Melatih Logika & Pemecahan Masalah Anak Kelas 3–4 SD',
                'summary' => 'Strategi membangun pola pikir sistematis melalui teka-teki, permainan papan, dan kebiasaan bertanya terbuka.',
                'target_grade_band' => '3-4',
                'interest_category_id' => $cats['LOGIC']->id,
                'read_time_minutes' => 5,
                'content_markdown' => "## Masa Emas Penalaran Konkret (Usia 8–10 Tahun)\n\nDi kelas 3–4, anak mulai mampu memahami aturan sebab-akibat, mengelompokkan informasi, dan merancang strategi permainan.\n\n### Cara Mendampingi\n1. **Mainkan Board Game & Teka-Teki Bersama:** Catur dasar, ular tangga strategi, Sudoku mini, atau tangram.\n2. **Biarkan Anak Mencoba Memecahkan Masalah Kecil:** Tahan keinginan langsung memberi jawaban; tanyakan *\"Langkah apa lagi yang bisa kita coba?\"*\n3. **Hubungkan Matematika dengan Dunia Nyata:** Menghitung uang kembalian atau membagi potongan kue pecahan.",
            ],
            [
                'slug' => 'mendukung-anak-yang-suka-merakit-dan-prakarya-kelas-3-4',
                'title' => 'Mendukung Anak Kinestetik & Perakit di Kelas 3–4 SD',
                'summary' => 'Memaksimalkan potensi anak yang senang bongkar-pasang, Lego, dan proyek tangan.',
                'target_grade_band' => '3-4',
                'interest_category_id' => $cats['MAKER']->id,
                'read_time_minutes' => 4,
                'content_markdown' => "## Anak yang Suka Membongkar Benda Bukan Berarti Merusak\n\nKecenderungan merakit dan menyentuh langsung mencerminkan gaya belajar kinestetik dan spasial yang kuat.\n\n### Dukungan Orang Tua\n- Sediakan kotak *maker space* berisi kardus bekas, selotip kertas, stik es krim, dan gunting aman.\n- Berikan tantangan mini akhir pekan: *\"Ayo bikin jembatan dari kertas yang kuat menahan mainan mobil!\"*",
            ],
            [
                'slug' => 'membangun-empati-dan-kerja-sama-sosial-kelas-3-4',
                'title' => 'Menumbuhkan Empati, Percaya Diri & Kerja Sama Anak Kelas 3–4',
                'summary' => 'Latihan komunikasi sosial dan kepemimpinan positif bagi anak yang senang berinteraksi dengan teman.',
                'target_grade_band' => '3-4',
                'interest_category_id' => $cats['SOCIAL']->id,
                'read_time_minutes' => 4,
                'content_markdown' => "## Kecerdasan Sosial Sama Pentingnya dengan Nilai Akademik\n\nAnak yang peduli sesama sering kali menjadi penengah yang baik dan pemimpin alami dalam kelompok.\n\n### Tips Praktis\n- Libatkan anak dalam kegiatan berbagi atau proyek lingkungan RT/sekolah.\n- Latih mendengarkan aktif di meja makan: setiap anggota keluarga bergantian bercerita selama 2 menit tanpa disela.",
            ],
            [
                'slug' => 'mengenalkan-beragam-profesi-masa-depan-kelas-5-6',
                'title' => 'Mengenalkan Beragam Profesi Masa Depan ke Siswa Kelas 5–6 SD',
                'summary' => 'Cara membuka wawasan cita-cita anak melampaui profesi konvensional tanpa memberi tekanan pilihan karier terlalu dini.',
                'target_grade_band' => '5-6',
                'interest_category_id' => $cats['LOGIC']->id,
                'read_time_minutes' => 5,
                'content_markdown' => "## Memperluas Wawasan Cita-Cita di Fase Pra-Remaja\n\nSiswa kelas 5–6 mulai mampu memahami bahwa satu minat dapat berkembang menjadi banyak profesi menarik — misalnya suka menggambar bisa mengarah ke arsitek, ilustrator, atau desainer aplikasi.\n\n### Panduan Diskusi Bersama Anak\n1. Buka fitur **Jelajahi Cita-citaku** bersama dan pilih 3 profesi yang menurut anak paling menarik.\n2. Diskusikan: *\"Masalah apa yang dibantu oleh profesi ini? Keterampilan apa yang bisa kita latih sekarang?\"*\n3. Hindari memaksakan satu cita-cita tunggal; jaga semangat bereksplorasi.",
            ],
            [
                'slug' => 'menjaga-keseimbangan-belajar-dan-waktu-layar-kelas-5-6',
                'title' => 'Menjaga Keseimbangan Belajar, Ekstrakurikuler & Screen Time Anak Kelas 5–6',
                'summary' => 'Menyusun kesepakatan waktu layar yang sehat dan mengarahkan penggunaan teknologi menjadi aktivitas kreatif.',
                'target_grade_band' => '5-6',
                'interest_category_id' => $cats['ART']->id,
                'read_time_minutes' => 5,
                'content_markdown' => "## Mengubah Konsumen Layar Menjadi Kreator Digital\n\nDi kelas 5–6, anak makin dekat dengan gawai. Alih-alih sekadar melarang, arahkan sebagian waktu layar untuk berkarya.\n\n### Kesepakatan Keluarga yang Efektif\n- Buat jadwal bersama kapan waktu belajar, bermain di luar, dan menggunakan gawai.\n- Dorong aktivitas kreatif digital: membuat presentasi cerita, menggambar digital, atau belajar blok logika Scratch.\n- Gunakan **Child Mode RuangTumbuh** agar eksplorasi tetap fokus dan aman.",
            ],
            [
                'slug' => 'persiapan-transisi-kemandirian-belajar-menuju-smp',
                'title' => 'Mempersiapkan Kemandirian Belajar Anak Kelas 5–6 Menuju Jenjang SMP',
                'summary' => 'Membangun kebiasaan mengatur jadwal belajar, refleksi diri, dan ketangguhan menghadapi tantangan akademik.',
                'target_grade_band' => 'all',
                'interest_category_id' => $cats['SOCIAL']->id,
                'read_time_minutes' => 6,
                'content_markdown' => "## Melatih Kemandirian Secara Bertahap\n\nMenjelang lulus SD, keterampilan paling berharga adalah kemampuan mengatur waktu dan mengenal cara belajar diri sendiri.\n\n### Kebiasaan Baik untuk Dilatih Bersama\n1. **Daftar Rencana Mingguan:** Ajak anak menulis 3 target kecil tiap minggu (bukan hanya PR, tapi juga hobi).\n2. **Refleksi Hasil Tanpa Membandingkan dengan Anak Lain:** Gunakan **Laporan Perkembangan Berkala RuangTumbuh** untuk membandingkan kemajuan anak dengan dirinya sendiri bulan lalu.\n3. **Rayakan Usaha Konsisten:** Fokus pada kebiasaan baik, bukan semata angka skor.",
            ],
        ];

        foreach ($guides as $g) {
            ParentGuide::updateOrCreate(
                ['slug' => $g['slug']],
                array_merge($g, [
                    'is_published' => true,
                    'published_at' => now(),
                    'created_by' => $adminId,
                ])
            );
        }
    }
}
