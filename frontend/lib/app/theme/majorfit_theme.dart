import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'brand_config.dart';
import 'child_themes.dart';
import 'design_tokens.dart';

export 'brand_config.dart';
export 'child_themes.dart';
export 'design_tokens.dart';

/// Shared brand & semantic color tokens aligned with RuangTumbuh's logo palette.
/// Identifier kept as `MajorFitColors` for backward compatibility across imports.
class MajorFitColors {
  MajorFitColors._();

  // Core Brand Identity (derived from RuangTumbuh logo PNG)
  static const Color navy = RuangTumbuhColors.primary;
  static const Color navyDark = RuangTumbuhColors.primaryDark;
  static const Color navySoft = RuangTumbuhColors.primaryLight;
  static const Color blue = Color(0xFF0E6BA8);
  static const Color blueLight = Color(0xFFEAF4FB);
  static const Color blueSoft = Color(0xFFD3E9F7);

  // Growth & Accent
  static const Color growth = RuangTumbuhColors.growth;
  static const Color growthSoft = RuangTumbuhColors.growthSoft;
  static const Color growthDark = RuangTumbuhColors.growthDark;
  static const Color accent = RuangTumbuhColors.accent;
  static const Color accentSoft = RuangTumbuhColors.accentSoft;
  static const Color accentDark = RuangTumbuhColors.accentDark;

  // Neutral Surfaces
  static const Color background = RuangTumbuhColors.background;
  static const Color dashboardCanvas = RuangTumbuhColors.background;
  static const Color surface = RuangTumbuhColors.surface;
  static const Color surfaceAlt = Color(0xFFF1F5F7);
  static const Color border = Color(0xFFDDE4EA);
  static const Color borderStrong = Color(0xFFC4CFD9);

  // Child & Parent Dashboard Themed Card Palettes (Soft Tints + Crisp Accents)
  static const Color amberSurface = Color(0xFFFFFDF7);
  static const Color amberSurfaceEnd = Color(0xFFFEF3C7);
  static const Color amberBorder = Color(0xFFF5C97B);
  static const Color amberPrimary = Color(0xFFD9531E);
  static const Color amberDeep = Color(0xFF92400E);

  static const Color blueSurface = Color(0xFFF5F9FF);
  static const Color blueSurfaceEnd = Color(0xFFDBEAFE);
  static const Color blueBorder = Color(0xFF93C5FD);
  static const Color blueDeep = Color(0xFF1E3A8A);

  static const Color teal = RuangTumbuhColors.secondary;
  static const Color tealSurface = Color(0xFFECF8F5);
  static const Color tealSurfaceEnd = Color(0xFFC9EDE6);
  static const Color tealBorder = Color(0xFF63CFC0);
  static const Color tealDeep = RuangTumbuhColors.secondaryDark;

  static const Color violet = Color(0xFF6D28D9);
  static const Color violetSurface = Color(0xFFFAF8FF);
  static const Color violetSurfaceEnd = Color(0xFFEDE9FE);
  static const Color violetBorder = Color(0xFFC4B5FD);
  static const Color violetDeep = Color(0xFF4C1D95);

  static const Color panelTint = Color(0xFFF9F7F2);
  static const Color panelBorder = Color(0xFFE1DACD);

  // Text (High-contrast defaults)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF374151);
  static const Color textMuted = Color(0xFF57534E);

  // Semantic Status
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
}

/// Master Theme Factory generating cohesive [ThemeData] for:
/// - Public / Auth ([build])
/// - Admin Console ([buildAdmin]) — Professional, Minimal, Data-Oriented
/// - Parent Portal ([buildParent]) — Professional, Warm, Accessible (generous typography)
/// - Child Mode ([buildChild]) — Fancy, Expressive, Theme-Driven (per child profile)
class MajorFitTheme {
  MajorFitTheme._();

  static const double radiusSm = MajorFitRadius.sm;
  static const double radiusMd = MajorFitRadius.md;
  static const double radiusLg = MajorFitRadius.lg;

  static List<BoxShadow> get subtleShadow => MajorFitElevation.card;

  static const WidgetStateProperty<MouseCursor> _pointerCursor =
      WidgetStateProperty<MouseCursor>.fromMap({
    WidgetState.disabled: SystemMouseCursors.basic,
    WidgetState.any: SystemMouseCursors.click,
  });

  /// Default base theme (used for root app, Landing, Auth pages).
  static ThemeData build() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ParentPalette.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: RuangTumbuhColors.primary,
        primary: RuangTumbuhColors.primary,
        secondary: RuangTumbuhColors.secondary,
        tertiary: RuangTumbuhColors.accent,
        surface: Colors.white,
        error: MajorFitColors.error,
      ),
      extensions: const [MajorFitModeExtension.publicMode],
      textTheme: baseText.copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.18,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.45,
          height: 1.24,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          height: 1.3,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 16,
          height: 1.58,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: ParentPalette.textSecondary,
          fontSize: 14.5,
          height: 1.55,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: ParentPalette.textMuted,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.md),
          side: const BorderSide(color: ParentPalette.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 16,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.xl),
          side: const BorderSide(color: ParentPalette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: ParentPalette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: ParentPalette.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: ParentPalette.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: MajorFitColors.error),
        ),
        labelStyle: const TextStyle(color: ParentPalette.textSecondary, fontSize: 14, fontWeight: FontWeight.w500),
        hintStyle: const TextStyle(color: ParentPalette.textMuted, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ParentPalette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ParentPalette.primary,
          side: const BorderSide(color: ParentPalette.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MajorFitColors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      dividerTheme: const DividerThemeData(color: ParentPalette.divider, thickness: 1, space: 1),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AdminPalette.sidebarBg,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ParentPalette.surfaceWarm,
        selectedColor: ParentPalette.primarySoft,
        side: const BorderSide(color: ParentPalette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ParentPalette.textPrimary),
      ),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(AdminPalette.surfaceElevated),
        dataRowMinHeight: 52,
        dataRowMaxHeight: 66,
        dividerThickness: 1,
        headingTextStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AdminPalette.textSecondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  /// Admin Console Theme — Professional, Minimal, Crisp Neutral Slate, Data-Oriented.
  static ThemeData buildAdmin() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AdminPalette.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AdminPalette.primary,
        primary: AdminPalette.primary,
        secondary: AdminPalette.secondary,
        tertiary: AdminPalette.accent,
        surface: AdminPalette.surface,
        error: MajorFitColors.error,
      ),
      extensions: const [MajorFitModeExtension.admin],
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: AdminPalette.textPrimary,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: AdminPalette.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: AdminPalette.textPrimary,
          fontSize: 17.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: AdminPalette.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: AdminPalette.textPrimary,
          fontSize: 14.5,
          height: 1.5,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: AdminPalette.textSecondary,
          fontSize: 13.5,
          height: 1.48,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: AdminPalette.textMuted,
          fontSize: 12.5,
          height: 1.42,
        ),
      ),
      cardTheme: CardThemeData(
        color: AdminPalette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.md),
          side: const BorderSide(color: AdminPalette.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AdminPalette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.lg),
          side: const BorderSide(color: AdminPalette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminPalette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AdminPalette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AdminPalette.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AdminPalette.secondary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: MajorFitColors.error),
        ),
        labelStyle: const TextStyle(color: AdminPalette.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
        hintStyle: const TextStyle(color: AdminPalette.textMuted, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminPalette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AdminPalette.secondary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminPalette.primary,
          side: const BorderSide(color: AdminPalette.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AdminPalette.surface,
        selectedColor: const Color(0xFFDBEAFE),
        side: const BorderSide(color: AdminPalette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AdminPalette.textPrimary),
      ),
      dividerTheme: const DividerThemeData(color: AdminPalette.divider, thickness: 1, space: 1),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(Color(0xFFF8FAFC)),
        headingRowHeight: 46,
        dataRowMinHeight: 54,
        dataRowMaxHeight: 68,
        horizontalMargin: 18,
        columnSpacing: 22,
        dividerThickness: 1,
        headingTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AdminPalette.textSecondary,
          letterSpacing: 0.3,
        ),
        dataTextStyle: TextStyle(
          fontSize: 13.2,
          color: AdminPalette.textPrimary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  /// Parent Dashboard Theme — Professional, Warm Linen Palette, Accessible Typography
  /// calibrated for comfortable reading across all parent age groups (Section 5B).
  static ThemeData buildParent() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ParentPalette.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ParentPalette.primary,
        primary: ParentPalette.primary,
        secondary: ParentPalette.secondary,
        tertiary: ParentPalette.accent,
        surface: ParentPalette.surface,
        error: MajorFitColors.error,
      ),
      extensions: const [MajorFitModeExtension.parent],
      textTheme: baseText.copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.24,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
          height: 1.28,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          height: 1.32,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
          height: 1.34,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          height: 1.38,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w400,
          height: 1.62,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: ParentPalette.textSecondary,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.58,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: ParentPalette.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.48,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: baseText.labelMedium?.copyWith(
          color: ParentPalette.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: ParentPalette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.lg),
          side: const BorderSide(color: ParentPalette.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ParentPalette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.xl),
          side: const BorderSide(color: ParentPalette.border),
        ),
        titleTextStyle: baseText.titleLarge?.copyWith(
          color: ParentPalette.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ParentPalette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ParentPalette.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ParentPalette.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: ParentPalette.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MajorFitColors.error, width: 1.5),
        ),
        labelStyle: const TextStyle(color: ParentPalette.textSecondary, fontSize: 15, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: ParentPalette.textMuted, fontSize: 14.5),
        helperStyle: const TextStyle(color: ParentPalette.textMuted, fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ParentPalette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ParentPalette.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ParentPalette.primary,
          side: const BorderSide(color: ParentPalette.borderStrong, width: 1.25),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ParentPalette.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ParentPalette.surfaceWarm,
        selectedColor: ParentPalette.primarySoft,
        side: const BorderSide(color: ParentPalette.border),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ParentPalette.textPrimary),
      ),
      dividerTheme: const DividerThemeData(color: ParentPalette.divider, thickness: 1, space: 1),
    );
  }

  /// Child Mode Theme — Expressive, Theme-Driven (per child profile), Friendly Scale.
  static ThemeData buildChild(ChildThemeSpec spec) {
    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    final modeExt = MajorFitModeExtension(
      mode: MajorFitMode.child,
      canvasColor: spec.canvasBase,
      surfaceColor: spec.cardBackground,
      surfaceAltColor: spec.soft,
      borderColor: spec.cardBorder,
      dividerColor: spec.cardBorder,
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF334155),
      textMuted: const Color(0xFF475569),
      accentColor: spec.primary,
      cardRadius: MajorFitRadius.xl,
      bodyFontSize: 16,
      captionFontSize: 14,
      headingFontSize: 30,
      sectionTitleSize: 22,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: ColorScheme.fromSeed(
        seedColor: spec.primary,
        primary: spec.primary,
        secondary: spec.secondary,
        tertiary: spec.accent,
        surface: spec.surface,
        error: MajorFitColors.error,
      ),
      extensions: [modeExt, ChildThemeExtension(spec)],
      textTheme: baseText.copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 29,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.35,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: const Color(0xFF0F172A),
          fontSize: 17.5,
          fontWeight: FontWeight.w500,
          height: 1.55,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: const Color(0xFF334155),
          fontSize: 16,
          fontWeight: FontWeight.w500,
          height: 1.52,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          color: const Color(0xFF475569),
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: spec.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.xl),
          side: BorderSide(color: spec.cardBorder, width: 1.3),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MajorFitRadius.xxl),
          side: BorderSide(color: spec.cardBorder, width: 1.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: spec.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: spec.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: spec.primary, width: 2),
        ),
        labelStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: spec.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: spec.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: spec.deep,
          backgroundColor: Colors.white,
          side: BorderSide(color: spec.borderStrong, width: 1.4),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ).copyWith(mouseCursor: _pointerCursor),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: spec.progressFill,
        linearTrackColor: spec.progressTrack,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: spec.soft,
        side: BorderSide(color: spec.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
      ),
      dividerTheme: DividerThemeData(color: spec.cardBorder, thickness: 1, space: 1),
    );
  }
}
