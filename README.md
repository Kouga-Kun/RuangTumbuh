<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="frontend/assets/brand/ruangtumbuh_logo_light.png">
    <source media="(prefers-color-scheme: light)" srcset="frontend/assets/brand/ruangtumbuh_logo_primary.png">
    <img alt="RuangTumbuh — Setiap Anak Punya Ruang untuk Bertumbuh." src="frontend/assets/brand/ruangtumbuh_logo_primary.png" width="460">
  </picture>
</p>

<h1 align="center">RuangTumbuh</h1>

<p align="center">
  <strong><em>Setiap Anak Punya Ruang untuk Bertumbuh.</em></strong>
</p>

<p align="center">
  Platform pendidikan dan eksplorasi anak usia sekolah dasar (kelas 1–6) yang membantu anak mengenali dirinya, mengeksplorasi minat, mengembangkan kemampuan, dan mengenal berbagai kemungkinan masa depan bersama pendampingan orang tua.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Frontend-Flutter%20Web-023054?style=flat-square" alt="Flutter Web">
  <img src="https://img.shields.io/badge/Dart-%5E3.13.5-058672?style=flat-square" alt="Dart ^3.13.5">
  <img src="https://img.shields.io/badge/Backend-Laravel%20%5E13.17-023054?style=flat-square" alt="Laravel ^13.17">
  <img src="https://img.shields.io/badge/PHP-%5E8.3-058672?style=flat-square" alt="PHP ^8.3">
  <img src="https://img.shields.io/badge/Auth-Laravel%20Sanctum%20%5E4.5-0E6BA8?style=flat-square" alt="Laravel Sanctum ^4.5">
  <img src="https://img.shields.io/badge/Database-MySQL-77B648?style=flat-square" alt="MySQL">
</p>

---

## Daftar Isi

1. [Tentang RuangTumbuh](#tentang-ruangtumbuh)
2. [Visi dan Tujuan](#visi-dan-tujuan)
3. [Fitur Utama](#fitur-utama)
4. [Teknologi yang Digunakan](#teknologi-yang-digunakan)
5. [Arsitektur Sistem](#arsitektur-sistem)
6. [Struktur Project](#struktur-project)
7. [Persyaratan Instalasi](#persyaratan-instalasi)
8. [Panduan Instalasi](#panduan-instalasi)
9. [Menjalankan Aplikasi](#menjalankan-aplikasi)
10. [Menjalankan Pengujian](#menjalankan-pengujian)
11. [Brand Identity](#brand-identity)
12. [Screenshots](#screenshots)
13. [Status Pengembangan](#status-pengembangan)
14. [Lisensi](#lisensi)
15. [Kontributor](#kontributor)

---

## Tentang RuangTumbuh

**RuangTumbuh** adalah platform web pendidikan dan eksplorasi potensi untuk **siswa Sekolah Dasar (SD) kelas 1–6** beserta **orang tua/wali** dan **administrator**.

Banyak anak usia SD belum memiliki ruang aman dan ramah usia untuk mencoba beragam topik belajar, mengenali aktivitas yang mereka sukai, maupun memahami berbagai profesi di sekitar mereka. Di sisi lain, orang tua sering membutuhkan gambaran perkembangan yang terstruktur, objektif, dan disertai saran pendampingan praktis di rumah tanpa tekanan ujian atau pelabelan kaku.

**Prinsip penting:** RuangTumbuh **bukan** platform untuk mendiagnosis ataupun menentukan masa depan anak secara permanen. Hasil eksplorasi disajikan secara edukatif dan suportif sebagai bahan dialog hangat antara orang tua dan anak, karena minat serta kemampuan anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.

### Kelompok Pengguna

| Peran | Akses & Fokus Utama |
| :--- | :--- |
| **Anak SD (Kelas 1–6)** | Menggunakan **Child Mode** adaptif per jenjang (`1–2`, `3–4`, `5–6` SD) di bawah akun orang tua tanpa perlu email atau kata sandi sendiri. |
| **Orang Tua / Wali** | Menggunakan **Parent Mode** (`role: parent`) untuk mengelola beberapa profil anak, memantau perkembangan, mengatur tema anak, membaca panduan, dan mendapatkan ide kegiatan rumah. |
| **Administrator** | Menggunakan **Admin Mode** (`role: admin`) untuk mengelola pengguna, konten aktivitas, bank pertanyaan, bank soal, katalog profesi, rekomendasi, analitik, pengaturan platform, dan *audit log*. |

### Nilai Utama

- **Exploration** — Memberikan kesempatan kepada anak untuk mencoba berbagai hal tanpa takut salah.
- **Growth** — Mendukung perkembangan anak secara bertahap dan berkelanjutan.
- **Discovery** — Membantu anak menemukan aktivitas dan bidang yang menarik bagi dirinya.
- **Support** — Melibatkan orang tua secara aktif dalam perjalanan perkembangan anak.
- **Inclusivity** — Menghargai perbedaan karakter, minat, dan kemampuan setiap anak.

> **Catatan Rebranding:** Project ini sebelumnya dikembangkan dengan nama `MajorFit` dan kini seluruh identitas yang terlihat oleh pengguna telah berganti menjadi **RuangTumbuh**. Untuk menjaga stabilitas database, migrasi, API, dan pengujian, beberapa identifier teknis internal (seperti URL repository, nama package Dart `majorfit_web`, nama default database `majorfit`, dan perintah Artisan `majorfit:import-question-bank`) sengaja dipertahankan.

---

## Visi dan Tujuan

1. **Membantu anak mengenali diri** melalui refleksi kebiasaan dan preferensi interaksi yang ramah anak.
2. **Membantu anak mengeksplorasi minat** secara bertahap lintas bidang dengan pendekatan non-kompetitif.
3. **Menyediakan aktivitas pengembangan kemampuan** yang terstruktur sesuai tingkat kelas 1–6 SD.
4. **Mengenalkan berbagai kemungkinan profesi** melalui katalog profesi ramah anak beserta rekomendasi personal.
5. **Membantu orang tua memahami perkembangan anak** lewat ringkasan naratif, grafik, riwayat terstruktur, dan laporan berkala.
6. **Memberikan rekomendasi pendampingan yang relevan** berupa ide kegiatan menyenangkan di rumah dan artikel panduan orang tua.

---

## Fitur Utama

Seluruh fitur terintegrasi dengan autentikasi tunggal **Laravel Sanctum**, isolasi kepemilikan data keluarga (*policy* & *middleware* kepemilikan profil anak), **Global Skeleton Loading UI** (anti-flicker `180ms`, *shared shimmer*, mendukung `prefers-reduced-motion`), serta antarmuka responsif (`1440px`, `1024px`, `768px`, `390px`).

### A. Child Mode

Navigasi Child Mode menggunakan **Dashboard Anak** sebagai pusat petualangan (tanpa navbar horizontal atas) dilengkapi tombol kembali kontekstual di setiap halaman fitur serta dukungan narasi audio ramah anak untuk jenjang awal. Keluar dari Child Mode dapat dikunci menggunakan **PIN orang tua**.

1. **Dashboard Anak** — Ringkasan bintang, misi selesai, lencana, cita-cita favorit, sapaan personal adaptif kelas, serta 5 kartu menu utama.
2. **Kenali Diriku** — Gerbang eksplorasi minat awal dan kebiasaan diri sesuai kelompok kelas (`1–2`, `3–4`, `5–6` SD).
3. **Kenali Minatku (132 Pertanyaan)** — Bank instrumen internal **132 pertanyaan** pada **11 bidang eksplorasi minat** (6 domain dasar adaptif RIASEC + 5 domain konteks), dibagi 44 pertanyaan per kelompok kelas dalam siklus 4 sesi × 11 pertanyaan, dengan penilaian *NULL-safe* (pilihan *belum tahu / belum pernah mencoba* tidak dihitung sebagai nol) dan *auto-save/resume*.
4. **Kenali Kepribadianku** — 6 dimensi kebiasaan perilaku ramah anak dengan alur simpan otomatis, dapat dilanjutkan kapan saja, dan tampilan hasil bebas label klinis.
5. **Asah Kemampuanku** — Tantangan kemampuan dasar (*Literasi, Numerasi, Logika, Spasial, Kreativitas*) serta integrasi **Bank Soal 600 butir** pilihan ganda SD kelas 1–6 dengan pengacakan per kelas, penilaian *server-side*, dan pembahasan soal.
6. **Jelajahi Cita-citaku (200 Profesi)** — Katalog **200 profesi aktif** ramah anak SD yang dipetakan ke 11 bidang eksplorasi minat, dilengkapi tab rekomendasi personal berbasis aktivitas anak, filter bidang/pencarian, dialog detail profesi edukatif, dan daftar profesi favorit.
7. **Pencapaianku** — Koleksi lencana (*achievements*) dan bintang apresiasi yang terbuka otomatis saat anak menyelesaikan aktivitas.
8. **Riwayat Aktivitas** — Buku catatan petualangan berisi misi yang telah diselesaikan beserta bintang yang diraih.

### B. Parent Mode

Satu akun orang tua dapat mengelola **beberapa profil anak** secara terpisah dengan isolasi data ketat dan tipografi berukuran nyaman untuk berbagai kelompok usia (`14–29px`, *body text* `16px`).

1. **Dashboard Orang Tua** — Ringkasan seluruh anak, kartu akses cepat ke Child Mode per profil, aktivitas keluarga terbaru, dan panduan pilihan.
2. **Manajemen Profil Anak** — Tambah, ubah, dan kelola banyak profil anak SD kelas 1–6 (nama panggilan, kelas, avatar, audio, dan tema).
3. **Perkembangan dan Minat Anak** — Grafik dan ringkasan hasil *Kenali Diriku*, tren kumulatif *Kenali Minatku (132)*, serta capaian *Bank Soal 600* per mata pelajaran dengan detail tinjauan sesi (*immutable snapshot*).
4. **Kenali Kepribadian** — Gambaran 6 dimensi kebiasaan anak (terpisah dari skor minat/kemampuan), catatan observasi terpisah milik orang tua, spektrum edukasi *Introvert–Ambivert–Ekstrovert*, dan tabel **Perbandingan Ringkas Empat Istilah** (responsif menjadi kartu pada layar ponsel).
5. **Riwayat Aktivitas** — Kartu riwayat *full-width* seragam dengan **ringkasan hasil terstruktur** (*Gambaran Minat Anak*, chip bidang yang mulai terlihat, temuan per bidang, serta callout *Ide Pendampingan di Rumah*) tanpa menampilkan metadata mentah backend.
6. **Laporan Perkembangan Berkala** — Penyusunan laporan periode **7 hari**, **30 hari**, dan **90 hari** yang merangkum minat, kemampuan, bintang, serta rencana aksi orang tua.
7. **Rekomendasi Belajar** — Rekomendasi pendampingan personal berdasarkan hasil aktivitas terbaru masing-masing anak.
8. **Ide Kegiatan Menyenangkan di Rumah** — Katalog template kegiatan rumah terkurasi lintas kategori & kelompok kelas yang menyajikan 7 rekomendasi personal lengkap dengan alasan, potensi yang diasah, alat/bahan, dan langkah pelaksanaan.
9. **Panduan Orang Tua** — Pustaka artikel edukatif terkurasi dengan pembaca Markdown rapi dan filter jenjang kelas.
10. **Pengaturan Akun, Privasi & Tema Anak** — Pengelolaan profil orang tua, PIN keluar Child Mode, kata sandi, preferensi notifikasi, riwayat persetujuan (*parental consent*), informasi aplikasi, serta **Theme Studio** untuk memilih, mempratinjau langsung, menyimpan, dan mereset tema visual **per profil anak** (6 tema geometris: *Dreamy Sky* [default], *Galaxy Explorer*, *Ocean Adventure*, *Enchanted Forest*, *Sunset Adventure*, dan *Coral Aurora* — tanpa ilustrasi).

### C. Admin Mode

Admin Console terdiri dari **6 grup navigasi** dan **16 menu aktif** yang seluruhnya difokuskan untuk operasional RuangTumbuh SD:

| Grup Navigasi | Menu Tersedia |
| :--- | :--- |
| **DASHBOARD** | Dashboard Statistik SD |
| **MANAJEMEN PENGGUNA** | Akun Orang Tua, Profil Anak SD |
| **KONTEN ANAK SD** | Manajemen Aktivitas SD, Kategori & Soal Minat, Tantangan Kemampuan, Katalog Profesi (200 profesi) |
| **BANK PERTANYAAN** | Bank Minatku (132), Bank Soal Asah (600, workflow review `draft` / `needs_revision` / `active` / `archived` & impor CSV), Bank Soal Kepribadian, Edukasi Kepribadian |
| **REKOMENDASI & PANDUAN** | Bank Kegiatan Rumah, Panduan Orang Tua |
| **ANALITIK & KEAMANAN** | Analitik & Laporan, Audit Log, Pengaturan Platform |

---

## Teknologi yang Digunakan

Seluruh versi di bawah ini diambil langsung dari [`frontend/pubspec.yaml`](frontend/pubspec.yaml) dan [`backend/composer.json`](backend/composer.json).

### Frontend

| Teknologi / Paket | Versi | Kegunaan |
| :--- | :--- | :--- |
| **Flutter (Web)** | Material 3 | Framework antarmuka web *single-page application* |
| **Dart SDK** | `^3.13.5` | Bahasa pemrograman frontend |
| `flutter_riverpod` | `^2.6.1` | *State management* dan *dependency injection* |
| `go_router` | `^14.6.2` | Routing deklaratif, *role guard*, *Child Mode lock guard*, dan fallback 404 |
| `dio` | `^5.7.0` | HTTP client dengan interceptor *Bearer token* Sanctum |
| `fl_chart` | `^0.69.2` | Visualisasi grafik perkembangan dan analitik |
| `google_fonts` | `^6.2.1` | Tipografi resmi **Plus Jakarta Sans** |
| `shared_preferences` | `^2.3.3` | Persistensi sesi token, anak terpilih, dan status kunci Child Mode |
| `intl` | `^0.19.0` | Pemformatan tanggal dan angka lokal |
| `file_picker` | `^8.1.4` | Pemilihan file (impor CSV bank soal di Admin Mode) |
| `url_launcher` | `^6.3.1` | Pembukaan tautan eksternal |
| `flutter_lints` | `^6.0.0` | Aturan analisis statis Dart/Flutter |

### Backend & Database

| Teknologi / Paket | Versi | Kegunaan |
| :--- | :--- | :--- |
| **PHP** | `^8.3` | Runtime backend |
| **Laravel Framework** | `^13.17` | Framework REST API (`/api/v1/*`) |
| **Laravel Sanctum** | `^4.5` | Autentikasi token API berbasis *Bearer token* |
| **MySQL** | 8.x / kompatibel | Database relasional (`21` file migration) |
| **PHPUnit** | `^12.5.12` | Pengujian *feature* & *unit* backend |
| **Laravel Pint** | `^1.27` | Pemformatan kode PHP |
| **Laravel Tinker** | `^3.0` | REPL interaktif Artisan |

### Tools Pendukung

- **Flutter SDK** & **Composer** untuk manajemen dependensi serta build.
- **Git** & **GitHub** untuk kontrol versi.
- **Web Browser** (Chrome/Edge/browser modern) untuk menjalankan dan meninjau Flutter Web.

---

## Arsitektur Sistem

RuangTumbuh menggunakan arsitektur **client-server terpisah**:

- **Frontend (`frontend/`)** dibangun dengan Flutter Web dan berkomunikasi dengan backend sepenuhnya melalui JSON REST API berprefiks `/api/v1`.
- **Backend (`backend/`)** dibangun dengan Laravel sebagai penyedia REST API, autentikasi (Sanctum), otorisasi peran/kepemilikan (*Middleware* `EnsureRole`, `EnsureActiveUser`, `EnsureChildOwnership` dan *Laravel Policies*), serta layanan penilaian & rekomendasi (*server-side scoring*).
- **Database (MySQL)** menyimpan seluruh data akun, profil anak, preferensi tema, bank instrumen, sesi pengerjaan (*snapshot*), hasil penilaian, katalog profesi, rekomendasi, laporan berkala, panduan, dan *audit log*.

```mermaid
flowchart TD
    U["Pengguna (Anak SD, Orang Tua, Admin)"] --> FW["Flutter Web SPA (Riverpod + GoRouter + Dio)"]
    FW -->|"HTTP/JSON + Bearer Token (/api/v1/*)"| API["Laravel REST API (Controllers & Requests)"]
    API --> AUTH["Autentikasi & Otorisasi (Sanctum, RBAC, Ownership Policy)"]
    AUTH --> SVC["Domain Services (Scoring, Rekomendasi, Laporan, Analitik)"]
    SVC --> DB["MySQL Database (21 Migrations)"]
```

---

## Struktur Project

```text
.
├── backend/                          # Backend Laravel REST API + Sanctum + MySQL
│   ├── app/
│   │   ├── Console/Commands/         # Command impor CSV Bank Soal 600 butir
│   │   ├── Http/
│   │   │   ├── Controllers/Api/V1/   # Auth, Profile, Parent/, Child/, Admin/
│   │   │   ├── Middleware/           # EnsureRole, EnsureActiveUser, EnsureChildOwnership
│   │   │   └── Requests/             # Form request validasi input
│   │   ├── Models/                   # Model Eloquent
│   │   ├── Policies/                 # Policy kepemilikan profil anak, attempt & laporan
│   │   └── Services/                 # Layanan scoring, rekomendasi, laporan & analitik
│   ├── config/                       # Konfigurasi Laravel (app, auth, cors, sanctum, dll.)
│   ├── database/
│   │   ├── data/                     # Dataset JSON (132 minat, 200 profesi) & CSV (600 soal)
│   │   ├── migrations/               # 21 file skema relasional MySQL
│   │   └── seeders/                  # Seeder idempoten katalog, edukasi & data awal
│   ├── routes/api.php                # Definisi endpoint /api/v1/*
│   └── tests/                        # 13 file pengujian PHPUnit
├── docs/
│   └── RUANGTUMBUH_BRAND_GUIDELINE.md # Master Brand Guideline resmi (25 bagian)
├── frontend/                         # Frontend Flutter Web
│   ├── assets/brand/                 # Logo master PNG transparan & seluruh variasi resmi
│   ├── lib/
│   │   ├── app/
│   │   │   ├── network/              # ApiClient (Dio + Sanctum interceptor)
│   │   │   ├── router/               # GoRouter + Auth/Role/Child Mode lock guards
│   │   │   └── theme/                # brand_config, design_tokens, majorfit_theme, child_themes
│   │   ├── core/                     # Models, providers, widgets & skeleton loading UI
│   │   └── features/
│   │       ├── admin/                # AdminShell (6 grup, 16 menu) & halaman manajemen
│   │       ├── auth/                 # Login, Register, Forgot/Reset Password, 403
│   │       ├── child/                # ChildModeShell & 9 route eksplorasi anak SD
│   │       ├── landing/              # Halaman beranda publik RuangTumbuh
│   │       └── parent/               # ParentShell (9 menu) & widget perkembangan anak
│   ├── test/                         # 13 file pengujian widget, brand, layout & integrasi
│   ├── web/                          # index.html, manifest.json, favicon.ico, favicon & PWA icons
│   └── pubspec.yaml                  # Dependensi & registrasi assets/brand/
└── README.md                         # Dokumentasi utama repository
```

Dokumentasi ringkas khusus tiap bagian juga tersedia pada [`backend/README.md`](backend/README.md) dan [`frontend/README.md`](frontend/README.md).

---

## Persyaratan Instalasi

Pastikan perangkat pengembangan telah memiliki:

- **PHP** `^8.3` beserta ekstensi standar Laravel dan MySQL (`pdo_mysql`, `mbstring`, `openssl`, `tokenizer`, `xml`, `ctype`, `json`, `fileinfo`).
- **Composer** versi terbaru.
- **MySQL** (atau MariaDB yang kompatibel) yang sedang berjalan.
- **Flutter SDK** dengan **Dart SDK `^3.13.5`** dan dukungan **Flutter Web** aktif.
- **Git** untuk melakukan *clone* repository.
- **Web Browser** modern (misalnya Google Chrome atau Microsoft Edge).

---

## Panduan Instalasi

### 1. Clone Repository

```bash
git clone https://github.com/Kouga-Kun/MajorFit.git
cd MajorFit
```

### 2. Instalasi Backend Laravel

```bash
cd backend
composer install
```

Salin file konfigurasi contoh menjadi `.env`:

```bash
# macOS / Linux / Git Bash
cp .env.example .env

# Windows PowerShell
Copy-Item .env.example .env
```

Sesuaikan nilai `.env` dengan lingkungan lokal Anda (jangan pernah menyimpan kredensial pribadi atau produksi ke Git):

```env
APP_NAME=RuangTumbuh
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000
FRONTEND_URL=http://localhost:5500

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=nama_database_anda
DB_USERNAME=user_database_anda
DB_PASSWORD=password_database_anda

CORS_ALLOWED_ORIGINS=http://localhost:5500,http://127.0.0.1:5500
```

> Untuk seeding akun administrator awal secara kustom, atur `ADMIN_SEED_EMAIL` dan `ADMIN_SEED_PASSWORD` melalui `.env` sesuai kebutuhan lingkungan Anda.

Buat database kosong di MySQL sesuai `DB_DATABASE`, lalu jalankan *generate key*, *migration* aman (hindari `migrate:fresh` pada database yang sudah berisi data aktif), *seeder*, dan *storage symlink*:

```bash
php artisan key:generate
php artisan migrate
php artisan db:seed
php artisan storage:link
```

`DatabaseSeeder` menjalankan seluruh seeder inti secara idempoten (`UserSeeder`, `SdPlatformSeeder`, `InterestExploration132Seeder`, `SdCareersCatalogSeeder`, `HomeActivityBankSeeder`, `PersonalityExplorationSeeder`, `PersonalityEducationSeeder`), serta `SampleFamilySeeder` khusus pada environment `local`/`testing`.

*(Opsional)* Untuk mengimpor Bank Soal Asah Kemampuanku (600 soal) dari file CSV bawaan (`backend/database/data/majorfit_bank_soal_600_soal.csv`) secara idempoten:

```bash
# Pratinjau validasi tanpa menulis ke database
php artisan majorfit:import-question-bank --dry-run

# Eksekusi impor
php artisan majorfit:import-question-bank
```

### 3. Instalasi Frontend Flutter Web

Buka terminal baru pada root repository, lalu masuk ke folder `frontend`:

```bash
cd frontend
flutter pub get
```

---

## Menjalankan Aplikasi

### Mode Pengembangan (Lokal)

1. **Jalankan server API Laravel** (terminal 1, dari folder `backend/`):

   ```bash
   php artisan serve --host=127.0.0.1 --port=8000
   ```

   API akan aktif pada `http://127.0.0.1:8000/api/v1`.

2. **Jalankan Flutter Web** (terminal 2, dari folder `frontend/`):

   ```bash
   flutter run -d chrome --web-port=5500
   ```

   Secara default (`frontend/lib/app/network/api_client.dart`), Flutter Web otomatis mengarah ke `${scheme}://${host}:8000/api/v1`. Jika backend berjalan di host/port berbeda, gunakan *compile-time variable* `API_BASE_URL` **lengkap dengan sufiks `/api/v1`**:

   ```bash
   flutter run -d chrome --web-port=5500 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
   ```

### Build Production (Flutter Web)

Dari folder `frontend/`:

```bash
flutter build web --release --dart-define=API_BASE_URL=https://domain-api-anda/api/v1
```

Hasil build statis tersimpan di `frontend/build/web/` (siap disajikan melalui web server seperti Nginx, Apache, atau layanan static hosting). Pada sisi backend produksi, pastikan `APP_ENV=production`, `APP_DEBUG=false`, kredensial database non-root, serta `CORS_ALLOWED_ORIGINS` dan `SANCTUM_STATEFUL_DOMAINS` dibatasi ke domain frontend produksi.

---

## Menjalankan Pengujian

### Frontend (`frontend/`)

```bash
# Analisis statis & lint Dart/Flutter
flutter analyze

# Menjalankan seluruh widget, brand, layout & integration test
flutter test

# Memverifikasi kompilasi rilis web
flutter build web --release
```

### Backend (`backend/`)

```bash
# Menjalankan seluruh feature & unit test PHPUnit
php artisan test
```

**Catatan verifikasi terbaru pada repository:**
- `flutter analyze`: **0 masalah**
- `flutter test`: **65/65 tes lulus** (`13` file test)
- `flutter build web --release`: **berhasil** (`frontend/build/web/`)
- `php artisan test`: **60/60 tes lulus**, `2,630` *assertions* (`13` file test)

---

## Brand Identity

<p align="left">
  <img src="frontend/assets/brand/ruangtumbuh_logo_symbol.png" alt="Simbol Pertumbuhan RuangTumbuh" width="64">
</p>

- **Nama Merek:** `RuangTumbuh` (penulisan resmi tanpa spasi)
- **Tagline:** *Setiap Anak Punya Ruang untuk Bertumbuh.*
- **Tipografi Utama:** `Plus Jakarta Sans`
- **Palet Warna Inti (disampling dari logo resmi):**

| Warna | Hex | Peran Utama |
| :--- | :--- | :--- |
| **Deep Navy** | `#023054` | Identitas struktural, judul, tombol utama, sidebar Admin (`#011B30`) |
| **Teal Green** | `#058672` | Pertumbuhan, aksi eksplorasi, aksen aktif, bar progres |
| **Fresh Green** | `#77B648` | Aksen daun pertumbuhan dan tema *Enchanted Forest* |
| **Gold Accent** | `#F1B332` | Bintang apresiasi, lencana, dan highlight CTA |
| **Warm Linen** | `#F6F4EE` | Kanvas latar hangat Parent Mode & halaman publik |

- **Karakter Visual Tiga Mode:**
  - **Admin Mode:** *Professional & Minimal* — struktur Deep Navy yang bersih dan berorientasi data.
  - **Parent Mode:** *Professional, Warm & Accessible* — kanvas linen hangat dengan tipografi lega dan keterbacaan tinggi.
  - **Child Mode:** *Fancy, Expressive & Memorable* — 6 tema dunia geometris berbasis `CustomPainter` tanpa ilustrasi kartun.

Panduan identitas lengkap (25 bagian, filosofi logo, daftar 9 variasi PNG transparan di `frontend/assets/brand/`, ukuran minimum, *clear space*, serta panduan *Do/Don't*) terdokumentasi di [`docs/RUANGTUMBUH_BRAND_GUIDELINE.md`](docs/RUANGTUMBUH_BRAND_GUIDELINE.md).

---

## Screenshots

File screenshot tampilan antarmuka terbaru RuangTumbuh **belum ditambahkan** ke dalam repository. Bagian ini disediakan agar dokumentasi visual dapat langsung dilengkapi setelah tangkapan layar aktual diambil (disarankan disimpan di `docs/screenshots/`).

| Halaman | Lokasi File yang Disarankan | Status |
| :--- | :--- | :--- |
| **Landing & Login** | `docs/screenshots/landing-login.png` | Belum tersedia |
| **Parent Dashboard** | `docs/screenshots/parent-dashboard.png` | Belum tersedia |
| **Child Dashboard (Child Mode)** | `docs/screenshots/child-dashboard.png` | Belum tersedia |
| **Pengaturan Tema Anak (Theme Studio)** | `docs/screenshots/parent-theme-studio.png` | Belum tersedia |
| **Admin Dashboard** | `docs/screenshots/admin-dashboard.png` | Belum tersedia |

---

## Status Pengembangan

### Telah Diimplementasikan
- Autentikasi terpadu Laravel Sanctum, *role-based access control* (`parent`, `admin`), isolasi kepemilikan anak, dan penguncian keluar Child Mode berbasis PIN orang tua.
- Modul **Kenali Minatku (132 pertanyaan, 11 bidang)**, **Kenali Kepribadianku (6 dimensi + edukasi spektrum & tabel 4 istilah adaptif)**, **Asah Kemampuanku (Bank Soal 600 butir + review workflow & impor CSV)**, dan **Jelajahi Cita-citaku (200 profesi + rekomendasi personal)**.
- **Rekomendasi Ide Kegiatan di Rumah**, **Panduan Orang Tua** (*Markdown renderer*), **Laporan Perkembangan Berkala (7/30/90 hari)**, **Pencapaian & Bintang**, serta **Ringkasan Riwayat Aktivitas** bebas metadata mentah.
- **Rebranding penuh ke RuangTumbuh**: aset logo PNG transparan master & variasi, favicon multi-ukuran (`16/32/48/64px`), `favicon.ico`, `apple-touch-icon.png`, ikon PWA + *maskable*, boot screen logo lengkap, design system 3 mode, 6 tema anak, dan Global Skeleton Loading UI.

### Masih Dapat Dilengkapi
- Penambahan tangkapan layar aktual UI pada `docs/screenshots/`.
- Konfigurasi deployment produksi (domain, HTTPS, SMTP email nyata, dan CI/CD workflow).
- Verifikasi visual manual langsung pada browser desktop & mobile untuk seluruh alur interaksi serta instalasi PWA.

---

## Lisensi

Belum terdapat file `LICENSE` khusus pada root repository ini. File `backend/composer.json` masih memuat nilai bawaan *skeleton* Laravel (`MIT`). Apabila repository akan dipublikasikan secara terbuka, tambahkan file `LICENSE` resmi di root repository sesuai ketentuan pemilik project.

---

## Kontributor

Berdasarkan riwayat commit pada repository Git ini:

- **Harits Tsaqif**
