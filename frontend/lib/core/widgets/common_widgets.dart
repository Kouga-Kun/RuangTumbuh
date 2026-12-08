import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/majorfit_theme.dart';

/// Official RuangTumbuh logo display variants derived directly from the
/// master transparent PNG (`assets/brand/ruangtumbuh_logo_master.png`).
enum RuangTumbuhLogoVariant {
  /// Full lockup: symbol + wordmark + tagline ("Setiap Anak Punya Ruang untuk Bertumbuh.").
  /// Use on auth screens, landing pages, splash/about cards with ample width.
  primary,

  /// Compact horizontal lockup: symbol + wordmark WITHOUT tagline.
  /// Use on sidebars, navigation headers, and tight horizontal bars.
  horizontal,

  /// Square growth symbol only (no text).
  /// Use on compact Child Mode headers, collapsed sidebars, avatars, and favicons.
  symbol,

  /// Single-color Deep Navy monochrome lockup for reports & print contexts.
  monochrome,
}

/// Official brand logo widget rendering the genuine RuangTumbuh transparent PNG
/// assets while preserving exact original aspect ratio and zero distortion.
class RuangTumbuhLogo extends StatelessWidget {
  final RuangTumbuhLogoVariant variant;
  final bool darkSurface;
  final double height;
  final double? maxWidth;
  final String? badgeText;

  const RuangTumbuhLogo({
    super.key,
    this.variant = RuangTumbuhLogoVariant.horizontal,
    this.darkSurface = false,
    this.height = 34,
    this.maxWidth,
    this.badgeText,
  });

  String get assetPath {
    return switch (variant) {
      RuangTumbuhLogoVariant.primary =>
        darkSurface ? RuangTumbuhAssets.logoLight : RuangTumbuhAssets.logoPrimary,
      RuangTumbuhLogoVariant.horizontal => darkSurface
          ? RuangTumbuhAssets.logoHorizontalLight
          : RuangTumbuhAssets.logoHorizontal,
      RuangTumbuhLogoVariant.symbol => RuangTumbuhAssets.logoSymbol,
      RuangTumbuhLogoVariant.monochrome => RuangTumbuhAssets.logoMonochrome,
    };
  }

  @override
  Widget build(BuildContext context) {
    final semanticLabel = variant == RuangTumbuhLogoVariant.primary
        ? '${RuangTumbuhBrand.name} — ${RuangTumbuhBrand.tagline}'
        : RuangTumbuhBrand.name;

    final image = ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: height,
        maxWidth: maxWidth ?? (variant == RuangTumbuhLogoVariant.symbol ? height : double.infinity),
      ),
      child: Image.asset(
        assetPath,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        isAntiAlias: true,
        semanticLabel: semanticLabel,
        errorBuilder: (_, _, _) => Text(
          RuangTumbuhBrand.name,
          style: TextStyle(
            color: darkSurface ? Colors.white : RuangTumbuhColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: (height * 0.52).clamp(14.0, 26.0),
            letterSpacing: -0.35,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    return Semantics(
      label: semanticLabel,
      image: true,
      child: badgeText == null
          ? image
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(child: image),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: darkSurface
                        ? RuangTumbuhColors.secondaryOnDark.withValues(alpha: 0.16)
                        : RuangTumbuhColors.secondarySoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: darkSurface
                          ? RuangTumbuhColors.secondaryOnDark.withValues(alpha: 0.32)
                          : RuangTumbuhColors.secondary.withValues(alpha: 0.22),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: darkSurface
                          ? RuangTumbuhColors.secondaryOnDark
                          : RuangTumbuhColors.secondaryDark,
                      letterSpacing: 0.55,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Backward-compatible alias wrapper mapping existing `MajorFitLogo` call sites
/// directly to the official [RuangTumbuhLogo] PNG assets.
class MajorFitLogo extends StatelessWidget {
  final bool darkSurface;
  final double iconSize;
  final bool showSubtitle;
  final String? badgeText;
  final double? maxWidth;

  const MajorFitLogo({
    super.key,
    this.darkSurface = false,
    this.iconSize = 34,
    this.showSubtitle = false,
    this.badgeText,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    // Avoid showing unreadable tagline on narrow/small logo slots (< 34px) or when badgeText is attached.
    final usePrimary = showSubtitle && iconSize >= 34 && badgeText == null;
    final resolvedHeight = usePrimary ? (iconSize * 1.26).clamp(44.0, 62.0) : (iconSize * 0.96).clamp(26.0, 42.0);
    return RuangTumbuhLogo(
      variant: usePrimary ? RuangTumbuhLogoVariant.primary : RuangTumbuhLogoVariant.horizontal,
      darkSurface: darkSurface,
      height: resolvedHeight,
      maxWidth: maxWidth ?? (usePrimary ? 258 : 172),
      badgeText: badgeText,
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
  });

  factory StatusBadge.success(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: const Color(0xFF047857),
        backgroundColor: MajorFitColors.successSoft,
        icon: icon,
      );

  factory StatusBadge.warning(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: const Color(0xFFB45309),
        backgroundColor: MajorFitColors.warningSoft,
        icon: icon,
      );

  factory StatusBadge.error(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: const Color(0xFFB91C1C),
        backgroundColor: MajorFitColors.errorSoft,
        icon: icon,
      );

  factory StatusBadge.info(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: MajorFitColors.blue,
        backgroundColor: MajorFitColors.blueLight,
        icon: icon,
      );

  factory StatusBadge.neutral(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: MajorFitColors.textSecondary,
        backgroundColor: MajorFitColors.surfaceAlt,
        icon: icon,
      );

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: mode.isParent ? 11 : 10,
        vertical: mode.isParent ? 5 : 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.18), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: mode.isParent ? 14 : 13, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: mode.isParent ? 13 : 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 10,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: mode.isParent ? 22 : (mode.isChild ? 23 : 18.5),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                    color: mode.textPrimary,
                  ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: mode.isParent ? 14.5 : (mode.isChild ? 14.5 : 13),
                      color: mode.textMuted,
                      height: 1.48,
                    ),
              ),
            ],
          ],
        ),
        ?action,
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? helper;
  final IconData icon;
  final Color iconColor;
  final Color? iconBg;
  final VoidCallback? onTap;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.helper,
    this.iconColor = MajorFitColors.blue,
    this.iconBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    final radius = mode.cardRadius;

    final inner = Padding(
      padding: EdgeInsets.all(mode.isParent ? 20 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(mode.isParent ? 10 : 9),
                decoration: BoxDecoration(
                  color: iconBg ?? iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: iconColor.withValues(alpha: 0.14)),
                ),
                child: Icon(icon, color: iconColor, size: mode.isParent ? 21 : 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: mode.isParent ? 14.5 : 13,
                    fontWeight: FontWeight.w600,
                    color: mode.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            value,
            style: TextStyle(
              fontSize: mode.isParent ? 29 : 26,
              fontWeight: FontWeight.w800,
              color: mode.textPrimary,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 5),
            Text(
              helper!,
              style: TextStyle(
                fontSize: mode.isParent ? 13.5 : 12,
                color: mode.textMuted,
                height: 1.38,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    final decoration = BoxDecoration(
      color: mode.surfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: mode.borderColor),
      boxShadow: mode.isParent ? MajorFitElevation.cardWarm : MajorFitElevation.card,
    );

    if (onTap == null) {
      return Container(decoration: decoration, child: inner);
    }

    return Container(
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          hoverColor: iconColor.withValues(alpha: 0.04),
          child: inner,
        ),
      ),
    );
  }
}

class ScoreProgressBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final String? trailingText;

  const ScoreProgressBar({
    super.key,
    required this.label,
    required this.value,
    this.color = MajorFitColors.blue,
    this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    final clamped = (value.clamp(0.0, 100.0)) / 100.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: mode.isParent ? 14.5 : 13,
                  fontWeight: FontWeight.w600,
                  color: mode.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailingText ?? '${value.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: mode.isParent ? 14.5 : 13,
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: clamped),
            duration: MajorFitMotion.resolve(context, MajorFitMotion.progress),
            curve: MajorFitMotion.standard,
            builder: (_, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: mode.isParent ? 10 : 8,
              backgroundColor: mode.surfaceAltColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }
}

class LoadingView extends StatelessWidget {
  final String message;

  const LoadingView({super.key, this.message = 'Memuat data dari server...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: MajorFitColors.blue),
            const SizedBox(height: 16),
            Text(message, style: const TextStyle(color: MajorFitColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorStateView({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: mode.surfaceColor,
          borderRadius: BorderRadius.circular(mode.cardRadius),
          border: Border.all(color: MajorFitColors.error.withValues(alpha: 0.3)),
          boxShadow: mode.isParent ? MajorFitElevation.cardWarm : MajorFitElevation.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MajorFitColors.errorSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.error_outline_rounded, size: 32, color: MajorFitColors.error),
            ),
            const SizedBox(height: 14),
            Text(
              'Gagal Memuat Data',
              style: TextStyle(fontSize: mode.isParent ? 18 : 16, fontWeight: FontWeight.w700, color: mode.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: mode.textSecondary, fontSize: mode.isParent ? 15 : 13.5, height: 1.5),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: mode.surfaceColor,
          borderRadius: BorderRadius.circular(mode.cardRadius),
          border: Border.all(color: mode.borderColor),
          boxShadow: mode.isParent ? MajorFitElevation.cardWarm : MajorFitElevation.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: mode.accentColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 32, color: mode.accentColor),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: mode.isParent ? 18 : 16, fontWeight: FontWeight.w700, color: mode.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: mode.isParent ? 15 : 13.5, color: mode.textSecondary, height: 1.52),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void showAppSnack(BuildContext context, String message, {bool isError = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? MajorFitColors.error : MajorFitColors.navy,
      behavior: SnackBarBehavior.floating,
      width: 420,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

String formatIsoDate(String? iso, {bool withTime = false}) {
  if (iso == null || iso.isEmpty) return '-';
  try {
    final dt = DateTime.parse(iso).toLocal();
    return withTime
        ? DateFormat('dd MMM yyyy, HH:mm').format(dt)
        : DateFormat('dd MMM yyyy').format(dt);
  } catch (_) {
    return iso;
  }
}

double asDouble(dynamic value, [double fallback = 0.0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int asInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
