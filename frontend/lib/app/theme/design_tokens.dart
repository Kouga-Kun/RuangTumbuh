import 'package:flutter/material.dart';

import 'brand_config.dart';

/// Interface context deriving from the single RuangTumbuh brand identity.
enum MajorFitMode {
  /// Public landing & authentication pages.
  public,

  /// Admin Console: Professional, Minimal, Data-Oriented.
  admin,

  /// Parent Dashboard: Professional, Warm, Accessible.
  parent,

  /// Child Mode: Fancy, Expressive, Imaginative.
  child,
}

/// Consistent spacing tokens across the entire MajorFit platform.
class MajorFitSpacing {
  MajorFitSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 44;

  static const double pageDesktop = 28;
  static const double pageTablet = 22;
  static const double pageMobile = 16;

  static const double sectionGap = 24;
  static const double cardPadding = 20;
  static const double cardPaddingCompact = 16;
  static const double formFieldGap = 16;
  static const double gridGap = 16;

  static const double maxContentAdmin = 1440;
  static const double maxContentParent = 1280;
  static const double maxContentChild = 1160;

  static EdgeInsets pageInsets(double viewportWidth) {
    if (viewportWidth >= 1024) return const EdgeInsets.all(pageDesktop);
    if (viewportWidth >= 640) return const EdgeInsets.all(pageTablet);
    return const EdgeInsets.all(pageMobile);
  }
}

/// Consistent corner-radius tokens calibrated by component & elevation.
class MajorFitRadius {
  MajorFitRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;
}

/// Layered, restrained shadows communicating real UI depth without heavy blobs.
class MajorFitElevation {
  MajorFitElevation._();

  static const List<BoxShadow> none = [];

  static List<BoxShadow> get hairline => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.025),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get card => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.02),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get cardWarm => [
        BoxShadow(
          color: const Color(0xFF2B2118).withValues(alpha: 0.04),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: const Color(0xFF2B2118).withValues(alpha: 0.02),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> cardHover([Color tint = const Color(0xFF0F172A)]) => [
        BoxShadow(
          color: tint.withValues(alpha: 0.09),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: tint.withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get dialog => [
        BoxShadow(
          color: const Color(0xFF091221).withValues(alpha: 0.16),
          blurRadius: 36,
          offset: const Offset(0, 18),
        ),
      ];

  static List<BoxShadow> softGlow(Color color, {double alpha = 0.22}) => [
        BoxShadow(
          color: color.withValues(alpha: alpha),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];
}

/// Restrained motion durations honoring platform reduced-motion settings.
class MajorFitMotion {
  MajorFitMotion._();

  static const Duration fast = Duration(milliseconds: 130);
  static const Duration normal = Duration(milliseconds: 210);
  static const Duration themeSwitch = Duration(milliseconds: 340);
  static const Duration progress = Duration(milliseconds: 420);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;

  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  static Duration resolve(BuildContext context, Duration base) {
    return reduceMotion(context) ? Duration.zero : base;
  }
}

/// Admin Console Palette — Professional, Minimal, Data-Oriented (RuangTumbuh Deep Navy + subtle Teal accent).
class AdminPalette {
  AdminPalette._();

  static const Color canvas = RuangTumbuhColors.backgroundAdmin;
  static const Color surface = RuangTumbuhColors.surface;
  static const Color surfaceElevated = Color(0xFFF8FAFB);
  static const Color sidebarBg = RuangTumbuhColors.primaryDark;
  static const Color sidebarSurface = Color(0xFF062742);
  static const Color sidebarBorder = Color(0xFF10385A);
  static const Color sidebarActiveFill = Color(0xFF0A3D5C);
  static const Color sidebarActiveBar = RuangTumbuhColors.secondaryOnDark;

  static const Color primary = RuangTumbuhColors.primary;
  static const Color secondary = RuangTumbuhColors.secondary;
  static const Color accent = RuangTumbuhColors.info;

  static const Color border = Color(0xFFDDE4EA);
  static const Color borderStrong = Color(0xFFC4CFD9);
  static const Color divider = Color(0xFFE6ECF1);

  static const Color textPrimary = RuangTumbuhColors.textPrimary;
  static const Color textSecondary = RuangTumbuhColors.textSecondary;
  static const Color textMuted = RuangTumbuhColors.textMuted;
  static const Color disabled = RuangTumbuhColors.textDisabled;
}

/// Parent Portal Palette — Professional, Warm, Trustworthy, High-Contrast (RuangTumbuh Navy, Teal & Warm Linen).
class ParentPalette {
  ParentPalette._();

  static const Color canvas = RuangTumbuhColors.background;
  static const Color surface = RuangTumbuhColors.surface;
  static const Color surfaceWarm = RuangTumbuhColors.surfaceElevated;
  static const Color surfaceMuted = RuangTumbuhColors.surfaceMuted;
  static const Color sidebarBg = Color(0xFFFDFCFA);
  static const Color sidebarActiveBg = Color(0xFFE7EFEF);

  static const Color primary = RuangTumbuhColors.primary;
  static const Color primarySoft = RuangTumbuhColors.primarySoft;
  static const Color primaryHover = RuangTumbuhColors.primaryLight;
  static const Color secondary = RuangTumbuhColors.secondary;
  static const Color secondarySoft = RuangTumbuhColors.secondarySoft;
  static const Color accent = RuangTumbuhColors.accentDark;
  static const Color accentWarm = RuangTumbuhColors.accentWarm;
  static const Color accentSoft = RuangTumbuhColors.accentSoft;
  static const Color accentBorder = RuangTumbuhColors.accentBorder;

  static const Color border = RuangTumbuhColors.border;
  static const Color borderStrong = RuangTumbuhColors.borderStrong;
  static const Color divider = RuangTumbuhColors.divider;

  // High-contrast ink tones designed for comfortable reading across all parent age groups.
  static const Color textPrimary = RuangTumbuhColors.textPrimary;
  static const Color textSecondary = RuangTumbuhColors.textSecondary;
  static const Color textMuted = RuangTumbuhColors.textMuted;
  static const Color disabled = Color(0xFF9CA3AF);
}

/// Mode extension attached to [ThemeData] so shared widgets seamlessly adapt
/// their surface, border, typography scale, and shadow warmth per dashboard.
@immutable
class MajorFitModeExtension extends ThemeExtension<MajorFitModeExtension> {
  final MajorFitMode mode;
  final Color canvasColor;
  final Color surfaceColor;
  final Color surfaceAltColor;
  final Color borderColor;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentColor;
  final double cardRadius;
  final double bodyFontSize;
  final double captionFontSize;
  final double headingFontSize;
  final double sectionTitleSize;

  const MajorFitModeExtension({
    required this.mode,
    required this.canvasColor,
    required this.surfaceColor,
    required this.surfaceAltColor,
    required this.borderColor,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentColor,
    required this.cardRadius,
    required this.bodyFontSize,
    required this.captionFontSize,
    required this.headingFontSize,
    required this.sectionTitleSize,
  });

  static const MajorFitModeExtension admin = MajorFitModeExtension(
    mode: MajorFitMode.admin,
    canvasColor: AdminPalette.canvas,
    surfaceColor: AdminPalette.surface,
    surfaceAltColor: AdminPalette.surfaceElevated,
    borderColor: AdminPalette.border,
    dividerColor: AdminPalette.divider,
    textPrimary: AdminPalette.textPrimary,
    textSecondary: AdminPalette.textSecondary,
    textMuted: AdminPalette.textMuted,
    accentColor: AdminPalette.secondary,
    cardRadius: MajorFitRadius.md,
    bodyFontSize: 13.5,
    captionFontSize: 12,
    headingFontSize: 22,
    sectionTitleSize: 17.5,
  );

  static const MajorFitModeExtension parent = MajorFitModeExtension(
    mode: MajorFitMode.parent,
    canvasColor: ParentPalette.canvas,
    surfaceColor: ParentPalette.surface,
    surfaceAltColor: ParentPalette.surfaceWarm,
    borderColor: ParentPalette.border,
    dividerColor: ParentPalette.divider,
    textPrimary: ParentPalette.textPrimary,
    textSecondary: ParentPalette.textSecondary,
    textMuted: ParentPalette.textMuted,
    accentColor: ParentPalette.primary,
    cardRadius: MajorFitRadius.lg,
    bodyFontSize: 16,
    captionFontSize: 14,
    headingFontSize: 28,
    sectionTitleSize: 21,
  );

  static const MajorFitModeExtension publicMode = MajorFitModeExtension(
    mode: MajorFitMode.public,
    canvasColor: ParentPalette.canvas,
    surfaceColor: Colors.white,
    surfaceAltColor: ParentPalette.surfaceWarm,
    borderColor: ParentPalette.border,
    dividerColor: ParentPalette.divider,
    textPrimary: RuangTumbuhColors.textPrimary,
    textSecondary: RuangTumbuhColors.textSecondary,
    textMuted: RuangTumbuhColors.textMuted,
    accentColor: RuangTumbuhColors.primary,
    cardRadius: MajorFitRadius.lg,
    bodyFontSize: 15.5,
    captionFontSize: 13.5,
    headingFontSize: 32,
    sectionTitleSize: 22,
  );

  static MajorFitModeExtension of(BuildContext context) {
    return Theme.of(context).extension<MajorFitModeExtension>() ?? admin;
  }

  bool get isParent => mode == MajorFitMode.parent;
  bool get isChild => mode == MajorFitMode.child;
  bool get isAdmin => mode == MajorFitMode.admin;

  @override
  MajorFitModeExtension copyWith({
    MajorFitMode? mode,
    Color? canvasColor,
    Color? surfaceColor,
    Color? surfaceAltColor,
    Color? borderColor,
    Color? dividerColor,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentColor,
    double? cardRadius,
    double? bodyFontSize,
    double? captionFontSize,
    double? headingFontSize,
    double? sectionTitleSize,
  }) {
    return MajorFitModeExtension(
      mode: mode ?? this.mode,
      canvasColor: canvasColor ?? this.canvasColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      surfaceAltColor: surfaceAltColor ?? this.surfaceAltColor,
      borderColor: borderColor ?? this.borderColor,
      dividerColor: dividerColor ?? this.dividerColor,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accentColor: accentColor ?? this.accentColor,
      cardRadius: cardRadius ?? this.cardRadius,
      bodyFontSize: bodyFontSize ?? this.bodyFontSize,
      captionFontSize: captionFontSize ?? this.captionFontSize,
      headingFontSize: headingFontSize ?? this.headingFontSize,
      sectionTitleSize: sectionTitleSize ?? this.sectionTitleSize,
    );
  }

  @override
  MajorFitModeExtension lerp(ThemeExtension<MajorFitModeExtension>? other, double t) {
    if (other is! MajorFitModeExtension) return this;
    return MajorFitModeExtension(
      mode: t < 0.5 ? mode : other.mode,
      canvasColor: Color.lerp(canvasColor, other.canvasColor, t)!,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      surfaceAltColor: Color.lerp(surfaceAltColor, other.surfaceAltColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentColor: Color.lerp(accentColor, other.accentColor, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t),
      bodyFontSize: lerpDouble(bodyFontSize, other.bodyFontSize, t),
      captionFontSize: lerpDouble(captionFontSize, other.captionFontSize, t),
      headingFontSize: lerpDouble(headingFontSize, other.headingFontSize, t),
      sectionTitleSize: lerpDouble(sectionTitleSize, other.sectionTitleSize, t),
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
