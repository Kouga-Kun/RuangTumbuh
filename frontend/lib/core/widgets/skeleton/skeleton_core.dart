import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/majorfit_theme.dart';

/// Default anti-flicker delay before displaying skeleton placeholders.
/// Fast API responses (< 180ms) transition directly to real content without flashing.
const Duration kSkeletonDefaultDelay = Duration(milliseconds: 180);

/// Default shimmer sweep duration (calm, non-distracting pace).
const Duration kSkeletonShimmerDuration = Duration(milliseconds: 1450);

/// Visual surface tone aligned with MajorFit's three dashboards.
enum SkeletonTone {
  /// Clean neutral slate for Admin Console and generic auth/bootstrap surfaces.
  neutral,

  /// Soft cool editorial slate harmonizing with Parent Dashboard cards.
  parent,

  /// Gentle warm-playful neutral harmonizing with Child Mode rounded cards.
  child,
}

/// Color palette resolved for a given [SkeletonTone] and [Brightness].
@immutable
class SkeletonPalette {
  final Color base;
  final Color highlight;
  final Color subtle;
  final Color cardBackground;
  final Color cardBorder;

  const SkeletonPalette({
    required this.base,
    required this.highlight,
    required this.subtle,
    required this.cardBackground,
    required this.cardBorder,
  });

  static SkeletonPalette resolve(
    BuildContext context,
    SkeletonTone tone, {
    Color? tintColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      final base = switch (tone) {
        SkeletonTone.neutral => const Color(0xFF1E293B),
        SkeletonTone.parent => const Color(0xFF1F2B3E),
        SkeletonTone.child => const Color(0xFF2B2740),
      };
      final highlight = switch (tone) {
        SkeletonTone.neutral => const Color(0xFF334155),
        SkeletonTone.parent => const Color(0xFF33445E),
        SkeletonTone.child => const Color(0xFF3F395C),
      };
      return SkeletonPalette(
        base: tintColor != null ? Color.lerp(base, tintColor, 0.16)! : base,
        highlight: tintColor != null ? Color.lerp(highlight, tintColor, 0.12)! : highlight,
        subtle: const Color(0xFF162032),
        cardBackground: const Color(0xFF0F172A),
        cardBorder: const Color(0xFF283548),
      );
    }

    // When inside Child Mode with an active ChildThemeExtension, harmonize skeleton
    // surfaces & shimmer tones directly with the child's chosen theme world.
    if (tone == SkeletonTone.child) {
      final childSpec = ChildThemeExtension.maybeOf(context);
      if (childSpec != null) {
        final base = tintColor != null && !childSpec.isDarkCanvas
            ? Color.lerp(childSpec.skeletonBase, tintColor, 0.14)!
            : childSpec.skeletonBase;
        final highlight = tintColor != null && !childSpec.isDarkCanvas
            ? Color.lerp(childSpec.skeletonHighlight, tintColor, 0.08)!
            : childSpec.skeletonHighlight;
        final cardBg = tintColor != null && !childSpec.isDarkCanvas
            ? Color.lerp(childSpec.skeletonCardBg, tintColor, 0.03)!
            : childSpec.skeletonCardBg;
        final cardBorder = tintColor != null && !childSpec.isDarkCanvas
            ? Color.lerp(childSpec.skeletonCardBorder, tintColor, 0.22)!
            : childSpec.skeletonCardBorder;
        return SkeletonPalette(
          base: base,
          highlight: highlight,
          subtle: Color.lerp(base, highlight, 0.45)!,
          cardBackground: cardBg,
          cardBorder: cardBorder,
        );
      }
    }

    final (base, highlight, subtle, cardBg, border) = switch (tone) {
      SkeletonTone.neutral => (
          const Color(0xFFE2E8F0),
          const Color(0xFFF1F5F9),
          const Color(0xFFEEF2F6),
          AdminPalette.surface,
          AdminPalette.border,
        ),
      SkeletonTone.parent => (
          const Color(0xFFE8E2D7),
          const Color(0xFFF5F1EA),
          const Color(0xFFEFEAE1),
          ParentPalette.surface,
          ParentPalette.border,
        ),
      SkeletonTone.child => (
          const Color(0xFFECE7DF),
          const Color(0xFFF9F6F0),
          const Color(0xFFF3EFE8),
          MajorFitColors.surface,
          const Color(0xFFE7DFD3),
        ),
    };

    if (tintColor != null) {
      return SkeletonPalette(
        base: Color.lerp(base, tintColor, 0.14)!,
        highlight: Color.lerp(highlight, tintColor, 0.08)!,
        subtle: Color.lerp(subtle, tintColor, 0.10)!,
        cardBackground: Color.lerp(cardBg, tintColor, 0.04)!,
        cardBorder: Color.lerp(border, tintColor, 0.24)!,
      );
    }

    return SkeletonPalette(
      base: base,
      highlight: highlight,
      subtle: subtle,
      cardBackground: cardBg,
      cardBorder: border,
    );
  }
}

/// Optional subtree configuration for skeleton delay, tone, and motion.
class SkeletonConfig extends InheritedWidget {
  final Duration? delay;
  final SkeletonTone? tone;
  final bool? animate;

  const SkeletonConfig({
    super.key,
    this.delay,
    this.tone,
    this.animate,
    required super.child,
  });

  static SkeletonConfig? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SkeletonConfig>();
  }

  static Duration delayOf(BuildContext context, [Duration? override]) {
    return override ?? maybeOf(context)?.delay ?? kSkeletonDefaultDelay;
  }

  static SkeletonTone toneOf(BuildContext context, [SkeletonTone? override]) {
    return override ?? maybeOf(context)?.tone ?? SkeletonTone.neutral;
  }

  @override
  bool updateShouldNotify(SkeletonConfig oldWidget) {
    return delay != oldWidget.delay || tone != oldWidget.tone || animate != oldWidget.animate;
  }
}

/// Shares a single [Animation<double>] across an entire skeleton subtree to avoid
/// spawning redundant tickers on long lists or tables in Flutter Web.
class _SkeletonShimmerData extends InheritedNotifier<Animation<double>> {
  final SkeletonTone tone;
  final bool reducedMotion;

  const _SkeletonShimmerData({
    required super.notifier,
    required this.tone,
    required this.reducedMotion,
    required super.child,
  });

  static _SkeletonShimmerData? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_SkeletonShimmerData>();
  }
}

/// Root scope for any rendered skeleton placeholder.
///
/// Handles:
/// - Single shared lightweight shimmer [AnimationController]
/// - Respect for platform reduced-motion (`MediaQuery.disableAnimationsOf`)
/// - Non-interactive protection ([AbsorbPointer] + [ExcludeFocus])
/// - Accessible loading announcement ([Semantics] + [ExcludeSemantics])
class SkeletonShimmerScope extends StatefulWidget {
  final Widget child;
  final SkeletonTone? tone;
  final String semanticLabel;
  final Duration duration;
  final bool? animate;

  const SkeletonShimmerScope({
    super.key,
    required this.child,
    this.tone,
    this.semanticLabel = 'Sedang memuat konten...',
    this.duration = kSkeletonShimmerDuration,
    this.animate,
  });

  /// Returns current shimmer progress `0..1` if inside an active animated scope,
  /// or `null` when reduced-motion / static mode is enabled.
  static double? progressOf(BuildContext context) {
    final data = _SkeletonShimmerData.maybeOf(context);
    if (data == null || data.reducedMotion) return null;
    return data.notifier?.value;
  }

  /// Returns resolved [SkeletonTone] from nearest scope or [SkeletonConfig].
  static SkeletonTone resolveTone(BuildContext context, [SkeletonTone? override]) {
    if (override != null) return override;
    final scope = _SkeletonShimmerData.maybeOf(context);
    if (scope != null) return scope.tone;
    return SkeletonConfig.toneOf(context);
  }

  @override
  State<SkeletonShimmerScope> createState() => _SkeletonShimmerScopeState();
}

class _SkeletonShimmerScopeState extends State<SkeletonShimmerScope>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _reducedMotion = false;

  bool _shouldReduceMotion(BuildContext context) {
    final explicit = widget.animate ?? SkeletonConfig.maybeOf(context)?.animate;
    if (explicit == false) return true;
    final platformDisable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return platformDisable;
  }

  void _syncController(bool reduced) {
    _reducedMotion = reduced;
    if (reduced) {
      _controller?.stop();
      _controller?.dispose();
      _controller = null;
      return;
    }
    if (_controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: widget.duration,
      )..repeat();
    } else if (!_controller!.isAnimating) {
      _controller!.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController(_shouldReduceMotion(context));
  }

  @override
  void didUpdateWidget(covariant SkeletonShimmerScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration && _controller != null) {
      _controller!.duration = widget.duration;
    }
    _syncController(_shouldReduceMotion(context));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTone = SkeletonConfig.toneOf(context, widget.tone);
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      container: true,
      child: ExcludeSemantics(
        child: ExcludeFocus(
          child: AbsorbPointer(
            child: _SkeletonShimmerData(
              notifier: _controller,
              tone: effectiveTone,
              reducedMotion: _reducedMotion,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Anti-flicker skeleton view for initial loading states.
///
/// Delays *only* the visual display of [skeleton] by [delay] (default 180ms).
/// API fetching is never delayed; if the request resolves before [delay],
/// the widget unmounts and cancels its timer without ever flashing a placeholder.
class DelayedSkeletonView extends StatefulWidget {
  final Widget skeleton;
  final Duration? delay;
  final SkeletonTone? tone;
  final String semanticLabel;
  final double minPlaceholderHeight;
  final bool scrollable;
  final EdgeInsetsGeometry? padding;

  const DelayedSkeletonView({
    super.key,
    required this.skeleton,
    this.delay,
    this.tone,
    this.semanticLabel = 'Sedang memuat data...',
    this.minPlaceholderHeight = 160,
    this.scrollable = false,
    this.padding,
  });

  @override
  State<DelayedSkeletonView> createState() => _DelayedSkeletonViewState();
}

class _DelayedSkeletonViewState extends State<DelayedSkeletonView> {
  Timer? _timer;
  bool _visible = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    final effectiveDelay = SkeletonConfig.delayOf(context, widget.delay);
    if (effectiveDelay <= Duration.zero) {
      _visible = true;
      return;
    }
    _timer = Timer(effectiveDelay, () {
      if (mounted && !_visible) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return Semantics(
        label: widget.semanticLabel,
        liveRegion: true,
        child: SizedBox(
          width: double.infinity,
          height: widget.minPlaceholderHeight,
        ),
      );
    }

    Widget content = widget.skeleton;
    if (widget.padding != null) {
      content = Padding(padding: widget.padding!, child: content);
    }
    if (widget.scrollable) {
      content = SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: content,
      );
    }

    return SkeletonShimmerScope(
      tone: widget.tone,
      semanticLabel: widget.semanticLabel,
      child: content,
    );
  }
}

/// Subtle, non-blocking inline refresh progress bar shown when refreshing,
/// filtering, searching, or switching pages while existing data stays visible.
class InlineRefreshBar extends StatefulWidget {
  final bool isRefreshing;
  final String? label;
  final Color? color;
  final Duration delay;
  final EdgeInsetsGeometry margin;

  const InlineRefreshBar({
    super.key,
    required this.isRefreshing,
    this.label,
    this.color,
    this.delay = const Duration(milliseconds: 140),
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  @override
  State<InlineRefreshBar> createState() => _InlineRefreshBarState();
}

class _InlineRefreshBarState extends State<InlineRefreshBar> {
  Timer? _timer;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _sync(widget.isRefreshing);
  }

  @override
  void didUpdateWidget(covariant InlineRefreshBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRefreshing != widget.isRefreshing) {
      _sync(widget.isRefreshing);
    }
  }

  void _sync(bool active) {
    _timer?.cancel();
    if (!active) {
      if (_show && mounted) {
        setState(() => _show = false);
      } else {
        _show = false;
      }
      return;
    }
    if (widget.delay <= Duration.zero) {
      _show = true;
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted && widget.isRefreshing) {
        setState(() => _show = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final accent = widget.color ?? MajorFitColors.blue;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      label: widget.label ?? 'Memperbarui data...',
      liveRegion: true,
      child: Padding(
        padding: widget.margin,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: reduced
                  ? Container(
                      height: 3,
                      color: accent.withValues(alpha: 0.45),
                    )
                  : LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: accent.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
            ),
            if (widget.label != null && widget.label!.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sync_rounded, size: 13, color: accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      widget.label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Manages all four async UI states consistently:
/// 1. Initial loading (delayed anti-flicker skeleton when [hasData] is false)
/// 2. Refresh loading (preserves existing [contentBuilder] + subtle [InlineRefreshBar])
/// 3. Error state (stops skeleton immediately & surfaces retry via [errorBuilder])
/// 4. Empty state (stops skeleton immediately & renders [emptyBuilder])
/// 5. Success state (smooth non-jarring transition to real content)
class AsyncSkeletonStateView extends StatelessWidget {
  final bool isLoading;
  final bool hasData;
  final String? error;
  final bool isEmpty;
  final Widget skeleton;
  final WidgetBuilder contentBuilder;
  final Widget Function(BuildContext context, String message)? errorBuilder;
  final WidgetBuilder? emptyBuilder;
  final VoidCallback? onRetry;
  final SkeletonTone? tone;
  final Duration? delay;
  final String semanticLabel;
  final String? refreshLabel;
  final Color? refreshColor;
  final double minPlaceholderHeight;
  final bool dimWhileRefreshing;

  const AsyncSkeletonStateView({
    super.key,
    required this.isLoading,
    required this.hasData,
    required this.skeleton,
    required this.contentBuilder,
    this.error,
    this.isEmpty = false,
    this.errorBuilder,
    this.emptyBuilder,
    this.onRetry,
    this.tone,
    this.delay,
    this.semanticLabel = 'Sedang memuat data...',
    this.refreshLabel,
    this.refreshColor,
    this.minPlaceholderHeight = 160,
    this.dimWhileRefreshing = true,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (isLoading && !hasData) {
      return DelayedSkeletonView(
        key: const ValueKey('skeleton_initial_loading'),
        skeleton: skeleton,
        delay: delay,
        tone: tone,
        semanticLabel: semanticLabel,
        minPlaceholderHeight: minPlaceholderHeight,
      );
    }

    if (error != null && error!.isNotEmpty && !hasData) {
      if (errorBuilder != null) {
        return errorBuilder!(context, error!);
      }
      return ErrorStateFallback(message: error!, onRetry: onRetry);
    }

    if (isEmpty && !isLoading) {
      if (emptyBuilder != null) {
        return emptyBuilder!(context);
      }
      return const SizedBox.shrink();
    }

    final body = contentBuilder(context);
    if (!isLoading) return body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InlineRefreshBar(
          isRefreshing: true,
          label: refreshLabel,
          color: refreshColor,
        ),
        if (dimWhileRefreshing)
          AnimatedOpacity(
            opacity: 0.72,
            duration: reduced ? Duration.zero : const Duration(milliseconds: 160),
            child: body,
          )
        else
          body,
      ],
    );
  }
}

/// Compact default error card when [AsyncSkeletonStateView.errorBuilder] is omitted.
class ErrorStateFallback extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorStateFallback({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: MajorFitColors.surface,
          borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
          border: Border.all(color: MajorFitColors.error.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 42, color: MajorFitColors.error),
            const SizedBox(height: 12),
            const Text(
              'Gagal Memuat Data',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: MajorFitColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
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

/// Reusable local button loading spinner (for small mutations like save/favorite/submit).
class ButtonLoadingSpinner extends StatelessWidget {
  final double size;
  final Color color;
  final double strokeWidth;

  const ButtonLoadingSpinner({
    super.key,
    this.size = 16,
    this.color = Colors.white,
    this.strokeWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        color: color,
      ),
    );
  }
}
