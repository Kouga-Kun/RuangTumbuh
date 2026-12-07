import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/widgets/common_widgets.dart';
import 'home_activity_detail_dialog.dart';

class HomeActivityRecommendationsSection extends StatelessWidget {
  final ChildProfileModel child;
  final Map<String, dynamic>? envelope;
  final List<Map<String, dynamic>> fallbackItems;

  const HomeActivityRecommendationsSection({
    super.key,
    required this.child,
    required this.envelope,
    this.fallbackItems = const [],
  });

  @override
  Widget build(BuildContext context) {
    final items = (envelope?['items'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        fallbackItems;

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MajorFitColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: MajorFitColors.border),
        ),
        child: const Text(
          'Belum ada ide kegiatan rumah yang tersedia saat ini. Silakan tekan "Perbarui Rekomendasi" untuk memuat bank kegiatan.',
          style: TextStyle(color: MajorFitColors.textMuted, fontSize: 13.5),
        ),
      );
    }

    final isInitial = envelope?['is_initial_exploration'] == true ||
        envelope?['mode']?.toString() == 'initial_exploration' ||
        items.every((e) => e['is_initial_exploration'] == true);

    final badgeLabel = envelope?['badge_label']?.toString() ??
        (isInitial
            ? 'Eksplorasi Awal (Umum Jenjang Kelas)'
            : 'Personal Berdasarkan Aktivitas Anak');
    final notice = envelope?['notice']?.toString() ?? '';
    final dataSources = envelope?['data_sources'] is Map<String, dynamic>
        ? envelope!['data_sources'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final sourceLabels = stringListFromDynamic(dataSources['labels']);
    final disclaimer = envelope?['disclaimer']?.toString() ??
        'Rekomendasi bersifat panduan stimulasi dan eksplorasi perkembangan, bukan diagnosis bakat atau label permanen.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            const Text(
              'Ide Kegiatan Menyenangkan di Rumah',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: MajorFitColors.navy,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: '${items.length} Ide Kegiatan',
                  color: MajorFitColors.navy,
                  icon: Icons.auto_awesome_rounded,
                ),
                StatusBadge(
                  label: badgeLabel,
                  color: isInitial ? MajorFitColors.accentDark : MajorFitColors.teal,
                  icon: isInitial ? Icons.explore_outlined : Icons.verified_outlined,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Banner Transparansi Sumber Data / Eksplorasi Awal
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: isInitial ? MajorFitColors.amberSurface : MajorFitColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isInitial ? MajorFitColors.amberBorder : MajorFitColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isInitial ? Icons.info_outline_rounded : Icons.fact_check_outlined,
                    size: 18,
                    color: isInitial ? MajorFitColors.accentDark : MajorFitColors.teal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notice.isNotEmpty
                          ? notice
                          : 'Klik kartu kegiatan mana saja untuk membaca alat & bahan, langkah pelaksanaan, peran orang tua, indikator pengamatan, dan catatan keselamatan.',
                      style: const TextStyle(
                        fontSize: 12.8,
                        height: 1.45,
                        color: MajorFitColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (sourceLabels.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: sourceLabels
                      .map((lbl) => StatusBadge.neutral(lbl))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Grid 7 Kartu Kegiatan Responsif (tanpa overflow pada 1440, 820, 390px)
        LayoutBuilder(
          builder: (ctx, constraints) {
            final useTwoColumns = constraints.maxWidth >= 780;
            if (!useTwoColumns) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    _HomeActivityCard(
                      item: items[i],
                      index: i,
                      child: child,
                      onTap: () => showHomeActivityDetailDialog(
                        context,
                        item: items[i],
                        childNickname: child.nickname,
                      ),
                    ),
                    if (i < items.length - 1) const SizedBox(height: 12),
                  ],
                ],
              );
            }

            final rows = <Widget>[];
            for (int i = 0; i < items.length; i += 2) {
              final hasPair = i + 1 < items.length;
              if (hasPair) {
                rows.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _HomeActivityCard(
                            item: items[i],
                            index: i,
                            child: child,
                            onTap: () => showHomeActivityDetailDialog(
                              context,
                              item: items[i],
                              childNickname: child.nickname,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HomeActivityCard(
                            item: items[i + 1],
                            index: i + 1,
                            child: child,
                            onTap: () => showHomeActivityDetailDialog(
                              context,
                              item: items[i + 1],
                              childNickname: child.nickname,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              } else {
                // Kartu ke-7 tampil penuh & seimbang agar tidak menyisakan ruang kosong janggal
                rows.add(
                  _HomeActivityCard(
                    item: items[i],
                    index: i,
                    child: child,
                    isWideSingle: true,
                    onTap: () => showHomeActivityDetailDialog(
                      context,
                      item: items[i],
                      childNickname: child.nickname,
                    ),
                  ),
                );
              }
              if (i + 2 < items.length) {
                rows.add(const SizedBox(height: 12));
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          disclaimer,
          style: const TextStyle(
            fontSize: 11.5,
            color: MajorFitColors.textMuted,
            fontStyle: FontStyle.italic,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _HomeActivityCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final int index;
  final ChildProfileModel child;
  final bool isWideSingle;
  final VoidCallback onTap;

  const _HomeActivityCard({
    required this.item,
    required this.index,
    required this.child,
    required this.onTap,
    this.isWideSingle = false,
  });

  @override
  State<_HomeActivityCard> createState() => _HomeActivityCardState();
}

class _HomeActivityCardState extends State<_HomeActivityCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final visual = homeActivityCategoryVisual(item['category_code']?.toString());
    final isInitial = item['is_initial_exploration'] == true ||
        item['recommendation_mode']?.toString() == 'initial_exploration';
    final rank = asInt(item['rank_order'], widget.index + 1);
    final categoryName = item['category_name']?.toString() ?? 'Kegiatan Rumah';
    final priorityLabel = item['priority_label']?.toString() ??
        (isInitial ? 'Eksplorasi Awal' : 'Rekomendasi');
    final title = item['title']?.toString().isNotEmpty == true
        ? item['title'].toString()
        : (item['activity']?.toString() ?? '');
    final reason = item['reason']?.toString().isNotEmpty == true
        ? item['reason'].toString()
        : (item['activity']?.toString() ?? '');
    final benefit = item['benefit_explanation']?.toString() ?? '';
    final duration = item['duration_label']?.toString() ?? '';
    final gradeBand = item['grade_band_snapshot']?.toString() ?? widget.child.gradeBand;

    final potentials = stringListFromDynamic(item['potentials_explored']);
    final materials = stringListFromDynamic(item['materials']);
    final steps = stringListFromDynamic(item['steps']);
    final hasRichGuide = materials.isNotEmpty || steps.isNotEmpty || benefit.isNotEmpty;

    final shownPotentials = potentials.take(widget.isWideSingle ? 5 : 3).toList();
    final extraPotentials = potentials.length - shownPotentials.length;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: MajorFitColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? visual.color.withValues(alpha: 0.7) : MajorFitColors.border,
            width: _hovered ? 1.4 : 1.0,
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: MajorFitColors.navy.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: icon + rank + kategori + label prioritas
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: visual.softBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(visual.icon, color: visual.color, size: 19),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 5,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: MajorFitColors.navy,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '#$rank',
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                StatusBadge(label: categoryName, color: visual.color),
                                StatusBadge(
                                  label: priorityLabel,
                                  color: isInitial
                                      ? MajorFitColors.accentDark
                                      : (priorityLabel.contains('Minat Utama')
                                          ? MajorFitColors.blue
                                          : MajorFitColors.teal),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),

                      // Nama Kegiatan
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: MajorFitColors.navy,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Meta Durasi & Kelas
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (duration.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.schedule_rounded, size: 13.5, color: MajorFitColors.textMuted),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    duration,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textSecondary, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.school_outlined, size: 13.5, color: MajorFitColors.textMuted),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Kelas $gradeBand SD',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textSecondary, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Alasan Direkomendasikan
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isInitial ? MajorFitColors.amberSurface : MajorFitColors.blueSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isInitial
                                ? MajorFitColors.amberBorder.withValues(alpha: 0.7)
                                : MajorFitColors.blueSoft,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isInitial ? 'Alasan (Eksplorasi Awal):' : 'Alasan Direkomendasikan:',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isInitial ? MajorFitColors.accentDark : MajorFitColors.blueDeep,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              reason,
                              maxLines: widget.isWideSingle ? 2 : 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.4, height: 1.45, color: MajorFitColors.textPrimary),
                            ),
                          ],
                        ),
                      ),

                      if (benefit.isNotEmpty) ...[
                        const SizedBox(height: 9),
                        Text(
                          benefit,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.4, height: 1.42, color: MajorFitColors.textSecondary),
                        ),
                      ],

                      if (shownPotentials.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ...shownPotentials.map((p) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: MajorFitColors.surfaceAlt,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: MajorFitColors.border),
                                  ),
                                  child: Text(
                                    p,
                                    style: const TextStyle(fontSize: 11.2, fontWeight: FontWeight.w600, color: MajorFitColors.textSecondary),
                                  ),
                                )),
                            if (extraPotentials > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: visual.softBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '+$extraPotentials potensi',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: visual.color),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),

                  // Footer card
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              hasRichGuide
                                  ? '${materials.length} bahan • ${steps.length} langkah'
                                  : 'Panduan ringkas',
                              style: const TextStyle(
                                fontSize: 11.8,
                                color: MajorFitColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Lihat Panduan Lengkap',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w700,
                                      color: visual.color,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 15, color: visual.color),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
