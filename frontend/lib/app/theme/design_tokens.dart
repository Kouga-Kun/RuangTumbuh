import 'package:flutter/material.dart';

/// Interface context deriving from the single MajorFit brand identity.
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

/// Admin Console Palette — Professional, Minimal, Data-Oriented.
class AdminPalette {
  AdminPalette._();

  static const Color canvas = Color(0xFFF3F5F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF8FAFC);
  static const Color sidebarBg = Color(0xFF0B1220);
  static const Color sidebarSurface = Color(0xFF131D31);
  static const Color sidebarBorder = Color(0xFF1E293B);
  static const Color sidebarActiveFill = Color(0xFF1E3A5F);
  static const Color sidebarActiveBar = Color(0xFF60A5FA);

  static const Color primary = Color(0xFF0F294A);
  static const Color secondary = Color(0xFF1D4ED8);
  static const Color accent = Color(0xFF0284C7);

  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFE8EDF3);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF526075);
  static const Color disabled = Color(0xFF94A3B8);
}

/// Parent Portal Palette — Professional, Warm, Trustworthy, High-Contrast.
class ParentPalette {
  ParentPalette._();

  static const Color canvas = Color(0xFFF6F3EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceWarm = Color(0xFFFBF9F5);
  static const Color surfaceMuted = Color(0xFFF1ECE2);
  static const Color sidebarBg = Color(0xFFFDFCFA);
  static const Color sidebarActiveBg = Color(0xFFEFEAE0);

  static const Color primary = Color(0xFF15324E);
  static const Color primarySoft = Color(0xFFE8EEF5);
  static const Color primaryHover = Color(0xFF1D4266);
  static const Color secondary = Color(0xFF0F766E);
  static const Color secondarySoft = Color(0xFFE6F4F1);
  static const Color accent = Color(0xFFB45309);
  static const Color accentWarm = Color(0xFFD97706);
  static const Color accentSoft = Color(0xFFFDF2E2);
  static const Color accentBorder = Color(0xFFF3CFA0);

  static const Color border = Color(0xFFE5DFD3);
  static const Color borderStrong = Color(0xFFCFC7B8);
  static const Color divider = Color(0xFFEBE6DC);

  // High-contrast ink tones designed for comfortable reading across all parent age groups.
  static const Color textPrimary = Color(0xFF1A2029);
  static const Color textSecondary = Color(0xFF374151);
  static const Color textMuted = Color(0xFF57534E);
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
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF374151),
    textMuted: Color(0xFF57534E),
    accentColor: Color(0xFF15324E),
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
