import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../models/parent_activity_summary_model.dart';
import 'parent_activity_summary_panel.dart';

/// Reusable, strictly full-width activity result card for Parent Mode's
/// "Riwayat Aktivitas Anak" section.
///
/// Preserves uniform full-width sizing, flush left/right alignment, and dynamic
/// height across every list item while presenting parsed, parent-friendly
/// summaries via [ParentActivitySummaryPanel] with zero raw backend metadata.
class ParentActivityHistoryCard extends StatelessWidget {
  final Map<String, dynamic> result;

  const ParentActivityHistoryCard({
    super.key,
    required this.result,
  });

  ({String label, IconData icon, Color color, Color bg}) _resolveActivityType() {
    final moduleType = ActivitySummaryParser.sanitizeCode(result['module_type'])?.toLowerCase() ?? '';
    final customLabel = ActivitySummaryParser.sanitizeDisplayText(result['module_label']) ?? '';

    switch (moduleType) {
      case 'interest_exploration':
        return (
          label: customLabel.isNotEmpty ? customLabel : 'Kenali Diriku • Minat',
          icon: Icons.favorite_rounded,
          color: MajorFitColors.violet,
          bg: MajorFitColors.violetSurfaceEnd,
        );
      case 'interest_132':
        return (
          label: customLabel.isNotEmpty ? customLabel : 'Kenali Minatku (132)',
          icon: Icons.explore_rounded,
          color: MajorFitColors.blue,
          bg: MajorFitColors.blueSoft,
        );
      case 'personality':
        return (
          label: customLabel.isNotEmpty ? customLabel : 'Kenali Kepribadianku',
          icon: Icons.psychology_rounded,
          color: const Color(0xFF6D28D9),
          bg: MajorFitColors.violetSurfaceEnd,
        );
      case 'ability_challenge':
      case 'academic_bank':
      case 'question_bank':
        return (
          label: customLabel.isNotEmpty ? customLabel : 'Asah Kemampuanku',
          icon: Icons.extension_rounded,
          color: ParentPalette.secondary,
          bg: ParentPalette.secondarySoft,
        );
      default:
        return (
          label: customLabel.isNotEmpty ? customLabel : 'Aktivitas Eksplorasi',
          icon: Icons.auto_awesome_rounded,
          color: ParentPalette.primary,
          bg: ParentPalette.primarySoft,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = result['activity'] is Map
        ? Map<String, dynamic>.from(result['activity'] as Map)
        : null;
    final typeMeta = _resolveActivityType();

    final title = ActivitySummaryParser.sanitizeDisplayText(activity?['title']) ??
        ActivitySummaryParser.sanitizeDisplayText(result['title']) ??
        typeMeta.label;

    final starsRaw = result['stars_earned'];
    final starsEarned = starsRaw != null ? asInt(starsRaw) : null;

    final rawTimestamp = result['calculated_at']?.toString() ??
        result['completed_at']?.toString() ??
        result['created_at']?.toString();
    final formattedDate = formatIsoDate(rawTimestamp, withTime: true);

    final overallScore = result['overall_score'] ?? result['score_percentage'];
    final summaryModel = ParentActivitySummaryModel.fromResultMap(result);
    final summaryTone = ParentActivitySummaryPanel.resolveSummaryTone(summaryModel.moduleType);

    return SizedBox(
      width: double.infinity,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: ParentPalette.surfaceWarm,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ParentPalette.border, width: 1.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header row: full width, left activity title + right responsive metadata pills
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.start,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: typeMeta.bg,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: typeMeta.color.withValues(alpha: 0.24)),
                        ),
                        child: Icon(typeMeta.icon, color: typeMeta.color, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              softWrap: true,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                                height: 1.32,
                                letterSpacing: -0.15,
                                color: ParentPalette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _HeaderMetaPill(
                              label: typeMeta.label,
                              color: typeMeta.color,
                              backgroundColor: typeMeta.bg,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (overallScore != null)
                        _HeaderMetaPill(
                          label: 'Skor ${asDouble(overallScore).toStringAsFixed(0)}%',
                          icon: Icons.bar_chart_rounded,
                          color: const Color(0xFF1D4ED8),
                          backgroundColor: MajorFitColors.blueLight,
                        ),
                      if (starsEarned != null)
                        _HeaderMetaPill(
                          label: '+$starsEarned bintang',
                          icon: Icons.star_rounded,
                          color: const Color(0xFF9A4606),
                          backgroundColor: MajorFitColors.warningSoft,
                        ),
                      if (formattedDate != '-')
                        _HeaderMetaPill(
                          label: formattedDate,
                          icon: Icons.schedule_rounded,
                          color: ParentPalette.textSecondary,
                          backgroundColor: ParentPalette.surfaceMuted,
                        ),
                    ],
                  ),
                ],
              ),
            ),

            if (summaryModel.hasAnyContent) ...[
              const SizedBox(height: 16),
              ParentActivitySummaryPanel(
                model: summaryModel,
                accentColor: summaryTone.accent,
                surfaceTint: summaryTone.tint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderMetaPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;

  const _HeaderMetaPill({
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.25,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable, strictly full-width timeline log card for "Linimasa Aktivitas Anak".
class ParentActivityTimelineCard extends StatelessWidget {
  final Map<String, dynamic> log;

  const ParentActivityTimelineCard({
    super.key,
    required this.log,
  });

  @override
  Widget build(BuildContext context) {
    final eventType = log['event_type']?.toString() ?? '';
    final (icon, color, bg) = switch (eventType) {
      'badge_unlocked' => (
          Icons.emoji_events_rounded,
          ParentPalette.accent,
          ParentPalette.accentSoft,
        ),
      'career_favorited' => (
          Icons.favorite_rounded,
          const Color(0xFFBE185D),
          const Color(0xFFFCE7F3),
        ),
      _ => (
          Icons.check_circle_outline_rounded,
          ParentPalette.secondary,
          ParentPalette.secondarySoft,
        ),
    };

    final title = ActivitySummaryParser.sanitizeDisplayText(log['title']) ?? 'Aktivitas Anak';
    final subtitle = ActivitySummaryParser.sanitizeDisplayText(log['subtitle']) ?? '';
    final occurredAt = formatIsoDate(
      log['occurred_at']?.toString() ?? log['created_at']?.toString(),
      withTime: true,
    );

    return SizedBox(
      width: double.infinity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: ParentPalette.surfaceWarm,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ParentPalette.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        title,
                        softWrap: true,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: ParentPalette.textPrimary,
                          height: 1.35,
                        ),
                      ),
                      if (occurredAt != '-')
                        Text(
                          occurredAt,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: ParentPalette.textMuted,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: ParentPalette.textSecondary,
                        height: 1.48,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
