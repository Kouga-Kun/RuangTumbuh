import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/majorfit_theme.dart';
import 'skeleton_core.dart';

/// 1. [SkeletonBox] — Foundational shimmer rectangle / circle primitive.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final SkeletonTone? tone;
  final Color? tintColor;
  final Widget? child;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
    this.shape = BoxShape.rectangle,
    this.margin,
    this.padding,
    this.tone,
    this.tintColor,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTone = SkeletonShimmerScope.resolveTone(context, tone);
    final palette = SkeletonPalette.resolve(context, resolvedTone, tintColor: tintColor);
    final progress = SkeletonShimmerScope.progressOf(context);

    Decoration decoration;
    if (progress == null) {
      decoration = BoxDecoration(
        color: palette.base,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle ? BorderRadius.circular(borderRadius) : null,
      );
    } else {
      // Smooth diagonal shimmer sweep synchronized across the entire scope.
      final slide = -1.3 + (progress * 2.6);
      decoration = BoxDecoration(
        shape: shape,
        borderRadius: shape == BoxShape.rectangle ? BorderRadius.circular(borderRadius) : null,
        gradient: LinearGradient(
          begin: Alignment(slide - 0.85, -0.25),
          end: Alignment(slide + 0.85, 0.25),
          colors: [palette.base, palette.highlight, palette.base],
          stops: const [0.15, 0.5, 0.85],
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: decoration,
      child: child,
    );
  }
}

/// 2. [SkeletonText] — Multi-line text placeholder with natural ragged last line.
class SkeletonText extends StatelessWidget {
  final int lines;
  final double? width;
  final double lineHeight;
  final double spacing;
  final double lastLineWidthFactor;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;
  final CrossAxisAlignment alignment;

  const SkeletonText({
    super.key,
    this.lines = 2,
    this.width,
    this.lineHeight = 12,
    this.spacing = 8,
    this.lastLineWidthFactor = 0.68,
    this.borderRadius = 6,
    this.tone,
    this.tintColor,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final count = math.max(1, lines);
    if (count == 1) {
      return SkeletonBox(
        width: width ?? double.infinity,
        height: lineHeight,
        borderRadius: borderRadius,
        tone: tone,
        tintColor: tintColor,
      );
    }

    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: alignment,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(count, (i) {
          final isLast = i == count - 1;
          final bar = isLast
              ? FractionallySizedBox(
                  widthFactor: lastLineWidthFactor.clamp(0.2, 1.0),
                  child: SkeletonBox(
                    width: double.infinity,
                    height: lineHeight,
                    borderRadius: borderRadius,
                    tone: tone,
                    tintColor: tintColor,
                  ),
                )
              : SkeletonBox(
                  width: double.infinity,
                  height: lineHeight,
                  borderRadius: borderRadius,
                  tone: tone,
                  tintColor: tintColor,
                );
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : spacing),
            child: bar,
          );
        }),
      ),
    );
  }
}

/// 3. [SkeletonCircle] — Circular avatar, icon, or badge placeholder.
class SkeletonCircle extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? margin;
  final SkeletonTone? tone;
  final Color? tintColor;

  const SkeletonCircle({
    super.key,
    this.size = 40,
    this.margin,
    this.tone,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: size,
      height: size,
      shape: BoxShape.circle,
      margin: margin,
      tone: tone,
      tintColor: tintColor,
    );
  }
}

/// 4. [SkeletonImage] — Image / cover art / banner placeholder with optional soft icon.
class SkeletonImage extends StatelessWidget {
  final double? width;
  final double? height;
  final double? aspectRatio;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;
  final bool showIconHint;

  const SkeletonImage({
    super.key,
    this.width = double.infinity,
    this.height = 140,
    this.aspectRatio,
    this.borderRadius = 12,
    this.tone,
    this.tintColor,
    this.showIconHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTone = SkeletonShimmerScope.resolveTone(context, tone);
    final palette = SkeletonPalette.resolve(context, resolvedTone, tintColor: tintColor);
    final box = SkeletonBox(
      width: width,
      height: height ?? 140,
      borderRadius: borderRadius,
      tone: tone,
      tintColor: tintColor,
      child: showIconHint
          ? Center(
              child: Icon(
                Icons.image_outlined,
                size: 28,
                color: palette.cardBorder.withValues(alpha: 0.9),
              ),
            )
          : null,
    );

    if (aspectRatio != null) {
      return AspectRatio(aspectRatio: aspectRatio!, child: box);
    }
    return box;
  }
}

/// 5. [SkeletonCard] — Styled surface container mirroring MajorFit cards.
class SkeletonCard extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showShadow;
  final Clip clipBehavior;

  const SkeletonCard({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.borderRadius = MajorFitTheme.radiusMd,
    this.tone,
    this.tintColor,
    this.backgroundColor,
    this.borderColor,
    this.showShadow = true,
    this.clipBehavior = Clip.none,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTone = SkeletonShimmerScope.resolveTone(context, tone);
    final palette = SkeletonPalette.resolve(context, resolvedTone, tintColor: tintColor);

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.cardBackground,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor ?? palette.cardBorder),
        boxShadow: showShadow ? MajorFitTheme.subtleShadow : null,
      ),
      child: child,
    );
  }
}

/// 6. [SkeletonListItem] — Flexible horizontal list / history / timeline row placeholder.
class SkeletonListItem extends StatelessWidget {
  final bool showLeading;
  final bool circleLeading;
  final double leadingSize;
  final bool showTrailing;
  final double trailingWidth;
  final double trailingHeight;
  final int subtitleLines;
  final EdgeInsetsGeometry padding;
  final double spacing;
  final double borderRadius;
  final bool wrappedInCard;
  final SkeletonTone? tone;
  final Color? tintColor;

  const SkeletonListItem({
    super.key,
    this.showLeading = true,
    this.circleLeading = true,
    this.leadingSize = 42,
    this.showTrailing = true,
    this.trailingWidth = 72,
    this.trailingHeight = 26,
    this.subtitleLines = 1,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.spacing = 12,
    this.borderRadius = MajorFitTheme.radiusMd,
    this.wrappedInCard = true,
    this.tone,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showLeading) ...[
          circleLeading
              ? SkeletonCircle(size: leadingSize, tone: tone, tintColor: tintColor)
              : SkeletonBox(
                  width: leadingSize,
                  height: leadingSize,
                  borderRadius: 11,
                  tone: tone,
                  tintColor: tintColor,
                ),
          SizedBox(width: spacing),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FractionallySizedBox(
                widthFactor: 0.62,
                child: SkeletonBox(height: 14, borderRadius: 6, tone: tone, tintColor: tintColor),
              ),
              if (subtitleLines > 0) ...[
                const SizedBox(height: 7),
                SkeletonText(
                  lines: subtitleLines,
                  lineHeight: 11,
                  spacing: 6,
                  lastLineWidthFactor: 0.48,
                  tone: tone,
                  tintColor: tintColor,
                ),
              ],
            ],
          ),
        ),
        if (showTrailing) ...[
          SizedBox(width: spacing),
          SkeletonBox(
            width: trailingWidth,
            height: trailingHeight,
            borderRadius: 16,
            tone: tone,
            tintColor: tintColor,
          ),
        ],
      ],
    );

    if (!wrappedInCard) {
      return Padding(padding: padding, child: row);
    }

    return SkeletonCard(
      padding: padding,
      borderRadius: borderRadius,
      tone: tone,
      tintColor: tintColor,
      child: row,
    );
  }
}

/// 7. [SkeletonTable] — Responsive data table skeleton mirroring Admin tables.
/// Automatically adapts on compact screens (< 680px) to avoid horizontal overflow.
class SkeletonTable extends StatelessWidget {
  final int columns;
  final int rows;
  final List<int>? columnFlexes;
  final bool showHeader;
  final bool showToolbar;
  final bool showPagination;
  final double rowHeight;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final SkeletonTone? tone;

  const SkeletonTable({
    super.key,
    this.columns = 5,
    this.rows = 6,
    this.columnFlexes,
    this.showHeader = true,
    this.showToolbar = false,
    this.showPagination = true,
    this.rowHeight = 52,
    this.borderRadius = MajorFitTheme.radiusMd,
    this.padding = EdgeInsets.zero,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTone = SkeletonShimmerScope.resolveTone(context, tone);
    final palette = SkeletonPalette.resolve(context, resolvedTone);
    final colCount = math.max(2, columns);
    final rowCount = math.max(1, rows);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 620;

        if (isCompact) {
          // Stacked card-row representation for smartphone widths (zero overflow).
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showToolbar) ...[
                SkeletonCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: borderRadius,
                  tone: tone,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SkeletonBox(height: 40, borderRadius: 10, tone: tone),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: SkeletonBox(height: 36, borderRadius: 10, tone: tone)),
                          const SizedBox(width: 8),
                          Expanded(child: SkeletonBox(height: 36, borderRadius: 10, tone: tone)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ...List.generate(
                math.min(rowCount, 5),
                (i) => Padding(
                  padding: EdgeInsets.only(bottom: i == math.min(rowCount, 5) - 1 ? 0 : 10),
                  child: SkeletonCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: borderRadius,
                    tone: tone,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: SkeletonBox(height: 14, borderRadius: 6, tone: tone),
                            ),
                            const SizedBox(width: 12),
                            SkeletonBox(width: 64, height: 22, borderRadius: 12, tone: tone),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SkeletonText(lines: 2, lineHeight: 11, lastLineWidthFactor: 0.55, tone: tone),
                      ],
                    ),
                  ),
                ),
              ),
              if (showPagination) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 100, height: 12, borderRadius: 6, tone: tone),
                    Row(
                      children: [
                        SkeletonButton(width: 34, height: 32, borderRadius: 8, tone: tone),
                        const SizedBox(width: 6),
                        SkeletonButton(width: 34, height: 32, borderRadius: 8, tone: tone),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          );
        }

        final flexes = (columnFlexes != null && columnFlexes!.length == colCount)
            ? columnFlexes!
            : List.generate(colCount, (i) => i == 0 ? 3 : (i == colCount - 1 ? 1 : 2));

        return Padding(
          padding: padding,
          child: SkeletonCard(
            padding: EdgeInsets.zero,
            borderRadius: borderRadius,
            tone: tone,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showToolbar)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: SkeletonBox(height: 40, borderRadius: 10, tone: tone),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SkeletonBox(height: 40, borderRadius: 10, tone: tone),
                        ),
                        const SizedBox(width: 10),
                        SkeletonButton(width: 108, height: 40, borderRadius: 10, tone: tone),
                      ],
                    ),
                  ),
                if (showHeader)
                  Container(
                    height: 44,
                    color: palette.subtle,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: List.generate(colCount, (c) {
                        return Expanded(
                          flex: flexes[c],
                          child: Padding(
                            padding: EdgeInsets.only(right: c == colCount - 1 ? 0 : 14),
                            child: Align(
                              alignment: c == colCount - 1 ? Alignment.centerRight : Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: c == colCount - 1 ? 0.65 : 0.58,
                                child: SkeletonBox(height: 11, borderRadius: 5, tone: tone),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ...List.generate(rowCount, (r) {
                  return Container(
                    height: rowHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: palette.cardBorder),
                      ),
                    ),
                    child: Row(
                      children: List.generate(colCount, (c) {
                        final isFirst = c == 0;
                        final isLast = c == colCount - 1;
                        final factor = ((r * 7 + c * 11) % 3) == 0
                            ? 0.82
                            : (((r + c) % 2) == 0 ? 0.66 : 0.74);

                        Widget cell;
                        if (isFirst) {
                          cell = Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FractionallySizedBox(
                                widthFactor: factor,
                                child: SkeletonBox(height: 13, borderRadius: 6, tone: tone),
                              ),
                              const SizedBox(height: 6),
                              FractionallySizedBox(
                                widthFactor: (factor * 0.62).clamp(0.3, 0.7),
                                child: SkeletonBox(height: 10, borderRadius: 5, tone: tone),
                              ),
                            ],
                          );
                        } else if (isLast) {
                          cell = Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SkeletonBox(width: 26, height: 26, borderRadius: 8, tone: tone),
                                  const SizedBox(width: 6),
                                  SkeletonBox(width: 26, height: 26, borderRadius: 8, tone: tone),
                                ],
                              ),
                            ),
                          );
                        } else if (c == colCount - 2) {
                          cell = Align(
                            alignment: Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 72),
                              child: SkeletonBox(width: double.infinity, height: 24, borderRadius: 14, tone: tone),
                            ),
                          );
                        } else {
                          cell = Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: factor,
                              child: SkeletonBox(height: 12, borderRadius: 6, tone: tone),
                            ),
                          );
                        }

                        return Expanded(
                          flex: flexes[c],
                          child: Padding(
                            padding: EdgeInsets.only(right: isLast ? 0 : 14),
                            child: cell,
                          ),
                        );
                      }),
                    ),
                  );
                }),
                if (showPagination)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: palette.cardBorder)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SkeletonBox(width: 150, height: 12, borderRadius: 6, tone: tone),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SkeletonButton(width: 74, height: 32, borderRadius: 8, tone: tone),
                            const SizedBox(width: 8),
                            SkeletonButton(width: 74, height: 32, borderRadius: 8, tone: tone),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 8. [SkeletonStatisticCard] — Mirrors MajorFit's [MetricCard] KPI widget.
class SkeletonStatisticCard extends StatelessWidget {
  final bool showIcon;
  final bool showHelper;
  final double? width;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;

  const SkeletonStatisticCard({
    super.key,
    this.showIcon = true,
    this.showHelper = true,
    this.width,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = MajorFitTheme.radiusMd,
    this.tone,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonCard(
      width: width,
      padding: padding,
      borderRadius: borderRadius,
      tone: tone,
      tintColor: tintColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (showIcon) ...[
                SkeletonBox(
                  width: 38,
                  height: 38,
                  borderRadius: 10,
                  tone: tone,
                  tintColor: tintColor,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.78,
                  child: SkeletonBox(height: 12, borderRadius: 6, tone: tone, tintColor: tintColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SkeletonBox(width: 76, height: 28, borderRadius: 8, tone: tone, tintColor: tintColor),
          if (showHelper) ...[
            const SizedBox(height: 8),
            FractionallySizedBox(
              widthFactor: 0.65,
              child: SkeletonBox(height: 11, borderRadius: 5, tone: tone, tintColor: tintColor),
            ),
          ],
        ],
      ),
    );
  }
}

/// Visual shape selector for [SkeletonChart].
enum SkeletonChartType { bar, horizontalBar, line, pie }

/// 9. [SkeletonChart] — Area placeholder matching bar, horizontal bar, line, or pie charts.
class SkeletonChart extends StatelessWidget {
  final SkeletonChartType type;
  final double height;
  final bool showHeader;
  final bool showLegend;
  final int barCount;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;
  final bool wrappedInCard;

  const SkeletonChart({
    super.key,
    this.type = SkeletonChartType.bar,
    this.height = 200,
    this.showHeader = true,
    this.showLegend = false,
    this.barCount = 6,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = MajorFitTheme.radiusMd,
    this.tone,
    this.tintColor,
    this.wrappedInCard = true,
  });

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHeader) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: 0.52,
                      child: SkeletonBox(height: 15, borderRadius: 6, tone: tone, tintColor: tintColor),
                    ),
                    const SizedBox(height: 6),
                    FractionallySizedBox(
                      widthFactor: 0.74,
                      child: SkeletonBox(height: 11, borderRadius: 5, tone: tone, tintColor: tintColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SkeletonBox(width: 64, height: 24, borderRadius: 12, tone: tone, tintColor: tintColor),
            ],
          ),
          const SizedBox(height: 18),
        ],
        SizedBox(
          height: height,
          width: double.infinity,
          child: _buildChartBody(context),
        ),
        if (showLegend) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: List.generate(
              3,
              (_) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkeletonCircle(size: 10, tone: tone, tintColor: tintColor),
                  const SizedBox(width: 6),
                  SkeletonBox(width: 58, height: 10, borderRadius: 5, tone: tone, tintColor: tintColor),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (!wrappedInCard) return body;

    return SkeletonCard(
      padding: padding,
      borderRadius: borderRadius,
      tone: tone,
      tintColor: tintColor,
      child: body,
    );
  }

  Widget _buildChartBody(BuildContext context) {
    final resolvedTone = SkeletonShimmerScope.resolveTone(context, tone);
    final palette = SkeletonPalette.resolve(context, resolvedTone, tintColor: tintColor);

    switch (type) {
      case SkeletonChartType.bar:
        const factors = [0.58, 0.85, 0.42, 0.76, 0.92, 0.64, 0.50, 0.72];
        final count = math.max(3, barCount);
        return Column(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: palette.cardBorder),
                    left: BorderSide(color: palette.cardBorder),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(count, (i) {
                    final f = factors[i % factors.length];
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FractionallySizedBox(
                          heightFactor: f,
                          alignment: Alignment.bottomCenter,
                          child: SkeletonBox(
                            width: double.infinity,
                            height: double.infinity,
                            borderRadius: 6,
                            tone: tone,
                            tintColor: tintColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                count,
                (_) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SkeletonBox(height: 9, borderRadius: 4, tone: tone, tintColor: tintColor),
                  ),
                ),
              ),
            ),
          ],
        );

      case SkeletonChartType.horizontalBar:
        const factors = [0.88, 0.74, 0.66, 0.52, 0.80, 0.44];
        final maxFitting = math.max(1, (height / 28).floor());
        final count = math.max(1, math.min(math.min(barCount, 7), maxFitting));
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(count, (i) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 110, height: 11, borderRadius: 5, tone: tone, tintColor: tintColor),
                    SkeletonBox(width: 36, height: 11, borderRadius: 5, tone: tone, tintColor: tintColor),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  height: 9,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.subtle,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: factors[i % factors.length],
                    child: SkeletonBox(
                      height: 9,
                      borderRadius: 6,
                      tone: tone,
                      tintColor: tintColor,
                    ),
                  ),
                ),
              ],
            );
          }),
        );

      case SkeletonChartType.line:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.subtle.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.cardBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(4, (i) {
              return Row(
                children: [
                  SkeletonBox(width: 24, height: 9, borderRadius: 4, tone: tone, tintColor: tintColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(height: 1, color: palette.cardBorder),
                  ),
                ],
              );
            }),
          ),
        );

      case SkeletonChartType.pie:
        final diameter = math.min(height - 16, 156.0);
        return Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SkeletonCircle(size: diameter, tone: tone, tintColor: tintColor),
                  Container(
                    width: diameter * 0.5,
                    height: diameter * 0.5,
                    decoration: BoxDecoration(
                      color: palette.cardBackground,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(
                    4,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SkeletonCircle(size: 10, tone: tone, tintColor: tintColor),
                          const SizedBox(width: 8),
                          SkeletonBox(width: 72, height: 11, borderRadius: 5, tone: tone, tintColor: tintColor),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// 10. [SkeletonProfile] — Child or parent profile card / header placeholder.
class SkeletonProfile extends StatelessWidget {
  final double avatarSize;
  final bool showBadges;
  final bool showStats;
  final bool showActions;
  final bool wrappedInCard;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final SkeletonTone? tone;
  final Color? tintColor;

  const SkeletonProfile({
    super.key,
    this.avatarSize = 52,
    this.showBadges = true,
    this.showStats = true,
    this.showActions = true,
    this.wrappedInCard = true,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = MajorFitTheme.radiusLg,
    this.tone,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SkeletonCircle(size: avatarSize, tone: tone, tintColor: tintColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.62,
                    child: SkeletonBox(height: 16, borderRadius: 7, tone: tone, tintColor: tintColor),
                  ),
                  const SizedBox(height: 7),
                  FractionallySizedBox(
                    widthFactor: 0.45,
                    child: SkeletonBox(height: 12, borderRadius: 6, tone: tone, tintColor: tintColor),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showBadges) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SkeletonBox(width: 82, height: 24, borderRadius: 14, tone: tone, tintColor: tintColor),
              SkeletonBox(width: 96, height: 24, borderRadius: 14, tone: tone, tintColor: tintColor),
            ],
          ),
        ],
        if (showStats) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 48, borderRadius: 10, tone: tone, tintColor: tintColor)),
              const SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 48, borderRadius: 10, tone: tone, tintColor: tintColor)),
            ],
          ),
        ],
        if (showActions) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SkeletonButton(height: 38, borderRadius: 10, tone: tone, tintColor: tintColor)),
              const SizedBox(width: 8),
              SkeletonButton(width: 40, height: 38, borderRadius: 10, tone: tone, tintColor: tintColor),
            ],
          ),
        ],
      ],
    );

    if (!wrappedInCard) return Padding(padding: padding, child: content);

    return SkeletonCard(
      padding: padding,
      borderRadius: borderRadius,
      tone: tone,
      tintColor: tintColor,
      child: content,
    );
  }
}

/// 11. [SkeletonQuestion] — Kid-friendly question + answer option buttons placeholder
/// used across Kenali Diriku, Kenali Minatku (132), Kenali Kepribadianku, & Asah Kemampuanku (600).
class SkeletonQuestion extends StatelessWidget {
  final int optionCount;
  final bool gridOptionsOnWide;
  final bool showProgressHeader;
  final bool showAudioHint;
  final bool showStoryBanner;
  final bool isLowerGrade;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final SkeletonTone tone;
  final Color? tintColor;

  const SkeletonQuestion({
    super.key,
    this.optionCount = 4,
    this.gridOptionsOnWide = false,
    this.showProgressHeader = true,
    this.showAudioHint = true,
    this.showStoryBanner = false,
    this.isLowerGrade = false,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 22,
    this.tone = SkeletonTone.child,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final optionHeight = isLowerGrade ? 66.0 : 56.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showProgressHeader) ...[
          SkeletonCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            borderRadius: 18,
            tone: tone,
            tintColor: tintColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 140, height: 14, borderRadius: 7, tone: tone, tintColor: tintColor),
                    SkeletonBox(width: 82, height: 26, borderRadius: 14, tone: tone, tintColor: tintColor),
                  ],
                ),
                const SizedBox(height: 10),
                SkeletonBox(height: 10, borderRadius: 8, tone: tone, tintColor: tintColor),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        SkeletonCard(
          padding: padding,
          borderRadius: borderRadius,
          tone: tone,
          tintColor: tintColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: 120, height: 26, borderRadius: 14, tone: tone, tintColor: tintColor),
                  if (showAudioHint)
                    SkeletonButton(width: 112, height: 32, isPill: true, tone: tone, tintColor: tintColor),
                ],
              ),
              if (showStoryBanner) ...[
                const SizedBox(height: 14),
                SkeletonBox(height: 54, borderRadius: 14, tone: tone, tintColor: tintColor),
              ],
              const SizedBox(height: 18),
              SkeletonText(
                lines: isLowerGrade ? 2 : 3,
                lineHeight: isLowerGrade ? 18 : 16,
                spacing: 10,
                lastLineWidthFactor: 0.72,
                tone: tone,
                tintColor: tintColor,
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, c) {
                  final useGrid = gridOptionsOnWide && c.maxWidth >= 600;
                  if (useGrid) {
                    final itemW = (c.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: List.generate(optionCount, (_) {
                        return SizedBox(
                          width: itemW,
                          child: _optionPlaceholder(optionHeight),
                        );
                      }),
                    );
                  }
                  return Column(
                    children: List.generate(
                      optionCount,
                      (i) => Padding(
                        padding: EdgeInsets.only(bottom: i == optionCount - 1 ? 0 : 12),
                        child: _optionPlaceholder(optionHeight),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonButton(width: 110, height: 42, borderRadius: 12, tone: tone, tintColor: tintColor),
                  SkeletonButton(width: 132, height: 42, borderRadius: 12, tone: tone, tintColor: tintColor),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _optionPlaceholder(double height) {
    return SkeletonCard(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: isLowerGrade ? 18 : 14,
      tone: tone,
      tintColor: tintColor,
      showShadow: false,
      child: Row(
        children: [
          SkeletonCircle(size: isLowerGrade ? 34 : 28, tone: tone, tintColor: tintColor),
          const SizedBox(width: 12),
          Expanded(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.75,
              child: SkeletonBox(
                height: isLowerGrade ? 14 : 13,
                borderRadius: 6,
                tone: tone,
                tintColor: tintColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 12. [SkeletonButton] — Action button / chip placeholder.
class SkeletonButton extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final bool isPill;
  final SkeletonTone? tone;
  final Color? tintColor;

  const SkeletonButton({
    super.key,
    this.width,
    this.height = 40,
    this.borderRadius = 10,
    this.isPill = false,
    this.tone,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: width,
      height: height,
      borderRadius: isPill ? 999 : borderRadius,
      tone: tone,
      tintColor: tintColor,
    );
  }
}

/// Responsive helper grid used by page skeleton presets so columns match real layouts.
class SkeletonResponsiveGrid extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double spacing;
  final double runSpacing;
  final int desktopCols;
  final int laptopCols;
  final int tabletCols;
  final int mobileCols;
  final double desktopBreakpoint;
  final double laptopBreakpoint;
  final double tabletBreakpoint;

  const SkeletonResponsiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = 14,
    this.runSpacing = 14,
    this.desktopCols = 4,
    this.laptopCols = 3,
    this.tabletCols = 2,
    this.mobileCols = 1,
    this.desktopBreakpoint = 1080,
    this.laptopBreakpoint = 820,
    this.tabletBreakpoint = 560,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final cols = maxW >= desktopBreakpoint
            ? desktopCols
            : (maxW >= laptopBreakpoint
                ? laptopCols
                : (maxW >= tabletBreakpoint ? tabletCols : mobileCols));
        final safeCols = math.max(1, cols);
        final itemWidth = math.max(0.0, (maxW - (safeCols - 1) * spacing) / safeCols);

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: List.generate(
            itemCount,
            (i) => SizedBox(
              width: itemWidth,
              child: itemBuilder(context, i),
            ),
          ),
        );
      },
    );
  }
}

/// Compact pagination / infinite-scroll footer appended beneath existing rows.
class SkeletonPaginationFooter extends StatelessWidget {
  final int itemCount;
  final SkeletonTone? tone;

  const SkeletonPaginationFooter({
    super.key,
    this.itemCount = 2,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmerScope(
      tone: tone,
      semanticLabel: 'Memuat halaman berikutnya...',
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          children: List.generate(
            math.max(1, itemCount),
            (i) => Padding(
              padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 8),
              child: SkeletonListItem(
                leadingSize: 34,
                trailingWidth: 58,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                tone: tone,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
