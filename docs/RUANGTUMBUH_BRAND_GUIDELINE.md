# Master Brand Guideline — RuangTumbuh

> **Versi:** 2.0 • **Tanggal:** 8 Desember 2026 • **Status:** Resmi Berlaku  
> **Tagline Resmi:** *"Setiap Anak Punya Ruang untuk Bertumbuh."*

![Logo Utama RuangTumbuh](../frontend/assets/brand/ruangtumbuh_logo_primary.png)

## 1. Nama Merek
- Penulisan resmi: **`RuangTumbuh`** (PascalCase, tanpa spasi).
- Label segmen: `RuangTumbuh SD` (siswa Sekolah Dasar kelas 1–6).

## 2. Tagline
**`Setiap Anak Punya Ruang untuk Bertumbuh.`**

## 3. Deskripsi Merek
RuangTumbuh merupakan platform pendidikan dan eksplorasi anak usia sekolah dasar (kelas 1–6) yang membantu anak mengenali dirinya, mengeksplorasi minat, mengembangkan kemampuan, dan mengenal berbagai kemungkinan masa depan, serta mendampingi orang tua memahami perkembangan buah hati.

## 4. Brand Values
1. **Exploration** — Memberikan kesempatan kepada anak untuk mencoba berbagai hal.
2. **Growth** — Mendukung perkembangan anak secara bertahap.
3. **Discovery** — Membantu anak menemukan hal-hal yang menarik bagi dirinya.
4. **Support** — Melibatkan orang tua dalam perjalanan perkembangan anak.
5. **Inclusivity** — Menghargai perbedaan karakter, minat, dan kemampuan setiap anak.

## 5. Brand Personality
Modern • Profesional • Hangat • Human-centered • Educational • Trustworthy • Creative • Explorative • Memorable.

## 6. Filosofi Logo
- **Tunas & Figur Anak:** Daun terbuka menyerupai anak yang merentangkan tangan — ruang aman untuk mencoba dan bertumbuh.
- **Lapisan Daun Fresh Green (`#77B648`) & Teal (`#058672`):** Pertumbuhan organik, kesegaran belajar, dan rasa ingin tahu.
- **Bintang Empat Sudut Gold (`#F1B332`):** Percikan inspirasi, potensi unik, dan penemuan diri (*discovery*).
- **Wordmark `Ruang` (`#023054`) + `Tumbuh` (`#058672`):** Kepercayaan orang tua berpadu dengan vitalitas tumbuh kembang anak.

## 7. Variasi & Lokasi Aset Logo
Direktori: `frontend/assets/brand/` (dideklarasikan di `frontend/pubspec.yaml`):
- `ruangtumbuh_logo_master.png` (`1024×341`, master asli tanpa perubahan)
- `ruangtumbuh_logo_primary.png` (`844×192`, simbol + wordmark + tagline, latar terang)
- `ruangtumbuh_logo_dark.png` (`844×192`, versi tinta gelap resmi untuk latar terang)
- `ruangtumbuh_logo_horizontal.png` (`840×173`, simbol + wordmark tanpa tagline)
- `ruangtumbuh_logo_light.png` (`844×192`, simbol + wordmark + tagline untuk latar gelap)
- `ruangtumbuh_logo_horizontal_light.png` (`840×173`, horizontal tanpa tagline untuk sidebar gelap)
- `ruangtumbuh_logo_symbol.png` (`512×512`, simbol pertumbuhan murni)
- `ruangtumbuh_logo_monochrome.png` (`844×192`, satu warna Deep Navy `#023054`)
- `ruangtumbuh_favicon.png` (`64×64`, favicon; disalin ke `frontend/web/favicon.png` + PWA `Icon-192/512` & `Icon-maskable-192/512`)

## 8. Aturan Penggunaan Logo
- Clear space minimal setara tinggi huruf `u` pada wordmark.
- Tinggi minimum: `primary >= 42px`, `horizontal >= 24px`, `symbol >= 16px`.
- Wajib menggunakan `BoxFit.contain`, mempertahankan transparansi PNG, dan tidak memberi shadow/gradient tambahan pada gambar logo.
- Akses melalui `RuangTumbuhLogo` (`frontend/lib/core/widgets/common_widgets.dart`) dan `RuangTumbuhAssets` (`frontend/lib/app/theme/brand_config.dart`).

## 9. Master Color Palette (`RuangTumbuhColors`)
- Primary (Deep Navy): `#023054` | Light `#0E4D7A` | Dark `#011B30` | Soft `#E7EFF5`
- Secondary (Teal Green): `#058672` | Light `#14A38D` | Dark `#046456` | Soft `#E4F4F1` | OnDark `#2DD4BF`
- Growth (Fresh Green): `#77B648` | Dark `#437121` | Soft `#EEF7E6`
- Accent (Gold Spark): `#F1B332` | Warm `#D99816` | Dark `#915F00` | Soft `#FEF6E2` | Border `#F0D084`
- Background: `#F6F4EE` (Parent/Public) | `#F2F5F7` (Admin) | Surface `#FFFFFF` | Elevated `#FBF9F5`
- Text: Primary `#0F1E2E` | Secondary `#334155` | Muted `#52606D` | Disabled `#94A3B8`
- Border `#E1DDD2` | BorderStrong `#C8C2B4` | Divider `#EAE6DC`
- Semantic: Success `#2B7A4B` | Warning `#B7790A` | Error `#DC2626` | Info `#0E6BA8`

## 10. Typography (`Plus Jakarta Sans`)
- **Admin:** Heading `22px`, Section `17.5px`, Body `13.5px`, Caption `12px`.
- **Parent:** Heading `26–32px` (`29px`), Section `20–24px` (`22px`), Body `16–18px` (`16px`), Label `14–16px` (`14.5px`), Caption `>= 14px`.
- **Child:** Heading `28–36px` (`32px`), Section `21–26px` (`23px`), Body `16–19px` (`17px`), Button `16–18px` (`16px`), Caption `>= 14px`.

## 11. Iconography
Material Rounded (`*_rounded`, `*_outlined`). Tanpa ilustrasi/maskot/kartun pada fase ini.

## 12. Spacing System (`MajorFitSpacing`)
Grid `4px/8px`: `4, 8, 12, 16, 20, 24, 32, 44`. Page padding: Desktop `28`, Tablet `22`, Mobile `16`.

## 13. Border Radius (`MajorFitRadius`)
`xs: 6`, `sm: 8`, `md: 12`, `lg: 16`, `xl: 20`, `xxl: 24`, `pill: 999`.

## 14. Elevation (`MajorFitElevation`)
`none`, `hairline`, `card`, `cardWarm`, `cardHover`, `dialog`, `softGlow`.

## 15. Background System
Admin netral `#F2F5F7`; Parent linen hangat `#F6F4EE`; Child Mode gradien berlapis + pola geometris `CustomPainter` tanpa ilustrasi.

## 16. Button System
Primary `#023054` / `spec.primary`; Secondary `OutlinedButton` (di atas gradien gelap wajib memakai `backgroundColor` gelap semi-transparan `#380F172A`); CTA hero emas `#F1B332` dengan teks `#011B30`.

## 17. Card System
Admin KPI radius `12px`; Parent activity summary card full-width dengan aksen garis kiri `3.5px`; Child adventure card radius `20px`.

## 18. Navigation System
Admin sidebar gelap `#011B30`; Parent sidebar terang `#FDFCFA` + drawer mobile; Child Mode tanpa navbar horizontal (navigasi via kartu dashboard & tombol kembali kontekstual).

## 19. Admin Mode
Profesional, minimalis, berorientasi data (`MajorFitTheme.buildAdmin()`).

## 20. Parent Mode
Hangat, tenang, elegan, keterbacaan tinggi (`MajorFitTheme.buildParent()`).

## 21. Child Mode
Ekspresif, penuh warna terarah, pola geometris abstrak, nol ilustrasi (`MajorFitTheme.buildChild(spec)`).

## 22. Theme Customization (6 Tema Anak)
`sky` (*Dreamy Sky*, default), `galaxy` (*Galaxy Explorer*, alias `violet`), `ocean` (*Ocean Adventure*, alias `teal` — selaras RuangTumbuh), `forest` (*Enchanted Forest*, alias `emerald` — selaras RuangTumbuh), `sunset` (*Sunset Adventure*, alias `amber`), `rose` (*Coral Aurora*). Disimpan per profil anak via API tanpa menghapus data lama.

## 23. Accessibility
Kontras teks WCAG AA/AAA (`16.5:1` / `12.6:1`), dukungan `prefers-reduced-motion`, `Semantics` pada seluruh logo, target sentuh `>= 46–48px`.

## 24. Responsive Design
Diuji pada `1440px`, `1024px`, `768px`, dan `390px` tanpa horizontal overflow.

## 25. Do & Don't
- **Do:** Gunakan aset PNG asli (`RuangTumbuhLogo`), `logo_light` pada latar gelap, `horizontal`/`symbol` pada slot ringkas, penulisan konsisten `RuangTumbuh`.
- **Don't:** Mendistorsi rasio, menaruh `logo_primary` gelap pada background gelap, memaksa tagline di ruang sempit, menambahkan efek shadow/glow pada logo, atau mencampur nama `MajorFit` di antarmuka pengguna.
