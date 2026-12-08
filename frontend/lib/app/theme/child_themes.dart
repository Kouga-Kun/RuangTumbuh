import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Pure abstract geometric background pattern styles (NO illustrations).
enum ChildPatternStyle {
  dreamySkyArcs,
  constellations,
  oceanWaves,
  forestLattice,
  sunsetHorizons,
  coralRipples,
}

/// Complete 14+ token visual theme specification for an individual child profile.
@immutable
class ChildThemeSpec {
  final String code;
  final List<String> legacyAliases;
  final String name;
  final String subtitle;
  final String moodLabel;
  final IconData icon;
  final bool isDefault;
  final bool isDarkCanvas;

  // Core colors
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color deep;
  final Color soft;

  // Background & surfaces
  final Color canvasBase;
  final List<Color> backgroundGradient;
  final Color surface;
  final Color cardBackground;
  final Color cardBorder;
  final Color borderStrong;

  // Navigation & hero
  final Color topBarBackground;
  final Color topBarBorder;
  final Color topBarText;
  final Color topBarSubtext;
  final Color navStripBackground;
  final Color navItemBackground;
  final Color navItemBorder;
  final Color navSelectedBackground;
  final Color navSelectedForeground;
  final List<Color> heroGradient;

  // Progress & glow
  final Color progressTrack;
  final Color progressFill;
  final Color glowPrimary;
  final Color glowSecondary;
  final Color patternColor;
  final ChildPatternStyle patternStyle;

  // Contrast-aware text placed directly on canvas (outside cards)
  final Color canvasTextColor;
  final Color canvasSubtextColor;

  // Skeleton tokens harmonizing with the active child theme
  final Color skeletonBase;
  final Color skeletonHighlight;
  final Color skeletonCardBg;
  final Color skeletonCardBorder;

  const ChildThemeSpec({
    required this.code,
    this.legacyAliases = const [],
    required this.name,
    required this.subtitle,
    required this.moodLabel,
    required this.icon,
    this.isDefault = false,
    this.isDarkCanvas = false,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.deep,
    required this.soft,
    required this.canvasBase,
    required this.backgroundGradient,
    required this.surface,
    required this.cardBackground,
    required this.cardBorder,
    required this.borderStrong,
    required this.topBarBackground,
    required this.topBarBorder,
    required this.topBarText,
    required this.topBarSubtext,
    required this.navStripBackground,
    required this.navItemBackground,
    required this.navItemBorder,
    required this.navSelectedBackground,
    required this.navSelectedForeground,
    required this.heroGradient,
    required this.progressTrack,
    required this.progressFill,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.patternColor,
    required this.patternStyle,
    required this.canvasTextColor,
    required this.canvasSubtextColor,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.skeletonCardBg,
    required this.skeletonCardBorder,
  });

  List<Color> get previewSwatches => [primary, secondary, accent];
}

/// Curated Child Mode worlds — each has distinct gradient depth, abstract geometric
/// pattern, navigation styling, contrast, and matching skeleton colors.
/// Zero illustrations. Full backwards compatibility with legacy DB `theme_color` codes.
const List<ChildThemeSpec> kChildThemeSpecs = [
  // 1. Dreamy Sky (Default / Safe Fallback — code: 'sky')
  ChildThemeSpec(
    code: 'sky',
    name: 'Dreamy Sky',
    subtitle: 'Langit biru lembut & lavender cerah yang lapang dan menenangkan.',
    moodLabel: 'Default • Cerah & Ringan',
    icon: Icons.wb_cloudy_rounded,
    isDefault: true,
    primary: Color(0xFF2563EB),
    secondary: Color(0xFF6366F1),
    accent: Color(0xFF0EA5E9),
    deep: Color(0xFF172554),
    soft: Color(0xFFE8F0FE),
    canvasBase: Color(0xFFEEF4FF),
    backgroundGradient: [
      Color(0xFFEAF2FF),
      Color(0xFFF2EFFF),
      Color(0xFFF6FAFF),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFCFFFFFF),
    cardBorder: Color(0xFFC8DAFB),
    borderStrong: Color(0xFF93B7F6),
    topBarBackground: Color(0xF5FFFFFF),
    topBarBorder: Color(0xFFD5E3FC),
    topBarText: Color(0xFF172554),
    topBarSubtext: Color(0xFF4B5E86),
    navStripBackground: Color(0xCCE5EEFF),
    navItemBackground: Color(0xF2FFFFFF),
    navItemBorder: Color(0xFFC9DBFA),
    navSelectedBackground: Color(0xFF2563EB),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF1D4ED8),
      Color(0xFF3B6EF2),
      Color(0xFF5B5CE6),
    ],
    progressTrack: Color(0xFFDBE7FE),
    progressFill: Color(0xFF2563EB),
    glowPrimary: Color(0xFF60A5FA),
    glowSecondary: Color(0xFFA5B4FC),
    patternColor: Color(0xFF3B82F6),
    patternStyle: ChildPatternStyle.dreamySkyArcs,
    canvasTextColor: Color(0xFF172554),
    canvasSubtextColor: Color(0xFF3E5078),
    skeletonBase: Color(0xFFDBE6FA),
    skeletonHighlight: Color(0xFFF0F5FF),
    skeletonCardBg: Color(0xFFFFFFFF),
    skeletonCardBorder: Color(0xFFD1DFFA),
  ),

  // 2. Galaxy Explorer (code: 'galaxy', legacy alias: 'violet')
  ChildThemeSpec(
    code: 'galaxy',
    legacyAliases: ['violet'],
    name: 'Galaxy Explorer',
    subtitle: 'Nuansa antariksa navy-indigo dengan kilau ungu lembut & rasi geometris.',
    moodLabel: 'Imajinatif • Antariksa',
    icon: Icons.auto_awesome_rounded,
    isDarkCanvas: true,
    primary: Color(0xFF6D28D9),
    secondary: Color(0xFF38BDF8),
    accent: Color(0xFFFBBF24),
    deep: Color(0xFF1E1B4B),
    soft: Color(0xFFEDE9FE),
    canvasBase: Color(0xFF131A36),
    backgroundGradient: [
      Color(0xFF0E1530),
      Color(0xFF1C1E4A),
      Color(0xFF162447),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFAFFFFFF),
    cardBorder: Color(0xFFC7B8FA),
    borderStrong: Color(0xFFA78BFA),
    topBarBackground: Color(0xEE121936),
    topBarBorder: Color(0xFF333B6B),
    topBarText: Color(0xFFF8FAFC),
    topBarSubtext: Color(0xFFC4CBF0),
    navStripBackground: Color(0xCC182046),
    navItemBackground: Color(0x22FFFFFF),
    navItemBorder: Color(0x44A5B4FC),
    navSelectedBackground: Color(0xFF7C3AED),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF312E81),
      Color(0xFF5B21B6),
      Color(0xFF1D4ED8),
    ],
    progressTrack: Color(0xFFDDD6FE),
    progressFill: Color(0xFF7C3AED),
    glowPrimary: Color(0xFF8B5CF6),
    glowSecondary: Color(0xFF38BDF8),
    patternColor: Color(0xFFC4B5FD),
    patternStyle: ChildPatternStyle.constellations,
    canvasTextColor: Color(0xFFF8FAFC),
    canvasSubtextColor: Color(0xFFC9D2F5),
    skeletonBase: Color(0xFF313A6E),
    skeletonHighlight: Color(0xFF475291),
    skeletonCardBg: Color(0xFF1D244D),
    skeletonCardBorder: Color(0xFF3A447B),
  ),

  // 3. Ocean Adventure (code: 'ocean', legacy alias: 'teal') — harmonized with RuangTumbuh Teal & Deep Navy
  ChildThemeSpec(
    code: 'ocean',
    legacyAliases: ['teal'],
    name: 'Ocean Adventure',
    subtitle: 'Gradasi biru samudra & tosca segar khas RuangTumbuh dengan pola gelombang abstrak.',
    moodLabel: 'Segar • Penjelajah',
    icon: Icons.waves_rounded,
    primary: Color(0xFF0A7C86),
    secondary: Color(0xFF0E6BA8),
    accent: Color(0xFFF1B332),
    deep: Color(0xFF023054),
    soft: Color(0xFFD8F2EE),
    canvasBase: Color(0xFFE7F6F4),
    backgroundGradient: [
      Color(0xFFE0F4F5),
      Color(0xFFE7F9F5),
      Color(0xFFF2FBFA),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFCFFFFFF),
    cardBorder: Color(0xFFAADED7),
    borderStrong: Color(0xFF5BC2B5),
    topBarBackground: Color(0xF5FFFFFF),
    topBarBorder: Color(0xFFBCE6E1),
    topBarText: Color(0xFF023054),
    topBarSubtext: Color(0xFF2B6168),
    navStripBackground: Color(0xCCD5F0EC),
    navItemBackground: Color(0xF2FFFFFF),
    navItemBorder: Color(0xFFAEE0D9),
    navSelectedBackground: Color(0xFF058672),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF023054),
      Color(0xFF04646F),
      Color(0xFF058672),
    ],
    progressTrack: Color(0xFFCCEFE9),
    progressFill: Color(0xFF058672),
    glowPrimary: Color(0xFF2DD4BF),
    glowSecondary: Color(0xFFF1B332),
    patternColor: Color(0xFF058672),
    patternStyle: ChildPatternStyle.oceanWaves,
    canvasTextColor: Color(0xFF023054),
    canvasSubtextColor: Color(0xFF285861),
    skeletonBase: Color(0xFFCCEAE6),
    skeletonHighlight: Color(0xFFEBF8F6),
    skeletonCardBg: Color(0xFFFFFFFF),
    skeletonCardBorder: Color(0xFFBBE2DC),
  ),

  // 4. Enchanted Forest (code: 'forest', legacy alias: 'emerald') — harmonized with RuangTumbuh Fresh Green & Teal
  ChildThemeSpec(
    code: 'forest',
    legacyAliases: ['emerald'],
    name: 'Enchanted Forest',
    subtitle: 'Hijau daun segar & zamrud alami dengan kisi lengkung geometris yang teduh.',
    moodLabel: 'Teduh • Fokus Alami',
    icon: Icons.park_rounded,
    primary: Color(0xFF058672),
    secondary: Color(0xFF77B648),
    accent: Color(0xFFF1B332),
    deep: Color(0xFF044D40),
    soft: Color(0xFFE2F5E5),
    canvasBase: Color(0xFFECF7EC),
    backgroundGradient: [
      Color(0xFFE5F5EA),
      Color(0xFFEFF8E8),
      Color(0xFFF7FBF4),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFCFFFFFF),
    cardBorder: Color(0xFFB7E2C2),
    borderStrong: Color(0xFF77B648),
    topBarBackground: Color(0xF5FFFFFF),
    topBarBorder: Color(0xFFC5E8CD),
    topBarText: Color(0xFF044D40),
    topBarSubtext: Color(0xFF2F644C),
    navStripBackground: Color(0xCCD9F0DF),
    navItemBackground: Color(0xF2FFFFFF),
    navItemBorder: Color(0xFFB9E1C4),
    navSelectedBackground: Color(0xFF058672),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF045147),
      Color(0xFF058672),
      Color(0xFF5D9C34),
    ],
    progressTrack: Color(0xFFD5F1DC),
    progressFill: Color(0xFF058672),
    glowPrimary: Color(0xFF77B648),
    glowSecondary: Color(0xFFF1B332),
    patternColor: Color(0xFF4F9430),
    patternStyle: ChildPatternStyle.forestLattice,
    canvasTextColor: Color(0xFF044D40),
    canvasSubtextColor: Color(0xFF295B45),
    skeletonBase: Color(0xFFD2ECDA),
    skeletonHighlight: Color(0xFFEEF9F0),
    skeletonCardBg: Color(0xFFFFFFFF),
    skeletonCardBorder: Color(0xFFC1E4CC),
  ),

  // 5. Sunset Adventure (code: 'sunset', legacy alias: 'amber')
  ChildThemeSpec(
    code: 'sunset',
    legacyAliases: ['amber'],
    name: 'Sunset Adventure',
    subtitle: 'Oranye senja, peach & koral hangat dengan lengkung cakrawala ceria.',
    moodLabel: 'Hangat • Penuh Energi',
    icon: Icons.wb_twilight_rounded,
    primary: Color(0xFFD9531E),
    secondary: Color(0xFFD97706),
    accent: Color(0xFFE11D48),
    deep: Color(0xFF7C2D12),
    soft: Color(0xFFFFECD9),
    canvasBase: Color(0xFFFFF4EA),
    backgroundGradient: [
      Color(0xFFFFEEE0),
      Color(0xFFFFF5E6),
      Color(0xFFFFFAF4),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFCFFFFFF),
    cardBorder: Color(0xFFF9CFAF),
    borderStrong: Color(0xFFF4A874),
    topBarBackground: Color(0xF5FFFFFF),
    topBarBorder: Color(0xFFFAD8BE),
    topBarText: Color(0xFF7C2D12),
    topBarSubtext: Color(0xFF8C4A2B),
    navStripBackground: Color(0xCCFEE8D6),
    navItemBackground: Color(0xF2FFFFFF),
    navItemBorder: Color(0xFFF6CBB0),
    navSelectedBackground: Color(0xFFD9531E),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF9A3412),
      Color(0xFFD9531E),
      Color(0xFFE07A22),
    ],
    progressTrack: Color(0xFFFEE5CE),
    progressFill: Color(0xFFEA580C),
    glowPrimary: Color(0xFFFB923C),
    glowSecondary: Color(0xFFFBBF24),
    patternColor: Color(0xFFEA580C),
    patternStyle: ChildPatternStyle.sunsetHorizons,
    canvasTextColor: Color(0xFF6B240E),
    canvasSubtextColor: Color(0xFF874228),
    skeletonBase: Color(0xFFF7E1CE),
    skeletonHighlight: Color(0xFFFFF5EC),
    skeletonCardBg: Color(0xFFFFFFFF),
    skeletonCardBorder: Color(0xFFF5D8C0),
  ),

  // 6. Coral Aurora (code: 'rose' — preserves legacy 'rose' preference with distinct identity)
  ChildThemeSpec(
    code: 'rose',
    name: 'Coral Aurora',
    subtitle: 'Sentuhan rose quartz & berry lembut dengan pita geometris artistik.',
    moodLabel: 'Kreatif • Ekspresif',
    icon: Icons.flare_rounded,
    primary: Color(0xFFBE185D),
    secondary: Color(0xFFE11D48),
    accent: Color(0xFF9333EA),
    deep: Color(0xFF6B1037),
    soft: Color(0xFFFCE7F3),
    canvasBase: Color(0xFFFFF1F6),
    backgroundGradient: [
      Color(0xFFFEEBF2),
      Color(0xFFF9EEFA),
      Color(0xFFFFF7FA),
    ],
    surface: Color(0xFFFFFFFF),
    cardBackground: Color(0xFCFFFFFF),
    cardBorder: Color(0xFFF7C3D7),
    borderStrong: Color(0xFFEF8FB4),
    topBarBackground: Color(0xF5FFFFFF),
    topBarBorder: Color(0xFFF8CFE0),
    topBarText: Color(0xFF6B1037),
    topBarSubtext: Color(0xFF8A385C),
    navStripBackground: Color(0xCCFCE2EC),
    navItemBackground: Color(0xF2FFFFFF),
    navItemBorder: Color(0xFFF5C1D6),
    navSelectedBackground: Color(0xFFBE185D),
    navSelectedForeground: Colors.white,
    heroGradient: [
      Color(0xFF831843),
      Color(0xFFBE185D),
      Color(0xFF9333EA),
    ],
    progressTrack: Color(0xFFFCE0EC),
    progressFill: Color(0xFFDB2777),
    glowPrimary: Color(0xFFF472B6),
    glowSecondary: Color(0xFFC084FC),
    patternColor: Color(0xFFDB2777),
    patternStyle: ChildPatternStyle.coralRipples,
    canvasTextColor: Color(0xFF6B1037),
    canvasSubtextColor: Color(0xFF803354),
    skeletonBase: Color(0xFFF6D9E5),
    skeletonHighlight: Color(0xFFFFF1F6),
    skeletonCardBg: Color(0xFFFFFFFF),
    skeletonCardBorder: Color(0xFFF4CCD9),
  ),
];

/// Canonical default theme code used as fallback whenever theme data is missing/invalid.
const String kDefaultChildThemeCode = 'sky';

/// Resolves any canonical (`sky`, `galaxy`, `ocean`, `forest`, `sunset`, `rose`)
/// OR legacy (`violet`, `teal`, `emerald`, `amber`) theme code safely to its [ChildThemeSpec].
ChildThemeSpec resolveChildThemeSpec(String? rawCode) {
  final key = rawCode?.trim().toLowerCase();
  if (key == null || key.isEmpty) return kChildThemeSpecs.first;
  for (final spec in kChildThemeSpecs) {
    if (spec.code == key || spec.legacyAliases.contains(key)) {
      return spec;
    }
  }
  return kChildThemeSpecs.first;
}

/// Normalizes a legacy DB theme code to its canonical UI theme code while keeping
/// display selection accurate in the Parent Theme Studio.
String normalizeChildThemeCode(String? rawCode) => resolveChildThemeSpec(rawCode).code;

/// ThemeExtension exposing the active [ChildThemeSpec] throughout Child Mode
/// (including theme-aware Skeleton Loading UI).
@immutable
class ChildThemeExtension extends ThemeExtension<ChildThemeExtension> {
  final ChildThemeSpec spec;

  const ChildThemeExtension(this.spec);

  static ChildThemeSpec? maybeOf(BuildContext context) {
    return Theme.of(context).extension<ChildThemeExtension>()?.spec;
  }

  static ChildThemeSpec of(BuildContext context) {
    return maybeOf(context) ?? kChildThemeSpecs.first;
  }

  @override
  ChildThemeExtension copyWith({ChildThemeSpec? spec}) {
    return ChildThemeExtension(spec ?? this.spec);
  }

  @override
  ChildThemeExtension lerp(ThemeExtension<ChildThemeExtension>? other, double t) {
    if (other is! ChildThemeExtension) return this;
    return t < 0.5 ? this : other;
  }
}

/// Layered abstract geometric background for Child Mode & live theme previews.
/// Uses purely geometric CustomPainter primitives & subtle glows — ZERO illustrations.
class ChildThemeBackground extends StatelessWidget {
  final ChildThemeSpec spec;
  final Widget child;
  final bool isMiniPreview;

  const ChildThemeBackground({
    super.key,
    required this.spec,
    required this.child,
    this.isMiniPreview = false,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MajorFitMotion.resolve(context, MajorFitMotion.themeSwitch);

    return AnimatedContainer(
      duration: duration,
      curve: MajorFitMotion.emphasized,
      decoration: BoxDecoration(
        color: spec.canvasBase,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: spec.backgroundGradient,
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ChildGeometricPatternPainter(
                    spec: spec,
                    compact: isMiniPreview,
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _ChildGeometricPatternPainter extends CustomPainter {
  final ChildThemeSpec spec;
  final bool compact;

  const _ChildGeometricPatternPainter({
    required this.spec,
    required this.compact,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Subtle atmospheric corner glows (restrained intensity)
    final glow1Radius = math.max(size.width, size.height) * (compact ? 0.65 : 0.42);
    final glow1Center = Offset(size.width * 0.88, size.height * 0.10);
    final glow1Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          spec.glowPrimary.withValues(alpha: spec.isDarkCanvas ? 0.24 : 0.14),
          spec.glowPrimary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: glow1Center, radius: glow1Radius));
    canvas.drawCircle(glow1Center, glow1Radius, glow1Paint);

    final glow2Radius = math.max(size.width, size.height) * (compact ? 0.55 : 0.36);
    final glow2Center = Offset(size.width * 0.08, size.height * 0.86);
    final glow2Paint = Paint()
      ..shader = RadialGradient(
        colors: [
          spec.glowSecondary.withValues(alpha: spec.isDarkCanvas ? 0.18 : 0.12),
          spec.glowSecondary.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: glow2Center, radius: glow2Radius));
    canvas.drawCircle(glow2Center, glow2Radius, glow2Paint);

    switch (spec.patternStyle) {
      case ChildPatternStyle.constellations:
        _paintConstellations(canvas, size);
      case ChildPatternStyle.oceanWaves:
        _paintOceanWaves(canvas, size);
      case ChildPatternStyle.forestLattice:
        _paintForestLattice(canvas, size);
      case ChildPatternStyle.dreamySkyArcs:
        _paintDreamySkyArcs(canvas, size);
      case ChildPatternStyle.sunsetHorizons:
        _paintSunsetHorizons(canvas, size);
      case ChildPatternStyle.coralRipples:
        _paintCoralRipples(canvas, size);
    }

    canvas.restore();
  }

  void _paintConstellations(Canvas canvas, Size size) {
    final orbitPaint = Paint()
      ..color = spec.patternColor.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.25;

    final origin = Offset(size.width * 0.90, size.height * 0.14);
    for (final factor in [0.16, 0.28, 0.42]) {
      canvas.drawCircle(origin, size.width * factor, orbitPaint);
    }

    // Minimal geometric constellation polyline + diamond nodes
    final linePaint = Paint()
      ..color = const Color(0xFFE0E7FF).withValues(alpha: 0.16)
      ..strokeWidth = compact ? 0.8 : 1.0;
    final starDot = Paint()..color = const Color(0xFFF8FAFC).withValues(alpha: 0.42);
    final accentStar = Paint()..color = spec.accent.withValues(alpha: 0.55);

    final pts = [
      Offset(size.width * 0.08, size.height * 0.18),
      Offset(size.width * 0.16, size.height * 0.11),
      Offset(size.width * 0.24, size.height * 0.22),
      Offset(size.width * 0.14, size.height * 0.31),
      Offset(size.width * 0.78, size.height * 0.72),
      Offset(size.width * 0.87, size.height * 0.64),
      Offset(size.width * 0.93, size.height * 0.79),
    ];
    canvas.drawLine(pts[0], pts[1], linePaint);
    canvas.drawLine(pts[1], pts[2], linePaint);
    canvas.drawLine(pts[2], pts[3], linePaint);
    canvas.drawLine(pts[4], pts[5], linePaint);
    canvas.drawLine(pts[5], pts[6], linePaint);

    for (int i = 0; i < pts.length; i++) {
      final r = (i == 1 || i == 5) ? (compact ? 2.4 : 3.4) : (compact ? 1.6 : 2.2);
      canvas.drawCircle(pts[i], r, (i == 1 || i == 5) ? accentStar : starDot);
    }

    // Subtle geometric 4-point sparkles
    final sparkles = [
      Offset(size.width * 0.34, size.height * 0.12),
      Offset(size.width * 0.68, size.height * 0.18),
      Offset(size.width * 0.11, size.height * 0.68),
      Offset(size.width * 0.52, size.height * 0.88),
      Offset(size.width * 0.86, size.height * 0.38),
    ];
    final sparkSize = compact ? 4.0 : 6.5;
    for (final s in sparkles) {
      final path = Path()
        ..moveTo(s.dx, s.dy - sparkSize)
        ..quadraticBezierTo(s.dx, s.dy, s.dx + sparkSize, s.dy)
        ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy + sparkSize)
        ..quadraticBezierTo(s.dx, s.dy, s.dx - sparkSize, s.dy)
        ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy - sparkSize)
        ..close();
      canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.28));
    }

    // Subtle crisp dot grid dust
    final dust = Paint()..color = Colors.white.withValues(alpha: 0.18);
    const seedCoords = [
      (0.05, 0.44), (0.29, 0.48), (0.44, 0.08), (0.61, 0.31),
      (0.75, 0.09), (0.94, 0.52), (0.21, 0.84), (0.65, 0.91),
    ];
    for (final (fx, fy) in seedCoords) {
      canvas.drawCircle(Offset(size.width * fx, size.height * fy), compact ? 1.0 : 1.5, dust);
    }
  }

  void _paintOceanWaves(Canvas canvas, Size size) {
    // Layered translucent sine-wave bands along bottom
    for (int layer = 0; layer < 3; layer++) {
      final path = Path();
      final baseY = size.height * (0.76 + layer * 0.075);
      final amp = (compact ? 10.0 : 22.0) - layer * 3.0;
      final phase = layer * 1.3;
      path.moveTo(0, baseY);
      const steps = 28;
      for (int i = 0; i <= steps; i++) {
        final x = size.width * (i / steps);
        final y = baseY + math.sin((i / steps) * math.pi * 2.5 + phase) * amp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();

      canvas.drawPath(
        path,
        Paint()..color = spec.patternColor.withValues(alpha: 0.045 + layer * 0.022),
      );
    }

    // Subtle concentric ripple rings top-left
    final ringPaint = Paint()
      ..color = spec.secondary.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.5;
    final center = Offset(size.width * 0.06, size.height * 0.12);
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(center, (compact ? 22.0 : 62.0) * i, ringPaint);
    }
  }

  void _paintForestLattice(Canvas canvas, Size size) {
    // Clean geometric diamond & arch lattice (no leaf drawings)
    final stroke = Paint()
      ..color = spec.patternColor.withValues(alpha: 0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.4;

    final step = compact ? 42.0 : 96.0;
    final cols = (size.width / step).ceil() + 1;
    for (int i = 0; i < cols; i++) {
      final cx = i * step;
      // Subtle top canopy arches
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, 0), width: step * 1.45, height: step * 1.45),
        0,
        math.pi,
        false,
        stroke,
      );
    }

    // Layered soft rounded diagonal pill bands on right edge
    final fill = Paint()..color = spec.secondary.withValues(alpha: 0.045);
    canvas.save();
    canvas.translate(size.width * 0.85, size.height * 0.55);
    canvas.rotate(-math.pi / 6);
    for (int i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(i * (compact ? 18.0 : 44.0), i * (compact ? 12.0 : 30.0)),
            width: compact ? 64 : 180,
            height: compact ? 160 : 420,
          ),
          Radius.circular(compact ? 32 : 90),
        ),
        fill,
      );
    }
    canvas.restore();
  }

  void _paintDreamySkyArcs(Canvas canvas, Size size) {
    // Airy floating geometric halos & soft capsule strata
    final softFill = Paint()..color = spec.patternColor.withValues(alpha: 0.04);
    final ringStroke = Paint()
      ..color = spec.secondary.withValues(alpha: 0.085)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.5;

    final c1 = Offset(size.width * 0.86, size.height * 0.22);
    canvas.drawCircle(c1, compact ? 44 : 135, softFill);
    canvas.drawCircle(c1, compact ? 62 : 195, ringStroke);

    final c2 = Offset(size.width * 0.12, size.height * 0.78);
    canvas.drawCircle(c2, compact ? 38 : 120, softFill);
    canvas.drawCircle(c2, compact ? 54 : 172, ringStroke);

    // Subtle geometric horizon capsule lines
    final capPaint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.04, size.height * 0.26, compact ? 56 : 160, compact ? 10 : 22),
        const Radius.circular(99),
      ),
      capPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.72, size.height * 0.82, compact ? 64 : 190, compact ? 10 : 24),
        const Radius.circular(99),
      ),
      capPaint,
    );
  }

  void _paintSunsetHorizons(Canvas canvas, Size size) {
    // Crisp concentric geometric horizon arcs anchored near bottom-right
    final anchor = Offset(size.width * 0.78, size.height * 1.02);
    for (int i = 4; i >= 1; i--) {
      final radius = size.width * (compact ? 0.18 : 0.14) * i;
      canvas.drawCircle(
        anchor,
        radius,
        Paint()..color = spec.patternColor.withValues(alpha: 0.025 + (5 - i) * 0.014),
      );
    }

    // Subtle warm thin stroke arcs top-left
    final arcPaint = Paint()
      ..color = spec.secondary.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.4;
    final topAnchor = Offset(size.width * 0.0, size.height * 0.0);
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(topAnchor, (compact ? 26.0 : 88.0) * i, arcPaint);
    }
  }

  void _paintCoralRipples(Canvas canvas, Size size) {
    // Smooth diagonal layered geometric ribbons
    final paint1 = Paint()..color = spec.primary.withValues(alpha: 0.04);
    final paint2 = Paint()..color = spec.accent.withValues(alpha: 0.04);
    final stroke = Paint()
      ..color = spec.primary.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 1.0 : 1.4;

    final p1 = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.45, size.height * 0.44, size.width, size.height * 0.70)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p1, paint1);

    final p2 = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(size.width * 0.55, size.height * 0.62, size.width, size.height * 0.86)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p2, paint2);

    canvas.drawCircle(Offset(size.width * 0.90, size.height * 0.18), compact ? 38 : 118, stroke);
    canvas.drawCircle(Offset(size.width * 0.90, size.height * 0.18), compact ? 54 : 165, stroke);
  }

  @override
  bool shouldRepaint(covariant _ChildGeometricPatternPainter oldDelegate) {
    return oldDelegate.spec.code != spec.code || oldDelegate.compact != compact;
  }
}
