# RuangTumbuh — Frontend (Flutter Web)

Aplikasi frontend web **RuangTumbuh** (*"Setiap Anak Punya Ruang untuk Bertumbuh."*) yang dibangun dengan **Flutter Web**, **Riverpod**, **GoRouter**, dan **Dio**.

> Package Dart internal tetap menggunakan nama `majorfit_web` pada [`pubspec.yaml`](pubspec.yaml) untuk menjaga kompatibilitas import di seluruh project. Untuk dokumentasi lengkap platform, arsitektur, dan fitur, lihat [`../README.md`](../README.md).

## Perintah Utama

```bash
# 1. Pasang dependensi & refresh manifest aset (assets/brand/)
flutter pub get

# 2. Jalankan secara lokal di Chrome
flutter run -d chrome --web-port=5500

# Opsional: tentukan API_BASE_URL secara eksplisit (sertakan /api/v1)
flutter run -d chrome --web-port=5500 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1

# 3. Analisis statis & pengujian
flutter analyze
flutter test

# 4. Build produksi web (output di build/web/)
flutter build web --release
```

## Referensi Penting

- Konfigurasi brand & aset logo: [`lib/app/theme/brand_config.dart`](lib/app/theme/brand_config.dart)
- Aset logo PNG transparan: `assets/brand/`
- Favicon multi-ukuran, `favicon.ico`, & ikon PWA: `web/`
- Panduan identitas merek: [`../docs/RUANGTUMBUH_BRAND_GUIDELINE.md`](../docs/RUANGTUMBUH_BRAND_GUIDELINE.md)
