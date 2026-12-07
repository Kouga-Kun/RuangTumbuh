# MajorFit — Platform Eksplorasi Minat, Kemampuan & Kepribadian Siswa SD (Kelas 1–6)

**MajorFit** adalah platform pendidikan berbasis web untuk membantu **siswa Sekolah Dasar (SD) kelas 1–6** bersama **orang tua/wali** mengenali minat, mengasah kemampuan akademik dasar, memahami kecenderungan kepribadian, menjelajahi cita-cita ramah anak, serta mendapatkan rekomendasi ide kegiatan menyenangkan di rumah.

Seluruh sistem terintegrasi dengan **satu autentikasi Laravel Sanctum** dan **satu database MySQL**, dengan pemisahan peran tegas antara **Parent Portal + Child Mode** (`role: parent`, satu akun orang tua mengelola beberapa profil anak dengan isolasi kepemilikan ketat dan kunci PIN) dan **Admin Console SD** (`role: admin`).

---

## 1. Arsitektur & Struktur Project

Lokasi project: `C:\Users\ACER\.gemini\antigravity\scratch\majorfit`

```text
majorfit/
├── backend/                     # Laravel REST API + Sanctum + MySQL (52 tabel aktif SD)
│   ├── app/
│   │   ├── Console/Commands/    # ImportAbilityQuestionBankCommand (CSV 600 soal)
│   │   ├── Http/
│   │   │   ├── Controllers/Api/V1/
│   │   │   │   ├── AuthController.php        # Login, Register Parent, Logout, Forgot/Reset Password
│   │   │   │   ├── ProfileController.php     # Profil, avatar, ubah kata sandi
│   │   │   │   ├── Parent/                   # Dashboard, Multi-Child CRUD, Rekomendasi, Kepribadian, Minatku, Bank Soal, Settings
│   │   │   │   ├── Child/                    # Child Mode (Aktivitas SD, Kenali Minatku 132, Kepribadianku, Bank Soal 600, Cita-Citaku)
│   │   │   │   └── Admin/                    # Admin Console SD (Statistik, Orang Tua, Anak, Aktivitas, Bank Soal/Pertanyaan, Profesi, Panduan, Audit Log, Settings)
│   │   │   ├── Middleware/                   # EnsureRole, EnsureActiveUser, EnsureChildOwnership
│   │   │   └── Requests/Auth/                # Login, ForgotPassword, ResetPassword
│   │   ├── Models/                           # Model Eloquent MajorFit SD
│   │   ├── Policies/                         # ChildProfilePolicy, ChildActivityAttemptPolicy, ChildProgressReportPolicy
│   │   └── Services/                         # SdScoringService, InterestExplorationService, PersonalityInterpretationService,
│   │                                         # AbilityQuestionBankService, ParentRecommendationService, ChildProgressReportService,
│   │                                         # AchievementService, SdAnalyticsService, AuditLogService, QuestionBankCsvImportService
│   ├── database/
│   │   ├── data/                             # sd_careers_catalog.json (108), kenali_minatku_132_questions.json (132), majorfit_bank_soal_600_soal.csv (600)
│   │   ├── migrations/                       # Skema relasional MySQL + migration cleanup legacy SMA/SMK
│   │   └── seeders/                          # UserSeeder, SdPlatformSeeder, SdCareersCatalogSeeder, HomeActivityBankSeeder,
│   │                                         # PersonalityExplorationSeeder, PersonalityEducationSeeder, InterestExploration132Seeder, SampleFamilySeeder
│   ├── routes/api.php                        # Prefix /api/v1/ (Auth, Parent RBAC, Child Mode RBAC, Admin RBAC)
│   └── tests/                                # PHPUnit Feature & Unit Tests
└── frontend/                    # Flutter Web (Riverpod + GoRouter + Dio + fl_chart)
    ├── lib/
    │   ├── app/
    │   │   ├── theme/           # MajorFit Design System (Navy, Modern Blue, Plus Jakarta Sans)
    │   │   ├── network/         # ApiClient (Dio + Sanctum Bearer Interceptor, auto-host LAN)
    │   │   └── router/          # GoRouter dengan Auth, Role, Ownership & Child Mode Lock Guards + 404 fallback
    │   ├── core/                # UserModel, ChildProfileModel, AuthNotifier, Shared Widgets
    │   └── features/
    │       ├── landing/         # Halaman beranda MajorFit SD
    │       ├── auth/            # Login terpadu, Register Orang Tua, Forgot/Reset Password, 403 Forbidden
    │       ├── parent/          # ParentShell & halaman monitoring perkembangan multi-anak
    │       ├── child/           # ChildModeShell adaptif kelas 1–2, 3–4, 5–6
    │       └── admin/           # AdminShell SD (6 grup, 16 menu) tanpa menu legacy SMA/SMK
    └── test/                    # Pengujian widget, responsivitas, integrasi fungsional & route guard
```

---

## 2. Modul Utama MajorFit SD

- **Akun Orang Tua & Multi-Profil Anak**: Pendaftaran orang tua/wali dengan *parental consent*, pengelolaan banyak profil anak kelas 1–6 SD, dan perlindungan keluar Child Mode menggunakan PIN orang tua.
- **Kenali Minatku (132 Pertanyaan)**: 11 bidang eksplorasi (6 domain RIASEC adaptif anak + 5 domain konteks), 44 pertanyaan per kelompok kelas (`1-2`, `3-4`, `5-6`), siklus 4 sesi × 11 pertanyaan, penilaian *NULL-safe*.
- **Kenali Kepribadianku**: 6 dimensi perilaku ramah anak (36 pertanyaan), catatan observasi terpisah bagi orang tua, serta 10 materi edukasi spektrum karakter.
- **Asah Kemampuanku (Bank Soal 600 Butir)**: 600 soal pilihan ganda SD kelas 1–6 (impor CSV idempoten dengan workflow review `draft` / `needs_revision` / `active` / `archived`), pengacakan per kelas, penilaian server-side, dan pembahasan.
- **Jelajahi Cita-Citaku (108 Profesi)**: Katalog 108 profesi ramah anak SD lengkap dengan nama ceria, deskripsi, fakta seru, aktivitas harian, dan fitur favorit anak.
- **Rekomendasi Ide Kegiatan di Rumah**: 42 template terkurasi pada 7 kategori kegiatan utama × 3 kelompok kelas, menyajikan tepat 7 rekomendasi personal lengkap dengan alasan, potensi, alat/bahan, dan langkah pelaksanaan.
- **Laporan Perkembangan, Pencapaian & Panduan Orang Tua**: Lencana (*achievements*), bintang, riwayat aktivitas, laporan perkembangan anak, serta artikel panduan orang tua.
- **Admin Console SD**: 6 grup navigasi (`DASHBOARD`, `MANAJEMEN PENGGUNA`, `KONTEN ANAK SD`, `BANK PERTANYAAN`, `REKOMENDASI & PANDUAN`, `ANALITIK & KEAMANAN`) dengan *audit log*.

---

## 3. Menjalankan Backend Laravel

```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\backend

# 1. Jalankan migration aman (tanpa menghapus data aktif)
php artisan migrate

# 2. Seed data katalog SD (idempoten, hanya jika database kosong)
php artisan db:seed

# 3. Pastikan symlink storage aktif
php artisan storage:link

# 4. Jalankan server REST API Laravel
php artisan serve --host=0.0.0.0 --port=8000
```

---

## 4. Menjalankan Frontend Flutter Web

```powershell
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\frontend

flutter pub get
flutter run -d chrome --web-port=5500

# Build produksi:
flutter build web --release
```

---

## 5. Pengujian

```powershell
# Backend PHPUnit
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\backend
php artisan test

# Frontend Analyzer & Widget Tests
cd C:\Users\ACER\.gemini\antigravity\scratch\majorfit\frontend
flutter analyze
flutter test
```
