import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/majorfit_theme.dart';
import '../providers/auth_provider.dart';
import 'common_widgets.dart';
import 'skeleton/skeleton.dart';

/// Restrained hover & press elevation wrapper for interactive cards.
/// Honors reduced-motion accessibility settings automatically.
class InteractiveHoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? hoverBorderColor;
  final Color? hoverShadowColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final double liftOffset;
  final List<BoxShadow>? baseShadow;
  final Gradient? gradient;
  final Clip clipBehavior;

  const InteractiveHoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = MajorFitRadius.lg,
    this.backgroundColor,
    this.borderColor,
    this.hoverBorderColor,
    this.hoverShadowColor,
    this.borderWidth = 1,
    this.padding,
    this.liftOffset = 2.5,
    this.baseShadow,
    this.gradient,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  State<InteractiveHoverCard> createState() => _InteractiveHoverCardState();
}

class _InteractiveHoverCardState extends State<InteractiveHoverCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final mode = MajorFitModeExtension.of(context);
    final interactive = widget.onTap != null;
    final reduced = MajorFitMotion.reduceMotion(context);
    final duration = reduced ? Duration.zero : MajorFitMotion.fast;

    final effectiveBg = widget.backgroundColor ?? mode.surfaceColor;
    final effectiveBorder = _hovered && interactive
        ? (widget.hoverBorderColor ?? mode.accentColor.withValues(alpha: 0.45))
        : (widget.borderColor ?? mode.borderColor);
    final defaultShadow = mode.isParent ? MajorFitElevation.cardWarm : MajorFitElevation.card;
    final effectiveShadow = _hovered && interactive
        ? MajorFitElevation.cardHover(widget.hoverShadowColor ?? mode.accentColor)
        : (widget.baseShadow ?? defaultShadow);

    final dy = (!interactive || reduced) ? 0.0 : (_pressed ? 0.0 : (_hovered ? -widget.liftOffset : 0.0));
    final scale = (!interactive || reduced) ? 1.0 : (_pressed ? 0.992 : 1.0);

    Widget body = AnimatedContainer(
      duration: duration,
      curve: MajorFitMotion.standard,
      transform: Matrix4.translationValues(0, dy, 0)..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
      transformAlignment: Alignment.center,
      clipBehavior: widget.clipBehavior,
      decoration: BoxDecoration(
        color: widget.gradient == null ? effectiveBg : null,
        gradient: widget.gradient,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: effectiveBorder, width: widget.borderWidth),
        boxShadow: effectiveShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: interactive
            ? InkWell(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                onTap: widget.onTap,
                onHighlightChanged: (v) {
                  if (_pressed != v) setState(() => _pressed = v);
                },
                child: widget.padding != null ? Padding(padding: widget.padding!, child: widget.child) : widget.child,
              )
            : (widget.padding != null ? Padding(padding: widget.padding!, child: widget.child) : widget.child),
      ),
    );

    if (!interactive) return body;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: body,
    );
  }
}

/// Editorial / expressive hero banner decorated with crisp, minimal geometric arcs
/// and soft radial light — ZERO illustrations.
class GeometricHeroBanner extends StatelessWidget {
  final Widget child;
  final List<Color> gradientColors;
  final Color accentRingColor;
  final Color glowColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;
  final Border? border;

  const GeometricHeroBanner({
    super.key,
    required this.child,
    required this.gradientColors,
    this.accentRingColor = Colors.white,
    this.glowColor = const Color(0xFFF59E0B),
    this.borderRadius = MajorFitRadius.xl,
    this.padding = const EdgeInsets.all(28),
    this.boxShadow,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MajorFitMotion.resolve(context, MajorFitMotion.themeSwitch);

    return AnimatedContainer(
      duration: duration,
      curve: MajorFitMotion.emphasized,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ?? Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: boxShadow ?? MajorFitElevation.softGlow(gradientColors.first, alpha: 0.18),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _HeroGeometricPainter(
                    ringColor: accentRingColor,
                    glowColor: glowColor,
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class _HeroGeometricPainter extends CustomPainter {
  final Color ringColor;
  final Color glowColor;

  const _HeroGeometricPainter({required this.ringColor, required this.glowColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // Warm/cool directional radial glow on upper right
    final glowCenter = Offset(size.width * 0.92, size.height * 0.12);
    final glowRadius = math.max(size.width * 0.42, 180.0);
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [glowColor.withValues(alpha: 0.22), glowColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );

    // Subtle concentric geometric rings (architectural feel)
    final ring = Paint()
      ..color = ringColor.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final anchor = Offset(size.width * 0.94, size.height * 0.85);
    canvas.drawCircle(anchor, size.height * 0.55, ring);
    canvas.drawCircle(anchor, size.height * 0.92, ring);
    canvas.drawCircle(anchor, size.height * 1.28, ring..color = ringColor.withValues(alpha: 0.06));

    // Minimal geometric diagonal hairline
    canvas.drawLine(
      Offset(size.width * 0.62, 0),
      Offset(size.width * 0.80, size.height),
      Paint()
        ..color = ringColor.withValues(alpha: 0.06)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroGeometricPainter oldDelegate) {
    return oldDelegate.ringColor != ringColor || oldDelegate.glowColor != glowColor;
  }
}

/// Live interactive mini preview of a [ChildThemeSpec] showing parents the exact
/// background pattern, top navigation bar, activity card, progress bar, and button
/// before saving the theme to a child profile.
class ChildThemeMiniPreview extends StatelessWidget {
  final ChildThemeSpec spec;
  final String childName;
  final int gradeLevel;

  const ChildThemeMiniPreview({
    super.key,
    required this.spec,
    this.childName = 'Anak',
    this.gradeLevel = 3,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = childName.trim().isEmpty ? 'Anak' : childName.trim();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MajorFitRadius.lg),
        border: Border.all(color: spec.borderStrong, width: 1.5),
        boxShadow: MajorFitElevation.card,
      ),
      child: ChildThemeBackground(
        spec: spec,
        isMiniPreview: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mini Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: spec.topBarBackground,
                border: Border(bottom: BorderSide(color: spec.topBarBorder)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: spec.soft,
                      shape: BoxShape.circle,
                      border: Border.all(color: spec.primary.withValues(alpha: 0.4)),
                    ),
                    child: Icon(spec.icon, size: 15, color: spec.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$displayName • Kelas $gradeLevel SD',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: spec.topBarText,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, size: 12, color: Color(0xFFD97706)),
                        SizedBox(width: 3),
                        Text('45', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Mini Workspace Card + Progress + Button (matches navbar-free Child Mode)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pratinjau: ${spec.name}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: spec.canvasTextColor,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: spec.cardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: spec.cardBorder, width: 1.3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [spec.primary, spec.secondary]),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.explore_rounded, size: 16, color: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Misi Eksplorasi Hari Ini',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                  ),
                                  Text(
                                    spec.moodLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: spec.primary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: 0.68,
                            minHeight: 7,
                            backgroundColor: spec.progressTrack,
                            valueColor: AlwaysStoppedAnimation<Color>(spec.progressFill),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Progres 68%',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: spec.primary,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Text(
                                'Mulai Main',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Complete parent-friendly theme picker showing all curated [kChildThemeSpecs],
/// live interactive [ChildThemeMiniPreview], and one-click Reset to Default (`Dreamy Sky`).
class ChildThemePickerPanel extends StatelessWidget {
  final String selectedThemeCode;
  final ValueChanged<String> onSelected;
  final String childName;
  final int gradeLevel;
  final bool showPreview;

  const ChildThemePickerPanel({
    super.key,
    required this.selectedThemeCode,
    required this.onSelected,
    this.childName = 'Anak',
    this.gradeLevel = 3,
    this.showPreview = true,
  });

  @override
  Widget build(BuildContext context) {
    final activeSpec = resolveChildThemeSpec(selectedThemeCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            const Text(
              'Tema Dunia Child Mode',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: ParentPalette.textPrimary,
              ),
            ),
            if (activeSpec.code != kDefaultChildThemeCode)
              TextButton.icon(
                onPressed: () => onSelected(kDefaultChildThemeCode),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.restart_alt_rounded, size: 16),
                label: const Text('Kembalikan Default', style: TextStyle(fontSize: 13)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Setiap profil anak memiliki tema mandiri (latar, pola geometris, navigasi, tombol, progres & skeleton).',
          style: TextStyle(fontSize: 13.5, color: ParentPalette.textMuted, height: 1.4),
        ),
        const SizedBox(height: 12),
        if (showPreview) ...[
          ChildThemeMiniPreview(
            spec: activeSpec,
            childName: childName,
            gradeLevel: gradeLevel,
          ),
          const SizedBox(height: 14),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 520 ? 3 : (constraints.maxWidth >= 320 ? 2 : 1);
            const gap = 10.0;
            final w = (constraints.maxWidth - (cols - 1) * gap) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: kChildThemeSpecs.map((spec) {
                final isSelected = activeSpec.code == spec.code;
                return SizedBox(
                  width: w,
                  child: Material(
                    color: isSelected ? spec.soft.withValues(alpha: 0.65) : ParentPalette.surface,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => onSelected(spec.code),
                      child: AnimatedContainer(
                        duration: MajorFitMotion.resolve(context, MajorFitMotion.fast),
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isSelected ? spec.primary : ParentPalette.border,
                            width: isSelected ? 2 : 1.1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mini gradient swatch bar
                            Container(
                              height: 26,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(
                                  colors: spec.isDarkCanvas
                                      ? spec.backgroundGradient
                                      : [spec.primary, spec.secondary],
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 7),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Icon(spec.icon, size: 14, color: Colors.white),
                                  if (isSelected)
                                    const Icon(Icons.check_circle_rounded, size: 15, color: Colors.white)
                                  else
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (final sw in spec.previewSwatches)
                                          Container(
                                            width: 6,
                                            height: 6,
                                            margin: const EdgeInsets.only(left: 2),
                                            decoration: BoxDecoration(
                                              color: sw,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 0.7),
                                            ),
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              spec.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.2,
                                fontWeight: FontWeight.w800,
                                color: isSelected ? spec.deep : ParentPalette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              spec.isDefault ? 'Tema Default' : spec.moodLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, color: ParentPalette.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

/// Quick modal allowing a parent to preview, switch, or reset the Child Mode theme
/// for a specific child profile without opening the full edit form.
Future<String?> showChildThemeStudioDialog({
  required BuildContext context,
  required WidgetRef ref,
  required int childId,
  required String childNickname,
  required int gradeLevel,
  required String? currentThemeCode,
}) async {
  var selected = normalizeChildThemeCode(currentThemeCode);
  var saving = false;
  String? error;

  final applied = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final spec = resolveChildThemeSpec(selected);
        return AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: spec.soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.palette_rounded, color: spec.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Atur Tema — $childNickname',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'Hanya berlaku untuk profil anak ini',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ParentPalette.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 600,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: MajorFitColors.errorSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(error!, style: const TextStyle(color: MajorFitColors.error, fontSize: 13.5)),
                    ),
                  ],
                  ChildThemePickerPanel(
                    selectedThemeCode: selected,
                    childName: childNickname,
                    gradeLevel: gradeLevel,
                    onSelected: (code) => setModalState(() {
                      selected = code;
                      error = null;
                    }),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: saving
                  ? null
                  : () async {
                      setModalState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await ref.read(apiClientProvider).put(
                          '/parent/children/$childId',
                          data: {'theme_color': selected},
                        );
                        await ref.read(authProvider.notifier).refreshUser();
                        if (ctx.mounted) Navigator.pop(ctx, selected);
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          error = e.toString();
                        });
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: spec.primary),
              icon: saving
                  ? const ButtonLoadingSpinner(size: 16)
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(saving ? 'Menyimpan...' : 'Terapkan Tema'),
            ),
          ],
        );
      },
    ),
  );

  if (applied != null && context.mounted) {
    final spec = resolveChildThemeSpec(applied);
    showAppSnack(context, 'Tema $childNickname diperbarui ke ${spec.name}.');
  }
  return applied;
}
