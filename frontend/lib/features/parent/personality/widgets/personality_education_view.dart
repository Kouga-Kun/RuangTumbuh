import 'package:flutter/material.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/widgets/common_widgets.dart';

List<String> _toStrList(dynamic v) {
  if (v is! List) return const [];
  return v.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
}

Color personalityTermColor(String? termKey, String? sectionType) {
  switch (termKey) {
    case 'introvert':
      return const Color(0xFF0D9488);
    case 'ekstrovert':
      return const Color(0xFFEA580C);
    case 'ambivert':
      return const Color(0xFF2563EB);
    case 'omnivert':
      return const Color(0xFF64748B);
    case 'situational':
      return const Color(0xFF7C3AED);
    default:
      if (sectionType == 'myth_vs_fact') return const Color(0xFF0284C7);
      if (sectionType == 'parenting_guide') return const Color(0xFF059669);
      if (sectionType == 'practical_tips') return const Color(0xFFD97706);
      return MajorFitColors.navy;
  }
}

Future<void> showPersonalityEducationDialog(
  BuildContext context,
  Map<String, dynamic> material,
) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _PersonalityEducationDetailDialog(material: material),
  );
}

class PersonalityEducationView extends StatelessWidget {
  final Map<String, dynamic>? educationData;
  final String? highlightedTermSlug;

  const PersonalityEducationView({
    super.key,
    required this.educationData,
    this.highlightedTermSlug,
  });

  @override
  Widget build(BuildContext context) {
    final data = educationData;
    if (data == null) {
      return const EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'Materi Edukasi Belum Tersedia',
        description: 'Materi edukasi kepribadian untuk orang tua sedang disiapkan.',
      );
    }

    final spectrum = data['spectrum_diagram'] as Map<String, dynamic>?;
    final comparison = (data['comparison_table'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final materials = (data['materials'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final introItems = materials.where((m) => m['section_type'] == 'intro').toList();
    final termItems = materials.where((m) => m['section_type'] == 'spectrum_term').toList();
    final deeperItems = materials
        .where((m) => m['section_type'] != 'intro' && m['section_type'] != 'spectrum_term')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Bagian Edukasi
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MajorFitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(
                label: 'Pusat Edukasi Orang Tua • Non-Diagnostik',
                color: MajorFitColors.teal,
                icon: Icons.menu_book_rounded,
              ),
              const SizedBox(height: 10),
              Text(
                data['section_title']?.toString() ?? 'Memahami Kepribadian dan Karakter Anak',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
              ),
              const SizedBox(height: 4),
              Text(
                data['section_subtitle']?.toString() ??
                    'Pahami arti istilah introvert, ekstrovert, ambivert, omnivert, dan pola perilaku yang bergantung situasi tanpa memberi label kaku pada anak.',
                style: const TextStyle(fontSize: 13.5, color: MajorFitColors.textSecondary, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // A. Apa Itu Kepribadian?
        for (final intro in introItems) ...[
          _panelBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  intro['title']?.toString() ?? 'Apa Itu Kepribadian Anak?',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 6),
                ..._toStrList(intro['body_paragraphs']).map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(p, style: const TextStyle(fontSize: 13.4, height: 1.55, color: MajorFitColors.textPrimary)),
                    )),
                if (_toStrList(intro['body_paragraphs']).isEmpty)
                  Text(intro['summary']?.toString() ?? '', style: const TextStyle(fontSize: 13.4, height: 1.55)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Ilustrasi Spektrum Interaksi Sosial (STRICT: hanya Introvert <-> Ambivert <-> Ekstrovert, TANPA omnivert!)
        if (spectrum != null) ...[
          _panelBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Spektrum Preferensi Interaksi Sosial',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Introversi dan ekstroversi adalah dua ujung dari satu spektrum — bukan kotak terpisah yang mengikat anak.',
                  style: TextStyle(fontSize: 12.8, color: MajorFitColors.textSecondary),
                ),
                const SizedBox(height: 16),
                _SpectrumBar(spectrum: spectrum),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: MajorFitColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 16, color: MajorFitColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          spectrum['footnote']?.toString() ??
                              'Istilah populer "omnivert" sengaja tidak ditampilkan sebagai titik pada spektrum karena bukan kategori psikologi baku.',
                          style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textSecondary, height: 1.4, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // B. Kartu Istilah Kepribadian Sosial (Introvert, Ekstrovert, Ambivert, Omnivert, Situasional)
        if (termItems.isNotEmpty) ...[
          const Text(
            'Kenali Istilah Kepribadian Sosial & Pola Situasional',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
          ),
          const SizedBox(height: 4),
          const Text(
            'Klik salah satu kartu untuk membaca karakteristik, contoh perilaku anak, hal yang sering disalahpahami, potensi positif, kebutuhan kenyamanan, dan cara pendampingan.',
            style: TextStyle(fontSize: 12.8, color: MajorFitColors.textSecondary),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (ctx, c) {
              final twoCol = c.maxWidth >= 740;
              if (!twoCol) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: termItems
                      .map((m) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _EducationTermCard(
                              material: m,
                              highlighted: m['slug'] == highlightedTermSlug,
                              onTap: () => showPersonalityEducationDialog(context, m),
                            ),
                          ))
                      .toList(),
                );
              }

              final rows = <Widget>[];
              for (int i = 0; i < termItems.length; i += 2) {
                if (i + 1 < termItems.length) {
                  rows.add(
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _EducationTermCard(
                              material: termItems[i],
                              highlighted: termItems[i]['slug'] == highlightedTermSlug,
                              onTap: () => showPersonalityEducationDialog(context, termItems[i]),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EducationTermCard(
                              material: termItems[i + 1],
                              highlighted: termItems[i + 1]['slug'] == highlightedTermSlug,
                              onTap: () => showPersonalityEducationDialog(context, termItems[i + 1]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                } else {
                  rows.add(
                    _EducationTermCard(
                      material: termItems[i],
                      highlighted: termItems[i]['slug'] == highlightedTermSlug,
                      onTap: () => showPersonalityEducationDialog(context, termItems[i]),
                    ),
                  );
                }
                if (i + 2 < termItems.length) rows.add(const SizedBox(height: 12));
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
            },
          ),
          const SizedBox(height: 16),
        ],

        // F. Tabel Perbandingan 4 Istilah
        if (comparison.isNotEmpty) ...[
          _panelBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Perbandingan Ringkas Empat Istilah',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ParentPalette.primary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                _FourTermComparisonTable(rows: comparison),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // C, D, E, F: Materi Mendalam (Introvert vs Pemalu, Campuran, Panduan Pendampingan, Tips Praktis)
        if (deeperItems.isNotEmpty) ...[
          const Text(
            'Pendalaman & Tips Praktis untuk Orang Tua',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
          ),
          const SizedBox(height: 10),
          ...deeperItems.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EducationTermCard(
                  material: m,
                  highlighted: m['slug'] == highlightedTermSlug,
                  onTap: () => showPersonalityEducationDialog(context, m),
                ),
              )),
        ],
      ],
    );
  }

  Widget _panelBox({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: child,
    );
  }
}

/// Intrinsically-sized, responsive comparison table for Introvert, Ekstrovert,
/// Ambivert, and Omnivert.
///
/// Uses Flutter's [Table] on tablet/desktop (`>= 640px`) so every row expands
/// naturally to fit multi-line explanations and wrapped term badges (unlike
/// [DataTable]'s default 48px `dataRowMaxHeight` clipping), and switches to
/// stacked full-width cards on smartphones (`< 640px`).
class _FourTermComparisonTable extends StatelessWidget {
  final List<Map<String, dynamic>> rows;

  const _FourTermComparisonTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (maxWidth < 640) {
          return _buildMobileCards();
        }
        return _buildDesktopTable(maxWidth);
      },
    );
  }

  Widget _buildTermBadges(Map<String, dynamic> row, {bool preferSingleLine = false}) {
    final termKey = row['term_key']?.toString() ?? '';
    final termLabel = row['term_label']?.toString() ?? '';
    final isPop = row['is_popular_term_only'] == true;
    final col = personalityTermColor(termKey, 'spectrum_term');

    final primaryBadge = _ComparisonTermPill(label: termLabel, color: col);
    final popularBadge = isPop
        ? const _ComparisonTermPill(
            label: 'Populer',
            color: MajorFitColors.accentDark,
            backgroundColor: MajorFitColors.accentSoft,
          )
        : null;

    // On wider table layouts with short standard terms, use a non-wrapping Row
    // so Flutter's Table IntrinsicColumnWidth sizes column 0 to the exact width
    // of `Omnivert + Populer` under any font metrics or browser zoom.
    if (preferSingleLine && termLabel.length <= 20) {
      return Row(
        key: ValueKey('comparison_badges_$termKey'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          primaryBadge,
          if (popularBadge != null) ...[
            const SizedBox(width: 6),
            popularBadge,
          ],
        ],
      );
    }

    return Wrap(
      key: ValueKey('comparison_badges_$termKey'),
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        primaryBadge,
        ?popularBadge,
      ],
    );
  }

  Widget _buildDesktopTable(double maxWidth) {
    final useNaturalTermWidth = maxWidth >= 820;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ParentPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ParentPalette.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Table(
          key: const ValueKey('four_term_comparison_table'),
          defaultVerticalAlignment: TableCellVerticalAlignment.top,
          columnWidths: {
            0: useNaturalTermWidth
                ? const IntrinsicColumnWidth()
                : const FixedColumnWidth(164),
            1: const FlexColumnWidth(1),
            2: const FlexColumnWidth(1),
          },
          border: const TableBorder(
            horizontalInside: BorderSide(color: ParentPalette.divider, width: 1),
          ),
          children: [
            const TableRow(
              decoration: BoxDecoration(color: ParentPalette.surfaceMuted),
              children: [
                _TableHeaderCell(label: 'Istilah'),
                _TableHeaderCell(label: 'Gambaran Umum'),
                _TableHeaderCell(label: 'Hal yang Perlu Dipahami'),
              ],
            ),
            ...rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              final termKey = row['term_key']?.toString() ?? 'row_$index';
              final isPop = row['is_popular_term_only'] == true;
              final overview = row['overview']?.toString() ?? '';
              final keyNote = row['key_note']?.toString() ?? '';

              final rowBg = isPop
                  ? const Color(0xFFFFFCF6)
                  : (index.isOdd ? ParentPalette.surfaceWarm : ParentPalette.surface);

              return TableRow(
                decoration: BoxDecoration(color: rowBg),
                children: [
                  Padding(
                    key: ValueKey('comparison_term_cell_$termKey'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: _buildTermBadges(row, preferSingleLine: useNaturalTermWidth),
                    ),
                  ),
                  Padding(
                    key: ValueKey('comparison_overview_cell_$termKey'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                    child: Text(
                      overview,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: ParentPalette.textPrimary,
                        height: 1.56,
                      ),
                    ),
                  ),
                  Padding(
                    key: ValueKey('comparison_note_cell_$termKey'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                    child: Text(
                      keyNote,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: ParentPalette.textSecondary,
                        height: 1.56,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCards() {
    return Column(
      key: const ValueKey('four_term_comparison_cards'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(rows.length, (index) {
        final row = rows[index];
        final termKey = row['term_key']?.toString() ?? 'row_$index';
        final isPop = row['is_popular_term_only'] == true;
        final overview = row['overview']?.toString() ?? '';
        final keyNote = row['key_note']?.toString() ?? '';

        return Padding(
          padding: EdgeInsets.only(bottom: index == rows.length - 1 ? 0 : 10),
          child: Container(
            key: ValueKey('comparison_card_$termKey'),
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: isPop ? const Color(0xFFFFFCF6) : ParentPalette.surfaceWarm,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isPop ? ParentPalette.accentBorder : ParentPalette.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTermBadges(row),
                const SizedBox(height: 10),
                const Text(
                  'Gambaran Umum',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ParentPalette.primary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  overview,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: ParentPalette.textPrimary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, thickness: 1, color: ParentPalette.divider),
                const SizedBox(height: 10),
                const Text(
                  'Hal yang Perlu Dipahami',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ParentPalette.primary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  keyNote,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: ParentPalette.textSecondary,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  final String label;

  const _TableHeaderCell({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Text(
        label,
        softWrap: true,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: ParentPalette.primary,
          height: 1.35,
        ),
      ),
    );
  }
}

class _ComparisonTermPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;

  const _ComparisonTermPill({
    required this.label,
    required this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.22), width: 0.9),
      ),
      child: Text(
        label,
        softWrap: false,
        style: TextStyle(
          color: color,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
      ),
    );
  }
}

class _SpectrumBar extends StatelessWidget {
  final Map<String, dynamic> spectrum;

  const _SpectrumBar({required this.spectrum});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Gradient continuous spectrum line (Introvert <-> Ambivert <-> Ekstrovert)
        Container(
          height: 18,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0D9488),
                Color(0xFF2563EB),
                Color(0xFFEA580C),
              ],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _dot(),
              _dot(),
              _dot(),
            ],
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (ctx, c) {
            final narrow = c.maxWidth < 520;
            final blocks = [
              _SpectrumLabel(
                title: spectrum['left_label']?.toString() ?? 'Introvert',
                caption: spectrum['left_caption']?.toString() ?? '',
                color: const Color(0xFF0D9488),
                align: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.start,
              ),
              _SpectrumLabel(
                title: spectrum['center_label']?.toString() ?? 'Campuran / Ambivert',
                caption: spectrum['center_caption']?.toString() ?? '',
                color: const Color(0xFF2563EB),
                align: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              ),
              _SpectrumLabel(
                title: spectrum['right_label']?.toString() ?? 'Ekstrovert',
                caption: spectrum['right_caption']?.toString() ?? '',
                color: const Color(0xFFEA580C),
                align: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              ),
            ];
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  blocks[0],
                  const SizedBox(height: 8),
                  blocks[1],
                  const SizedBox(height: 8),
                  blocks[2],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: blocks[0]),
                const SizedBox(width: 10),
                Expanded(child: blocks[1]),
                const SizedBox(width: 10),
                Expanded(child: blocks[2]),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _dot() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: MajorFitColors.navy.withValues(alpha: 0.3), width: 1.5),
      ),
    );
  }
}

class _SpectrumLabel extends StatelessWidget {
  final String title;
  final String caption;
  final Color color;
  final CrossAxisAlignment align;

  const _SpectrumLabel({
    required this.title,
    required this.caption,
    required this.color,
    required this.align,
  });

  @override
  Widget build(BuildContext context) {
    final textAlign = align == CrossAxisAlignment.center
        ? TextAlign.center
        : (align == CrossAxisAlignment.end ? TextAlign.right : TextAlign.left);
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(title, textAlign: textAlign, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: color)),
        const SizedBox(height: 2),
        Text(caption, textAlign: textAlign, style: const TextStyle(fontSize: 11.6, color: MajorFitColors.textSecondary, height: 1.35)),
      ],
    );
  }
}

class _EducationTermCard extends StatelessWidget {
  final Map<String, dynamic> material;
  final bool highlighted;
  final VoidCallback onTap;

  const _EducationTermCard({
    required this.material,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = personalityTermColor(material['term_key']?.toString(), material['section_type']?.toString());
    final isPopularOnly = material['is_popular_term_only'] == true;
    final guidancePreview = _toStrList(material['parent_guidance']);
    final mythsPreview = _toStrList(material['common_misunderstandings']);

    return Container(
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? color : (isPopularOnly ? MajorFitColors.amberBorder : MajorFitColors.border),
          width: highlighted ? 1.8 : 1.0,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (material['term_key'] != null)
                          StatusBadge(
                            label: material['term_key'] == 'situational'
                                ? 'Kontekstual'
                                : material['term_key'].toString().toUpperCase(),
                            color: color,
                          ),
                        if (isPopularOnly)
                          const StatusBadge(
                            label: 'Istilah Populer • Bukan Hasil Asesmen',
                            color: MajorFitColors.accentDark,
                            icon: Icons.info_outline_rounded,
                          ),
                        if (highlighted)
                          StatusBadge(label: 'Terkait Gambaran Anak', color: color, icon: Icons.bookmark_rounded),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      material['title']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.2, color: MajorFitColors.navy),
                    ),
                    if ((material['subtitle']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        material['subtitle'].toString(),
                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      material['summary']?.toString() ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, height: 1.48, color: MajorFitColors.textPrimary),
                    ),
                    if (isPopularOnly && (material['popular_term_notice']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: MajorFitColors.amberSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: MajorFitColors.amberBorder),
                        ),
                        child: Text(
                          material['popular_term_notice'].toString(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: MajorFitColors.amberDeep, height: 1.38),
                        ),
                      ),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      const Divider(height: 1),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              '${guidancePreview.length} saran pendampingan${mythsPreview.isNotEmpty ? ' • ${mythsPreview.length} hal penting' : ''}',
                              style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Baca Lengkap',
                                  style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: color),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 14, color: color),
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
        ),
      ),
    );
  }
}

class _PersonalityEducationDetailDialog extends StatelessWidget {
  final Map<String, dynamic> material;

  const _PersonalityEducationDetailDialog({required this.material});

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    final compact = screenW < 540;
    final color = personalityTermColor(material['term_key']?.toString(), material['section_type']?.toString());
    final isPopularOnly = material['is_popular_term_only'] == true;

    final paragraphs = _toStrList(material['body_paragraphs']);
    final chars = _toStrList(material['characteristics']);
    final examples = _toStrList(material['child_behavior_examples']);
    final myths = _toStrList(material['common_misunderstandings']);
    final potentials = _toStrList(material['positive_potentials']);
    final needs = _toStrList(material['comfort_needs']);
    final guidance = _toStrList(material['parent_guidance']);
    final activities = _toStrList(material['suggested_activities']);

    return Dialog(
      backgroundColor: MajorFitColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: EdgeInsets.symmetric(horizontal: compact ? 12 : 28, vertical: compact ? 16 : 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 720, maxHeight: screenH * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(compact ? 16 : 24, 18, 12, 16),
              decoration: BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.3), width: 1.5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge(label: 'Materi Edukasi Orang Tua', color: color),
                            if (isPopularOnly)
                              const StatusBadge(
                                label: 'Istilah Populer • Bukan Kategori Baku',
                                color: MajorFitColors.accentDark,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          material['title']?.toString() ?? '',
                          style: TextStyle(fontSize: compact ? 18 : 20, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                        ),
                        if ((material['subtitle']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(material['subtitle'].toString(), style: const TextStyle(fontSize: 12.8, color: MajorFitColors.textSecondary)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(compact ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isPopularOnly && (material['popular_term_notice']?.toString() ?? '').isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: MajorFitColors.amberSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.amberBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: MajorFitColors.amberPrimary, size: 20),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                material['popular_term_notice'].toString(),
                                style: const TextStyle(fontSize: 13, height: 1.48, color: MajorFitColors.amberDeep, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      material['summary']?.toString() ?? '',
                      style: const TextStyle(fontSize: 14, height: 1.55, fontWeight: FontWeight.w600, color: MajorFitColors.textPrimary),
                    ),
                    for (final p in paragraphs) ...[
                      const SizedBox(height: 10),
                      Text(p, style: const TextStyle(fontSize: 13.5, height: 1.55, color: MajorFitColors.textPrimary)),
                    ],
                    if (chars.isNotEmpty) _bulletSection('Karakteristik yang Mungkin Terlihat', chars, Icons.check_circle_outline_rounded, color),
                    if (examples.isNotEmpty) _bulletSection('Contoh Perilaku Anak Sehari-hari', examples, Icons.child_care_rounded, MajorFitColors.blue),
                    if (myths.isNotEmpty) _bulletSection('Hal yang Perlu Dipahami / Sering Disalahpahami', myths, Icons.info_outline_rounded, MajorFitColors.accentDark),
                    if (potentials.isNotEmpty) _bulletSection('Potensi Positif yang Mungkin Terlihat', potentials, Icons.auto_awesome_outlined, MajorFitColors.violet),
                    if (needs.isNotEmpty) _bulletSection('Kebutuhan & Kenyamanan Anak', needs, Icons.favorite_outline_rounded, MajorFitColors.teal),
                    if (guidance.isNotEmpty) _bulletSection('Cara Orang Tua Memberikan Pendampingan', guidance, Icons.family_restroom_rounded, MajorFitColors.success),
                    if (activities.isNotEmpty) _bulletSection('Contoh Kegiatan Bersama Anak', activities, Icons.home_work_outlined, MajorFitColors.navy),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24, vertical: 12),
              decoration: const BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                border: Border(top: BorderSide(color: MajorFitColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup Materi')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bulletSection(String title, List<String> items, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: MajorFitColors.navy))),
            ],
          ),
          const SizedBox(height: 7),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 5, left: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                    Expanded(child: Text(item, style: const TextStyle(fontSize: 13.2, height: 1.45, color: MajorFitColors.textPrimary))),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
