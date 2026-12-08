import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/skeleton/skeleton.dart';
import 'parent_guide_content_renderer.dart';
import 'parent_guide_cover_art.dart';

Future<void> showParentGuideArticleDialog({
  required BuildContext context,
  required Map<String, dynamic> initialGuide,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: MajorFitColors.navyDark.withValues(alpha: 0.52),
    builder: (_) => ParentGuideArticleDialog(initialGuide: initialGuide),
  );
}

class ParentGuideArticleDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> initialGuide;

  const ParentGuideArticleDialog({
    super.key,
    required this.initialGuide,
  });

  @override
  ConsumerState<ParentGuideArticleDialog> createState() => _ParentGuideArticleDialogState();
}

class _ParentGuideArticleDialogState extends ConsumerState<ParentGuideArticleDialog> {
  late Map<String, dynamic> _guide;
  bool _loadingDetail = false;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    _guide = Map<String, dynamic>.from(widget.initialGuide);
    if ((_guide['content_markdown']?.toString().trim() ?? '').isEmpty && _guide['id'] != null) {
      _fetchFullGuide();
    }
  }

  Future<void> _fetchFullGuide() async {
    setState(() {
      _loadingDetail = true;
      _detailError = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/parent/guides/${_guide['id']}');
      final data = res['data'];
      if (!mounted) return;
      if (data is Map<String, dynamic>) {
        setState(() {
          _guide = data;
          _loadingDetail = false;
        });
      } else {
        setState(() => _loadingDetail = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detailError = e.toString();
        _loadingDetail = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final isMobile = screen.width < 640;
    final maxDialogWidth = isMobile ? screen.width - 20 : 780.0;
    final maxDialogHeight = isMobile ? screen.height * 0.92 : screen.height * 0.86;

    final cat = _guide['interest_category'] as Map<String, dynamic>?;
    final title = _guide['title']?.toString() ?? 'Panduan Orang Tua';
    final summary = _guide['summary']?.toString() ?? '';
    final markdown = _guide['content_markdown']?.toString() ?? '';
    final gradeLabel = editorialGradeBandLabel(_guide['target_grade_band']?.toString());
    final readMinutes = asInt(_guide['read_time_minutes'], 4);
    final publishedAt = _guide['published_at']?.toString();

    final style = resolveGuideVisualStyle(
      categoryCode: cat?['code']?.toString(),
      categoryName: cat?['name']?.toString(),
      title: title,
    );

    final keyPoints = ParentGuideContentRenderer.extractKeyPoints(markdown);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 28,
        vertical: isMobile ? 16 : 24,
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxDialogWidth,
          maxHeight: maxDialogHeight,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(isMobile ? 16 : 20),
            border: Border.all(color: MajorFitColors.border),
            boxShadow: [
              BoxShadow(
                color: MajorFitColors.navyDark.withValues(alpha: 0.2),
                blurRadius: 36,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Sticky Top Bar with Category Context & Accessible Close Button
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 26,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: MajorFitColors.surface,
                  border: Border(bottom: BorderSide(color: MajorFitColors.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: style.badgeBg,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(style.icon, size: 17, color: style.accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'PANDUAN ORANG TUA RUANGTUMBUH',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: MajorFitColors.textMuted,
                            ),
                          ),
                          Text(
                            style.displayLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: style.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Tutup panduan',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: MajorFitColors.surfaceAlt,
                        foregroundColor: MajorFitColors.navy,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),

              // 2. Scrollable Editorial Article Body
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 18 : 34,
                    isMobile ? 18 : 26,
                    isMobile ? 18 : 34,
                    28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Article Cover Art
                      ParentGuideCoverArt(
                        style: style,
                        gradeLabel: gradeLabel,
                        height: isMobile ? 140 : 182,
                        showGradePill: false,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      const SizedBox(height: 22),

                      // Metadata Strip (Grade, Category, Reading Time, Published Date)
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _MetaPill(
                            icon: Icons.school_outlined,
                            label: gradeLabel,
                            color: MajorFitColors.navy,
                            background: MajorFitColors.blueLight,
                          ),
                          _MetaPill(
                            icon: style.icon,
                            label: style.displayLabel,
                            color: style.accent,
                            background: style.badgeBg,
                          ),
                          _MetaPill(
                            icon: Icons.schedule_rounded,
                            label: '$readMinutes menit baca',
                            color: MajorFitColors.textSecondary,
                            background: MajorFitColors.surfaceAlt,
                          ),
                          if (publishedAt != null && publishedAt.isNotEmpty)
                            Text(
                              'Diperbarui ${formatIsoDate(publishedAt)}',
                              style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Editorial Article Headline
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: isMobile ? 21 : 25,
                          fontWeight: FontWeight.w800,
                          height: 1.28,
                          letterSpacing: -0.4,
                          color: MajorFitColors.navy,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Lead Summary / Pengantar Artikel
                      if (summary.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                          decoration: BoxDecoration(
                            color: MajorFitColors.panelTint,
                            borderRadius: BorderRadius.circular(14),
                            border: Border(
                              left: BorderSide(color: style.accent, width: 3.5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'RINGKASAN PANDUAN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: style.accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                summary,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.6,
                                  color: MajorFitColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Main Article Content (Formatted Editorial Markdown)
                      if (_loadingDetail)
                        const DelayedSkeletonView(
                          tone: SkeletonTone.parent,
                          semanticLabel: 'Memuat isi lengkap panduan...',
                          minPlaceholderHeight: 260,
                          skeleton: GuideArticleDialogSkeleton(),
                        )
                      else if (_detailError != null)
                        ErrorStateView(message: _detailError!, onRetry: _fetchFullGuide)
                      else
                        ParentGuideContentRenderer(
                          markdown: markdown,
                          accentColor: style.accent,
                        ),

                      // Closing Section / Ringkasan Poin Praktis
                      if (!_loadingDetail && _detailError == null) ...[
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: MajorFitColors.tealSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.7)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.tips_and_updates_outlined, size: 19, color: MajorFitColors.tealDeep),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Catatan Pendampingan di Rumah',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: MajorFitColors.tealDeep,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                keyPoints.isNotEmpty
                                    ? 'Mulailah dari satu langkah kecil yang paling nyaman untuk rutinitas keluarga Anda hari ini. Konsistensi dan suasana positif jauh lebih berdampak bagi tumbuh kembang anak dibandingkan target yang kaku.'
                                    : 'Gunakan panduan ini sebagai inspirasi dialog santai bersama anak di rumah. Setiap anak berkembang dengan tempo uniknya masing-masing.',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.58,
                                  color: Color(0xFF134E4A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 3. Sticky Bottom Footer
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 26,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: MajorFitColors.background,
                  border: Border(top: BorderSide(color: MajorFitColors.border)),
                ),
                child: Row(
                  children: [
                    if (!isMobile)
                      const Expanded(
                        child: Text(
                          'Pusat Edukasi Orang Tua • RuangTumbuh',
                          style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                        ),
                      )
                    else
                      const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Tutup Panduan'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
