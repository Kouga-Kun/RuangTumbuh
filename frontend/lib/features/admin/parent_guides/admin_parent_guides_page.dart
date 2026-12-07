import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminParentGuidesPage extends ConsumerStatefulWidget {
  const AdminParentGuidesPage({super.key});

  @override
  ConsumerState<AdminParentGuidesPage> createState() => _AdminParentGuidesPageState();
}

class _AdminParentGuidesPageState extends ConsumerState<AdminParentGuidesPage> {
  List<Map<String, dynamic>> _guides = [];
  List<Map<String, dynamic>> _categories = [];
  String _search = '';
  String? _bandFilter;
  bool _loading = true;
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
      final api = ref.read(apiClientProvider);
      final gRes = await api.get('/admin/parent-guides', queryParameters: {
        if (_search.isNotEmpty) 'search': _search,
        if (_bandFilter != null) 'grade_band': _bandFilter,
      });
      final cRes = _categories.isEmpty ? await api.get('/admin/interest-categories') : null;
      if (!mounted) return;
      setState(() {
        _guides = (gRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        if (cRes != null) {
          _categories = (cRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        }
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

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final summaryCtrl = TextEditingController(text: existing?['summary']?.toString() ?? '');
    final contentCtrl = TextEditingController(text: existing?['content_markdown']?.toString() ?? '');
    final readCtrl = TextEditingController(text: (existing?['read_time_minutes'] ?? 4).toString());
    String band = existing?['target_grade_band']?.toString() ?? 'all';
    int? catId = existing?['interest_category_id'] != null ? asInt(existing!['interest_category_id']) : null;
    bool published = existing == null ? true : existing['is_published'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Panduan Orang Tua' : 'Edit Panduan Orang Tua'),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Panduan *')),
                  const SizedBox(height: 12),
                  TextField(controller: summaryCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Ringkasan Singkat *')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: band,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Target Kelas'),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('Semua Kelas SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setModalState(() => band = v ?? 'all'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int?>(
                          initialValue: catId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kategori Minat (Opsional)'),
                          items: [
                            const DropdownMenuItem(value: null, child: Text('Umum', maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ..._categories.map((c) => DropdownMenuItem<int?>(
                                  value: asInt(c['id']),
                                  child: Text(c['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                                )),
                          ],
                          onChanged: (v) => setModalState(() => catId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: readCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Estimasi Waktu Baca (menit)')),
                  const SizedBox(height: 12),
                  TextField(controller: contentCtrl, maxLines: 7, decoration: const InputDecoration(labelText: 'Isi Artikel Panduan *')),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Terbitkan untuk Orang Tua'),
                    value: published,
                    onChanged: (v) => setModalState(() => published = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                try {
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'title': titleCtrl.text.trim(),
                    'summary': summaryCtrl.text.trim(),
                    'content_markdown': contentCtrl.text.trim(),
                    'target_grade_band': band,
                    'interest_category_id': catId,
                    'read_time_minutes': int.tryParse(readCtrl.text.trim()) ?? 4,
                    'is_published': published,
                  };
                  if (existing == null) {
                    await api.post('/admin/parent-guides', data: payload);
                  } else {
                    await api.put('/admin/parent-guides/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Panduan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Panduan orang tua berhasil disimpan.');
      _load();
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/parent-guides/$id');
      if (mounted) showAppSnack(context, 'Panduan orang tua diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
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
            title: 'Manajemen Panduan untuk Orang Tua',
            subtitle: 'Kelola artikel parenting dan pendampingan minat-bakat anak SD kelas 1–6',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Panduan'),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari judul panduan...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), _load);
                  },
                ),
              ),
              for (final b in [(null, 'Semua'), ('1-2', 'Kelas 1–2'), ('3-4', 'Kelas 3–4'), ('5-6', 'Kelas 5–6'), ('all', 'Umum')])
                ChoiceChip(
                  label: Text(b.$2),
                  selected: _bandFilter == b.$1,
                  onSelected: (_) {
                    setState(() => _bandFilter = b.$1);
                    _load();
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _guides.isNotEmpty, label: 'Memperbarui daftar panduan...'),
          if (_loading && _guides.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat daftar panduan orang tua...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 5, rows: 6, columnFlexes: [3, 2, 2, 2, 1], showPagination: false),
            )
          else if (_error != null && _guides.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_guides.isEmpty)
            const EmptyStateView(icon: Icons.menu_book_outlined, title: 'Belum Ada Panduan', description: 'Tambahkan panduan pendampingan baru.')
          else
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
                    DataColumn(label: Text('Judul Panduan')),
                    DataColumn(label: Text('Target Kelas')),
                    DataColumn(label: Text('Waktu Baca')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _guides.map((g) {
                    return DataRow(cells: [
                      DataCell(SizedBox(
                        width: 320,
                        child: Text(g['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
                      )),
                      DataCell(StatusBadge.info(shortGradeBandLabel(g['target_grade_band']?.toString()))),
                      DataCell(Text('${asInt(g['read_time_minutes'], 4)} mnt')),
                      DataCell(g['is_published'] == true ? StatusBadge.success('Terbit') : StatusBadge.neutral('Draft')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openForm(existing: g)),
                          IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archive(asInt(g['id']))),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
