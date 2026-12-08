import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../widgets/child_helpers.dart';
import 'widgets/career_detail_dialog.dart';

enum _CareerTab { recommendations, catalog, favorites }

class ChildCareersPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildCareersPage({super.key, required this.childId});

  @override
  ConsumerState<ChildCareersPage> createState() => _ChildCareersPageState();
}

class _ChildCareersPageState extends ConsumerState<ChildCareersPage> {
  _CareerTab _activeTab = _CareerTab.recommendations;

  // Recommendations state
  Map<String, dynamic>? _recPayload;
  bool _recLoading = true;
  String? _recError;
  int _recSeed = 0;

  // Full 200-career catalog state
  List<Map<String, dynamic>> _careers = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _domains = [];
  String _search = '';
  String? _selectedCategory;
  String? _selectedDomainCode;
  String _sort = 'alphabetical';
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  int _totalActiveCatalog = 0;
  int _favoritesCount = 0;
  int _exploredCount = 0;
  bool _loading = true;
  String? _error;

  // Favorites tab state
  List<Map<String, dynamic>> _favorites = [];
  bool _favLoading = false;
  bool _hasLoadedFavs = false;
  String? _favError;

  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _loadSeq = 0;
  int _recSeq = 0;
  int _favSeq = 0;
  final Set<int> _togglingIds = {};

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void didUpdateWidget(covariant ChildCareersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _recPayload = null;
      _careers = [];
      _favorites = [];
      _hasLoadedFavs = false;
      _page = 1;
      _recSeed = 0;
      _selectedCategory = null;
      _selectedDomainCode = null;
      _search = '';
      _searchCtrl.clear();
      _loadInitial();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    await Future.wait([
      _loadRecommendations(),
      _loadCatalog(),
      _loadFavorites(),
    ]);
  }

  Future<void> _loadRecommendations() async {
    final seq = ++_recSeq;
    setState(() {
      _recLoading = true;
      _recError = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/careers/recommendations',
        queryParameters: {'limit': 9, 'seed': _recSeed},
      );
      if (!mounted || seq != _recSeq) return;
      setState(() {
        _recPayload = res['data'] as Map<String, dynamic>?;
        _recLoading = false;
      });
    } catch (e) {
      if (!mounted || seq != _recSeq) return;
      setState(() {
        _recError = e.toString();
        _recLoading = false;
      });
    }
  }

  Future<void> _loadCatalog() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/careers',
        queryParameters: {
          'page': _page,
          'per_page': 12,
          'sort': _sort,
          if (_search.isNotEmpty) 'search': _search,
          'category': ?_selectedCategory,
          'domain_code': ?_selectedDomainCode,
        },
      );
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      final stats = res['catalog_stats'] as Map<String, dynamic>? ?? {};
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _categories = (filters['categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _domains = (filters['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _careers.length);
        _totalActiveCatalog = asInt(stats['total_active_catalog'], _total);
        _favoritesCount = asInt(stats['favorites_count'], _favoritesCount);
        _exploredCount = asInt(stats['explored_count'], _exploredCount);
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

  Future<void> _loadFavorites() async {
    final seq = ++_favSeq;
    setState(() {
      _favLoading = true;
      _favError = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/careers/favorites');
      if (!mounted || seq != _favSeq) return;
      final list = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      setState(() {
        _favorites = list;
        _favoritesCount = list.length;
        _hasLoadedFavs = true;
        _favLoading = false;
      });
    } catch (e) {
      if (!mounted || seq != _favSeq) return;
      setState(() {
        _favError = e.toString();
        _favLoading = false;
      });
    }
  }

  Future<bool?> _toggleFavorite(Map<String, dynamic> career) async {
    final id = asInt(career['id']);
    if (_togglingIds.contains(id)) return null;
    _togglingIds.add(id);
    try {
      final res = await ref.read(apiClientProvider).post('/children/${widget.childId}/favorite-careers/$id');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final isFav = data['is_favorited'] == true;
      final newBadges = (data['new_achievements'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      if (!mounted) return isFav;

      setState(() {
        for (final c in _careers) {
          if (asInt(c['id']) == id) c['is_favorited'] = isFav;
        }
        final recItems = (_recPayload?['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        for (final r in recItems) {
          if (asInt(r['id']) == id) r['is_favorited'] = isFav;
        }
        if (isFav) {
          if (!_favorites.any((f) => asInt(f['id']) == id)) {
            _favorites.insert(0, {...career, 'is_favorited': true});
          }
        } else {
          _favorites.removeWhere((f) => asInt(f['id']) == id);
        }
        _favoritesCount = _favorites.length;
      });

      await ref.read(authProvider.notifier).refreshUser();
      if (!mounted) return isFav;
      final msg = res['message']?.toString() ?? 'Berhasil diperbarui!';
      final badgeMsg = newBadges.isNotEmpty ? ' 🎉 Lencana terbuka: ${newBadges.first['title']}!' : '';
      showAppSnack(context, '$msg$badgeMsg');
      return isFav;
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
      return null;
    } finally {
      _togglingIds.remove(id);
    }
  }

  void _openDetail(Map<String, dynamic> career, bool isLower) {
    final id = asInt(career['id']);
    showDialog<void>(
      context: context,
      builder: (_) => CareerDetailDialog(
        childId: widget.childId,
        initialCareer: career,
        isLowerGrade: isLower,
        onToggleFavorite: _toggleFavorite,
        onExplored: () {
          if (!mounted) return;
          setState(() {
            bool wasViewed = asInt(career['view_count']) > 0;
            for (final c in _careers) {
              if (asInt(c['id']) == id) {
                wasViewed = wasViewed || asInt(c['view_count']) > 0;
                c['view_count'] = asInt(c['view_count']) + 1;
              }
            }
            if (!wasViewed) _exploredCount++;
          });
        },
      ),
    );
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _search = '';
      _selectedCategory = null;
      _selectedDomainCode = null;
      _sort = 'alphabetical';
      _page = 1;
    });
    _loadCatalog();
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    final isLower = child?.isLowerGrade ?? false;
    final gradeText = child != null ? 'Kelas ${child.gradeLevel} SD' : 'SD Kelas 1–6';
    final catalogTotalLabel = _totalActiveCatalog > 0 ? _totalActiveCatalog : _total;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card (preserving existing MajorFit orange-accent style)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFDBA74), width: 1.6),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jelajahi Cita-citaku 🚀',
                          style: TextStyle(fontSize: isLower ? 26 : 22, fontWeight: FontWeight.w900, color: const Color(0xFFEA580C)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Kenali $catalogTotalLabel profesi seru dengan penjelasan khusus $gradeText!',
                          style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusBadge.warning('$catalogTotalLabel Profesi'),
                        StatusBadge.info('$_exploredCount Pernah Dilihat'),
                        StatusBadge(label: '$_favoritesCount Favorit', color: const Color(0xFFE11D48)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 3 Main Section Tabs
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _tabPill(
                      tab: _CareerTab.recommendations,
                      icon: Icons.auto_awesome_rounded,
                      label: 'Rekomendasi Untukku',
                    ),
                    _tabPill(
                      tab: _CareerTab.catalog,
                      icon: Icons.grid_view_rounded,
                      label: 'Jelajahi Semua Profesi ($catalogTotalLabel)',
                    ),
                    _tabPill(
                      tab: _CareerTab.favorites,
                      icon: Icons.favorite_rounded,
                      label: 'Profesi Favoritku ($_favoritesCount)',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (_activeTab == _CareerTab.recommendations)
            _buildRecommendationsTab(isLower)
          else if (_activeTab == _CareerTab.catalog)
            _buildCatalogTab(isLower)
          else
            _buildFavoritesTab(isLower),
        ],
      ),
    );
  }

  Widget _tabPill({required _CareerTab tab, required IconData icon, required String label}) {
    final selected = _activeTab == tab;
    return Material(
      color: selected ? const Color(0xFFEA580C) : const Color(0xFFFFF7ED),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() => _activeTab = tab);
          if (tab == _CareerTab.favorites) {
            _loadFavorites();
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? const Color(0xFFEA580C) : const Color(0xFFFDBA74)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: selected ? Colors.white : const Color(0xFFEA580C)),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : const Color(0xFF9A3412),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== TAB 1: REKOMENDASI UNTUKKU ====================
  Widget _buildRecommendationsTab(bool isLower) {
    if (_recLoading && _recPayload == null) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan rekomendasi profesi seru untukmu...',
        minPlaceholderHeight: 360,
        skeleton: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SkeletonCard(
              padding: EdgeInsets.all(16),
              borderRadius: 16,
              tone: SkeletonTone.child,
              tintColor: MajorFitColors.blue,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 220, height: 17, borderRadius: 6, tone: SkeletonTone.child),
                  SizedBox(height: 8),
                  SkeletonText(lines: 2, lineHeight: 12, tone: SkeletonTone.child),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ChildCareerGridSkeleton(itemCount: 6, showReasonBox: true, isLowerGrade: isLower),
          ],
        ),
      );
    }
    if (_recError != null && _recPayload == null) {
      return ErrorStateView(message: _recError!, onRetry: _loadRecommendations);
    }

    final payload = _recPayload ?? const {};
    final isPersonalized = payload['is_personalized'] == true;
    final headline = payload['headline']?.toString() ?? 'Rekomendasi Untukku';
    final notice = payload['notice']?.toString() ?? '';
    final disclaimer = payload['disclaimer']?.toString() ?? '';
    final topDomains = (payload['top_interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final items = (payload['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isPersonalized ? const Color(0xFFEFF6FF) : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isPersonalized ? const Color(0xFF93C5FD) : const Color(0xFFFCD34D),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPersonalized ? Icons.auto_awesome_rounded : Icons.explore_rounded,
                        color: isPersonalized ? const Color(0xFF2563EB) : const Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          headline,
                          style: TextStyle(
                            fontSize: isLower ? 17 : 15.5,
                            fontWeight: FontWeight.w800,
                            color: isPersonalized ? const Color(0xFF1E3A8A) : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _recSeed++);
                      _loadRecommendations();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Lihat Variasi Lain'),
                  ),
                ],
              ),
              if (notice.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(notice, style: TextStyle(fontSize: isLower ? 14 : 13, height: 1.45, color: MajorFitColors.textSecondary)),
              ],
              if (!isPersonalized) ...[
                const SizedBox(height: 8),
                StatusBadge.warning('Mode Eksplorasi Awal • Belum Sepenuhnya Personal'),
              ] else if (topDomains.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Ketertarikan menonjol:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MajorFitColors.textSecondary)),
                    ...topDomains.map((d) {
                      final col = parseHexColor(d['color_hex']?.toString());
                      return StatusBadge(label: d['kid_label']?.toString() ?? d['short_name']?.toString() ?? '', color: col);
                    }),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_recLoading)
          const InlineRefreshBar(
            isRefreshing: true,
            label: 'Menyiapkan variasi rekomendasi...',
            color: Color(0xFF2563EB),
          ),
        if (items.isEmpty)
          const EmptyStateView(
            icon: Icons.rocket_launch_outlined,
            title: 'Belum Ada Rekomendasi',
            description: 'Coba buka tab Jelajahi Semua Profesi untuk mengenal 200 profesi menarik!',
          )
        else
          _buildCareerGrid(items, isLower: isLower, showRecommendationReason: true),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.tonalIcon(
            onPressed: () => setState(() => _activeTab = _CareerTab.catalog),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: Text('Jelajahi Semua ${_totalActiveCatalog > 0 ? _totalActiveCatalog : 200} Profesi'),
          ),
        ),
        if (disclaimer.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Text(
              'ℹ️ $disclaimer',
              style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted, height: 1.45),
            ),
          ),
        ],
      ],
    );
  }

  // ==================== TAB 2: JELAJAHI SEMUA PROFESI ====================
  Widget _buildCatalogTab(bool isLower) {
    final hasFilter = _search.isNotEmpty || _selectedCategory != null || _selectedDomainCode != null || _sort != 'alphabetical';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MajorFitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (ctx, c) {
                  final wide = c.maxWidth >= 760;
                  final searchField = TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Cari cita-cita (dokter hewan, astronom, koki, pilot, komikus)...',
                      prefixIcon: Icon(Icons.search_rounded),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    onChanged: (v) {
                      _search = v.trim();
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 280), () {
                        if (mounted) {
                          _page = 1;
                          _loadCatalog();
                        }
                      });
                    },
                  );
                  final catDropdown = DropdownButtonFormField<String?>(
                    initialValue: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Profesi',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua Kategori (14)', maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      ..._categories.map((cat) {
                        final name = cat['category']?.toString() ?? '';
                        final cnt = asInt(cat['total']);
                        return DropdownMenuItem<String?>(
                          value: name,
                          child: Text('$name ($cnt)', maxLines: 1, overflow: TextOverflow.ellipsis),
                        );
                      }),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _selectedCategory = v;
                        _page = 1;
                      });
                      _loadCatalog();
                    },
                  );
                  final sortDropdown = DropdownButtonFormField<String>(
                    initialValue: _sort,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Urutkan',
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'alphabetical', child: Text('Nama A–Z', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'alphabetical_desc', child: Text('Nama Z–A', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'category', child: Text('Berdasarkan Kategori', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'popular', child: Text('Paling Difavoritkan', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _sort = v;
                        _page = 1;
                      });
                      _loadCatalog();
                    },
                  );

                  if (wide) {
                    return Row(
                      children: [
                        Expanded(flex: 4, child: searchField),
                        const SizedBox(width: 10),
                        Expanded(flex: 3, child: catDropdown),
                        const SizedBox(width: 10),
                        Expanded(flex: 2, child: sortDropdown),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      catDropdown,
                      const SizedBox(height: 10),
                      sortDropdown,
                    ],
                  );
                },
              ),
              if (_domains.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filter 11 Bidang Minat RuangTumbuh:',
                        style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: MajorFitColors.textMuted),
                      ),
                    ),
                    if (hasFilter)
                      TextButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 15),
                        label: const Text('Reset Filter', style: TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Bidang'),
                      selected: _selectedDomainCode == null,
                      onSelected: (_) {
                        setState(() {
                          _selectedDomainCode = null;
                          _page = 1;
                        });
                        _loadCatalog();
                      },
                    ),
                    ..._domains.map((dom) {
                      final code = dom['code']?.toString() ?? '';
                      final col = parseHexColor(dom['color_hex']?.toString());
                      final selected = _selectedDomainCode == code;
                      return ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: col, radius: 5),
                        label: Text(
                          dom['kid_label']?.toString() ?? dom['short_name']?.toString() ?? code,
                          style: const TextStyle(fontSize: 12),
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _selectedDomainCode = selected ? null : code;
                            _page = 1;
                          });
                          _loadCatalog();
                        },
                      );
                    }),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_loading && _careers.isEmpty)
          DelayedSkeletonView(
            tone: SkeletonTone.child,
            semanticLabel: 'Membuka katalog 200 profesi ramah anak...',
            minPlaceholderHeight: 360,
            skeleton: ChildCareerGridSkeleton(itemCount: 6, isLowerGrade: isLower),
          )
        else if (_error != null && _careers.isEmpty)
          ErrorStateView(message: _error!, onRetry: _loadCatalog)
        else if (_careers.isEmpty)
          Column(
            children: [
              const EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'Profesi Tidak Ditemukan',
                description: 'Coba ubah kata kunci pencarian atau reset filter untuk melihat semua profesi.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Tampilkan Semua Profesi'),
              ),
            ],
          )
        else ...[
          InlineRefreshBar(
            isRefreshing: _loading,
            label: 'Memperbarui daftar profesi...',
            color: const Color(0xFFEA580C),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Menampilkan ${_careers.length} dari $_total profesi (Halaman $_page/$_lastPage)',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: ChildThemeExtension.of(context).canvasTextColor,
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: _loading ? 0.68 : 1.0,
            duration: const Duration(milliseconds: 160),
            child: _buildCareerGrid(_careers, isLower: isLower, showRecommendationReason: false),
          ),
          if (_lastPage > 1) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text('Halaman $_page dari $_lastPage (Total $_total profesi)', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () {
                                setState(() => _page--);
                                _loadCatalog();
                              }
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      FilledButton(
                        onPressed: _page < _lastPage
                            ? () {
                                setState(() => _page++);
                                _loadCatalog();
                              }
                            : null,
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  // ==================== TAB 3: PROFESI FAVORITKU ====================
  Widget _buildFavoritesTab(bool isLower) {
    if (_favLoading && !_hasLoadedFavs && _favorites.isEmpty) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Memuat daftar cita-cita favoritmu...',
        minPlaceholderHeight: 280,
        skeleton: ChildCareerGridSkeleton(itemCount: 3, isLowerGrade: isLower),
      );
    }
    if (_favError != null && _favorites.isEmpty) {
      return ErrorStateView(message: _favError!, onRetry: _loadFavorites);
    }
    if (_favorites.isEmpty) {
      return Column(
        children: [
          const EmptyStateView(
            icon: Icons.favorite_border_rounded,
            title: 'Belum Ada Cita-Cita Favorit',
            description: 'Klik ikon hati pada profesi yang kamu sukai untuk menyimpannya di sini!',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => setState(() => _activeTab = _CareerTab.catalog),
            icon: const Icon(Icons.explore_rounded, size: 18),
            label: const Text('Mulai Jelajahi Profesi'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineRefreshBar(isRefreshing: _favLoading, color: const Color(0xFFE11D48)),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            'Kamu menyimpan ${_favorites.length} cita-cita favorit! Klik kartu untuk melihat aktivitas serunya.',
            style: TextStyle(
              fontSize: isLower ? 15 : 14,
              fontWeight: FontWeight.w700,
              color: ChildThemeExtension.of(context).canvasTextColor,
            ),
          ),
        ),
        _buildCareerGrid(_favorites, isLower: isLower, showRecommendationReason: false),
      ],
    );
  }

  Widget _buildCareerGrid(
    List<Map<String, dynamic>> items, {
    required bool isLower,
    required bool showRecommendationReason,
  }) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final cols = c.maxWidth >= 980 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
        final w = (c.maxWidth - (cols - 1) * 14) / cols;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: items.map((car) => SizedBox(
                width: w,
                child: _buildCareerCard(car, isLower: isLower, showReason: showRecommendationReason),
              )).toList(),
        );
      },
    );
  }

  Widget _buildCareerCard(Map<String, dynamic> car, {required bool isLower, required bool showReason}) {
    final fav = car['is_favorited'] == true;
    final category = car['category']?.toString() ?? '';
    final shortDesc = car['short_description']?.toString() ?? car['description']?.toString() ?? '';
    final reason = car['reason']?.toString() ?? '';
    final tier = car['recommendation_tier']?.toString() ?? '';
    final tierLabel = car['recommendation_tier_label']?.toString() ?? '';
    final domains = (car['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().take(2).toList() ?? [];
    final viewCount = asInt(car['view_count']);
    final (_, fg) = careerCategoryColors(category);

    final tierColor = switch (tier) {
      'high_match' => const Color(0xFF059669),
      'adjacent_bridge' => const Color(0xFF2563EB),
      'fresh_horizon' => const Color(0xFF9333EA),
      _ => const Color(0xFFD97706),
    };

    return Container(
      padding: EdgeInsets.all(isLower ? 18 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: fav ? const Color(0xFFFDA4AF) : MajorFitColors.border,
          width: fav ? 2 : 1.2,
        ),
        boxShadow: MajorFitTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CareerIllustrationBadge(
                illustrationKey: car['illustration_key']?.toString(),
                category: category,
                imageUrl: car['image_url']?.toString(),
                size: isLower ? 50 : 44,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: showReason && tierLabel.isNotEmpty
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: StatusBadge(label: tierLabel, color: tierColor),
                      )
                    : (viewCount > 0
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: StatusBadge.neutral('Dilihat ${viewCount}x'),
                          )
                        : const SizedBox.shrink()),
              ),
              IconButton(
                tooltip: fav ? 'Hapus dari favoritku' : 'Simpan ke favoritku',
                onPressed: () => _toggleFavorite(car),
                icon: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: fav ? const Color(0xFFE11D48) : MajorFitColors.textMuted,
                  size: isLower ? 27 : 24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            car['title']?.toString() ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: isLower ? 17.5 : 15.8, fontWeight: FontWeight.w800, height: 1.25),
          ),
          const SizedBox(height: 6),
          StatusBadge(label: category, color: fg),
          const SizedBox(height: 8),
          Text(
            shortDesc,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: isLower ? 14 : 13, color: MajorFitColors.textSecondary, height: 1.42),
          ),
          if (showReason && reason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tierColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tierColor.withValues(alpha: 0.25)),
              ),
              child: Text(
                '💡 $reason',
                style: TextStyle(fontSize: isLower ? 12.8 : 12, color: MajorFitColors.textPrimary, height: 1.4),
              ),
            ),
          ],
          if (domains.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: domains.map((d) {
                final col = parseHexColor(d['color_hex']?.toString());
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    d['short_name']?.toString() ?? d['code']?.toString() ?? '',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: col),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openDetail(car, isLower),
              icon: const Icon(Icons.auto_stories_rounded, size: 17),
              label: Text(isLower ? 'Kenalan & Coba Yuk!' : 'Lihat Detail & Aktivitas'),
            ),
          ),
        ],
      ),
    );
  }
}
