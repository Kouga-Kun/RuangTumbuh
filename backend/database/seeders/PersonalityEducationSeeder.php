<?php

namespace Database\Seeders;

use App\Models\PersonalityEducationMaterial;
use App\Models\User;
use Illuminate\Database\Seeder;

class PersonalityEducationSeeder extends Seeder
{
    public function run(): void
    {
        $adminId = User::where('role', User::ROLE_ADMIN)->value('id');

        foreach ($this->materials() as $row) {
            PersonalityEducationMaterial::updateOrCreate(
                ['slug' => $row['slug']],
                array_merge($row, [
                    'is_active' => true,
                    'created_by' => $adminId,
                ])
            );
        }
    }

    private function materials(): array
    {
        return [
            [
                'slug' => 'apa-itu-kepribadian',
                'section_type' => 'intro',
                'term_key' => null,
                'sort_order' => 1,
                'title' => 'Apa Itu Kepribadian Anak?',
                'subtitle' => 'Memahami pola perilaku yang terus berkembang — bukan kotak label permanen',
                'summary' => 'Kepribadian adalah pola kecenderungan seseorang dalam berpikir, merasakan, berinteraksi, dan merespons berbagai situasi. Pada anak usia SD (6–12 tahun), pola ini masih sangat aktif berkembang.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Kepribadian merupakan gambaran umum mengenai bagaimana seseorang biasanya berinteraksi dengan orang lain, menghadapi hal baru, menyalurkan energi, dan mengekspresikan perasaannya dalam keseharian.',
                    'Pada anak usia sekolah dasar, kepribadian bukanlah sesuatu yang kaku atau sudah selesai terbentuk. Pengalaman berteman, suasana kelas, pola asuh, rasa aman, hingga tingkat kelelahan dapat memengaruhi cara anak berperilaku dari waktu ke waktu.',
                    'Oleh karena itu, hasil eksplorasi tidak dapat disimpulkan hanya dari satu aktivitas, satu perilaku sesaat, atau satu kali pengisian pertanyaan. Gunakan wawasan di RuangTumbuh sebagai pintu dialog hangat untuk memahami kenyamanan dan kebutuhan pendampingan anak.',
                ],
                'characteristics' => [],
                'child_behavior_examples' => [],
                'common_misunderstandings' => [
                    'Mengira hasil satu sesi eksplorasi adalah sifat permanen anak seumur hidup.',
                    'Menyamakan kepribadian dengan kecerdasan, prestasi akademik, atau batas cita-cita anak.',
                ],
                'positive_potentials' => [
                    'Setiap kecenderungan — baik yang tenang maupun aktif — memiliki kekuatan unik masing-masing.',
                ],
                'comfort_needs' => [
                    'Lingkungan rumah yang menerima anak apa adanya dan memberi ruang mencoba pengalaman baru secara bertahap.',
                ],
                'parent_guidance' => [
                    'Amati pola perilaku anak lintas waktu dan lintas tempat (rumah, sekolah, lingkungan baru).',
                    'Hindari memberi julukan permanen seperti "si pendiam" atau "si tidak bisa diam".',
                ],
                'suggested_activities' => [],
            ],
            [
                'slug' => 'introvert',
                'section_type' => 'spectrum_term',
                'term_key' => 'introvert',
                'sort_order' => 2,
                'title' => 'Introvert',
                'subtitle' => 'Kecenderungan nyaman dengan suasana tenang, aktivitas mandiri, atau kelompok kecil',
                'summary' => 'Introvert merupakan istilah untuk menggambarkan kecenderungan seseorang yang lebih nyaman dengan suasana tenang, aktivitas mandiri, atau interaksi dalam kelompok kecil, serta memulihkan energi lewat waktu tenang.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'comparison_overview' => 'Cenderung nyaman dengan suasana tenang dan interaksi terbatas',
                'comparison_key_note' => 'Tetap dapat bersosialisasi dan berkolaborasi',
                'body_paragraphs' => [
                    'Introversi merupakan salah satu sisi pada spektrum preferensi interaksi sosial. Anak dengan kecenderungan ini umumnya merasa lebih segar dan fokus ketika memiliki waktu tenang atau berinteraksi dengan beberapa orang yang sudah terasa nyaman baginya.',
                ],
                'characteristics' => [
                    'Menikmati waktu untuk melakukan aktivitas sendiri.',
                    'Lebih nyaman berinteraksi dengan satu atau beberapa teman dekat.',
                    'Cenderung berpikir atau mengamati sebelum berbicara.',
                    'Menyukai aktivitas yang tidak terlalu ramai.',
                    'Membutuhkan waktu tenang setelah mengikuti kegiatan sosial yang panjang.',
                    'Lebih nyaman menyampaikan gagasan setelah memiliki waktu untuk memikirkannya.',
                ],
                'child_behavior_examples' => [
                    'Memilih menggambar atau membaca ketika waktu bermain bebas.',
                    'Lebih senang bermain dengan satu atau dua teman dekat.',
                    'Mengamati teman-temannya terlebih dahulu sebelum bergabung dalam permainan baru.',
                    'Menikmati kegiatan menyusun balok atau membuat kerajinan secara mandiri.',
                ],
                'common_misunderstandings' => [
                    'Introvert bukan berarti anak tidak suka berteman.',
                    'Introvert bukan berarti anak tidak percaya diri atau pemalu.',
                    'Introvert bukan berarti anak tidak mampu menjadi pemimpin.',
                    'Kebutuhan waktu sendiri bukan otomatis berarti anak kesepian atau bermasalah.',
                ],
                'positive_potentials' => [
                    'Kemampuan fokus mendalam pada aktivitas yang diminati.',
                    'Keterampilan menyimak dan mengamati detail dengan baik.',
                    'Pertimbangan yang matang sebelum mengambil keputusan atau berbicara.',
                    'Kedalaman hubungan pertemanan yang hangat dan tulus.',
                ],
                'comfort_needs' => [
                    'Waktu tenang untuk memulihkan energi setelah acara ramai atau hari sekolah panjang.',
                    'Kesempatan mengenal situasi baru secara bertahap tanpa didesak langsung tampil.',
                    'Sudut belajar atau bermain yang relatif tenang di rumah.',
                ],
                'parent_guidance' => [
                    'Berikan waktu kepada anak untuk beradaptasi dengan lingkungan baru.',
                    'Sediakan kesempatan bermain dalam kelompok kecil (1–2 teman).',
                    'Hormati kebutuhan anak untuk memiliki waktu tenang tanpa menganggapnya menjauh.',
                    'Jangan memaksakan anak selalu mengikuti kegiatan kelompok besar secara mendadak.',
                    'Tetap berikan kesempatan untuk mencoba pengalaman sosial yang beragam secara bertahap.',
                ],
                'suggested_activities' => [
                    'Sesi membaca bersama atau membuat jurnal gambar di sudut rumah yang tenang.',
                    'Mengundang 1–2 teman dekat untuk bermain puzzle atau prakarya bersama.',
                    'Eksperimen sains sederhana atau merakit balok/LEGO dengan alur santai.',
                ],
            ],
            [
                'slug' => 'ekstrovert',
                'section_type' => 'spectrum_term',
                'term_key' => 'ekstrovert',
                'sort_order' => 3,
                'title' => 'Ekstrovert',
                'subtitle' => 'Kecenderungan menikmati interaksi sosial, kegiatan bersama, dan suasana aktif',
                'summary' => 'Ekstrovert merupakan istilah untuk menggambarkan kecenderungan seseorang yang lebih menikmati interaksi sosial, kegiatan bersama, dan lingkungan yang melibatkan banyak aktivitas atau komunikasi.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'comparison_overview' => 'Cenderung menikmati interaksi dan aktivitas sosial',
                'comparison_key_note' => 'Tetap membutuhkan waktu istirahat',
                'body_paragraphs' => [
                    'Ekstroversi merupakan sisi lain pada spektrum preferensi interaksi sosial. Anak dengan kecenderungan ini sering terlihat bersemangat saat berbagi cerita, bergerak bersama, dan bertukar ide langsung lewat percakapan.',
                ],
                'characteristics' => [
                    'Senang berbicara dan berbagi cerita.',
                    'Menikmati kegiatan bersama teman.',
                    'Sering berinisiatif mengajak orang lain bermain.',
                    'Menyukai aktivitas kelompok.',
                    'Cenderung mengungkapkan gagasan melalui percakapan.',
                    'Menikmati kesempatan untuk berinteraksi dan mencoba kegiatan bersama orang lain.',
                ],
                'child_behavior_examples' => [
                    'Senang mengajak teman bermain saat jam istirahat atau di taman.',
                    'Antusias ketika mengikuti proyek kelompok di kelas.',
                    'Suka menceritakan pengalaman sekolah kepada orang tua dengan bersemangat.',
                    'Menikmati permainan peran atau drama bersama banyak teman.',
                ],
                'common_misunderstandings' => [
                    'Ekstrovert bukan berarti anak selalu ingin ramai sepanjang waktu.',
                    'Ekstrovert bukan berarti anak selalu percaya diri dalam semua situasi.',
                    'Ekstrovert bukan berarti anak tidak membutuhkan waktu sendiri atau istirahat tenang.',
                    'Anak yang aktif berbicara tidak otomatis sudah mahir mendengarkan tanpa latihan.',
                ],
                'positive_potentials' => [
                    'Kemudahan mencairkan suasana dan menyapa lingkungan sekitar.',
                    'Antusiasme dalam kerja tim dan kegiatan kolaboratif.',
                    'Keberanian mengutarakan gagasan secara spontan.',
                    'Energi positif yang dapat menyemangati teman-teman.',
                ],
                'comfort_needs' => [
                    'Ruang komunikasi dua arah di mana ceritanya didengarkan dengan hangat.',
                    'Aktivitas sosial dan gerak yang terarah serta aman.',
                    'Ritme istirahat dan aktivitas tenang agar anak tidak kelelahan.',
                ],
                'parent_guidance' => [
                    'Sediakan aktivitas sosial yang positif dan sesuai usia.',
                    'Berikan kesempatan mengikuti permainan dan proyek kelompok.',
                    'Ajak anak berlatih mendengarkan pendapat orang lain dan menghargai giliran berbicara.',
                    'Bantu anak memahami batasan dan aturan sosial ketika berinteraksi.',
                    'Sediakan pula waktu istirahat serta aktivitas yang lebih tenang di rumah.',
                ],
                'suggested_activities' => [
                    'Board game keluarga atau kuis tim yang melatih giliran berbicara.',
                    'Bermain peran reporter cilik atau mementaskan drama mini keluarga.',
                    'Aktivitas olahraga ringan/outdoor diikuti sesi tenang membaca cerita sebelum tidur.',
                ],
            ],
            [
                'slug' => 'ambivert',
                'section_type' => 'spectrum_term',
                'term_key' => 'ambivert',
                'sort_order' => 4,
                'title' => 'Ambivert',
                'subtitle' => 'Kombinasi kecenderungan introvert dan ekstrovert di area tengah spektrum',
                'summary' => 'Ambivert merupakan istilah yang sering digunakan untuk menggambarkan seseorang yang menunjukkan kombinasi kecenderungan introvert dan ekstrovert — menikmati interaksi sosial sekaligus membutuhkan waktu mandiri.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'comparison_overview' => 'Menunjukkan kombinasi kecenderungan introvert dan ekstrovert',
                'comparison_key_note' => 'Preferensi dapat berubah sesuai kebutuhan dan situasi',
                'body_paragraphs' => [
                    'Karena introversi dan ekstroversi merupakan sebuah spektrum, banyak orang sebenarnya berada di area tengah. Anak dapat tampak senang bermain ramai di satu kesempatan, lalu dengan nyaman memilih aktivitas tenang sendiri di kesempatan lain.',
                ],
                'characteristics' => [
                    'Menikmati aktivitas bersama teman dalam situasi tertentu.',
                    'Pada kesempatan lain lebih memilih bermain atau berkarya sendiri.',
                    'Dapat aktif berbicara ketika merasa nyaman dengan topik atau lingkungannya.',
                    'Bisa menikmati kegiatan kelompok kecil maupun aktivitas mandiri.',
                    'Preferensi interaksi dapat bergantung pada suasana, lingkungan, dan jenis aktivitas.',
                ],
                'child_behavior_examples' => [
                    'Senang bermain bersama teman ketika berada di sekolah.',
                    'Memilih menggambar atau membaca sendiri ketika berada di rumah.',
                    'Aktif berdiskusi ketika membahas topik yang disukai.',
                    'Membutuhkan waktu sendiri setelah mengikuti kegiatan yang sangat ramai.',
                ],
                'common_misunderstandings' => [
                    'Mengira anak "tidak konsisten" hanya karena hari ini aktif dan besok ingin tenang.',
                    'Menuntut anak harus memilih menjadi selalu ramai atau selalu pendiam.',
                ],
                'positive_potentials' => [
                    'Keluwesan menyesuaikan diri pada aktivitas mandiri maupun kelompok.',
                    'Kemampuan memahami kenyamanan teman yang tenang maupun yang aktif.',
                    'Keseimbangan antara berekspresi dan menyimak.',
                ],
                'comfort_needs' => [
                    'Keseimbangan jadwal antara kegiatan sosial dan waktu pribadi.',
                    'Kebebasan memilih cara beraktivitas sesuai kondisi energi hari itu.',
                ],
                'parent_guidance' => [
                    'Berikan kesempatan seimbang untuk mengikuti kegiatan kelompok dan aktivitas mandiri.',
                    'Biarkan anak memilih aktivitas sesuai kenyamanan dan situasinya.',
                    'Hindari memaksakan satu pola interaksi yang sama setiap saat.',
                    'Perhatikan kondisi yang membuat anak lebih antusias atau sedang membutuhkan waktu tenang.',
                ],
                'suggested_activities' => [
                    'Proyek prakarya yang dimulai bersama lalu dilanjutkan menghias bagian masing-masing.',
                    'Bermain di taman bersama teman diikuti sesi santai membaca/mewarnai di rumah.',
                ],
            ],
            [
                'slug' => 'omnivert',
                'section_type' => 'spectrum_term',
                'term_key' => 'omnivert',
                'sort_order' => 5,
                'title' => 'Omnivert (Istilah Populer)',
                'subtitle' => 'Pengetahuan umum — BUKAN kategori psikologi baku dan BUKAN hasil asesmen RuangTumbuh',
                'summary' => 'Omnivert merupakan istilah populer yang terkadang digunakan untuk menggambarkan seseorang yang dapat menunjukkan kecenderungan sangat sosial dalam situasi tertentu, tetapi pada situasi lain lebih memilih menyendiri atau membatasi interaksi.',
                'is_popular_term_only' => true,
                'popular_term_notice' => 'Catatan Penting: Istilah omnivert BUKAN kategori psikologi baku yang memiliki standar pengukuran kepribadian tersendiri. Di RuangTumbuh, istilah ini hanya ditampilkan sebagai materi edukasi pengetahuan umum untuk orang tua dan TIDAK PERNAH dijadikan hasil asesmen atau label otomatis untuk anak.',
                'comparison_overview' => 'Istilah populer untuk perubahan kecenderungan sosial yang terlihat lebih kontras',
                'comparison_key_note' => 'Bukan kategori psikologi baku atau hasil pengukuran RuangTumbuh',
                'body_paragraphs' => [
                    'Istilah omnivert sering beredar di media sosial atau bacaan populer. Banyak orang menggunakannya ketika melihat seseorang tampak sangat bersemangat bersosialisasi di satu lingkungan, namun sangat tenang atau menjaga jarak di lingkungan lain.',
                    'Dalam psikologi perkembangan, variasi perilaku seperti itu umumnya wajar dan lebih tepat dipahami sebagai preferensi yang bergantung pada konteks, rasa aman, kelelahan, serta pengalaman anak — bukan tipe kepribadian baru yang terpisah.',
                ],
                'characteristics' => [
                    'Pada situasi tertentu terlihat sangat aktif berinteraksi.',
                    'Dalam situasi lain memilih aktivitas mandiri atau membatasi interaksi.',
                    'Tingkat kenyamanan sosial dapat terlihat cukup berbeda antara satu lingkungan dan lainnya.',
                    'Dapat sangat antusias bersama teman yang sudah dikenal, tetapi lebih banyak mengamati di lingkungan baru.',
                    'Preferensi sosial dapat berubah berdasarkan kenyamanan, pengalaman, suasana, dan kondisi saat itu.',
                ],
                'child_behavior_examples' => [
                    'Sangat aktif berbicara ketika bermain bersama teman dekat atau di rumah.',
                    'Lebih tenang dan mengamati ketika berada di tempat yang belum dikenal.',
                    'Senang mengikuti kegiatan kelompok pada waktu tertentu, tetapi memilih aktivitas mandiri pada kesempatan lain.',
                ],
                'common_misunderstandings' => [
                    'Menganggap perubahan perilaku anak antar-situasi sebagai masalah kepribadian.',
                    'Langsung melabeli anak sebagai "omnivert" hanya karena sesekali aktif dan sesekali diam.',
                    'Mengira istilah populer ini sama dengan hasil tes psikologi baku.',
                ],
                'positive_potentials' => [
                    'Kepekaan membaca rasa nyaman diri sendiri pada lingkungan yang berbeda.',
                    'Kemampuan menikmati kebersamaan sekaligus menghargai batas energi pribadi.',
                ],
                'comfort_needs' => [
                    'Penerimaan orang tua bahwa anak tidak harus selalu menunjukkan perilaku identik di semua tempat.',
                    'Ruang komunikasi terbuka untuk menceritakan apa yang membuatnya nyaman atau lelah.',
                ],
                'parent_guidance' => [
                    'Perhatikan konteks situasi, siapa yang hadir, dan kondisi fisik anak (lelah/lapar/mengantuk).',
                    'Berikan ruang seimbang untuk berinteraksi dan beristirahat.',
                    'Hindari menuntut anak agar selalu aktif di depan orang baru hanya karena ia aktif di rumah.',
                    'Bangun komunikasi hangat agar anak mampu menjelaskan rasa nyaman atau kurang nyamannya.',
                ],
                'suggested_activities' => [
                    'Obrolan ringan sebelum pergi ke tempat baru untuk memberi gambaran suasana.',
                    'Menyediakan pilihan 2 aktivitas di akhir pekan (1 bersama keluarga/teman, 1 proyek mandiri).',
                ],
            ],
            [
                'slug' => 'pola-fleksibel-situasional',
                'section_type' => 'spectrum_term',
                'term_key' => 'situational',
                'sort_order' => 6,
                'title' => 'Pola Fleksibel atau Bergantung Situasi',
                'subtitle' => 'Tidak semua anak perlu dimasukkan ke dalam satu istilah tertentu',
                'summary' => 'Sebagian besar variasi perilaku anak cukup dijelaskan sebagai preferensi yang bergantung pada situasi — tanpa perlu memaksakan label introvert, ekstrovert, ambivert, maupun omnivert.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Tidak semua anak memiliki satu pola yang selalu sama. Anak bisa sangat aktif saat bermain di sekolah tetapi lebih tenang saat pulang ke rumah karena lelah, atau berbicara antusias soal dinosaurus namun memilih mengamati ketika mencoba olahraga baru.',
                    'Dalam RuangTumbuh, pola yang beragam lintas konteks ini disampaikan secara jujur sebagai preferensi yang bergantung pada situasi.',
                ],
                'characteristics' => [
                    'Aktif di lingkungan yang sudah akrab, lebih tenang di lingkungan baru.',
                    'Menikmati permainan kelompok saat segar, memilih aktivitas mandiri ketika lelah.',
                    'Banyak berbicara tentang topik favorit, lebih banyak menyimak pada topik baru.',
                ],
                'child_behavior_examples' => [
                    'Ceria bercerita saat membahas hobi menggambar/sains, namun memilih diam saat rapat besar yang belum akrab.',
                    'Ikut lomba tim dengan semangat di pagi hari, lalu ingin membaca sendiri di sore hari.',
                ],
                'common_misunderstandings' => [
                    'Merasa harus menamai setiap variasi perilaku anak dengan satu istilah khusus.',
                ],
                'positive_potentials' => [
                    'Kesadaran diri yang baik terhadap konteks dan kebutuhan energinya.',
                ],
                'comfort_needs' => [
                    'Fleksibilitas orang tua dalam membaca situasi dan memberi dukungan yang relevan.',
                ],
                'parent_guidance' => [
                    'Amati faktor pemicu kenyamanan anak (jumlah orang, jenis aktivitas, keakraban, dan waktu istirahat).',
                    'Hargai perubahan ritme anak sebagai bagian alami dari tumbuh kembang.',
                ],
                'suggested_activities' => [
                    'Membuat "peta suasana nyaman" sederhana bersama anak (kegiatan saat ingin ramai vs saat ingin tenang).',
                ],
            ],
            [
                'slug' => 'perbedaan-introvert-dan-pemalu',
                'section_type' => 'myth_vs_fact',
                'term_key' => null,
                'sort_order' => 7,
                'title' => 'Perbedaan Introvert, Pemalu, & Rasa Percaya Diri',
                'subtitle' => 'Meluruskan hal-hal yang paling sering tertukar dalam keseharian',
                'summary' => 'Kecenderungan interaksi sosial berbeda dengan sifat pemalu, kecemasan sosial, rasa percaya diri, maupun kemampuan berkomunikasi.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Banyak orang tua khawatir ketika melihat anaknya pendiam atau lebih suka bermain dengan 1–2 teman. Padahal, memilih suasana tenang (preferensi sosial) sangat berbeda dengan rasa takut dinilai orang lain (pemalu/cemas).',
                ],
                'characteristics' => [
                    'Introvert berkaitan dengan kenyamanan suasana & cara memulihkan energi, bukan rasa takut.',
                    'Pemalu berkaitan dengan rasa canggung atau khawatir ketika berhadapan dengan orang lain.',
                    'Kepercayaan diri & keterampilan komunikasi adalah kemampuan yang dapat dilatih oleh semua anak.',
                ],
                'common_misunderstandings' => [
                    'Introvert tidak otomatis pemalu.',
                    'Anak yang pendiam tetap bisa percaya diri dan berani saat dibutuhkan.',
                    'Anak yang aktif berbicara tidak selalu ekstrovert (bisa saja ia sedang membahas topik favorit dengan orang akrab).',
                    'Preferensi bekerja mandiri bukan berarti anak tidak mampu bekerja sama.',
                    'Anak yang membutuhkan waktu beradaptasi bukan berarti tidak bisa bersosialisasi.',
                ],
                'parent_guidance' => [
                    'Hindari berkata "Ayo jangan malu-malu!" di depan banyak orang; beri kesempatan anak mengamati sebentar.',
                    'Latih keterampilan komunikasi secara hangat (mis. menyapa, bertanya, mendengarkan) tanpa mengubah karakter dasarnya.',
                ],
                'child_behavior_examples' => [],
                'positive_potentials' => [],
                'comfort_needs' => [],
                'suggested_activities' => [],
            ],
            [
                'slug' => 'memahami-kecenderungan-campuran',
                'section_type' => 'mixed_tendency',
                'term_key' => null,
                'sort_order' => 8,
                'title' => 'Memahami Anak dengan Kecenderungan Campuran',
                'subtitle' => 'Wajar jika anak menikmati dua sisi situasi sosial yang berbeda',
                'summary' => 'Anak dapat menikmati interaksi kelompok sekaligus menyukai waktu sendiri. Perubahan preferensi antara rumah, sekolah, dan tempat baru adalah hal alami.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Anak tidak harus masuk ke dalam satu kategori kaku. Sebagian besar anak SD sedang bereksperimen mengenali lingkungan mana yang paling pas baginya.',
                    'Ketika perilaku anak di rumah terlihat berbeda dari laporan guru di sekolah, hal itu tidak otomatis menunjukkan masalah. Perbedaan suasana, jumlah teman, dan aturan ruang sangat wajar memengaruhi respon anak.',
                ],
                'characteristics' => [
                    'Anak dapat menikmati beberapa jenis situasi sosial sekaligus.',
                    'Anak tidak harus masuk satu kategori tertentu.',
                    'Perilaku dapat berbeda antara rumah, sekolah, dan lingkungan baru.',
                    'Perubahan preferensi tidak otomatis menunjukkan masalah perkembangan.',
                ],
                'parent_guidance' => [
                    'Berdiskusilah santai dengan anak tentang apa yang membuatnya nyaman di sekolah maupun di rumah.',
                    'Catat pengamatan orang tua lintas situasi secara objektif tanpa langsung menghakimi.',
                ],
                'child_behavior_examples' => [],
                'common_misunderstandings' => [],
                'positive_potentials' => [],
                'comfort_needs' => [],
                'suggested_activities' => [],
            ],
            [
                'slug' => 'cara-mendampingi-berdasarkan-kecenderungan',
                'section_type' => 'parenting_guide',
                'term_key' => null,
                'sort_order' => 9,
                'title' => 'Cara Mendampingi Anak Berdasarkan Kecenderungannya',
                'subtitle' => 'Pendekatan hangat, seimbang, dan menyesuaikan kebutuhan anak',
                'summary' => 'Contoh pendekatan praktis bagi orang tua untuk mendampingi anak dengan kecenderungan mandiri, sosial, campuran, maupun situasional.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Pendampingan yang baik tidak bertujuan "mengubah" anak menjadi kebalikan dirinya, melainkan membantunya merasa aman, berkembang seimbang, dan memiliki keterampilan sosial maupun kemandirian yang sehat.',
                ],
                'parent_guidance' => [
                    'Lebih nyaman aktivitas mandiri: berikan ruang berkarya sendiri, namun tetap sediakan kesempatan berinteraksi dalam kelompok kecil yang nyaman.',
                    'Menikmati interaksi kelompok: fasilitasi kegiatan kerja sama positif sekaligus ajarkan mendengarkan, menunggu giliran, dan memberi jeda istirahat tenang.',
                    'Kecenderungan campuran: sediakan pilihan aktivitas seimbang dan izinkan anak memilih sesuai kondisinya.',
                    'Preferensi berubah sesuai situasi: perhatikan konteks lingkungan, beri persiapan sebelum situasi baru, dan jangan memaksakan satu pola perilaku.',
                ],
                'characteristics' => [],
                'child_behavior_examples' => [],
                'common_misunderstandings' => [],
                'positive_potentials' => [],
                'comfort_needs' => [],
                'suggested_activities' => [],
            ],
            [
                'slug' => 'tips-praktis-orang-tua',
                'section_type' => 'practical_tips',
                'term_key' => null,
                'sort_order' => 10,
                'title' => 'Tips Praktis Mendukung Karakter Anak di Rumah',
                'subtitle' => 'Enam kebiasaan sederhana untuk menumbuhkan rasa aman & percaya diri anak',
                'summary' => 'Langkah-langkah sederhana yang dapat diterapkan orang tua setiap hari agar anak bebas tumbuh mengenali potensinya tanpa beban stereotip.',
                'is_popular_term_only' => false,
                'popular_term_notice' => null,
                'body_paragraphs' => [
                    'Cara orang tua berbicara tentang sifat anak sering kali menjadi cermin pertama anak dalam menilai dirinya sendiri. Kalimat yang netral dan menghargai proses membantu anak berani berkembang.',
                ],
                'parent_guidance' => [
                    'Jangan membandingkan kepribadian anak dengan saudara kandung atau temannya.',
                    'Jangan memaksa anak mengikuti stereotip kepribadian tertentu.',
                    'Dengarkan cerita anak tentang hal-hal yang membuatnya nyaman maupun kurang nyaman.',
                    'Berikan kesempatan mencoba pengalaman baru secara bertahap dengan dukungan hangat.',
                    'Jangan membatasi cita-cita, hobi, atau pilihan aktivitas berdasarkan kecenderungan kepribadian.',
                    'Sesuaikan bentuk dukungan dengan kebutuhan anak pada tiap tahap usia SD.',
                ],
                'characteristics' => [],
                'child_behavior_examples' => [],
                'common_misunderstandings' => [],
                'positive_potentials' => [],
                'comfort_needs' => [],
                'suggested_activities' => [],
            ],
        ];
    }
}
