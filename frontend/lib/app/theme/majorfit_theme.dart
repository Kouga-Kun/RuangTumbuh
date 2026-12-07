import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MajorFitColors {
  MajorFitColors._();

  // Core Brand Identity
  static const Color navy = Color(0xFF0F294A);
  static const Color navyDark = Color(0xFF091B33);
  static const Color navySoft = Color(0xFF1A3C6B);
  static const Color blue = Color(0xFF2563EB);
  static const Color blueLight = Color(0xFFEFF6FF);
  static const Color blueSoft = Color(0xFFDBEAFE);

  // Accent
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentSoft = Color(0xFFFEF3C7);
  static const Color accentDark = Color(0xFFD97706);

  // Neutral Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color dashboardCanvas = Color(0xFFEEF3F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Child & Parent Dashboard Themed Card Palettes (Soft Tints + Crisp Accents)
  static const Color amberSurface = Color(0xFFFFFDF5);
  static const Color amberSurfaceEnd = Color(0xFFFEF3C7);
  static const Color amberBorder = Color(0xFFFCD34D);
  static const Color amberPrimary = Color(0xFFEA580C);
  static const Color amberDeep = Color(0xFF9A3412);

  static const Color blueSurface = Color(0xFFF5F9FF);
  static const Color blueSurfaceEnd = Color(0xFFDBEAFE);
  static const Color blueBorder = Color(0xFF93C5FD);
  static const Color blueDeep = Color(0xFF1E3A8A);

  static const Color teal = Color(0xFF0D9488);
  static const Color tealSurface = Color(0xFFF0FDFA);
  static const Color tealSurfaceEnd = Color(0xFFCCFBF1);
  static const Color tealBorder = Color(0xFF5EEAD4);
  static const Color tealDeep = Color(0xFF115E59);

  static const Color violet = Color(0xFF7C3AED);
  static const Color violetSurface = Color(0xFFFAF8FF);
  static const Color violetSurfaceEnd = Color(0xFFEDE9FE);
  static const Color violetBorder = Color(0xFFC4B5FD);
  static const Color violetDeep = Color(0xFF5B21B6);

  static const Color panelTint = Color(0xFFF7FAFF);
  static const Color panelBorder = Color(0xFFD5E1F0);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic Status
  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
}

class MajorFitTheme {
  MajorFitTheme._();

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  static List<BoxShadow> get subtleShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static ThemeData build() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: MajorFitColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: MajorFitColors.navy,
        primary: MajorFitColors.navy,
        secondary: MajorFitColors.blue,
        tertiary: MajorFitColors.accent,
        surface: MajorFitColors.surface,
        error: MajorFitColors.error,
      ),
      textTheme: baseTextTheme.copyWith(
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          color: MajorFitColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          color: MajorFitColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          color: MajorFitColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          color: MajorFitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          color: MajorFitColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          color: MajorFitColors.textPrimary,
          height: 1.5,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: MajorFitColors.textSecondary,
          height: 1.5,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: MajorFitColors.textMuted,
        ),
      ),
      cardTheme: CardThemeData(
        color: MajorFitColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: const BorderSide(color: MajorFitColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MajorFitColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MajorFitColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MajorFitColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MajorFitColors.blue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MajorFitColors.error),
        ),
        labelStyle: const TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5),
        hintStyle: const TextStyle(color: MajorFitColors.textMuted, fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MajorFitColors.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MajorFitColors.navy,
          side: const BorderSide(color: MajorFitColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: MajorFitColors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MajorFitColors.border,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MajorFitColors.surfaceAlt,
        selectedColor: MajorFitColors.blueSoft,
        side: const BorderSide(color: MajorFitColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(fontSize: 12.5, color: MajorFitColors.textPrimary),
      ),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(MajorFitColors.surfaceAlt),
        dataRowMinHeight: 52,
        dataRowMaxHeight: 64,
        dividerThickness: 1,
      ),
    );
  }
}
