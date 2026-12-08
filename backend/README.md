# RuangTumbuh — Backend (Laravel REST API)

Backend REST API (`/api/v1/*`) untuk platform **RuangTumbuh** (*"Setiap Anak Punya Ruang untuk Bertumbuh."*) menggunakan **Laravel `^13.17`**, **PHP `^8.3`**, **Laravel Sanctum `^4.5`**, dan **MySQL**.

> Untuk dokumentasi lengkap platform, arsitektur, dan seluruh fitur, lihat [`../README.md`](../README.md).

## Perintah Utama

```bash
# 1. Pasang dependensi PHP
composer install

# 2. Salin konfigurasi environment lalu sesuaikan variabel database
cp .env.example .env
php artisan key:generate

# 3. Jalankan migration aman & seeder idempoten
php artisan migrate
php artisan db:seed
php artisan storage:link

# 4. Opsional: impor CSV Bank Soal 600 butir (idempoten)
php artisan majorfit:import-question-bank --dry-run
php artisan majorfit:import-question-bank

# 5. Jalankan server API lokal
php artisan serve --host=127.0.0.1 --port=8000

# 6. Jalankan seluruh pengujian PHPUnit
php artisan test
```

> Hindari menjalankan `php artisan migrate:fresh` pada database yang sudah berisi data aktif karena akan menghapus seluruh isi tabel.
