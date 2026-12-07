import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/majorfit_theme.dart';

class MajorFitLogo extends StatelessWidget {
  final bool darkSurface;
  final double iconSize;
  final bool showSubtitle;
  final String? badgeText;

  const MajorFitLogo({
    super.key,
    this.darkSurface = false,
    this.iconSize = 36,
    this.showSubtitle = false,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = darkSurface ? Colors.white : MajorFitColors.navy;
    final subColor = darkSurface ? Colors.white70 : MajorFitColors.textMuted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: darkSurface
                  ? const [Color(0xFF2563EB), Color(0xFF0EA5E9)]
                  : const [ParentPalette.primary, Color(0xFF1E4976)],
            ),
            borderRadius: BorderRadius.circular(iconSize * 0.28),
            boxShadow: [
              BoxShadow(
                color: (darkSurface ? const Color(0xFF2563EB) : ParentPalette.primary).withValues(alpha: 0.22),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: iconSize * 0.54,
              ),
              Positioned(
                top: iconSize * 0.14,
                right: iconSize * 0.14,
                child: Container(
                  width: iconSize * 0.17,
                  height: iconSize * 0.17,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFBBF24),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'MajorFit',
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.4,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: darkSurface
                            ? MajorFitColors.accent.withValues(alpha: 0.2)
                            : MajorFitColors.blueLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: darkSurface ? MajorFitColors.accent : MajorFitColors.blue,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (showSubtitle)
                Text(
                  'Bimbingan Pendidikan & Karier',
                  style: TextStyle(color: subColor, fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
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
