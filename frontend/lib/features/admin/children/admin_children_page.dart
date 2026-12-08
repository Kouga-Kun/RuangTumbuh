import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminChildrenPage extends ConsumerStatefulWidget {
  const AdminChildrenPage({super.key});

  @override
  ConsumerState<AdminChildrenPage> createState() => _AdminChildrenPageState();
}

class _AdminChildrenPageState extends ConsumerState<AdminChildrenPage> {
  List<Map<String, dynamic>> _children = [];
  String _search = '';
  String? _bandFilter;
  int? _gradeFilter;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  bool _openingDetail = false;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/children', queryParameters: {
        'page': _page,
        'per_page': 15,
        if (_search.isNotEmpty) 'search': _search,
        if (_bandFilter != null) 'grade_band': _bandFilter,
        if (_gradeFilter != null) 'grade_level': _gradeFilter,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _children = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _children.length);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openChildDetail(int id) async {
    if (_openingDetail) return;
    _openingDetail = true;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var loaderOpen = true;
    void closeLoader() {
      if (!loaderOpen) return;
      loaderOpen = false;
      if (rootNavigator.mounted && rootNavigator.canPop()) {
        rootNavigator.pop();
      }
    }

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        title: SkeletonShimmerScope(
          semanticLabel: 'Memuat detail profil anak...',
          child: SkeletonBox(width: 220, height: 18, borderRadius: 6),
        ),
        content: SizedBox(
          width: 560,
          child: DelayedSkeletonView(
            semanticLabel: 'Memuat detail profil anak...',
            minPlaceholderHeight: 240,
            skeleton: AdminDetailDialogSkeleton(sections: 3),
          ),
        ),
      ),
    ).whenComplete(() => loaderOpen = false);
    try {
      final res = await ref.read(apiClientProvider).get('/admin/children/$id');
      closeLoader();
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final ch = data['child'] as Map<String, dynamic>? ?? {};
      final results = (data['results'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final parent = ch['parent'] as Map<String, dynamic>?;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              ChildAvatarBadge(avatarCode: ch['avatar_code']?.toString(), size: 40),
              const SizedBox(width: 10),
              Expanded(child: Text('${ch['nickname']} (Kelas ${ch['grade_level']} SD)')),
            ],
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sekolah: ${ch['school_name'] ?? '-'} • Jenjang: ${gradeBandLabel(ch['grade_band']?.toString())}'),
                  Text('Orang Tua: ${parent?['name'] ?? '-'} (${parent?['email'] ?? '-'})'),
                  Text('Bintang: ${asInt(ch['total_stars'])} ⭐ • Lencana: ${asInt(ch['achievements_count'])} • Cita-Cita Favorit: ${asInt(ch['favorite_careers_count'])}'),
                  const Divider(height: 22),
                  Text('Hasil Aktivitas Terbaru (${results.length}):', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (results.isEmpty)
                    const Text('Belum ada aktivitas diselesaikan.', style: TextStyle(color: MajorFitColors.textMuted))
                  else
                    ...results.map((r) {
                      final act = r['activity'] as Map<String, dynamic>?;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: MajorFitColors.background, borderRadius: BorderRadius.circular(10)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${act?['title'] ?? r['module_type']} • +${asInt(r['stars_earned'])} ⭐',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(height: 3),
                              Text(r['parent_summary']?.toString() ?? '', style: const TextStyle(fontSize: 12.5)),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ],
        ),
      );
    } catch (e) {
      closeLoader();
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      _openingDetail = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Profil Anak SD (Kelas 1–6)',
            subtitle: 'Total $_total profil anak aktif • Monitoring demografi kelas, aktivitas diselesaikan, dan lencana',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 290,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari anak, sekolah, atau orang tua...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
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
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: _bandFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kelompok Kelas'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua Kelompok', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _bandFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<int?>(
                  initialValue: _gradeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kelas Spesifik'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Kelas', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    for (int g = 1; g <= 6; g++)
                      DropdownMenuItem(value: g, child: Text('Kelas $g SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _gradeFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _children.isNotEmpty, label: 'Memperbarui data profil anak...'),
          if (_loading && _children.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat data profil anak SD...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 6, rows: 6, columnFlexes: [3, 2, 2, 2, 2, 1]),
            )
          else if (_error != null && _children.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_children.isEmpty)
            const EmptyStateView(icon: Icons.child_care_outlined, title: 'Belum Ada Profil Anak', description: 'Tidak ada data anak yang cocok dengan filter.')
          else ...[
            Container(
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Nama Anak')),
                    DataColumn(label: Text('Kelas / Kelompok')),
                    DataColumn(label: Text('Sekolah')),
                    DataColumn(label: Text('Orang Tua')),
                    DataColumn(label: Text('Progress')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _children.map((ch) {
                    final parent = ch['parent'] as Map<String, dynamic>?;
                    return DataRow(cells: [
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ChildAvatarBadge(avatarCode: ch['avatar_code']?.toString(), size: 30),
                          const SizedBox(width: 8),
                          Text(ch['nickname']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      )),
                      DataCell(StatusBadge.info('Kelas ${ch['grade_level']} (${ch['grade_band']})')),
                      DataCell(Text(ch['school_name']?.toString() ?? '-')),
                      DataCell(Text(parent?['name']?.toString() ?? '-')),
                      DataCell(Text('${asInt(ch['total_stars'])} ⭐ • ${asInt(ch['activity_results_count'])} misi')),
                      DataCell(TextButton(
                        onPressed: () => _openChildDetail(asInt(ch['id'])),
                        child: const Text('Lihat Progress'),
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text('Halaman $_page dari $_lastPage (Total $_total profil anak)'),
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
