import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';

class ParentGuideVisualStyle {
  final String code;
  final String displayLabel;
  final IconData icon;
  final Color accent;
  final Color accentDeep;
  final Color surfaceStart;
  final Color surfaceEnd;
  final Color badgeBg;

  const ParentGuideVisualStyle({
    required this.code,
    required this.displayLabel,
    required this.icon,
    required this.accent,
    required this.accentDeep,
    required this.surfaceStart,
    required this.surfaceEnd,
    required this.badgeBg,
  });
}

ParentGuideVisualStyle resolveGuideVisualStyle({
  String? categoryCode,
  String? categoryName,
  String? title,
}) {
  final code = (categoryCode ?? '').toUpperCase().trim();
  final lowerTitle = (title ?? '').toLowerCase();

  // Check independence / self-reliance topic cue when category is general/social
  if (lowerTitle.contains('kemandirian') || lowerTitle.contains('transisi')) {
    return const ParentGuideVisualStyle(
      code: 'INDEPENDENCE',
      displayLabel: 'Pengembangan Kemandirian',
      icon: Icons.explore_outlined,
      accent: Color(0xFF0F294A),
      accentDeep: Color(0xFF091B33),
      surfaceStart: Color(0xFFEAF1FA),
      surfaceEnd: Color(0xFFDCE8F7),
      badgeBg: Color(0xFFEFF6FF),
    );
  }

  return switch (code) {
    'ART' => ParentGuideVisualStyle(
        code: 'ART',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Seni & Kreativitas',
        icon: Icons.palette_outlined,
        accent: const Color(0xFF6D4AFF),
        accentDeep: const Color(0xFF4328B8),
        surfaceStart: const Color(0xFFF3F0FF),
        surfaceEnd: const Color(0xFFE6E0FF),
        badgeBg: const Color(0xFFF5F3FF),
      ),
    'LOGIC' => ParentGuideVisualStyle(
        code: 'LOGIC',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Logika, Angka & Teknologi',
        icon: Icons.extension_outlined,
        accent: const Color(0xFF2563EB),
        accentDeep: const Color(0xFF1E3A8A),
        surfaceStart: const Color(0xFFEFF6FF),
        surfaceEnd: const Color(0xFFDBEAFE),
        badgeBg: const Color(0xFFEFF6FF),
      ),
    'NATURE' => ParentGuideVisualStyle(
        code: 'NATURE',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Alam, Sains & Eksplorasi',
        icon: Icons.eco_outlined,
        accent: const Color(0xFF0D9488),
        accentDeep: const Color(0xFF115E59),
        surfaceStart: const Color(0xFFECFEFA),
        surfaceEnd: const Color(0xFFD1FAF0),
        badgeBg: const Color(0xFFF0FDFA),
      ),
    'SOCIAL' => ParentGuideVisualStyle(
        code: 'SOCIAL',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Kepedulian Sosial & Kerja Sama',
        icon: Icons.diversity_3_outlined,
        accent: const Color(0xFF0E7490),
        accentDeep: const Color(0xFF155E75),
        surfaceStart: const Color(0xFFECFEFF),
        surfaceEnd: const Color(0xFFCFFAFE),
        badgeBg: const Color(0xFFECFEFF),
      ),
    'STORY' => ParentGuideVisualStyle(
        code: 'STORY',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Bahasa, Cerita & Komunikasi',
        icon: Icons.auto_stories_outlined,
        accent: const Color(0xFF1D4ED8),
        accentDeep: const Color(0xFF1E3A8A),
        surfaceStart: const Color(0xFFF1F5FD),
        surfaceEnd: const Color(0xFFDFEAFD),
        badgeBg: const Color(0xFFEFF6FF),
      ),
    'MAKER' => ParentGuideVisualStyle(
        code: 'MAKER',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Prakarya, Bangunan & Gerak',
        icon: Icons.architecture_outlined,
        accent: const Color(0xFF0F766E),
        accentDeep: const Color(0xFF134E4A),
        surfaceStart: const Color(0xFFF0FAF8),
        surfaceEnd: const Color(0xFFD5F2EC),
        badgeBg: const Color(0xFFF0FDFA),
      ),
    _ => ParentGuideVisualStyle(
        code: 'GENERAL',
        displayLabel: categoryName?.isNotEmpty == true ? categoryName! : 'Pendampingan Belajar',
        icon: Icons.menu_book_outlined,
        accent: MajorFitColors.navy,
        accentDeep: MajorFitColors.navyDark,
        surfaceStart: const Color(0xFFEEF3FA),
        surfaceEnd: const Color(0xFFDFE9F6),
        badgeBg: const Color(0xFFF1F5F9),
      ),
  };
}

String editorialGradeBandLabel(String? band) {
  return switch (band) {
    '1-2' => 'Kelas 1–2 SD',
    '3-4' => 'Kelas 3–4 SD',
    '5-6' => 'Kelas 5–6 SD',
    _ => 'Semua Jenjang SD',
  };
}

class ParentGuideCoverArt extends StatelessWidget {
  final ParentGuideVisualStyle style;
  final String gradeLabel;
  final double height;
  final bool showGradePill;
  final BorderRadius borderRadius;

  const ParentGuideCoverArt({
    super.key,
    required this.style,
    required this.gradeLabel,
    this.height = 148,
    this.showGradePill = true,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(18)),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft, refined editorial canvas gradient
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [style.surfaceStart, style.surfaceEnd],
                ),
              ),
            ),

            // Category-specific subtle vector composition
            CustomPaint(
              painter: _EditorialMotifPainter(
                code: style.code,
                accent: style.accent,
                accentDeep: style.accentDeep,
              ),
            ),

            // Clean framed focal emblem on center-right / center
            Center(
              child: Container(
                width: height >= 170 ? 74 : 62,
                height: height >= 170 ? 74 : 62,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: style.accent.withValues(alpha: 0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: style.accentDeep.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  style.icon,
                  color: style.accent,
                  size: height >= 170 ? 34 : 28,
                ),
              ),
            ),

            // Subtle frosted grade badge on top-left
            if (showGradePill)
              Positioned(
                top: 12,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: style.accent.withValues(alpha: 0.16)),
                  ),
                  child: Text(
                    gradeLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: MajorFitColors.navy,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),

            // Hairline bottom divider separating cover from white card body
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 1,
                color: style.accent.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialMotifPainter extends CustomPainter {
  final String code;
  final Color accent;
  final Color accentDeep;

  _EditorialMotifPainter({
    required this.code,
    required this.accent,
    required this.accentDeep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final softFill = Paint()
      ..color = accent.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    final fineStroke = Paint()
      ..color = accent.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final subtleWhite = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    switch (code) {
      case 'ART':
        // Sweeping organic brushstroke arcs & soft color spheres
        final curve = Path()
          ..moveTo(-10, size.height * 0.78)
          ..quadraticBezierTo(size.width * 0.35, size.height * 0.25, size.width * 0.72, size.height * 0.56)
          ..quadraticBezierTo(size.width * 0.9, size.height * 0.72, size.width + 10, size.height * 0.3);
        canvas.drawPath(curve, fineStroke..strokeWidth = 2.0);
        canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.25), 34, softFill);
        canvas.drawCircle(Offset(size.width * 0.16, size.height * 0.85), 42, subtleWhite);
        canvas.drawCircle(Offset(size.width * 0.76, size.height * 0.78), 10, Paint()..color = accent.withValues(alpha: 0.2));
        canvas.drawCircle(Offset(size.width * 0.24, size.height * 0.34), 7, Paint()..color = accentDeep.withValues(alpha: 0.16));

      case 'LOGIC':
        // Subtle geometric dot matrix + puzzle/node arcs
        final dotPaint = Paint()..color = accent.withValues(alpha: 0.15);
        for (double x = 22; x < size.width; x += 26) {
          for (double y = 18; y < size.height; y += 24) {
            canvas.drawCircle(Offset(x, y), 1.6, dotPaint);
          }
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(size.width * 0.84, size.height * 0.34), width: 58, height: 58),
            const Radius.circular(14),
          ),
          fineStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(size.width * 0.16, size.height * 0.78), width: 64, height: 42),
            const Radius.circular(12),
          ),
          softFill,
        );

      case 'NATURE':
        // Botanical leaf arcs & concentric observation rings
        canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.5), 54, fineStroke);
        canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.5), 76, fineStroke..color = accent.withValues(alpha: 0.09));
        final leafLeft = Path()
          ..moveTo(0, size.height)
          ..quadraticBezierTo(size.width * 0.14, size.height * 0.35, size.width * 0.34, size.height * 0.92)
          ..close();
        canvas.drawPath(leafLeft, softFill);
        final leafRight = Path()
          ..moveTo(size.width, 0)
          ..quadraticBezierTo(size.width * 0.78, size.height * 0.45, size.width * 0.96, size.height * 0.85)
          ..lineTo(size.width, size.height * 0.85)
          ..close();
        canvas.drawPath(leafRight, subtleWhite);

      case 'SOCIAL':
        // Harmonious overlapping circles symbolizing connection & empathy
        canvas.drawCircle(Offset(size.width * 0.24, size.height * 0.62), 46, softFill);
        canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.42), 52, softFill);
        canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.52), 34, fineStroke);
        canvas.drawCircle(Offset(size.width * 0.29, size.height * 0.56), 28, fineStroke);

      case 'STORY':
        // Stylized open-book horizon lines & soft page waves
        final pageWave1 = Path()
          ..moveTo(0, size.height * 0.72)
          ..quadraticBezierTo(size.width * 0.25, size.height * 0.56, size.width * 0.5, size.height * 0.72)
          ..quadraticBezierTo(size.width * 0.75, size.height * 0.56, size.width, size.height * 0.72)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(pageWave1, softFill);
        for (int i = 0; i < 3; i++) {
          final y = size.height * (0.26 + i * 0.14);
          canvas.drawLine(Offset(size.width * 0.72, y), Offset(size.width * 0.9, y), fineStroke);
        }

      case 'MAKER':
        // Crisp architectural blueprint lines & structural blocks
        for (double x = 0; x < size.width; x += 36) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = accent.withValues(alpha: 0.06)..strokeWidth = 1);
        }
        for (double y = 0; y < size.height; y += 36) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = accent.withValues(alpha: 0.06)..strokeWidth = 1);
        }
        canvas.drawRect(Rect.fromLTWH(size.width * 0.74, size.height * 0.22, 42, 42), fineStroke);
        canvas.drawRect(Rect.fromLTWH(size.width * 0.8, size.height * 0.34, 42, 42), softFill);
        canvas.drawRect(Rect.fromLTWH(size.width * 0.1, size.height * 0.62, 52, 32), subtleWhite);

      default:
        // MajorFit editorial horizon & compass path (INDEPENDENCE / GENERAL)
        final path = Path()
          ..moveTo(0, size.height * 0.82)
          ..cubicTo(
            size.width * 0.3,
            size.height * 0.45,
            size.width * 0.65,
            size.height * 0.95,
            size.width,
            size.height * 0.32,
          );
        canvas.drawPath(path, fineStroke..strokeWidth = 1.8);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(size.width * 0.86, size.height * 0.24), width: 88, height: 88),
          0,
          math.pi * 1.4,
          false,
          fineStroke,
        );
        canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.78), 38, subtleWhite);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialMotifPainter oldDelegate) {
    return oldDelegate.code != code || oldDelegate.accent != accent;
  }
}
