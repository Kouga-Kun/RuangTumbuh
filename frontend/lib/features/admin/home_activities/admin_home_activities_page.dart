import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../parent/progress/widgets/home_activity_detail_dialog.dart';

class AdminHomeActivitiesPage extends ConsumerStatefulWidget {
  const AdminHomeActivitiesPage({super.key});

  @override
  ConsumerState<AdminHomeActivitiesPage> createState() => _AdminHomeActivitiesPageState();
}

class _AdminHomeActivitiesPageState extends ConsumerState<AdminHomeActivitiesPage> {
  static const List<(String, String)> _defaultCategories = [
    ('ART_STUDIO', 'Studio Seni dan Kreativitas'),
    ('BUILD_DESIGN', 'Membangun dan Merancang'),
    ('SCIENCE_NATURE', 'Eksperimen Sains dan Alam'),
    ('DAILY_MATH', 'Matematika dalam Kehidupan Sehari-hari'),
    ('STORY_ROLEPLAY', 'Bercerita dan Bermain Peran'),
    ('COOP_GAMES', 'Permainan Kerja Sama'),
    ('INDEPENDENCE', 'Proyek Kemandirian Anak'),
  ];

  List<Map<String, dynamic>> _items = [];
  Map<String, int> _activeByBand = const {'1-2': 0, '3-4': 0, '5-6': 0};
  String _search = '';
  String? _bandFilter;
  String? _categoryFilter;
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  int _loadSeq = 0;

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
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/admin/home-activities',
        queryParameters: {
          if (_search.isNotEmpty) 'search': _search,
          if (_bandFilter != null) 'grade_band': _bandFilter,
          if (_categoryFilter != null) 'category_code': _categoryFilter,
        },
      );
      if (!mounted || seq != _loadSeq) return;
      final meta = res['meta'] as Map<String, dynamic>?;
      final cov = meta?['active_count_by_band'] as Map<String, dynamic>?;
      setState(() {
        _items = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        if (cov != null) {
          _activeByBand = {
            '1-2': asInt(cov['1-2']),
            '3-4': asInt(cov['3-4']),
            '5-6': asInt(cov['5-6']),
          };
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

  List<String> _splitLines(String raw) {
    return raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String _joinLines(dynamic list) {
    return stringListFromDynamic(list).join('\n');
  }

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final shortCtrl = TextEditingController(text: existing?['short_description']?.toString() ?? '');
    final durationCtrl = TextEditingController(text: existing?['duration_label']?.toString() ?? '20–30 menit (fleksibel)');
    final benefitCtrl = TextEditingController(text: existing?['benefit_explanation']?.toString() ?? '');
    final potentialsCtrl = TextEditingController(text: _joinLines(existing?['potentials_explored']));
    final materialsCtrl = TextEditingController(text: _joinLines(existing?['materials']));
    final stepsCtrl = TextEditingController(text: _joinLines(existing?['steps']));
    final roleCtrl = TextEditingController(text: _joinLines(existing?['parent_role']));
    final obsCtrl = TextEditingController(text: _joinLines(existing?['observation_points']));
    final safetyCtrl = TextEditingController(text: existing?['safety_notes']?.toString() ?? '');
    final reasonCtrl = TextEditingController(text: existing?['default_reason']?.toString() ?? '');

    String categoryCode = existing?['category_code']?.toString() ?? 'ART_STUDIO';
    String gradeBand = existing?['grade_band']?.toString() ?? '1-2';
    bool isActive = existing == null ? true : existing['is_active'] == true;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Ide Kegiatan Rumah' : 'Edit Ide Kegiatan Rumah'),
          content: SizedBox(
            width: 660,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Kegiatan *'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: categoryCode,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kategori (7 Kategori Utama) *'),
                          items: _defaultCategories
                              .map((c) => DropdownMenuItem(
                                    value: c.$1,
                                    child: Text(c.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) => setModalState(() => categoryCode = v ?? 'ART_STUDIO'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: gradeBand,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kelompok Kelas *'),
                          items: const [
                            DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD')),
                            DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD')),
                            DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD')),
                          ],
                          onChanged: (v) => setModalState(() => gradeBand = v ?? '1-2'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: durationCtrl,
                    decoration: const InputDecoration(labelText: 'Perkiraan Durasi *', hintText: 'Contoh: 20–30 menit (fleksibel)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: shortCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Deskripsi Singkat *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: benefitCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Penjelasan Manfaat Kegiatan *',
                      helperText: 'Gunakan bahasa perkembangan (mis. "dapat membantu melatih", hindari klaim pasti).',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alasan Dasar (Eksplorasi Awal) *',
                      helperText: 'Dipakai saat data minat/kemampuan anak belum mencukupi.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: potentialsCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Potensi yang Dieksplorasi (1 poin per baris) *',
                      hintText: 'Kreativitas\nImajinasi\nMotorik halus',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: materialsCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Alat dan Bahan (1 item per baris) *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: stepsCtrl,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Langkah Pelaksanaan — minimal 3 langkah (1 langkah per baris) *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: roleCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Peran Orang Tua (1 poin per baris) *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: obsCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Hal yang Dapat Diamati — non-diagnostik (1 poin per baris) *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: safetyCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Catatan Keselamatan *'),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Aktifkan dalam Bank Rekomendasi'),
                      value: isActive,
                      onChanged: (v) => setModalState(() => isActive = v),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final steps = _splitLines(stepsCtrl.text);
                      final materials = _splitLines(materialsCtrl.text);
                      final potentials = _splitLines(potentialsCtrl.text);
                      final roles = _splitLines(roleCtrl.text);
                      final obs = _splitLines(obsCtrl.text);
                      if (titleCtrl.text.trim().length < 4 ||
                          shortCtrl.text.trim().length < 10 ||
                          benefitCtrl.text.trim().length < 15 ||
                          safetyCtrl.text.trim().length < 10 ||
                          reasonCtrl.text.trim().length < 10 ||
                          potentials.isEmpty ||
                          materials.isEmpty ||
                          steps.length < 3 ||
                          roles.isEmpty ||
                          obs.isEmpty) {
                        if (mounted) {
                          showAppSnack(
                            context,
                            'Lengkapi seluruh field wajib (minimal 3 langkah kegiatan dan 1 baris untuk setiap daftar).',
                            isError: true,
                          );
                        }
                        return;
                      }
                      setModalState(() => saving = true);
                      try {
                        final api = ref.read(apiClientProvider);
                        final payload = {
                          'title': titleCtrl.text.trim(),
                          'category_code': categoryCode,
                          'grade_band': gradeBand,
                          'duration_label': durationCtrl.text.trim(),
                          'short_description': shortCtrl.text.trim(),
                          'benefit_explanation': benefitCtrl.text.trim(),
                          'default_reason': reasonCtrl.text.trim(),
                          'potentials_explored': potentials,
                          'materials': materials,
                          'steps': steps,
                          'parent_role': roles,
                          'observation_points': obs,
                          'safety_notes': safetyCtrl.text.trim(),
                          'is_active': isActive,
                        };
                        if (existing == null) {
                          await api.post('/admin/home-activities', data: payload);
                        } else {
                          await api.put('/admin/home-activities/${existing['id']}', data: payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) setModalState(() => saving = false);
                        if (mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Kegiatan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Template kegiatan rumah berhasil disimpan.');
      _load();
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> item) async {
    final id = asInt(item['id']);
    final nextVal = !(item['is_active'] == true);
    try {
      await ref.read(apiClientProvider).put('/admin/home-activities/$id', data: {'is_active': nextVal});
      if (mounted) {
        showAppSnack(context, nextVal ? 'Kegiatan diaktifkan.' : 'Kegiatan dinonaktifkan.');
      }
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/home-activities/$id');
      if (mounted) showAppSnack(context, 'Template kegiatan rumah diarsipkan.');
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
            title: 'Bank Rekomendasi Kegiatan Rumah',
            subtitle: 'Kelola 7 kategori ide kegiatan ramah anak SD kelas 1–6 tanpa mengubah source code frontend',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Kegiatan'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              StatusBadge.info('Aktif Kelas 1–2: ${_activeByBand['1-2'] ?? 0} kegiatan'),
              StatusBadge.info('Aktif Kelas 3–4: ${_activeByBand['3-4'] ?? 0} kegiatan'),
              StatusBadge.info('Aktif Kelas 5–6: ${_activeByBand['5-6'] ?? 0} kegiatan'),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari nama/kode kegiatan...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), _load);
                  },
                ),
              ),
              SizedBox(
                width: 270,
                child: DropdownButtonFormField<String?>(
                  initialValue: _categoryFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Filter Kategori'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua 7 Kategori')),
                    ..._defaultCategories.map((c) => DropdownMenuItem<String?>(
                          value: c.$1,
                          child: Text(c.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() => _categoryFilter = v);
                    _load();
                  },
                ),
              ),
              for (final b in [(null, 'Semua Kelas'), ('1-2', 'Kelas 1–2'), ('3-4', 'Kelas 3–4'), ('5-6', 'Kelas 5–6')])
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
          InlineRefreshBar(isRefreshing: _loading && _items.isNotEmpty, label: 'Memperbarui bank kegiatan rumah...'),
          if (_loading && _items.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat bank rekomendasi kegiatan rumah...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 6, rows: 6, columnFlexes: [3, 2, 2, 1, 2, 1]),
            )
          else if (_error != null && _items.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_items.isEmpty)
            const EmptyStateView(
              icon: Icons.home_work_outlined,
              title: 'Belum Ada Template Kegiatan',
              description: 'Tambahkan template kegiatan rumah baru atau reset filter pencarian.',
            )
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
                    DataColumn(label: Text('Nama Kegiatan')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Kelas')),
                    DataColumn(label: Text('Durasi')),
                    DataColumn(label: Text('Langkah')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _items.map((item) {
                    final visual = homeActivityCategoryVisual(item['category_code']?.toString());
                    final active = item['is_active'] == true;
                    final stepsCount = (item['steps'] as List?)?.length ?? 0;
                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 260,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item['title']?.toString() ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                Text(
                                  item['code']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(StatusBadge(label: item['category_name']?.toString() ?? '', color: visual.color)),
                        DataCell(StatusBadge.neutral('Kelas ${item['grade_band']}')),
                        DataCell(Text(item['duration_label']?.toString() ?? '-', style: const TextStyle(fontSize: 12.5))),
                        DataCell(Text('$stepsCount langkah', style: const TextStyle(fontSize: 12.5))),
                        DataCell(
                          active ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif'),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: active ? 'Nonaktifkan' : 'Aktifkan',
                                icon: Icon(
                                  active ? Icons.toggle_on_rounded : Icons.toggle_off_outlined,
                                  color: active ? MajorFitColors.success : MajorFitColors.textMuted,
                                ),
                                onPressed: () => _toggleActive(item),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined, size: 19, color: MajorFitColors.blue),
                                onPressed: () => _openForm(existing: item),
                              ),
                              IconButton(
                                tooltip: 'Arsipkan',
                                icon: const Icon(Icons.archive_outlined, size: 19, color: MajorFitColors.error),
                                onPressed: () => _archive(asInt(item['id'])),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
