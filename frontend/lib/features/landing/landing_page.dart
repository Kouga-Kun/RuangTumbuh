import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/majorfit_components.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 960;

    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Navigation Bar
            Container(
              color: MajorFitColors.surface,
              padding: EdgeInsets.symmetric(horizontal: isWide ? 56 : 20, vertical: 16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  RuangTumbuhLogo(
                    variant: width >= 520
                        ? RuangTumbuhLogoVariant.primary
                        : RuangTumbuhLogoVariant.horizontal,
                    height: width >= 520 ? 48 : 32,
                    maxWidth: width >= 520 ? 248 : 164,
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.go('/login'),
                        child: const Text('Masuk'),
                      ),
                      ElevatedButton(
                        onPressed: () => context.go('/register'),
                        child: const Text('Daftar Orang Tua'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Hero Section (refined architectural geometric arcs, zero illustrations)
            GeometricHeroBanner(
              borderRadius: 0,
              border: Border.all(color: Colors.transparent, width: 0),
              gradientColors: const [
                RuangTumbuhColors.primary,
                Color(0xFF044E63),
                RuangTumbuhColors.secondaryDark,
              ],
              glowColor: RuangTumbuhColors.accent,
              boxShadow: MajorFitElevation.none,
              padding: EdgeInsets.symmetric(horizontal: isWide ? 64 : 24, vertical: isWide ? 76 : 44),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Wrap(
                    spacing: 40,
                    runSpacing: 32,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: isWide ? 600 : double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Text(
                                'RuangTumbuh • Setiap Anak Punya Ruang untuk Bertumbuh.',
                                style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Kenali Minat, Bakat & Potensi Buah Hati Sejak Dini dengan Cara yang Menyenangkan.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'RuangTumbuh menghadirkan Child Mode yang adaptif sesuai kelas (1–2, 3–4, dan 5–6 SD) serta Parent Dashboard yang aman untuk mengelola banyak profil anak, memantau perkembangan, dan mendapatkan panduan pendampingan belajar.',
                              style: TextStyle(color: Colors.white70, fontSize: 15.5, height: 1.6),
                            ),
                            const SizedBox(height: 28),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: MajorFitColors.accent,
                                    foregroundColor: MajorFitColors.navyDark,
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                                  ),
                                  onPressed: () => context.go('/register'),
                                  icon: const Icon(Icons.family_restroom_rounded, size: 20),
                                  label: const Text('Mulai Gratis — Daftar Orang Tua', style: TextStyle(fontWeight: FontWeight.w800)),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0x2E011B30),
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white60),
                                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                                  ),
                                  onPressed: () => context.go('/login'),
                                  icon: const Icon(Icons.login_rounded, size: 19),
                                  label: const Text('Sudah Punya Akun'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: isWide ? 420 : double.infinity,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Aman & Dirancang Khusus Keluarga', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                              SizedBox(height: 14),
                              _HeroCheck('Satu akun orang tua dapat mengelola beberapa profil anak'),
                              SizedBox(height: 10),
                              _HeroCheck('Anak tidak memerlukan email atau kata sandi sendiri'),
                              SizedBox(height: 10),
                              _HeroCheck('Child Mode dilindungi PIN Orang Tua saat keluar'),
                              SizedBox(height: 10),
                              _HeroCheck('Konten otomatis menyesuaikan kelas 1–2, 3–4, dan 5–6 SD'),
                              SizedBox(height: 10),
                              _HeroCheck('Laporan berkala & panduan pendampingan praktis di rumah'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3 Age Bands Section
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isWide ? 64 : 20, vertical: 52),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    children: [
                      Text('Pengalaman Belajar Adaptif Sesuai Usia SD', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      const Text(
                        'Satu platform yang otomatis menyesuaikan bahasa, visual, audio, dan tingkat tantangan berdasarkan kelas anak.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 15),
                      ),
                      const SizedBox(height: 32),
                      LayoutBuilder(
                        builder: (ctx, c) {
                          final cols = c.maxWidth >= 900 ? 3 : 1;
                          final cardW = (c.maxWidth - (cols - 1) * 18) / cols;
                          return Wrap(
                            spacing: 18,
                            runSpacing: 18,
                            children: [
                              SizedBox(
                                width: cardW,
                                child: const _BandCard(
                                  badge: 'Kelas 1–2 SD',
                                  title: 'Ceria, Sederhana & Berbasis Audio',
                                  description: 'Bahasa singkat, ilustrasi ramah, narasi suara bantu baca, permainan pendek, dan tombol sentuh besar.',
                                  icon: Icons.volume_up_rounded,
                                  accent: MajorFitColors.amberPrimary,
                                  bg: MajorFitColors.amberSurface,
                                  border: MajorFitColors.amberBorder,
                                ),
                              ),
                              SizedBox(
                                width: cardW,
                                child: const _BandCard(
                                  badge: 'Kelas 3–4 SD',
                                  title: 'Permainan Edukatif & Teka-Teki',
                                  description: 'Petualangan cerita pengenalan minat, teka-teki logika-numerasi, lencana pencapaian, dan eksplorasi hobi.',
                                  icon: Icons.extension_rounded,
                                  accent: MajorFitColors.teal,
                                  bg: MajorFitColors.tealSurface,
                                  border: MajorFitColors.tealBorder,
                                ),
                              ),
                              SizedBox(
                                width: cardW,
                                child: const _BandCard(
                                  badge: 'Kelas 5–6 SD',
                                  title: 'Eksplorasi Minat & Cita-Cita Mendalam',
                                  description: 'Tantangan kemampuan lebih kompleks, pemetaan potensi lebih terstruktur, dan penjelajahan 200 profesi ramah anak.',
                                  icon: Icons.rocket_launch_rounded,
                                  accent: MajorFitColors.blue,
                                  bg: MajorFitColors.blueSurface,
                                  border: MajorFitColors.blueBorder,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              decoration: const BoxDecoration(
                color: MajorFitColors.surface,
                border: Border(top: BorderSide(color: ParentPalette.divider)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RuangTumbuhLogo(
                    variant: RuangTumbuhLogoVariant.horizontal,
                    height: 30,
                  ),
                  SizedBox(height: 10),
                  Text(
                    RuangTumbuhBrand.copyright,
                    style: TextStyle(color: ParentPalette.textMuted, fontSize: 13.5, fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCheck extends StatelessWidget {
  final String text;
  const _HeroCheck(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle_rounded, color: MajorFitColors.accent, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4))),
      ],
    );
  }
}

class _BandCard extends StatelessWidget {
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final Color bg;
  final Color border;

  const _BandCard({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.bg,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 12),
              StatusBadge(label: badge, color: accent, backgroundColor: Colors.white),
            ],
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: MajorFitColors.textPrimary)),
          const SizedBox(height: 8),
          Text(description, style: const TextStyle(fontSize: 13.5, color: MajorFitColors.textSecondary, height: 1.55)),
        ],
      ),
    );
  }
}
