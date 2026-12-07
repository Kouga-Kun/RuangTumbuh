import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../widgets/child_helpers.dart';

class ChildCareersPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildCareersPage({super.key, required this.childId});

  @override
  ConsumerState<ChildCareersPage> createState() => _ChildCareersPageState();
}

class _ChildCareersPageState extends ConsumerState<ChildCareersPage> {
  List<Map<String, dynamic>> _careers = [];
  List<Map<String, dynamic>> _interestCats = [];
  String _search = '';
  int? _selectedCatId;
  bool _showAllGrades = false;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  int _loadSeq = 0;
  final Set<int> _togglingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChildCareersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _page = 1;
      _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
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
        '/children/${widget.childId}/careers',
        queryParameters: {
          'page': _page,
          'per_page': 12,
          if (_search.isNotEmpty) 'search': _search,
          if (_selectedCatId != null) 'interest_category_id': _selectedCatId,
          if (_showAllGrades) 'show_all': 1,
        },
      );
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _interestCats = (filters['interest_categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _careers.length);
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

  Future<void> _toggleFavorite(Map<String, dynamic> career) async {
    final id = asInt(career['id']);
    if (_togglingIds.contains(id)) return;
    _togglingIds.add(id);
    try {
      final res = await ref.read(apiClientProvider).post('/children/${widget.childId}/favorite-careers/$id');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final isFav = data['is_favorited'] == true;
      final newBadges = (data['new_achievements'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      if (!mounted) return;
      setState(() {
        career['is_favorited'] = isFav;
      });
      await ref.read(authProvider.notifier).refreshUser();
      if (!mounted) return;
      final msg = res['message']?.toString() ?? 'Berhasil diperbarui!';
      final badgeMsg = newBadges.isNotEmpty ? ' 🎉 Lencana terbuka: ${newBadges.first['title']}!' : '';
      showAppSnack(context, '$msg$badgeMsg');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      _togglingIds.remove(id);
    }
  }

  void _openCareerDetail(Map<String, dynamic> career, bool isLower) {
    final title = career['title']?.toString() ?? '';
    final desc = career['description']?.toString() ?? '';
    final facts = (career['fun_facts'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final daily = (career['daily_activities'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final narration = '$title. $desc ${facts.isNotEmpty ? "Fakta seru: ${facts.first}" : ""}';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFFFEDD5), borderRadius: BorderRadius.circular(14)),
              child: Icon(illustrationIcon(career['illustration_key']?.toString()), color: const Color(0xFFEA580C), size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: isLower ? 21 : 18, fontWeight: FontWeight.w900)),
                  Text(career['category']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AudioNarrationButton(text: narration, label: 'Dengarkan Cerita Profesi', large: isLower, color: const Color(0xFFEA580C)),
                const SizedBox(height: 14),
                Text(desc, style: TextStyle(fontSize: isLower ? 16 : 14.5, height: 1.5)),
                if (daily.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Kegiatan Seru Sehari-hari:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  const SizedBox(height: 8),
                  ...daily.map((d) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(d, style: TextStyle(fontSize: isLower ? 15 : 13.5))),
                          ],
                        ),
                      )),
                ],
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Tahukah Kamu? (Fakta Seru!):', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  const SizedBox(height: 8),
                  ...facts.map((f) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MajorFitColors.amberSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.amberBorder),
                        ),
                        child: Text('✨ $f', style: TextStyle(fontSize: isLower ? 15 : 13.5)),
                      )),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _toggleFavorite(career);
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            icon: Icon(career['is_favorited'] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 18),
            label: Text(career['is_favorited'] == true ? 'Sudah di Favoritku' : 'Simpan Cita-Citaku!'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    final isLower = child?.isLowerGrade ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFDBA74), width: 1.6),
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
                        Text(
                          'Ada $_total profesi seru yang bisa kamu kenal! Klik hati untuk menyimpan cita-citamu.',
                          style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary),
                        ),
                      ],
                    ),
                    FilterChip(
                      label: Text(_showAllGrades ? 'Semua Jenjang SD (108)' : 'Sesuai Kelasku'),
                      selected: _showAllGrades,
                      onSelected: (v) {
                        setState(() {
                          _showAllGrades = v;
                          _page = 1;
                        });
                        _load();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari cita-cita (misal: dokter, astronot, guru, arsitek)...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () {
                      if (mounted) {
                        _page = 1;
                        _load();
                      }
                    });
                  },
                ),
                if (_interestCats.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua Minat'),
                        selected: _selectedCatId == null,
                        onSelected: (_) {
                          setState(() {
                            _selectedCatId = null;
                            _page = 1;
                          });
                          _load();
                        },
                      ),
                      ..._interestCats.map((cat) {
                        final id = asInt(cat['id']);
                        return ChoiceChip(
                          label: Text(cat['kid_label']?.toString() ?? cat['name']?.toString() ?? ''),
                          selected: _selectedCatId == id,
                          onSelected: (_) {
                            setState(() {
                              _selectedCatId = id;
                              _page = 1;
                            });
                            _load();
                          },
                        );
                      }),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const LoadingView(message: 'Membuka katalog profesi masa depan...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_careers.isEmpty)
            const EmptyStateView(
              icon: Icons.rocket_launch_outlined,
              title: 'Profesi Tidak Ditemukan',
              description: 'Coba kata kunci lain atau aktifkan semua jenjang SD.',
            )
          else ...[
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: _careers.map((car) {
                    final fav = car['is_favorited'] == true;
                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: EdgeInsets.all(isLower ? 20 : 16),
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
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEDD5),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(illustrationIcon(car['illustration_key']?.toString()), color: const Color(0xFFEA580C), size: isLower ? 28 : 22),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: fav ? 'Hapus dari cita-citaku' : 'Simpan cita-citaku',
                                  onPressed: () => _toggleFavorite(car),
                                  icon: Icon(
                                    fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    color: fav ? const Color(0xFFE11D48) : MajorFitColors.textMuted,
                                    size: isLower ? 28 : 24,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              car['title']?.toString() ?? '',
                              style: TextStyle(fontSize: isLower ? 18 : 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge.neutral(car['category']?.toString() ?? ''),
                            const SizedBox(height: 8),
                            Text(
                              car['description']?.toString() ?? '',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: isLower ? 14.5 : 13, color: MajorFitColors.textSecondary, height: 1.4),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _openCareerDetail(car, isLower),
                                icon: const Icon(Icons.auto_stories_rounded, size: 17),
                                label: Text(isLower ? 'Kenalan Yuk!' : 'Lihat Fakta Seru'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text('Halaman $_page dari $_lastPage (Total $_total profesi)', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () {
                                setState(() => _page--);
                                _load();
                              }
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      FilledButton(
                        onPressed: _page < _lastPage
                            ? () {
                                setState(() => _page++);
                                _load();
                              }
                            : null,
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
