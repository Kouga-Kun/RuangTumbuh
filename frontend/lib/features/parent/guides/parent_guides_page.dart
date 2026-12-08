import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import 'widgets/parent_guide_article_dialog.dart';
import 'widgets/parent_guide_card.dart';

class _CategoryOption {
  final int id;
  final String code;
  final String name;

  const _CategoryOption({
    required this.id,
    required this.code,
    required this.name,
  });
}

class ParentGuidesPage extends ConsumerStatefulWidget {
  const ParentGuidesPage({super.key});

  @override
  ConsumerState<ParentGuidesPage> createState() => _ParentGuidesPageState();
}

class _ParentGuidesPageState extends ConsumerState<ParentGuidesPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _guides = [];
  List<_CategoryOption> _availableCategories = [];
  int? _totalPublishedCount;

  String _gradeBand = 'all';
  int? _selectedCategoryId;
  String _search = '';
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  int _loadSeq = 0;

  bool get _hasActiveFilters =>
      _gradeBand != 'all' || _selectedCategoryId != null || _search.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/parent/guides',
        queryParameters: {
          if (_gradeBand != 'all') 'grade_band': _gradeBand,
          if (_selectedCategoryId != null) 'interest_category_id': _selectedCategoryId,
          if (_search.isNotEmpty) 'search': _search,
        },
      );
      final list = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _guides = list;
        if (!_hasActiveFilters) {
          _totalPublishedCount = list.length;
          _extractCategoriesFromGuides(list);
        } else if (_availableCategories.isEmpty) {
          _extractCategoriesFromGuides(list);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _extractCategoriesFromGuides(List<Map<String, dynamic>> guides) {
    final map = <int, _CategoryOption>{};
    for (final g in guides) {
      final cat = g['interest_category'];
      if (cat is Map<String, dynamic>) {
        final id = asInt(cat['id'], -1);
        final name = cat['name']?.toString().trim() ?? '';
        if (id > 0 && name.isNotEmpty) {
          map[id] = _CategoryOption(
            id: id,
            code: cat['code']?.toString() ?? '',
            name: name,
          );
        }
      }
    }
    final sorted = map.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    _availableCategories = sorted;
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchCtrl.clear();
    setState(() {
      _search = '';
      _gradeBand = 'all';
      _selectedCategoryId = null;
    });
    _load();
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    setState(() => _search = trimmed);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), _load);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPad = width >= 960 ? 28.0 : 18.0;

    return RefreshIndicator(
      onRefresh: _load,
      color: MajorFitColors.navy,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Editorial Page Header
            _ParentGuideHeader(
              totalAvailable: _totalPublishedCount,
              shownCount: _loading ? null : _guides.length,
              hasActiveFilters: _hasActiveFilters,
            ),
            const SizedBox(height: 20),

            // 2. Integrated Search & Filter Bar
            _ParentGuideFilters(
              searchController: _searchCtrl,
              searchValue: _search,
              gradeBand: _gradeBand,
              selectedCategoryId: _selectedCategoryId,
              categories: _availableCategories,
              hasActiveFilters: _hasActiveFilters,
              onSearchChanged: _onSearchChanged,
              onClearSearch: () {
                _searchCtrl.clear();
                _onSearchChanged('');
              },
              onGradeBandChanged: (band) {
                setState(() => _gradeBand = band);
                _load();
              },
              onCategoryChanged: (catId) {
                setState(() => _selectedCategoryId = catId);
                _load();
              },
              onReset: _resetFilters,
            ),
            const SizedBox(height: 24),

            // 3. Content Area (Loading Skeleton / Error / Empty / Editorial Grid)
            if (_loading && _guides.isEmpty)
              _buildSkeletonGrid()
            else if (_error != null && _guides.isEmpty)
              ErrorStateView(message: _error!, onRetry: _load)
            else if (_guides.isEmpty)
              _buildEmptyState()
            else ...[
              InlineRefreshBar(
                isRefreshing: _loading,
                label: 'Memperbarui daftar panduan...',
              ),
              AnimatedOpacity(
                opacity: _loading ? 0.68 : 1.0,
                duration: const Duration(milliseconds: 160),
                child: _buildEditorialGrid(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonGrid() {
    return DelayedSkeletonView(
      tone: SkeletonTone.parent,
      semanticLabel: 'Memuat daftar panduan orang tua...',
      minPlaceholderHeight: 340,
      skeleton: LayoutBuilder(
        builder: (ctx, c) {
          final cols = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
          final count = cols == 3 ? 6 : (cols == 2 ? 4 : 3);
          return _buildRows(
            cols: cols,
            itemCount: count,
            itemBuilder: (_) => const ParentGuideSkeletonCard(),
          );
        },
      ),
    );
  }

  Widget _buildEditorialGrid() {
    return LayoutBuilder(
      builder: (ctx, c) {
        final cols = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
        return _buildRows(
          cols: cols,
          itemCount: _guides.length,
          itemBuilder: (index) {
            final guide = _guides[index];
            return ParentGuideCard(
              guide: guide,
              stretchHeight: cols > 1,
              onTap: () => showParentGuideArticleDialog(
                context: context,
                initialGuide: guide,
              ),
            );
          },
        );
      },
    );
  }

  /// Renders equal-height responsive rows (3 desktop / 2 tablet / 1 mobile)
  /// so cards within every row share the exact same height and aligned footers.
  Widget _buildRows({
    required int cols,
    required int itemCount,
    required Widget Function(int index) itemBuilder,
  }) {
    const gap = 20.0;
    final rowCount = (itemCount / cols).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int r = 0; r < rowCount; r++) ...[
          if (r > 0) const SizedBox(height: gap),
          if (cols == 1)
            itemBuilder(r)
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int col = 0; col < cols; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    Expanded(
                      child: (r * cols + col) < itemCount
                          ? itemBuilder(r * cols + col)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.symmetric(vertical: 24),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        decoration: BoxDecoration(
          color: MajorFitColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MajorFitColors.border),
          boxShadow: MajorFitTheme.subtleShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MajorFitColors.blueLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.menu_book_outlined, color: MajorFitColors.navy, size: 30),
            ),
            const SizedBox(height: 16),
            const Text(
              'Panduan belum ditemukan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: MajorFitColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Silakan coba kata kunci atau kategori yang berbeda.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: MajorFitColors.textSecondary,
              ),
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Reset Filter'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ParentGuideHeader extends StatelessWidget {
  final int? totalAvailable;
  final int? shownCount;
  final bool hasActiveFilters;

  const _ParentGuideHeader({
    required this.totalAvailable,
    required this.shownCount,
    required this.hasActiveFilters,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isCompact = width < 640;

    String? countText;
    if (totalAvailable != null) {
      if (hasActiveFilters && shownCount != null) {
        countText = 'Menampilkan $shownCount dari $totalAvailable panduan';
      } else {
        countText = '$totalAvailable panduan tersedia';
      }
    } else if (shownCount != null) {
      countText = '$shownCount panduan ditemukan';
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 20 : 28,
        vertical: isCompact ? 20 : 24,
      ),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MajorFitColors.border),
        boxShadow: MajorFitTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: MajorFitColors.teal,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'PUSAT EDUKASI ORANG TUA • RUANGTUMBUH',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: MajorFitColors.tealDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Panduan untuk Mendampingi Tumbuh Kembang Anak',
            style: TextStyle(
              fontSize: isCompact ? 21 : 25,
              fontWeight: FontWeight.w800,
              height: 1.25,
              letterSpacing: -0.4,
              color: MajorFitColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: const Text(
              'Temukan berbagai wawasan dan aktivitas praktis untuk membantu orang tua memahami minat, kemampuan, serta perkembangan anak.',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: MajorFitColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (countText != null)
                _HeaderInfoChip(
                  icon: Icons.article_outlined,
                  label: countText,
                  highlight: true,
                ),
              const _HeaderInfoChip(
                icon: Icons.school_outlined,
                label: 'Disesuaikan untuk jenjang Kelas 1–2, 3–4, dan 5–6 SD',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _HeaderInfoChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: highlight ? MajorFitColors.blueLight : MajorFitColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight ? MajorFitColors.blueSoft : MajorFitColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: highlight ? MajorFitColors.blue : MajorFitColors.navySoft,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: highlight ? MajorFitColors.navy : MajorFitColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentGuideFilters extends StatelessWidget {
  final TextEditingController searchController;
  final String searchValue;
  final String gradeBand;
  final int? selectedCategoryId;
  final List<_CategoryOption> categories;
  final bool hasActiveFilters;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onGradeBandChanged;
  final ValueChanged<int?> onCategoryChanged;
  final VoidCallback onReset;

  const _ParentGuideFilters({
    required this.searchController,
    required this.searchValue,
    required this.gradeBand,
    required this.selectedCategoryId,
    required this.categories,
    required this.hasActiveFilters,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onGradeBandChanged,
    required this.onCategoryChanged,
    required this.onReset,
  });

  static const _gradeBands = [
    ('all', 'Semua Jenjang'),
    ('1-2', 'Kelas 1–2 SD'),
    ('3-4', 'Kelas 3–4 SD'),
    ('5-6', 'Kelas 5–6 SD'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (ctx, c) {
              final isStacked = c.maxWidth < 700;
              final searchField = TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Cari judul atau topik panduan...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: MajorFitColors.textMuted),
                  suffixIcon: searchValue.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: onClearSearch,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  fillColor: MajorFitColors.background,
                ),
                onChanged: onSearchChanged,
              );

              final categoryDropdown = categories.isEmpty
                  ? null
                  : DropdownButtonFormField<int?>(
                      initialValue: categories.any((e) => e.id == selectedCategoryId) ? selectedCategoryId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Panduan',
                        prefixIcon: Icon(Icons.category_outlined, size: 19, color: MajorFitColors.textMuted),
                        fillColor: MajorFitColors.background,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Kategori', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        ...categories.map(
                          (cat) => DropdownMenuItem<int?>(
                            value: cat.id,
                            child: Text(cat.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: onCategoryChanged,
                    );

              if (isStacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    if (categoryDropdown != null) ...[
                      const SizedBox(height: 12),
                      categoryDropdown,
                    ],
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: searchField),
                  if (categoryDropdown != null) ...[
                    const SizedBox(width: 14),
                    Expanded(flex: 4, child: categoryDropdown),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              // Clean Segmented Grade-Band Filter Bar
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: MajorFitColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: _gradeBands.map((b) {
                    final selected = gradeBand == b.$1;
                    return Material(
                      color: selected ? MajorFitColors.navy : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(9),
                        onTap: () => onGradeBandChanged(b.$1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                          child: Text(
                            b.$2,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                              color: selected ? Colors.white : MajorFitColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (hasActiveFilters)
                TextButton.icon(
                  onPressed: onReset,
                  style: TextButton.styleFrom(
                    foregroundColor: MajorFitColors.navy,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
                  label: const Text('Reset Filter', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
