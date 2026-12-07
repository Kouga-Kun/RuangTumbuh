import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/widgets/common_widgets.dart';

class HomeActivityCategoryVisual {
  final Color color;
  final Color softBg;
  final IconData icon;

  const HomeActivityCategoryVisual({
    required this.color,
    required this.softBg,
    required this.icon,
  });
}

HomeActivityCategoryVisual homeActivityCategoryVisual(String? code) {
  switch ((code ?? '').toUpperCase()) {
    case 'ART_STUDIO':
    case 'ART':
      return const HomeActivityCategoryVisual(
        color: Color(0xFF9333EA),
        softBg: Color(0xFFF3E8FF),
        icon: Icons.palette_outlined,
      );
    case 'BUILD_DESIGN':
    case 'MAKER':
      return const HomeActivityCategoryVisual(
        color: Color(0xFFD97706),
        softBg: Color(0xFFFEF3C7),
        icon: Icons.construction_outlined,
      );
    case 'SCIENCE_NATURE':
    case 'NATURE':
      return const HomeActivityCategoryVisual(
        color: Color(0xFF0D9488),
        softBg: Color(0xFFCCFBF1),
        icon: Icons.science_outlined,
      );
    case 'DAILY_MATH':
    case 'LOGIC':
      return const HomeActivityCategoryVisual(
        color: Color(0xFF2563EB),
        softBg: Color(0xFFDBEAFE),
        icon: Icons.calculate_outlined,
      );
    case 'STORY_ROLEPLAY':
    case 'STORY':
      return const HomeActivityCategoryVisual(
        color: Color(0xFFEA580C),
        softBg: Color(0xFFFFEDD5),
        icon: Icons.menu_book_outlined,
      );
    case 'COOP_GAMES':
    case 'SOCIAL':
      return const HomeActivityCategoryVisual(
        color: Color(0xFF059669),
        softBg: Color(0xFFD1FAE5),
        icon: Icons.diversity_3_outlined,
      );
    case 'INDEPENDENCE':
      return const HomeActivityCategoryVisual(
        color: Color(0xFF0F766E),
        softBg: Color(0xFFCCFBF1),
        icon: Icons.checklist_rtl_rounded,
      );
    default:
      return const HomeActivityCategoryVisual(
        color: MajorFitColors.navy,
        softBg: MajorFitColors.blueLight,
        icon: Icons.home_work_outlined,
      );
  }
}

List<String> stringListFromDynamic(dynamic value) {
  if (value is! List) return const [];
  return value.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
}

Future<void> showHomeActivityDetailDialog(
  BuildContext context, {
  required Map<String, dynamic> item,
  required String childNickname,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => HomeActivityDetailDialog(
      item: item,
      childNickname: childNickname,
    ),
  );
}

class HomeActivityDetailDialog extends StatelessWidget {
  final Map<String, dynamic> item;
  final String childNickname;

  const HomeActivityDetailDialog({
    super.key,
    required this.item,
    required this.childNickname,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isCompact = screenWidth < 540;

    final visual = homeActivityCategoryVisual(item['category_code']?.toString());
    final isInitial = item['is_initial_exploration'] == true ||
        item['recommendation_mode']?.toString() == 'initial_exploration';
    final title = item['title']?.toString().isNotEmpty == true
        ? item['title'].toString()
        : (item['activity']?.toString() ?? 'Ide Kegiatan di Rumah');
    final categoryName = item['category_name']?.toString() ?? 'Kegiatan Rumah';
    final priorityLabel = item['priority_label']?.toString() ??
        (isInitial ? 'Eksplorasi Awal' : 'Rekomendasi Personal');
    final rankOrder = asInt(item['rank_order'], 0);
    final gradeLevel = item['grade_level_snapshot']?.toString();
    final gradeBand = item['grade_band_snapshot']?.toString() ?? '';
    final duration = item['duration_label']?.toString() ?? 'Fleksibel sesuai usia';
    final reason = item['reason']?.toString().isNotEmpty == true
        ? item['reason'].toString()
        : (item['activity']?.toString() ?? '-');
    final benefit = item['benefit_explanation']?.toString() ?? '';
    final safety = item['safety_notes']?.toString() ?? '';
    final obsDisclaimer = item['observation_disclaimer']?.toString().isNotEmpty == true
        ? item['observation_disclaimer'].toString()
        : 'Indikator pengamatan ini merupakan bahan refleksi untuk memahami kenyamanan dan perkembangan anak, bukan alat diagnosis atau penilaian psikologis.';

    final potentials = stringListFromDynamic(item['potentials_explored']);
    final materials = stringListFromDynamic(item['materials']);
    final steps = stringListFromDynamic(item['steps']);
    final parentRole = stringListFromDynamic(item['parent_role']);
    final observationPoints = stringListFromDynamic(item['observation_points']);

    final dataSources = item['data_sources'] is Map<String, dynamic>
        ? item['data_sources'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final sourceLabels = stringListFromDynamic(dataSources['labels']);
    final generatedAt = formatIsoDate(item['generated_at']?.toString(), withTime: true);

    return Dialog(
      backgroundColor: MajorFitColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 28,
        vertical: isCompact ? 16 : 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 740,
          maxHeight: screenHeight * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: EdgeInsets.fromLTRB(isCompact ? 16 : 24, 18, 14, 16),
              decoration: BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                border: Border(bottom: BorderSide(color: visual.color.withValues(alpha: 0.28), width: 1.5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: visual.softBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(visual.icon, color: visual.color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (rankOrder > 0)
                              StatusBadge(label: 'Ide #$rankOrder', color: MajorFitColors.navy),
                            StatusBadge(label: categoryName, color: visual.color),
                            StatusBadge(
                              label: priorityLabel,
                              color: isInitial ? MajorFitColors.accentDark : MajorFitColors.teal,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: isCompact ? 17 : 19.5,
                            fontWeight: FontWeight.w800,
                            color: MajorFitColors.navy,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            _metaChip(Icons.child_care_rounded, 'Untuk $childNickname'),
                            if (gradeLevel != null && gradeLevel.isNotEmpty)
                              _metaChip(
                                Icons.school_outlined,
                                'Kelas $gradeLevel SD${gradeBand.isNotEmpty ? ' (Kelompok $gradeBand)' : ''}',
                              ),
                            _metaChip(Icons.schedule_rounded, 'Durasi: $duration'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup detail',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: MajorFitColors.textSecondary),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isCompact ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Alasan Direkomendasikan
                    _highlightBox(
                      bg: isInitial ? MajorFitColors.amberSurface : MajorFitColors.blueSurface,
                      border: isInitial ? MajorFitColors.amberBorder : MajorFitColors.blueSoft,
                      iconColor: isInitial ? MajorFitColors.accentDark : MajorFitColors.blue,
                      icon: isInitial ? Icons.explore_outlined : Icons.insights_rounded,
                      title: isInitial
                          ? 'Alasan Direkomendasikan (Eksplorasi Awal)'
                          : 'Alasan Direkomendasikan untuk $childNickname',
                      body: reason,
                    ),
                    const SizedBox(height: 18),

                    // 3. Potensi yang Dieksplorasi
                    if (potentials.isNotEmpty) ...[
                      _sectionHeading(Icons.auto_awesome_outlined, 'Potensi yang Dapat Dieksplorasi', visual.color),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: potentials
                            .map((p) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: visual.softBg.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: visual.color.withValues(alpha: 0.25)),
                                  ),
                                  child: Text(
                                    p,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: visual.color,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 4. Penjelasan Manfaat Kegiatan
                    if (benefit.isNotEmpty) ...[
                      _sectionHeading(Icons.volunteer_activism_outlined, 'Manfaat Kegiatan', MajorFitColors.teal),
                      const SizedBox(height: 6),
                      Text(
                        benefit,
                        style: const TextStyle(
                          fontSize: 13.8,
                          color: MajorFitColors.textPrimary,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 5. Alat & Bahan + 7. Durasi
                    if (materials.isNotEmpty) ...[
                      _sectionHeading(Icons.inventory_2_outlined, 'Alat dan Bahan yang Diperlukan', MajorFitColors.navy),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MajorFitColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...materials.map((m) => Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.check_box_outlined, size: 17, color: visual.color),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          m,
                                          style: const TextStyle(fontSize: 13.3, height: 1.45, color: MajorFitColors.textPrimary),
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                            const Divider(height: 16),
                            Row(
                              children: [
                                const Icon(Icons.timer_outlined, size: 16, color: MajorFitColors.textMuted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Perkiraan durasi: $duration — sesuaikan dengan kenyamanan dan fokus anak.',
                                    style: const TextStyle(fontSize: 12.2, color: MajorFitColors.textSecondary, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 6. Langkah Pelaksanaan (3-5 langkah)
                    if (steps.isNotEmpty) ...[
                      _sectionHeading(Icons.format_list_numbered_rounded, 'Langkah Pelaksanaan (${steps.length} Langkah)', MajorFitColors.blue),
                      const SizedBox(height: 10),
                      ...steps.asMap().entries.map((entry) {
                        final num = entry.key + 1;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: MajorFitColors.navy,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$num',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(fontSize: 13.5, height: 1.5, color: MajorFitColors.textPrimary),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                    ],

                    // 8. Peran Orang Tua
                    if (parentRole.isNotEmpty) ...[
                      _sectionHeading(Icons.family_restroom_rounded, 'Peran Orang Tua Saat Mendampingi', MajorFitColors.tealDeep),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MajorFitColors.tealSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.65)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: parentRole
                              .map((r) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.favorite_outline_rounded, size: 16, color: MajorFitColors.teal),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(r, style: const TextStyle(fontSize: 13.2, height: 1.45, color: MajorFitColors.textPrimary)),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 9. Hal yang Dapat Diamati + disclaimer non-diagnostik
                    if (observationPoints.isNotEmpty) ...[
                      _sectionHeading(Icons.visibility_outlined, 'Hal yang Dapat Diamati', MajorFitColors.violet),
                      const SizedBox(height: 8),
                      ...observationPoints.map((obs) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(Icons.radio_button_checked_rounded, size: 14, color: MajorFitColors.violet),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(obs, style: const TextStyle(fontSize: 13.2, height: 1.45, color: MajorFitColors.textPrimary)),
                                ),
                              ],
                            ),
                          )),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: MajorFitColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 15, color: MajorFitColors.textMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                obsDisclaimer,
                                style: const TextStyle(fontSize: 11.8, height: 1.4, color: MajorFitColors.textSecondary, fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // 10. Catatan Keselamatan
                    if (safety.isNotEmpty) ...[
                      _highlightBox(
                        bg: MajorFitColors.amberSurface,
                        border: MajorFitColors.amberBorder,
                        iconColor: MajorFitColors.amberPrimary,
                        icon: Icons.health_and_safety_outlined,
                        title: 'Catatan Keselamatan',
                        body: safety,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Sumber Data Rekomendasi
                    if (sourceLabels.isNotEmpty || generatedAt.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MajorFitColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sumber Data Rekomendasi:',
                              style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700, color: MajorFitColors.textSecondary),
                            ),
                            const SizedBox(height: 6),
                            if (sourceLabels.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: sourceLabels.map((lbl) => StatusBadge.neutral(lbl)).toList(),
                              ),
                            if (generatedAt.isNotEmpty && generatedAt != '-') ...[
                              const SizedBox(height: 6),
                              Text(
                                'Disusun pada: $generatedAt',
                                style: const TextStyle(fontSize: 11.3, color: MajorFitColors.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 24, vertical: 12),
              decoration: const BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                border: Border(top: BorderSide(color: MajorFitColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup Panduan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: MajorFitColors.textMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.2, color: MajorFitColors.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeading(IconData icon, String title, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
          ),
        ),
      ],
    );
  }

  Widget _highlightBox({
    required Color bg,
    required Color border,
    required Color iconColor,
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: iconColor)),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(fontSize: 13.3, height: 1.5, color: MajorFitColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
