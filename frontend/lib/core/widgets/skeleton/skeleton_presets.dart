import 'package:flutter/material.dart';

import '../../../app/theme/majorfit_theme.dart';
import 'skeleton_components.dart';
import 'skeleton_core.dart';

/// ============================================================================
/// BOOTSTRAP / AUTH SESSION RESTORATION SKELETON
/// ============================================================================

/// Shell-shaped skeleton shown during app auth session recovery (`!auth.isInitialized`).
class AppSessionBootstrapSkeleton extends StatelessWidget {
  const AppSessionBootstrapSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: DelayedSkeletonView(
        tone: SkeletonTone.neutral,
        semanticLabel: 'Memeriksa sesi akun RuangTumbuh...',
        minPlaceholderHeight: double.infinity,
        skeleton: LayoutBuilder(
          builder: (context, constraints) {
            final showSidebar = constraints.maxWidth >= 960;
            return Row(
              children: [
                if (showSidebar)
                  Container(
                    width: 248,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: MajorFitColors.surface,
                      border: Border(right: BorderSide(color: MajorFitColors.border)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            SkeletonBox(width: 36, height: 36, borderRadius: 10),
                            SizedBox(width: 10),
                            SkeletonBox(width: 96, height: 18, borderRadius: 6),
                          ],
                        ),
                        const SizedBox(height: 28),
                        ...List.generate(
                          7,
                          (_) => const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: SkeletonBox(height: 38, borderRadius: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: const BoxDecoration(
                          color: MajorFitColors.surface,
                          border: Border(bottom: BorderSide(color: MajorFitColors.border)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!showSidebar) ...[
                                  const SkeletonBox(width: 32, height: 32, borderRadius: 8),
                                  const SizedBox(width: 10),
                                ],
                                const SkeletonBox(width: 150, height: 18, borderRadius: 6),
                              ],
                            ),
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SkeletonBox(width: 92, height: 32, borderRadius: 16),
                                SizedBox(width: 10),
                                SkeletonCircle(size: 36),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.all(constraints.maxWidth >= 600 ? 24 : 16),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SkeletonBox(width: 240, height: 24, borderRadius: 8),
                              SizedBox(height: 8),
                              SkeletonText(lines: 1, width: 320, lineHeight: 13),
                              SizedBox(height: 20),
                              SkeletonResponsiveGrid(
                                itemCount: 4,
                                desktopCols: 4,
                                laptopCols: 2,
                                tabletCols: 2,
                                mobileCols: 1,
                                itemBuilder: _metricCardBuilder,
                              ),
                              SizedBox(height: 20),
                              SkeletonResponsiveGrid(
                                itemCount: 2,
                                desktopCols: 2,
                                laptopCols: 2,
                                tabletCols: 1,
                                mobileCols: 1,
                                itemBuilder: _bootstrapChartBuilder,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _metricCardBuilder(BuildContext context, int index) =>
      const SkeletonStatisticCard();

  static Widget _bootstrapChartBuilder(BuildContext context, int index) =>
      SkeletonChart(
        type: index == 0 ? SkeletonChartType.bar : SkeletonChartType.horizontalBar,
        height: 180,
      );
}

/// ============================================================================
/// ADMIN DASHBOARD SKELETON PRESETS (SkeletonTone.neutral)
/// ============================================================================

class AdminDashboardSkeleton extends StatelessWidget {
  const AdminDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header banner / hero row
          const SkeletonCard(
            padding: EdgeInsets.all(22),
            borderRadius: MajorFitTheme.radiusLg,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 220, height: 22, borderRadius: 7),
                    SizedBox(height: 8),
                    SkeletonBox(width: 300, height: 12, borderRadius: 5),
                  ],
                ),
                SkeletonButton(width: 128, height: 38, borderRadius: 10),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SkeletonResponsiveGrid(
            itemCount: 4,
            desktopCols: 4,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            itemBuilder: (_, _) => const SkeletonStatisticCard(),
          ),
          const SizedBox(height: 16),
          SkeletonResponsiveGrid(
            itemCount: 4,
            desktopCols: 4,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            itemBuilder: (_, _) => const SkeletonStatisticCard(showHelper: false),
          ),
          const SizedBox(height: 20),
          SkeletonResponsiveGrid(
            itemCount: 2,
            desktopCols: 2,
            laptopCols: 2,
            tabletCols: 1,
            mobileCols: 1,
            itemBuilder: (_, i) => SkeletonChart(
              type: i == 0 ? SkeletonChartType.bar : SkeletonChartType.horizontalBar,
              height: 210,
              showLegend: i == 0,
            ),
          ),
          const SizedBox(height: 20),
          const SkeletonTable(columns: 4, rows: 5, showPagination: false),
        ],
      ),
    );
  }
}

class AdminAnalyticsSkeleton extends StatelessWidget {
  const AdminAnalyticsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonResponsiveGrid(
          itemCount: 4,
          desktopCols: 4,
          laptopCols: 2,
          tabletCols: 2,
          mobileCols: 1,
          itemBuilder: (_, _) => const SkeletonStatisticCard(),
        ),
        const SizedBox(height: 18),
        SkeletonResponsiveGrid(
          itemCount: 2,
          desktopCols: 2,
          laptopCols: 2,
          tabletCols: 1,
          mobileCols: 1,
          itemBuilder: (_, i) => SkeletonChart(
            type: i == 0 ? SkeletonChartType.bar : SkeletonChartType.pie,
            height: 220,
            showLegend: true,
          ),
        ),
        const SizedBox(height: 18),
        SkeletonResponsiveGrid(
          itemCount: 2,
          desktopCols: 2,
          laptopCols: 2,
          tabletCols: 1,
          mobileCols: 1,
          itemBuilder: (_, _) => const SkeletonChart(
            type: SkeletonChartType.horizontalBar,
            height: 210,
            barCount: 5,
          ),
        ),
      ],
    );
  }
}

class AdminCardsGridSkeleton extends StatelessWidget {
  final int itemCount;
  final int desktopCols;
  final int tabletCols;
  final bool showImage;

  const AdminCardsGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.desktopCols = 3,
    this.tabletCols = 2,
    this.showImage = false,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonResponsiveGrid(
      itemCount: itemCount,
      desktopCols: desktopCols,
      laptopCols: desktopCols > 2 ? 2 : desktopCols,
      tabletCols: tabletCols,
      mobileCols: 1,
      itemBuilder: (_, _) => SkeletonCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showImage) ...[
              const SkeletonImage(height: 108, borderRadius: 10),
              const SizedBox(height: 12),
            ],
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBox(width: 92, height: 22, borderRadius: 12),
                SkeletonBox(width: 58, height: 22, borderRadius: 12),
              ],
            ),
            const SizedBox(height: 12),
            const SkeletonText(lines: 1, lineHeight: 15),
            const SizedBox(height: 8),
            const SkeletonText(lines: 3, lineHeight: 11, lastLineWidthFactor: 0.62),
            const SizedBox(height: 14),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SkeletonButton(width: 72, height: 32, borderRadius: 8),
                SizedBox(width: 8),
                SkeletonButton(width: 72, height: 32, borderRadius: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AdminDetailDialogSkeleton extends StatelessWidget {
  final int sections;
  const AdminDetailDialogSkeleton({super.key, this.sections = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SkeletonProfile(
          avatarSize: 48,
          showStats: false,
          showActions: false,
          wrappedInCard: false,
          padding: EdgeInsets.zero,
        ),
        const SizedBox(height: 16),
        ...List.generate(
          sections,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == sections - 1 ? 0 : 12),
            child: const SkeletonCard(
              padding: EdgeInsets.all(14),
              showShadow: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 13, borderRadius: 6),
                  SizedBox(height: 10),
                  SkeletonText(lines: 3, lineHeight: 11, lastLineWidthFactor: 0.65),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsFormSkeleton extends StatelessWidget {
  final int cardCount;
  final SkeletonTone tone;

  const SettingsFormSkeleton({
    super.key,
    this.cardCount = 3,
    this.tone = SkeletonTone.neutral,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonBox(width: 220, height: 22, borderRadius: 7, tone: tone),
          const SizedBox(height: 8),
          SkeletonBox(width: 310, height: 12, borderRadius: 5, tone: tone),
          const SizedBox(height: 20),
          ...List.generate(cardCount, (i) {
            return Padding(
              padding: EdgeInsets.only(bottom: i == cardCount - 1 ? 0 : 16),
              child: SkeletonCard(
                padding: const EdgeInsets.all(20),
                tone: tone,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 16, borderRadius: 6, tone: tone),
                    const SizedBox(height: 6),
                    SkeletonBox(width: 260, height: 11, borderRadius: 5, tone: tone),
                    const SizedBox(height: 18),
                    SkeletonBox(width: 110, height: 11, borderRadius: 5, tone: tone),
                    const SizedBox(height: 6),
                    SkeletonBox(height: 44, borderRadius: 10, tone: tone),
                    const SizedBox(height: 14),
                    SkeletonBox(width: 130, height: 11, borderRadius: 5, tone: tone),
                    const SizedBox(height: 6),
                    SkeletonBox(height: 44, borderRadius: 10, tone: tone),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SkeletonButton(width: 144, height: 40, borderRadius: 10, tone: tone),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// ============================================================================
/// PARENT DASHBOARD SKELETON PRESETS (SkeletonTone.parent)
/// ============================================================================

class ParentDashboardSkeleton extends StatelessWidget {
  const ParentDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome hero banner
          const SkeletonCard(
            padding: EdgeInsets.all(22),
            borderRadius: MajorFitTheme.radiusLg,
            tone: SkeletonTone.parent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 118, height: 22, borderRadius: 12, tone: SkeletonTone.parent),
                SizedBox(height: 12),
                SkeletonBox(width: 260, height: 24, borderRadius: 8, tone: SkeletonTone.parent),
                SizedBox(height: 8),
                SkeletonText(lines: 2, width: 420, lineHeight: 12, tone: SkeletonTone.parent),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SkeletonResponsiveGrid(
            itemCount: 4,
            desktopCols: 4,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            itemBuilder: (_, _) => const SkeletonStatisticCard(tone: SkeletonTone.parent),
          ),
          const SizedBox(height: 22),
          const SkeletonBox(width: 190, height: 18, borderRadius: 7, tone: SkeletonTone.parent),
          const SizedBox(height: 12),
          SkeletonResponsiveGrid(
            itemCount: 2,
            desktopCols: 2,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            itemBuilder: (_, _) => const SkeletonProfile(tone: SkeletonTone.parent),
          ),
          const SizedBox(height: 22),
          SkeletonResponsiveGrid(
            itemCount: 2,
            desktopCols: 2,
            laptopCols: 2,
            tabletCols: 1,
            mobileCols: 1,
            itemBuilder: (_, i) => SkeletonChart(
              type: i == 0 ? SkeletonChartType.horizontalBar : SkeletonChartType.bar,
              height: 175,
              tone: SkeletonTone.parent,
            ),
          ),
        ],
      ),
    );
  }
}

class ParentChildrenGridSkeleton extends StatelessWidget {
  final int count;
  const ParentChildrenGridSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return SkeletonResponsiveGrid(
      itemCount: count,
      desktopCols: 3,
      laptopCols: 2,
      tabletCols: 2,
      mobileCols: 1,
      itemBuilder: (_, _) => const SkeletonProfile(
        avatarSize: 56,
        tone: SkeletonTone.parent,
      ),
    );
  }
}

class ParentProgressOverviewSkeleton extends StatelessWidget {
  final bool includeHeader;
  const ParentProgressOverviewSkeleton({super.key, this.includeHeader = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeader) ...[
          const _ParentChildSelectorSkeleton(),
          const SizedBox(height: 18),
        ],
        SkeletonResponsiveGrid(
          itemCount: 4,
          desktopCols: 4,
          laptopCols: 2,
          tabletCols: 2,
          mobileCols: 1,
          itemBuilder: (_, _) => const SkeletonStatisticCard(tone: SkeletonTone.parent),
        ),
        const SizedBox(height: 18),
        SkeletonResponsiveGrid(
          itemCount: 2,
          desktopCols: 2,
          laptopCols: 2,
          tabletCols: 1,
          mobileCols: 1,
          itemBuilder: (_, i) => SkeletonChart(
            type: i == 0 ? SkeletonChartType.horizontalBar : SkeletonChartType.bar,
            height: 200,
            tone: SkeletonTone.parent,
          ),
        ),
        const SizedBox(height: 18),
        const SkeletonCard(
          padding: EdgeInsets.all(20),
          tone: SkeletonTone.parent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 210, height: 16, borderRadius: 6, tone: SkeletonTone.parent),
              SizedBox(height: 12),
              SkeletonText(lines: 3, lineHeight: 12, tone: SkeletonTone.parent),
            ],
          ),
        ),
      ],
    );
  }
}

class ParentActivitiesHistorySkeleton extends StatelessWidget {
  final bool includeHeader;
  const ParentActivitiesHistorySkeleton({super.key, this.includeHeader = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeader) ...[
          const _ParentChildSelectorSkeleton(),
          const SizedBox(height: 18),
        ],
        ...List.generate(
          5,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 4 ? 0 : 10),
            child: const SkeletonListItem(
              leadingSize: 44,
              circleLeading: false,
              subtitleLines: 2,
              trailingWidth: 84,
              tone: SkeletonTone.parent,
            ),
          ),
        ),
      ],
    );
  }
}

class ParentReportsSkeleton extends StatelessWidget {
  final bool includeHeader;
  const ParentReportsSkeleton({super.key, this.includeHeader = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeader) ...[
          const _ParentChildSelectorSkeleton(),
          const SizedBox(height: 18),
        ],
        const SkeletonCard(
          padding: EdgeInsets.all(18),
          tone: SkeletonTone.parent,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 210, height: 16, borderRadius: 6, tone: SkeletonTone.parent),
                  SizedBox(height: 6),
                  SkeletonBox(width: 260, height: 11, borderRadius: 5, tone: SkeletonTone.parent),
                ],
              ),
              SkeletonButton(width: 158, height: 40, borderRadius: 10, tone: SkeletonTone.parent),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(
          3,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 2 ? 0 : 12),
            child: const SkeletonCard(
              padding: EdgeInsets.all(18),
              tone: SkeletonTone.parent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      SkeletonBox(width: 170, height: 15, borderRadius: 6, tone: SkeletonTone.parent),
                      SkeletonBox(width: 96, height: 24, borderRadius: 12, tone: SkeletonTone.parent),
                    ],
                  ),
                  SizedBox(height: 10),
                  SkeletonText(lines: 3, lineHeight: 11.5, lastLineWidthFactor: 0.72, tone: SkeletonTone.parent),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ParentRecommendationsSkeleton extends StatelessWidget {
  final bool includeHeader;
  const ParentRecommendationsSkeleton({super.key, this.includeHeader = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeader) ...[
          const _ParentChildSelectorSkeleton(),
          const SizedBox(height: 18),
        ],
        const SkeletonCard(
          padding: EdgeInsets.all(20),
          tone: SkeletonTone.parent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  SkeletonBox(width: 180, height: 17, borderRadius: 7, tone: SkeletonTone.parent),
                  SkeletonButton(width: 132, height: 36, borderRadius: 10, tone: SkeletonTone.parent),
                ],
              ),
              SizedBox(height: 12),
              SkeletonText(lines: 3, lineHeight: 12, tone: SkeletonTone.parent),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const ParentHomeActivitiesSkeleton(count: 6),
      ],
    );
  }
}

/// Reusable grid skeleton matching the 7 "Ide Kegiatan Menyenangkan di Rumah" cards.
class ParentHomeActivitiesSkeleton extends StatelessWidget {
  final int count;
  const ParentHomeActivitiesSkeleton({super.key, this.count = 7});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          runSpacing: 8,
          children: [
            SkeletonBox(width: 250, height: 17, borderRadius: 6, tone: SkeletonTone.parent),
            SkeletonBox(width: 126, height: 24, borderRadius: 14, tone: SkeletonTone.parent),
          ],
        ),
        const SizedBox(height: 12),
        SkeletonResponsiveGrid(
          itemCount: count,
          desktopCols: 2,
          laptopCols: 2,
          tabletCols: 2,
          mobileCols: 1,
          itemBuilder: (_, _) => const SkeletonCard(
            padding: EdgeInsets.all(16),
            borderRadius: 14,
            tone: SkeletonTone.parent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonBox(width: 38, height: 38, borderRadius: 10, tone: SkeletonTone.parent),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 98, height: 18, borderRadius: 10, tone: SkeletonTone.parent),
                          SizedBox(height: 5),
                          SkeletonText(lines: 1, lineHeight: 14, tone: SkeletonTone.parent),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                SkeletonText(lines: 3, lineHeight: 11.5, lastLineWidthFactor: 0.7, tone: SkeletonTone.parent),
                SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    SkeletonBox(width: 72, height: 22, borderRadius: 12, tone: SkeletonTone.parent),
                    SkeletonBox(width: 84, height: 22, borderRadius: 12, tone: SkeletonTone.parent),
                  ],
                ),
                SizedBox(height: 12),
                SkeletonButton(width: double.infinity, height: 36, borderRadius: 10, tone: SkeletonTone.parent),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ParentPersonalitySkeleton extends StatelessWidget {
  final bool includeHeader;
  const ParentPersonalitySkeleton({super.key, this.includeHeader = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeHeader) ...[
          const _ParentChildSelectorSkeleton(),
          const SizedBox(height: 16),
        ],
        const SkeletonCard(
          padding: EdgeInsets.all(20),
          tone: SkeletonTone.parent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 160, height: 22, borderRadius: 12, tone: SkeletonTone.parent),
              SizedBox(height: 12),
              SkeletonBox(width: 240, height: 18, borderRadius: 7, tone: SkeletonTone.parent),
              SizedBox(height: 8),
              SkeletonText(lines: 3, lineHeight: 12, tone: SkeletonTone.parent),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SkeletonChart(
          type: SkeletonChartType.horizontalBar,
          height: 230,
          barCount: 5,
          tone: SkeletonTone.parent,
        ),
        const SizedBox(height: 16),
        ...List.generate(
          2,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 1 ? 0 : 10),
            child: const SkeletonListItem(
              subtitleLines: 2,
              trailingWidth: 78,
              tone: SkeletonTone.parent,
            ),
          ),
        ),
      ],
    );
  }
}

class ParentEmbeddedSectionSkeleton extends StatelessWidget {
  final int kpiCount;
  final int barCount;

  const ParentEmbeddedSectionSkeleton({
    super.key,
    this.kpiCount = 3,
    this.barCount = 5,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonCard(
      padding: const EdgeInsets.all(20),
      tone: SkeletonTone.parent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              SkeletonBox(width: 180, height: 16, borderRadius: 6, tone: SkeletonTone.parent),
              SkeletonBox(width: 86, height: 24, borderRadius: 12, tone: SkeletonTone.parent),
            ],
          ),
          const SizedBox(height: 16),
          SkeletonResponsiveGrid(
            itemCount: kpiCount,
            desktopCols: kpiCount,
            laptopCols: kpiCount,
            tabletCols: 2,
            mobileCols: 1,
            itemBuilder: (_, _) => const SkeletonStatisticCard(
              showHelper: false,
              padding: EdgeInsets.all(14),
              tone: SkeletonTone.parent,
            ),
          ),
          const SizedBox(height: 16),
          SkeletonChart(
            type: SkeletonChartType.horizontalBar,
            height: 170,
            barCount: barCount,
            showHeader: false,
            wrappedInCard: false,
            tone: SkeletonTone.parent,
          ),
        ],
      ),
    );
  }
}

class SessionDetailDialogSkeleton extends StatelessWidget {
  const SessionDetailDialogSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SkeletonResponsiveGrid(
          itemCount: 3,
          desktopCols: 3,
          laptopCols: 3,
          tabletCols: 3,
          mobileCols: 1,
          spacing: 10,
          runSpacing: 10,
          itemBuilder: (_, _) => const SkeletonBox(
            height: 62,
            borderRadius: 10,
            tone: SkeletonTone.parent,
          ),
        ),
        const SizedBox(height: 16),
        ...List.generate(
          4,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 3 ? 0 : 10),
            child: const SkeletonCard(
              padding: EdgeInsets.all(12),
              showShadow: false,
              tone: SkeletonTone.parent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonText(lines: 2, lineHeight: 12, lastLineWidthFactor: 0.72, tone: SkeletonTone.parent),
                  SizedBox(height: 8),
                  SkeletonBox(width: 140, height: 20, borderRadius: 10, tone: SkeletonTone.parent),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class GuideArticleDialogSkeleton extends StatelessWidget {
  const GuideArticleDialogSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonCard(
            padding: EdgeInsets.all(16),
            showShadow: false,
            tone: SkeletonTone.parent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 130, height: 11, borderRadius: 5, tone: SkeletonTone.parent),
                SizedBox(height: 10),
                SkeletonText(lines: 3, lineHeight: 12.5, tone: SkeletonTone.parent),
              ],
            ),
          ),
          SizedBox(height: 22),
          SkeletonBox(width: 210, height: 18, borderRadius: 6, tone: SkeletonTone.parent),
          SizedBox(height: 12),
          SkeletonText(lines: 4, lineHeight: 12.5, spacing: 9, lastLineWidthFactor: 0.78, tone: SkeletonTone.parent),
          SizedBox(height: 22),
          SkeletonBox(width: 180, height: 18, borderRadius: 6, tone: SkeletonTone.parent),
          SizedBox(height: 12),
          SkeletonText(lines: 4, lineHeight: 12.5, spacing: 9, lastLineWidthFactor: 0.62, tone: SkeletonTone.parent),
        ],
      ),
    );
  }
}

class _ParentChildSelectorSkeleton extends StatelessWidget {
  const _ParentChildSelectorSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SkeletonCard(
      padding: EdgeInsets.all(16),
      tone: SkeletonTone.parent,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SkeletonCircle(size: 40, tone: SkeletonTone.parent),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 150, height: 15, borderRadius: 6, tone: SkeletonTone.parent),
                  SizedBox(height: 5),
                  SkeletonBox(width: 100, height: 11, borderRadius: 5, tone: SkeletonTone.parent),
                ],
              ),
            ],
          ),
          SkeletonBox(width: 200, height: 40, borderRadius: 10, tone: SkeletonTone.parent),
        ],
      ),
    );
  }
}

/// ============================================================================
/// CHILD MODE SKELETON PRESETS (SkeletonTone.child — soft rounded kid-friendly)
/// ============================================================================

class ChildDashboardSkeleton extends StatelessWidget {
  final bool isLowerGrade;
  const ChildDashboardSkeleton({super.key, this.isLowerGrade = false});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Playful welcome hero banner
          SkeletonCard(
            padding: EdgeInsets.all(isLowerGrade ? 24 : 20),
            borderRadius: 24,
            tone: SkeletonTone.child,
            tintColor: MajorFitColors.amberPrimary,
            child: Row(
              children: [
                SkeletonCircle(
                  size: isLowerGrade ? 66 : 56,
                  tone: SkeletonTone.child,
                  tintColor: MajorFitColors.amberPrimary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonBox(
                        width: 110,
                        height: 22,
                        borderRadius: 12,
                        tone: SkeletonTone.child,
                        tintColor: MajorFitColors.amberPrimary,
                      ),
                      const SizedBox(height: 10),
                      FractionallySizedBox(
                        widthFactor: 0.72,
                        child: SkeletonBox(
                          height: isLowerGrade ? 24 : 20,
                          borderRadius: 8,
                          tone: SkeletonTone.child,
                          tintColor: MajorFitColors.amberPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const SkeletonText(
                        lines: 1,
                        lineHeight: 13,
                        tone: SkeletonTone.child,
                        tintColor: MajorFitColors.amberPrimary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Adventure stat pills
          SkeletonResponsiveGrid(
            itemCount: 3,
            desktopCols: 3,
            laptopCols: 3,
            tabletCols: 3,
            mobileCols: 1,
            itemBuilder: (_, i) {
              const tints = [MajorFitColors.accent, MajorFitColors.blue, MajorFitColors.teal];
              return SkeletonStatisticCard(
                borderRadius: 20,
                showHelper: false,
                tone: SkeletonTone.child,
                tintColor: tints[i % tints.length],
              );
            },
          ),
          const SizedBox(height: 20),
          // 4 main SD exploration cards
          SkeletonResponsiveGrid(
            itemCount: 4,
            desktopCols: 2,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            spacing: 16,
            runSpacing: 16,
            itemBuilder: (_, i) {
              const tints = [
                MajorFitColors.violet,
                MajorFitColors.blue,
                MajorFitColors.amberPrimary,
                MajorFitColors.teal,
              ];
              final tint = tints[i % tints.length];
              return SkeletonCard(
                padding: EdgeInsets.all(isLowerGrade ? 22 : 18),
                borderRadius: 22,
                tone: SkeletonTone.child,
                tintColor: tint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SkeletonBox(width: 50, height: 50, borderRadius: 16, tone: SkeletonTone.child, tintColor: tint),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 90, height: 18, borderRadius: 10, tone: SkeletonTone.child, tintColor: tint),
                              const SizedBox(height: 6),
                              SkeletonText(lines: 1, lineHeight: 16, tone: SkeletonTone.child, tintColor: tint),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SkeletonText(lines: 2, lineHeight: 12.5, tone: SkeletonTone.child, tintColor: tint),
                    const SizedBox(height: 16),
                    SkeletonButton(
                      width: double.infinity,
                      height: isLowerGrade ? 46 : 40,
                      borderRadius: 14,
                      tone: SkeletonTone.child,
                      tintColor: tint,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ChildExplorationOverviewSkeleton extends StatelessWidget {
  final Color tintColor;
  final int cardCount;
  final bool showSubjectChips;
  final bool isLowerGrade;

  const ChildExplorationOverviewSkeleton({
    super.key,
    this.tintColor = MajorFitColors.violet,
    this.cardCount = 4,
    this.showSubjectChips = false,
    this.isLowerGrade = false,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonCard(
            padding: const EdgeInsets.all(22),
            borderRadius: 24,
            tone: SkeletonTone.child,
            tintColor: tintColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 134, height: 24, borderRadius: 14, tone: SkeletonTone.child, tintColor: tintColor),
                const SizedBox(height: 12),
                SkeletonBox(width: 260, height: 22, borderRadius: 8, tone: SkeletonTone.child, tintColor: tintColor),
                const SizedBox(height: 8),
                SkeletonText(lines: 2, width: 420, lineHeight: 13, tone: SkeletonTone.child, tintColor: tintColor),
                const SizedBox(height: 16),
                SkeletonBox(height: 10, borderRadius: 8, tone: SkeletonTone.child, tintColor: tintColor),
              ],
            ),
          ),
          if (showSubjectChips) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                5,
                (i) => SkeletonButton(
                  width: 88.0 + (i % 3) * 20,
                  height: 36,
                  isPill: true,
                  tone: SkeletonTone.child,
                  tintColor: tintColor,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          SkeletonResponsiveGrid(
            itemCount: cardCount,
            desktopCols: 2,
            laptopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            spacing: 14,
            runSpacing: 14,
            itemBuilder: (_, _) => SkeletonCard(
              padding: EdgeInsets.all(isLowerGrade ? 20 : 18),
              borderRadius: 20,
              tone: SkeletonTone.child,
              tintColor: tintColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 44, height: 44, borderRadius: 14, tone: SkeletonTone.child, tintColor: tintColor),
                      SkeletonBox(width: 82, height: 24, borderRadius: 14, tone: SkeletonTone.child, tintColor: tintColor),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SkeletonText(lines: 1, lineHeight: 16, tone: SkeletonTone.child, tintColor: tintColor),
                  const SizedBox(height: 8),
                  SkeletonText(lines: 2, lineHeight: 12.5, lastLineWidthFactor: 0.72, tone: SkeletonTone.child, tintColor: tintColor),
                  const SizedBox(height: 14),
                  SkeletonButton(
                    width: double.infinity,
                    height: isLowerGrade ? 44 : 38,
                    borderRadius: 14,
                    tone: SkeletonTone.child,
                    tintColor: tintColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Career cards grid skeleton matching exact [ChildCareersPage] card geometry & breakpoints.
class ChildCareerGridSkeleton extends StatelessWidget {
  final int itemCount;
  final bool showReasonBox;
  final bool isLowerGrade;

  const ChildCareerGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.showReasonBox = false,
    this.isLowerGrade = false,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonResponsiveGrid(
      itemCount: itemCount,
      desktopCols: 3,
      laptopCols: 2,
      tabletCols: 2,
      mobileCols: 1,
      desktopBreakpoint: 980,
      laptopBreakpoint: 600,
      tabletBreakpoint: 600,
      spacing: 14,
      runSpacing: 14,
      itemBuilder: (_, _) => SkeletonCard(
        padding: EdgeInsets.all(isLowerGrade ? 18 : 16),
        borderRadius: 20,
        tone: SkeletonTone.child,
        tintColor: MajorFitColors.amberPrimary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonBox(
                  width: isLowerGrade ? 50 : 44,
                  height: isLowerGrade ? 50 : 44,
                  borderRadius: 14,
                  tone: SkeletonTone.child,
                  tintColor: MajorFitColors.amberPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: showReasonBox
                      ? const Align(
                          alignment: Alignment.centerLeft,
                          child: SkeletonBox(
                            width: 118,
                            height: 22,
                            borderRadius: 14,
                            tone: SkeletonTone.child,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SkeletonCircle(size: 32, tone: SkeletonTone.child),
              ],
            ),
            const SizedBox(height: 12),
            SkeletonText(
              lines: 1,
              lineHeight: isLowerGrade ? 17 : 15.5,
              tone: SkeletonTone.child,
            ),
            const SizedBox(height: 8),
            const SkeletonBox(width: 112, height: 22, borderRadius: 14, tone: SkeletonTone.child),
            const SizedBox(height: 10),
            const SkeletonText(
              lines: 3,
              lineHeight: 12,
              spacing: 6,
              lastLineWidthFactor: 0.72,
              tone: SkeletonTone.child,
            ),
            if (showReasonBox) ...[
              const SizedBox(height: 10),
              const SkeletonBox(
                height: 46,
                borderRadius: 12,
                tone: SkeletonTone.child,
                tintColor: MajorFitColors.teal,
              ),
            ],
            const SizedBox(height: 10),
            const Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                SkeletonBox(width: 68, height: 20, borderRadius: 14, tone: SkeletonTone.child),
                SkeletonBox(width: 74, height: 20, borderRadius: 14, tone: SkeletonTone.child),
              ],
            ),
            const SizedBox(height: 12),
            const SkeletonButton(
              width: double.infinity,
              height: 38,
              borderRadius: 10,
              tone: SkeletonTone.child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton sections displayed inside [CareerDetailDialog] while fetching full 13-part detail.
class CareerDetailDialogSkeleton extends StatelessWidget {
  const CareerDetailDialogSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SkeletonCard(
          padding: EdgeInsets.all(14),
          borderRadius: 14,
          showShadow: false,
          tone: SkeletonTone.child,
          tintColor: MajorFitColors.amberPrimary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 160, height: 14, borderRadius: 6, tone: SkeletonTone.child),
              SizedBox(height: 8),
              SkeletonText(lines: 3, lineHeight: 12, tone: SkeletonTone.child),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SkeletonResponsiveGrid(
          itemCount: 2,
          desktopCols: 2,
          laptopCols: 2,
          tabletCols: 2,
          mobileCols: 1,
          spacing: 10,
          runSpacing: 10,
          itemBuilder: (_, _) => const SkeletonCard(
            padding: EdgeInsets.all(14),
            borderRadius: 14,
            showShadow: false,
            tone: SkeletonTone.child,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 110, height: 13, borderRadius: 6, tone: SkeletonTone.child),
                SizedBox(height: 8),
                SkeletonText(lines: 2, lineHeight: 11.5, tone: SkeletonTone.child),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const SkeletonCard(
          padding: EdgeInsets.all(14),
          borderRadius: 16,
          showShadow: false,
          tone: SkeletonTone.child,
          tintColor: MajorFitColors.teal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 196, height: 14, borderRadius: 6, tone: SkeletonTone.child),
              SizedBox(height: 10),
              SkeletonListItem(
                leadingSize: 34,
                trailingWidth: 88,
                wrappedInCard: false,
                padding: EdgeInsets.zero,
                tone: SkeletonTone.child,
              ),
              SizedBox(height: 10),
              SkeletonListItem(
                leadingSize: 34,
                trailingWidth: 88,
                wrappedInCard: false,
                padding: EdgeInsets.zero,
                tone: SkeletonTone.child,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ChildAchievementsSkeleton extends StatelessWidget {
  const ChildAchievementsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SkeletonCard(
            padding: EdgeInsets.all(22),
            borderRadius: 24,
            tone: SkeletonTone.child,
            tintColor: MajorFitColors.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonCircle(size: 54, tone: SkeletonTone.child, tintColor: MajorFitColors.accent),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 180, height: 20, borderRadius: 7, tone: SkeletonTone.child),
                          SizedBox(height: 8),
                          SkeletonBox(width: 240, height: 12, borderRadius: 5, tone: SkeletonTone.child),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                SkeletonBox(height: 12, borderRadius: 8, tone: SkeletonTone.child, tintColor: MajorFitColors.accent),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SkeletonResponsiveGrid(
            itemCount: 6,
            desktopCols: 3,
            laptopCols: 3,
            tabletCols: 2,
            mobileCols: 1,
            spacing: 14,
            runSpacing: 14,
            itemBuilder: (_, _) => const SkeletonCard(
              padding: EdgeInsets.all(18),
              borderRadius: 20,
              tone: SkeletonTone.child,
              tintColor: MajorFitColors.accent,
              child: Column(
                children: [
                  SkeletonCircle(size: 62, tone: SkeletonTone.child, tintColor: MajorFitColors.accent),
                  SizedBox(height: 12),
                  SkeletonBox(width: 124, height: 15, borderRadius: 6, tone: SkeletonTone.child),
                  SizedBox(height: 8),
                  SkeletonText(
                    lines: 2,
                    lineHeight: 11.5,
                    alignment: CrossAxisAlignment.center,
                    lastLineWidthFactor: 0.72,
                    tone: SkeletonTone.child,
                  ),
                  SizedBox(height: 12),
                  SkeletonBox(width: 82, height: 22, borderRadius: 12, tone: SkeletonTone.child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChildHistorySkeleton extends StatelessWidget {
  const ChildHistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SkeletonCard(
            padding: EdgeInsets.all(20),
            borderRadius: 22,
            tone: SkeletonTone.child,
            tintColor: MajorFitColors.teal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 210, height: 20, borderRadius: 7, tone: SkeletonTone.child),
                SizedBox(height: 8),
                SkeletonBox(width: 290, height: 12, borderRadius: 5, tone: SkeletonTone.child),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(
            6,
            (i) => Padding(
              padding: EdgeInsets.only(bottom: i == 5 ? 0 : 12),
              child: const SkeletonListItem(
                leadingSize: 48,
                circleLeading: false,
                subtitleLines: 2,
                trailingWidth: 88,
                borderRadius: 18,
                tone: SkeletonTone.child,
                tintColor: MajorFitColors.teal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
