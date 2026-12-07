import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../child/widgets/child_helpers.dart';
import '../models/parent_activity_summary_model.dart';

/// Calm, editorial summary surface for Parent Mode activity results.
///
/// Transforms structured [ParentActivitySummaryModel] data into a clean,
/// scannable hierarchy (heading -> lead summary & contextual note -> chips ->
/// grouped domain findings -> home guidance callout) using warm Parent Mode
/// tokens and comfortable typography (14–18px) without leaking raw metadata.
class ParentActivitySummaryPanel extends StatelessWidget {
  final ParentActivitySummaryModel model;
  final Color accentColor;
  final Color surfaceTint;

  /// When `true`, displays only the concise top summary (title, summary text,
  /// contextual note, ability highlights, and `top_kid_labels` chips) for use
  /// inside overview cards that already render progress bars directly below.
  final bool compact;

  const ParentActivitySummaryPanel({
    super.key,
    required this.model,
    required this.accentColor,
    required this.surfaceTint,
    this.compact = false,
  });

  /// Convenience factory resolving subtle, harmonious Parent Mode surface colors
  /// automatically from the activity's `module_type`.
  factory ParentActivitySummaryPanel.fromResult({
    Key? key,
    required Map<String, dynamic> result,
    bool compact = false,
  }) {
    final model = ParentActivitySummaryModel.fromResultMap(result);
    final palette = resolveSummaryTone(model.moduleType);
    return ParentActivitySummaryPanel(
      key: key,
      model: model,
      accentColor: palette.accent,
      surfaceTint: palette.tint,
      compact: compact,
    );
  }

  static ({Color accent, Color tint, IconData icon}) resolveSummaryTone(String moduleType) {
    return switch (moduleType) {
      'interest_exploration' => (
          accent: const Color(0xFF5B3CC4),
          tint: const Color(0xFFF6F4FA),
          icon: Icons.auto_awesome_outlined,
        ),
      'interest_132' => (
          accent: const Color(0xFF1D4ED8),
          tint: const Color(0xFFF3F7FC),
          icon: Icons.explore_outlined,
        ),
      'personality' => (
          accent: const Color(0xFF6D28D9),
          tint: const Color(0xFFF7F4FB),
          icon: Icons.psychology_outlined,
        ),
      'ability_challenge' || 'academic_bank' || 'question_bank' => (
          accent: ParentPalette.secondary,
          tint: const Color(0xFFF2F7F6),
          icon: Icons.insights_rounded,
        ),
      _ => (
          accent: ParentPalette.primary,
          tint: const Color(0xFFF5F3EE),
          icon: Icons.summarize_outlined,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final showCategories = !compact && model.dominantCategories.isNotEmpty;
    final showKidLabels = model.topKidLabels.isNotEmpty;
    final showHighlightsSection = showKidLabels || showCategories;
    final showFindingsSection = !compact && model.hasFindings;
    final showGuidanceSection = !compact && model.hasGuidance;
    final showFallback = !compact &&
        model.fallbackDescription != null &&
        model.fallbackDescription!.isNotEmpty;

    final hasVisibleContent = (model.mainSummary != null && model.mainSummary!.isNotEmpty) ||
        (model.note != null && model.note!.isNotEmpty) ||
        model.hasAbilityHighlights ||
        showHighlightsSection ||
        showFindingsSection ||
        showGuidanceSection ||
        showFallback;

    if (!hasVisibleContent) {
      return const SizedBox.shrink();
    }

    final tone = resolveSummaryTone(model.moduleType);
    final isAbility = model.moduleType == 'ability_challenge' ||
        model.moduleType == 'academic_bank' ||
        model.moduleType == 'question_bank';

    return SizedBox(
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceTint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: accentColor.withValues(alpha: 0.85),
                  width: 3.5,
                ),
              ),
            ),
            padding: EdgeInsets.all(compact ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // A. Judul Ringkasan
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(tone.icon, size: 16, color: accentColor),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        model.sectionTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ParentPalette.primary,
                          letterSpacing: -0.15,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),

                // B. Ringkasan Utama
                if (model.mainSummary != null && model.mainSummary!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    model.mainSummary!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: ParentPalette.textPrimary,
                      height: 1.62,
                    ),
                  ),
                ],

                // Ringkasan capaian numerik untuk Asah Kemampuanku
                if (model.hasAbilityHighlights) ...[
                  const SizedBox(height: 12),
                  _AbilityHighlightsRow(
                    highlights: model.abilityHighlights!,
                    accentColor: accentColor,
                  ),
                ],

                // Keterangan singkat (`note`) dari metadata terstruktur
                if (model.note != null && model.note!.isNotEmpty) ...[
                  const SizedBox(height: 11),
                  _ContextualNoteBanner(
                    note: model.note!,
                    accentColor: accentColor,
                  ),
                ],

                if (showFallback) ...[
                  const SizedBox(height: 10),
                  Text(
                    model.fallbackDescription!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: ParentPalette.textSecondary,
                      height: 1.58,
                    ),
                  ),
                ],

                // C. Bidang yang Mulai Terlihat (`top_kid_labels` & `dominant_categories`)
                if (showHighlightsSection) ...[
                  const _SectionRule(),
                  _SubheadingLabel(
                    icon: isAbility ? Icons.workspace_premium_outlined : Icons.label_outline_rounded,
                    label: isAbility ? 'Kekuatan yang Menonjol' : 'Bidang yang Mulai Terlihat',
                    color: ParentPalette.primary,
                  ),
                  const SizedBox(height: 10),
                  if (showKidLabels)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: model.topKidLabels
                          .map(
                            (label) => _KidLabelChip(
                              label: label,
                              accentColor: accentColor,
                            ),
                          )
                          .toList(growable: false),
                    ),
                  if (showKidLabels && showCategories) const SizedBox(height: 8),
                  if (showCategories)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: model.dominantCategories
                          .map((cat) => _CategoryScoreChip(category: cat))
                          .toList(growable: false),
                    ),
                ],

                // D. Temuan Aktivitas (dikelompokkan per bidang/topik)
                if (showFindingsSection) ...[
                  const _SectionRule(),
                  _SubheadingLabel(
                    icon: isAbility ? Icons.fact_check_outlined : Icons.format_list_bulleted_rounded,
                    label: isAbility ? 'Rincian Kemampuan per Bidang' : 'Temuan Aktivitas',
                    color: ParentPalette.primary,
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(model.findings.length, (index) {
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == model.findings.length - 1 ? 0 : 10,
                        ),
                        child: _DomainFindingTile(
                          finding: model.findings[index],
                          fallbackAccent: accentColor,
                        ),
                      );
                    }),
                  ),
                ],

                // E. Ide Pendampingan di Rumah (hanya tampil jika ada data pendukung)
                if (showGuidanceSection) ...[
                  const SizedBox(height: 14),
                  _ParentGuidanceCallout(items: model.guidanceItems),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionRule extends StatelessWidget {
  const _SectionRule();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Divider(
        height: 1,
        thickness: 1,
        color: ParentPalette.border.withValues(alpha: 0.9),
      ),
    );
  }
}

class _SubheadingLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SubheadingLabel({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 17, color: color.withValues(alpha: 0.85)),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.05,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _ContextualNoteBanner extends StatelessWidget {
  final String note;
  final Color accentColor;

  const _ContextualNoteBanner({
    required this.note,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: ParentPalette.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ParentPalette.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: accentColor.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              note,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: ParentPalette.textSecondary,
                height: 1.54,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KidLabelChip extends StatelessWidget {
  final String label;
  final Color accentColor;

  const _KidLabelChip({
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('kid_label_chip_$label'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 15, color: accentColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: accentColor,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryScoreChip extends StatelessWidget {
  final ActivityCategoryTag category;

  const _CategoryScoreChip({required this.category});

  @override
  Widget build(BuildContext context) {
    final dotColor = category.code.isNotEmpty
        ? interestCategoryColor(category.code)
        : ParentPalette.primary;
    final scoreText = category.score != null
        ? ' • ${category.score!.toStringAsFixed(0)}%'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
      decoration: BoxDecoration(
        color: ParentPalette.surface,
        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
        border: Border.all(
          color: dotColor.withValues(alpha: 0.34),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              '${category.name}$scoreText',
              softWrap: true,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: ParentPalette.textPrimary,
                height: 1.3,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AbilityHighlightsRow extends StatelessWidget {
  final AbilityAttemptHighlights highlights;
  final Color accentColor;

  const _AbilityHighlightsRow({
    required this.highlights,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (highlights.totalCorrect != null &&
            highlights.totalQuestions != null &&
            highlights.totalQuestions! > 0)
          _MetricPill(
            icon: Icons.check_circle_outline_rounded,
            label: '${highlights.totalCorrect} dari ${highlights.totalQuestions} soal tepat',
            color: accentColor,
            bgColor: ParentPalette.surface,
            borderColor: accentColor.withValues(alpha: 0.3),
          ),
        if (highlights.effortBadge != null && highlights.effortBadge!.isNotEmpty)
          _MetricPill(
            icon: Icons.emoji_events_outlined,
            label: 'Apresiasi: ${highlights.effortBadge}',
            color: const Color(0xFF92400E),
            bgColor: const Color(0xFFFDF5E6),
            borderColor: const Color(0xFFEDD1A0),
          ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final Color borderColor;

  const _MetricPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: color,
                height: 1.3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DomainFindingTile extends StatelessWidget {
  final ActivityDomainFinding finding;
  final Color fallbackAccent;

  const _DomainFindingTile({
    required this.finding,
    required this.fallbackAccent,
  });

  @override
  Widget build(BuildContext context) {
    final domainColor = finding.code.isNotEmpty
        ? interestCategoryColor(finding.code)
        : fallbackAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: ParentPalette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ParentPalette.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (finding.title.isNotEmpty || finding.score != null) ...[
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 6,
                children: [
                  if (finding.title.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: domainColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            finding.title,
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ParentPalette.textPrimary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (finding.score != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: domainColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                      ),
                      child: Text(
                        '${finding.score!.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: domainColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (finding.hasBullets) ...[
            Text(
              finding.leadIn!,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: ParentPalette.textSecondary,
                height: 1.52,
              ),
            ),
            const SizedBox(height: 6),
            ...finding.bullets.map(
              (bullet) => Padding(
                padding: const EdgeInsets.only(top: 4, left: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: domainColor.withValues(alpha: 0.78),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        bullet,
                        style: const TextStyle(
                          fontSize: 16,
                          color: ParentPalette.textPrimary,
                          height: 1.52,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else
            Text(
              finding.observation,
              style: const TextStyle(
                fontSize: 16,
                color: ParentPalette.textSecondary,
                height: 1.58,
              ),
            ),
        ],
      ),
    );
  }
}

class _ParentGuidanceCallout extends StatelessWidget {
  final List<ActivityGuidanceItem> items;

  const _ParentGuidanceCallout({required this.items});

  @override
  Widget build(BuildContext context) {
    const titleColor = Color(0xFF8A4B08);
    const barColor = ParentPalette.accentWarm;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFBF5E9),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFEBD3AA)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: barColor, width: 3.5),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 18, color: titleColor),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Ide Pendampingan di Rumah',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (items.length == 1 && (items.first.domainTitle == null || items.first.domainTitle!.isEmpty))
                Text(
                  items.first.text,
                  style: const TextStyle(
                    fontSize: 16,
                    color: ParentPalette.textPrimary,
                    height: 1.58,
                  ),
                )
              else
                ...items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(top: idx == 0 ? 0 : 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 9),
                          child: SizedBox(
                            width: 6,
                            height: 6,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: barColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: item.domainTitle != null && item.domainTitle!.isNotEmpty
                              ? Text.rich(
                                  TextSpan(
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: ParentPalette.textPrimary,
                                      height: 1.55,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: '${item.domainTitle}: ',
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      TextSpan(text: item.text),
                                    ],
                                  ),
                                )
                              : Text(
                                  item.text,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: ParentPalette.textPrimary,
                                    height: 1.55,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
