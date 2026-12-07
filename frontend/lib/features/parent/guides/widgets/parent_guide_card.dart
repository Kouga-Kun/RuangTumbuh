import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import 'parent_guide_cover_art.dart';

class ParentGuideCard extends StatefulWidget {
  final Map<String, dynamic> guide;
  final VoidCallback onTap;
  final bool stretchHeight;

  const ParentGuideCard({
    super.key,
    required this.guide,
    required this.onTap,
    this.stretchHeight = true,
  });

  @override
  State<ParentGuideCard> createState() => _ParentGuideCardState();
}

class _ParentGuideCardState extends State<ParentGuideCard> {
  bool _hovered = false;
  bool _focused = false;

  bool get _active => _hovered || _focused;

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final cat = guide['interest_category'] as Map<String, dynamic>?;
    final title = guide['title']?.toString() ?? '';
    final summary = guide['summary']?.toString() ?? '';
    final gradeLabel = editorialGradeBandLabel(guide['target_grade_band']?.toString());
    final readMinutes = asInt(guide['read_time_minutes'], 4);
    final style = resolveGuideVisualStyle(
      categoryCode: cat?['code']?.toString(),
      categoryName: cat?['name']?.toString(),
      title: title,
    );

    return Semantics(
      button: true,
      label: 'Baca panduan: $title',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _active ? -3 : 0, 0),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _active ? style.accent.withValues(alpha: 0.45) : MajorFitColors.border,
              width: _active ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: MajorFitColors.navy.withValues(alpha: _active ? 0.09 : 0.035),
                blurRadius: _active ? 22 : 12,
                offset: Offset(0, _active ? 8 : 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onFocusChange: (focused) => setState(() => _focused = focused),
              hoverColor: Colors.transparent,
              splashColor: style.accent.withValues(alpha: 0.08),
              child: Column(
                mainAxisSize: widget.stretchHeight ? MainAxisSize.max : MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A. Editorial Visual Cover Header
                  ParentGuideCoverArt(
                    style: style,
                    gradeLabel: gradeLabel,
                    height: 146,
                    showGradePill: true,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                  ),

                  // B. Structured Editorial Content Body
                  if (widget.stretchHeight)
                    Expanded(child: _buildCardBody(style, title, summary, readMinutes))
                  else
                    _buildCardBody(style, title, summary, readMinutes),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardBody(
    ParentGuideVisualStyle style,
    String title,
    String summary,
    int readMinutes,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        mainAxisSize: widget.stretchHeight ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subtle Category Metadata Row (never color-only: icon + text)
          Row(
            children: [
              Icon(style.icon, size: 15, color: style.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  style.displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: style.accent,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Prominent Editorial Title
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              height: 1.35,
              letterSpacing: -0.2,
              color: MajorFitColors.navy,
            ),
          ),
          const SizedBox(height: 8),

          // Clean 3-Line Editorial Summary
          Text(
            summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: MajorFitColors.textSecondary,
            ),
          ),

          if (widget.stretchHeight) const Spacer(),
          const SizedBox(height: 16),
          const Divider(height: 1, color: MajorFitColors.border),
          const SizedBox(height: 13),

          // Aligned Card Footer: Reading Time + Action CTA
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: MajorFitColors.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '$readMinutes menit baca',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: MajorFitColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _active ? style.accent : style.badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Baca Panduan',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _active ? Colors.white : style.accent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedSlide(
                      duration: const Duration(milliseconds: 160),
                      offset: Offset(_active ? 0.14 : 0, 0),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: _active ? Colors.white : style.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ParentGuideSkeletonCard extends StatefulWidget {
  const ParentGuideSkeletonCard({super.key});

  @override
  State<ParentGuideSkeletonCard> createState() => _ParentGuideSkeletonCardState();
}

class _ParentGuideSkeletonCardState extends State<ParentGuideSkeletonCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final tone = Color.lerp(const Color(0xFFE9EFF6), const Color(0xFFF3F6FA), _controller.value)!;
        return Container(
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MajorFitColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 146, width: double.infinity, color: tone),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(width: 120, height: 12, color: tone),
                    const SizedBox(height: 12),
                    _bar(width: double.infinity, height: 16, color: tone),
                    const SizedBox(height: 8),
                    _bar(width: 210, height: 16, color: tone),
                    const SizedBox(height: 14),
                    _bar(width: double.infinity, height: 12, color: tone),
                    const SizedBox(height: 6),
                    _bar(width: double.infinity, height: 12, color: tone),
                    const SizedBox(height: 6),
                    _bar(width: 170, height: 12, color: tone),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: MajorFitColors.border),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _bar(width: 84, height: 12, color: tone),
                        _bar(width: 102, height: 28, color: tone, radius: 8),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bar({required double width, required double height, required Color color, double radius = 6}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
