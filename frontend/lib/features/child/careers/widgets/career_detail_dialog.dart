import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/skeleton/skeleton.dart';
import '../../widgets/child_helpers.dart';

class CareerDetailDialog extends ConsumerStatefulWidget {
  final int childId;
  final Map<String, dynamic> initialCareer;
  final bool isLowerGrade;
  final Future<bool?> Function(Map<String, dynamic> career) onToggleFavorite;
  final VoidCallback? onExplored;

  const CareerDetailDialog({
    super.key,
    required this.childId,
    required this.initialCareer,
    required this.isLowerGrade,
    required this.onToggleFavorite,
    this.onExplored,
  });

  @override
  ConsumerState<CareerDetailDialog> createState() => _CareerDetailDialogState();
}

class _CareerDetailDialogState extends ConsumerState<CareerDetailDialog> {
  late Map<String, dynamic> _data;
  bool _loading = true;
  bool _favBusy = false;
  final Set<String> _togglingActKeys = {};

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.initialCareer);
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final id = asInt(widget.initialCareer['id']);
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/careers/$id');
      final detail = res['data'] as Map<String, dynamic>?;
      if (!mounted) return;
      if (detail != null && detail.isNotEmpty) {
        setState(() {
          _data = {
            ..._data,
            ...detail,
          };
          _loading = false;
        });
        widget.onExplored?.call();
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleTried(String actKey) async {
    if (_togglingActKeys.contains(actKey)) return;
    _togglingActKeys.add(actKey);
    setState(() {});
    try {
      final id = asInt(_data['id']);
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/careers/$id/tried-activity',
        data: {'activity_key': actKey},
      );
      final d = res['data'] as Map<String, dynamic>? ?? {};
      final tried = (d['tried_activities'] as List?)?.map((e) => e.toString()).toList() ?? [];
      if (!mounted) return;
      setState(() {
        _data['tried_activities'] = tried;
        final acts = (_data['exploration_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _data['exploration_activities'] = acts
            .map((a) => {...a, 'is_tried': tried.contains(a['key']?.toString())})
            .toList();
      });
      showAppSnack(context, res['message']?.toString() ?? 'Berhasil diperbarui!');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      _togglingActKeys.remove(actKey);
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleFav() async {
    if (_favBusy) return;
    setState(() => _favBusy = true);
    try {
      final next = await widget.onToggleFavorite(_data);
      if (mounted && next != null) {
        setState(() => _data['is_favorited'] = next);
      }
    } finally {
      if (mounted) setState(() => _favBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLower = widget.isLowerGrade;
    final title = _data['title']?.toString() ?? '';
    final originalTitle = _data['original_title']?.toString() ?? '';
    final category = _data['category']?.toString() ?? '';
    final secCats = (_data['secondary_categories'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final shortDesc = _data['short_description']?.toString() ?? _data['description']?.toString() ?? '';
    final whatTheyDo = _data['what_they_do']?.toString() ?? shortDesc;
    final purpose = _data['purpose']?.toString() ?? '';
    final whoHelp = _data['who_they_help']?.toString() ?? '';
    final workplace = _data['workplace']?.toString() ?? '';
    final envs = (_data['work_environment_examples'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final tools = (_data['tools_used'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final daily = (_data['daily_activities'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final skills = (_data['required_skills'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final softSkills = (_data['soft_skills'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final subjects = (_data['related_subjects'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final facts = (_data['fun_facts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final domains = (_data['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final activities = (_data['exploration_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final ageNote = _data['age_story_or_note']?.toString() ?? '';
    final ageLabel = _data['age_spotlight_label']?.toString() ?? 'Cerita Singkat';
    final agePromptLabel = _data['age_prompt_label']?.toString() ?? 'Tantangan Seru';
    final agePromptText = _data['age_prompt_text']?.toString() ?? '';
    final bandLabel = _data['grade_band_label']?.toString() ?? '';
    final reason = _data['reason']?.toString() ?? '';
    final isFav = _data['is_favorited'] == true;
    final viewCount = asInt(_data['view_count']);
    final (bg, fg) = careerCategoryColors(category);

    final narration = '$title. $whatTheyDo ${purpose.isNotEmpty ? purpose : ""} ${facts.isNotEmpty ? "Fakta seru: ${facts.first}" : ""}';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 780),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
              decoration: BoxDecoration(
                color: bg.withValues(alpha: 0.65),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(bottom: BorderSide(color: fg.withValues(alpha: 0.2))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CareerIllustrationBadge(
                    illustrationKey: _data['illustration_key']?.toString(),
                    category: category,
                    imageUrl: _data['image_url']?.toString(),
                    size: isLower ? 60 : 54,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(fontSize: isLower ? 21 : 18.5, fontWeight: FontWeight.w900, color: MajorFitColors.textPrimary),
                        ),
                        if (originalTitle.isNotEmpty && originalTitle != title) ...[
                          const SizedBox(height: 2),
                          Text(originalTitle, style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge(label: category, color: fg),
                            ...secCats.map((sc) => StatusBadge.neutral(sc)),
                            if (bandLabel.isNotEmpty) StatusBadge.info(bandLabel),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),

            // Body (13 parts)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AudioNarrationButton(
                          text: narration,
                          label: 'Dengarkan Cerita Profesi',
                          large: isLower,
                          color: fg,
                        ),
                        if (viewCount > 0)
                          StatusBadge.neutral(viewCount >= 3 ? 'Sering dieksplorasi (${viewCount}x)' : 'Pernah dilihat (${viewCount}x)'),
                      ],
                    ),
                    if (_loading &&
                        (_data['exploration_activities'] is! List ||
                            (_data['exploration_activities'] as List).isEmpty)) ...[
                      const SizedBox(height: 14),
                      const DelayedSkeletonView(
                        tone: SkeletonTone.child,
                        semanticLabel: 'Memuat detail lengkap profesi...',
                        minPlaceholderHeight: 220,
                        skeleton: CareerDetailDialogSkeleton(),
                      ),
                    ] else if (_loading) ...[
                      const SizedBox(height: 10),
                      InlineRefreshBar(
                        isRefreshing: true,
                        color: fg,
                        margin: EdgeInsets.zero,
                      ),
                    ],

                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.auto_awesome_rounded, color: Color(0xFF2563EB), size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Mengapa Direkomendasikan?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8))),
                                  const SizedBox(height: 2),
                                  Text(reason, style: TextStyle(fontSize: isLower ? 14 : 13, height: 1.45, color: MajorFitColors.textPrimary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    _sectionTitle(Icons.work_outline_rounded, 'Apa yang Dikerjakan?', fg),
                    const SizedBox(height: 6),
                    Text(whatTheyDo, style: TextStyle(fontSize: isLower ? 15.5 : 14, height: 1.55)),
                    if (purpose.isNotEmpty || whoHelp.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MajorFitColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (purpose.isNotEmpty)
                              Text('🎯 Tujuan: $purpose', style: TextStyle(fontSize: isLower ? 14 : 13, height: 1.45)),
                            if (purpose.isNotEmpty && whoHelp.isNotEmpty) const SizedBox(height: 6),
                            if (whoHelp.isNotEmpty)
                              Text('🤝 Siapa yang terbantu: $whoHelp', style: TextStyle(fontSize: isLower ? 14 : 13, height: 1.45)),
                          ],
                        ),
                      ),
                    ],
                    if (ageNote.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bg.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: fg.withValues(alpha: 0.25)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ageLabel, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fg)),
                            const SizedBox(height: 3),
                            Text(ageNote, style: TextStyle(fontSize: isLower ? 14.5 : 13.2, height: 1.5)),
                          ],
                        ),
                      ),
                    ],

                    if (daily.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.checklist_rounded, 'Kegiatan Sehari-hari', const Color(0xFF059669)),
                      const SizedBox(height: 8),
                      ...daily.map((d) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 18),
                                const SizedBox(width: 8),
                                Expanded(child: Text(d, style: TextStyle(fontSize: isLower ? 14.5 : 13.5, height: 1.4))),
                              ],
                            ),
                          )),
                    ],

                    if (workplace.isNotEmpty || envs.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.location_on_outlined, 'Di Mana Tempat Bekerja?', const Color(0xFF0284C7)),
                      const SizedBox(height: 6),
                      if (workplace.isNotEmpty)
                        Text(workplace, style: TextStyle(fontSize: isLower ? 14.5 : 13.5, height: 1.45)),
                      if (envs.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: envs.map((e) => _softChip(e, const Color(0xFFE0F2FE), const Color(0xFF0369A1))).toList(),
                        ),
                      ],
                    ],

                    if (tools.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.handyman_outlined, 'Alat & Perlengkapan yang Digunakan', const Color(0xFFB45309)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: tools.map((t) => _softChip(t, const Color(0xFFFEF3C7), const Color(0xFF92400E))).toList(),
                      ),
                    ],

                    if (skills.isNotEmpty || softSkills.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.psychology_outlined, 'Keterampilan & Sikap yang Digunakan', const Color(0xFF7C3AED)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ...skills.map((s) => _softChip(s, const Color(0xFFF3E8FF), const Color(0xFF6B21A8))),
                          ...softSkills.map((s) => _softChip(s, const Color(0xFFF1F5F9), const Color(0xFF334155))),
                        ],
                      ),
                    ],

                    if (subjects.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.menu_book_rounded, 'Pelajaran yang Berkaitan', const Color(0xFF0F766E)),
                      const SizedBox(height: 4),
                      const Text(
                        'Bukan syarat kaku — ini pelajaran seru yang membantumu mengenal profesi ini:',
                        style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: subjects.map((s) => _softChip(s, const Color(0xFFCCFBF1), const Color(0xFF0F766E))).toList(),
                      ),
                    ],

                    // Prominent "Ayo Coba Mengenal Profesi Ini!"
                    if (activities.isNotEmpty || agePromptText.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.rocket_launch_rounded, color: Color(0xFFD97706), size: 22),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Ayo Coba Mengenal Profesi Ini!',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: Color(0xFF92400E)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Pilih aktivitas sederhana dan aman yang bisa dicoba di rumah atau sekolah:',
                              style: TextStyle(fontSize: 12.2, color: Color(0xFF78350F)),
                            ),
                            const SizedBox(height: 10),
                            ...activities.map((act) {
                              final key = act['key']?.toString() ?? '';
                              final isTried = act['is_tried'] == true;
                              final needsAdult = act['requires_adult_supervision'] == true;
                              final safety = act['safety_note']?.toString() ?? '';
                              final materials = (act['materials'] as List?)?.map((e) => e.toString()).toList() ?? [];
                              final busy = _togglingActKeys.contains(key);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isTried ? const Color(0xFF34D399) : const Color(0xFFFDE68A)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            act['title']?.toString() ?? '',
                                            style: TextStyle(fontSize: isLower ? 15 : 14, fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (key.isNotEmpty)
                                          InkWell(
                                            borderRadius: BorderRadius.circular(20),
                                            onTap: busy ? null : () => _toggleTried(key),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: isTried ? const Color(0xFFD1FAE5) : MajorFitColors.surfaceAlt,
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: isTried ? const Color(0xFF10B981) : MajorFitColors.border),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    isTried ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                                    size: 15,
                                                    color: isTried ? const Color(0xFF059669) : MajorFitColors.textMuted,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    isTried ? 'Sudah Dicoba' : 'Tandai Dicoba',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: isTried ? const Color(0xFF065F46) : MajorFitColors.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      act['description']?.toString() ?? '',
                                      style: TextStyle(fontSize: isLower ? 14.2 : 13.2, height: 1.45, color: MajorFitColors.textSecondary),
                                    ),
                                    if (materials.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          const Text('Alat/bahan:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MajorFitColors.textMuted)),
                                          ...materials.map((m) => _softChip(m, MajorFitColors.surfaceAlt, MajorFitColors.textSecondary)),
                                        ],
                                      ),
                                    ],
                                    if (needsAdult) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEF2F2),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: const Color(0xFFFECACA)),
                                        ),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Icon(Icons.family_restroom_rounded, size: 16, color: Color(0xFFDC2626)),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                safety.isNotEmpty
                                                    ? 'Perlu pendampingan orang dewasa: $safety'
                                                    : 'Lakukan aktivitas ini dengan pengawasan orang tua atau guru.',
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), height: 1.35),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                            if (agePromptText.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '💡 $agePromptLabel: $agePromptText',
                                  style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: Color(0xFF78350F)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    if (domains.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.explore_outlined, 'Bidang Minat yang Berhubungan', MajorFitColors.blue),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: domains.map((d) {
                          final col = parseHexColor(d['color_hex']?.toString());
                          final w = asInt(d['relevance_weight'], 2);
                          final wTag = w >= 3 ? 'Utama' : (w == 2 ? 'Erat' : 'Pendukung');
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: col.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: col.withValues(alpha: 0.35)),
                            ),
                            child: Text(
                              '${d['kid_label'] ?? d['short_name']} • $wTag',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: col),
                            ),
                          );
                        }).toList(),
                      ),
                    ],

                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(Icons.lightbulb_outline_rounded, 'Tahukah Kamu? (Fakta Seru!)', const Color(0xFFD97706)),
                      const SizedBox(height: 8),
                      ...facts.map((f) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: MajorFitColors.amberSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: MajorFitColors.amberBorder),
                            ),
                            child: Text('✨ $f', style: TextStyle(fontSize: isLower ? 14.5 : 13.5, height: 1.45)),
                          )),
                    ],
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                border: Border(top: BorderSide(color: MajorFitColors.border)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
                  FilledButton.icon(
                    onPressed: _favBusy ? null : _handleFav,
                    style: FilledButton.styleFrom(
                      backgroundColor: isFav ? const Color(0xFFBE123C) : const Color(0xFFE11D48),
                    ),
                    icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 18),
                    label: Text(isFav ? 'Hapus dari Favoritku' : 'Simpan Cita-Citaku!'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.8, color: MajorFitColors.textPrimary)),
        ),
      ],
    );
  }

  Widget _softChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}
