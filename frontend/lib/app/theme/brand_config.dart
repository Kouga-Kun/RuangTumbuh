import 'package:flutter/material.dart';

/// Official brand metadata for RuangTumbuh.
///
/// Centralized single source of truth so user-facing brand strings are never
/// scattered inconsistently across pages. Internal technical identifiers
/// (package `majorfit_web`, database `majorfit`, API routes, preference keys)
/// are intentionally preserved for backward compatibility.
class RuangTumbuhBrand {
  RuangTumbuhBrand._();

  static const String name = 'RuangTumbuh';
  static const String tagline = 'Setiap Anak Punya Ruang untuk Bertumbuh.';
  static const String shortSubtitle = 'Eksplorasi Potensi Anak SD Kelas 1–6';
  static const String browserTitle = '$name — Setiap Anak Punya Ruang untuk Bertumbuh';
  static const String platformLabel = '$name SD';
  static const String versionLabel = '$name SD Platform v2.0';
  static const String supportEmail = 'halo@ruangtumbuh.id';
  static const String copyright = '© 2026 $name — $tagline';
  static const String portalCopyright =
      '© 2026 $name Education Platform • Portal Orang Tua & Administrator';
  static const String description =
      'RuangTumbuh merupakan platform pendidikan dan eksplorasi anak usia sekolah dasar '
      '(kelas 1–6) yang membantu anak mengenali dirinya, mengeksplorasi minat, '
      'mengembangkan kemampuan, dan mengenal berbagai kemungkinan masa depan bersama '
      'pendampingan orang tua.';

  static const List<({String title, String description})> values = [
    (
      title: 'Exploration',
      description: 'Memberikan kesempatan kepada anak untuk mencoba berbagai hal.',
    ),
    (
      title: 'Growth',
      description: 'Mendukung perkembangan anak secara bertahap.',
    ),
    (
      title: 'Discovery',
      description: 'Membantu anak menemukan hal-hal yang menarik bagi dirinya.',
    ),
    (
      title: 'Support',
      description: 'Melibatkan orang tua dalam perjalanan perkembangan anak.',
    ),
    (
      title: 'Inclusivity',
      description: 'Menghargai perbedaan karakter, minat, dan kemampuan setiap anak.',
    ),
  ];
}

/// Official transparent PNG logo assets derived directly from the master file
/// (`ruangtumbuh_logo_master.png`, 1024x341 RGBA) without altering proportions.
class RuangTumbuhAssets {
  RuangTumbuhAssets._();

  static const String logoMaster = 'assets/brand/ruangtumbuh_logo_master.png';
  static const String logoPrimary = 'assets/brand/ruangtumbuh_logo_primary.png';
  static const String logoHorizontal = 'assets/brand/ruangtumbuh_logo_horizontal.png';
  static const String logoSymbol = 'assets/brand/ruangtumbuh_logo_symbol.png';
  static const String logoDark = 'assets/brand/ruangtumbuh_logo_dark.png';
  static const String logoLight = 'assets/brand/ruangtumbuh_logo_light.png';
  static const String logoHorizontalLight = 'assets/brand/ruangtumbuh_logo_horizontal_light.png';
  static const String logoMonochrome = 'assets/brand/ruangtumbuh_logo_monochrome.png';
  static const String favicon = 'assets/brand/ruangtumbuh_favicon.png';

  /// Intrinsic source aspect ratios (width / height) to prevent distortion.
  static const double masterAspectRatio = 1024 / 341;
  static const double primaryAspectRatio = 844 / 192;
  static const double horizontalAspectRatio = 840 / 173;
  static const double symbolAspectRatio = 1.0;

  static const List<String> allVariants = [
    logoMaster,
    logoPrimary,
    logoHorizontal,
    logoSymbol,
    logoDark,
    logoLight,
    logoHorizontalLight,
    logoMonochrome,
    favicon,
  ];
}

/// Master Color Palette sampled directly from the official RuangTumbuh logo:
/// - Deep Navy (`#023054`) — "Ruang" wordmark & tagline
/// - Teal Green (`#058672`) — "Tumbuh" wordmark & primary growth leaves
/// - Fresh Green (`#77B648`) — Upper sprouting leaf
/// - Gold Accent (`#F1B332`) — Four-point inspiration star
class RuangTumbuhColors {
  RuangTumbuhColors._();

  // Brand Core — Primary (Deep Navy)
  static const Color primary = Color(0xFF023054);
  static const Color primaryLight = Color(0xFF0E4D7A);
  static const Color primaryDark = Color(0xFF011B30);
  static const Color primarySoft = Color(0xFFE7EFF5);

  // Brand Core — Secondary (Teal Green)
  static const Color secondary = Color(0xFF058672);
  static const Color secondaryLight = Color(0xFF14A38D);
  static const Color secondaryDark = Color(0xFF046456);
  static const Color secondarySoft = Color(0xFFE4F4F1);
  static const Color secondaryOnDark = Color(0xFF2DD4BF);

  // Brand Core — Growth Leaf (Fresh Green)
  static const Color growth = Color(0xFF77B648);
  static const Color growthLight = Color(0xFF8FD05E);
  static const Color growthDark = Color(0xFF437121);
  static const Color growthSoft = Color(0xFFEEF7E6);

  // Brand Core — Star Spark (Gold Accent)
  static const Color accent = Color(0xFFF1B332);
  static const Color accentWarm = Color(0xFFD99816);
  static const Color accentDark = Color(0xFF915F00);
  static const Color accentSoft = Color(0xFFFEF6E2);
  static const Color accentBorder = Color(0xFFF0D084);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF6F4EE);
  static const Color backgroundAdmin = Color(0xFFF2F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFBF9F5);
  static const Color surfaceMuted = Color(0xFFEEEAE1);

  // Text (High-Contrast WCAG AA/AAA Ink Tokens)
  static const Color textPrimary = Color(0xFF0F1E2E);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF52606D);
  static const Color textDisabled = Color(0xFF94A3B8);

  // Borders & Dividers
  static const Color border = Color(0xFFE1DDD2);
  static const Color borderStrong = Color(0xFFC8C2B4);
  static const Color divider = Color(0xFFEAE6DC);

  // Semantic Status Tokens
  static const Color success = Color(0xFF2B7A4B);
  static const Color successSoft = Color(0xFFE6F5EC);
  static const Color warning = Color(0xFFB7790A);
  static const Color warningSoft = Color(0xFFFEF5E0);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0E6BA8);
  static const Color infoSoft = Color(0xFFE4F2FA);
}

/// Official typography scale tokens for RuangTumbuh (`Plus Jakarta Sans`).
class RuangTumbuhTypography {
  RuangTumbuhTypography._();

  static const String fontFamily = 'Plus Jakarta Sans';

  // Parent Mode (accessible editorial scale)
  static const double parentPageTitle = 29;
  static const double parentSectionTitle = 22;
  static const double parentCardTitle = 18;
  static const double parentBody = 16;
  static const double parentLabel = 14.5;
  static const double parentCaption = 14;

  // Child Mode (friendly expressive scale)
  static const double childPageTitle = 32;
  static const double childSectionTitle = 23;
  static const double childCardTitle = 19;
  static const double childBody = 17;
  static const double childButton = 16;
  static const double childCaption = 14;

  // Admin Mode (minimal data-dense scale)
  static const double adminPageTitle = 22;
  static const double adminSectionTitle = 17.5;
  static const double adminBody = 13.5;
  static const double adminCaption = 12;
}
