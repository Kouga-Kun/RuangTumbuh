import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminCareersPage extends ConsumerStatefulWidget {
  const AdminCareersPage({super.key});

  @override
  ConsumerState<AdminCareersPage> createState() => _AdminCareersPageState();
}

class _AdminCareersPageState extends ConsumerState<AdminCareersPage> {
  List<Map<String, dynamic>> _careers = [];
  List<Map<String, dynamic>> _interestCats = [];
  String _search = '';
  int? _interestFilter;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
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
      final res = await api.get('/admin/careers', queryParameters: {
        'page': _page,
        'per_page': 20,
        if (_search.isNotEmpty) 'search': _search,
        'interest_category_id': ?_interestFilter,
      });
      final cRes = _interestCats.isEmpty ? await api.get('/admin/interest-categories') : null;
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        if (cRes != null) {
          _interestCats = (cRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        }
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _careers.length);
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
    final kidTitleCtrl = TextEditingController(text: existing?['kid_friendly_title']?.toString() ?? '');
    final catCtrl = TextEditingController(text: existing?['category']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final kidDescCtrl = TextEditingController(text: existing?['kid_friendly_description']?.toString() ?? '');
    final kidFactsCtrl = TextEditingController(text: ((existing?['kid_fun_facts'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final kidDailyCtrl = TextEditingController(text: ((existing?['kid_daily_activities'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final eduCtrl = TextEditingController(text: existing?['education_requirements']?.toString() ?? '');
    final outlookCtrl = TextEditingController(text: existing?['growth_outlook']?.toString() ?? '');
    final respCtrl = TextEditingController(text: ((existing?['responsibilities'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final skillsCtrl = TextEditingController(text: ((existing?['required_skills'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final pathCtrl = TextEditingController(text: ((existing?['career_path'] as List?) ?? []).map((e) => e.toString()).join(', '));

    int minGrade = asInt(existing?['min_grade_level'], 1).clamp(1, 6);
    bool isKidVisible = existing == null ? true : existing['is_kid_visible'] != false;

    final selectedInterestIds = <int>{
      ...((existing?['interest_categories'] as List?) ?? []).whereType<Map<String, dynamic>>().map((c) => asInt(c['id'])),
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Profesi Baru' : 'Edit Profesi: ${existing['title']}'),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Konten Ramah Anak SD (Jelajahi Cita-citaku)', style: TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.blue)),
                  const SizedBox(height: 10),
                  TextField(controller: kidTitleCtrl, decoration: const InputDecoration(labelText: 'Nama Profesi Ramah Anak SD')),
                  const SizedBox(height: 10),
                  TextField(controller: kidDescCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Ceria untuk Anak SD')),
                  const SizedBox(height: 10),
                  TextField(controller: kidDailyCtrl, decoration: const InputDecoration(labelText: 'Kegiatan Sehari-hari Anak (pisahkan titik koma ;)')),
                  const SizedBox(height: 10),
                  TextField(controller: kidFactsCtrl, decoration: const InputDecoration(labelText: 'Fakta Seru Anak (pisahkan titik koma ;)')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: minGrade,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Minimal Kelas SD'),
                          items: [
                            for (int g = 1; g <= 6; g++)
                              DropdownMenuItem(value: g, child: Text('Mulai Kelas $g SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setModalState(() => minGrade = v ?? 1),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Tampil di Child Mode', style: TextStyle(fontSize: 13)),
                          value: isKidVisible,
                          onChanged: (v) => setModalState(() => isKidVisible = v),
                        ),
                      ),
                    ],
                  ),
                  if (_interestCats.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Kategori Minat SD Terkait:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _interestCats.map((c) {
                        final id = asInt(c['id']);
                        return FilterChip(
                          label: Text(c['name']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                          selected: selectedInterestIds.contains(id),
                          onSelected: (v) => setModalState(() => v ? selectedInterestIds.add(id) : selectedInterestIds.remove(id)),
                        );
                      }).toList(),
                    ),
                  ],
                  const Divider(height: 26),
                  const Text('Detail Profesi & Informasi Umum', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nama Profesi Resmi *')),
                  const SizedBox(height: 10),
                  TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Kategori Profesi *')),
                  const SizedBox(height: 10),
                  TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Pekerjaan *')),
                  const SizedBox(height: 10),
                  TextField(controller: respCtrl, decoration: const InputDecoration(labelText: 'Tanggung Jawab (pisahkan koma)')),
                  const SizedBox(height: 10),
                  TextField(controller: skillsCtrl, decoration: const InputDecoration(labelText: 'Keterampilan Dibutuhkan (pisahkan koma)')),
                  const SizedBox(height: 10),
                  TextField(controller: eduCtrl, decoration: const InputDecoration(labelText: 'Pendidikan Relevan')),
                  const SizedBox(height: 10),
                  TextField(controller: pathCtrl, decoration: const InputDecoration(labelText: 'Jalur Karier (pisahkan koma)')),
                  const SizedBox(height: 10),
                  TextField(controller: outlookCtrl, decoration: const InputDecoration(labelText: 'Prospek Pengembangan')),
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
                    'category': catCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'kid_friendly_title': kidTitleCtrl.text.trim().isEmpty ? null : kidTitleCtrl.text.trim(),
                    'kid_friendly_description': kidDescCtrl.text.trim().isEmpty ? null : kidDescCtrl.text.trim(),
                    'kid_fun_facts': kidFactsCtrl.text.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'kid_daily_activities': kidDailyCtrl.text.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'min_grade_level': minGrade,
                    'is_kid_visible': isKidVisible,
                    'interest_category_ids': selectedInterestIds.toList(),
                    'education_requirements': eduCtrl.text.trim(),
                    'growth_outlook': outlookCtrl.text.trim(),
                    'responsibilities': respCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'required_skills': skillsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'career_path': pathCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                  };
                  if (existing == null) {
                    await api.post('/admin/careers', data: payload);
                  } else {
                    await api.put('/admin/careers/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Profesi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Data profesi & konten ramah anak berhasil disimpan.');
      _load();
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/careers/$id');
      if (mounted) showAppSnack(context, 'Profesi diarsipkan.');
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
            title: 'Manajemen Katalog Profesi & Cita-Cita SD',
            subtitle: 'Total $_total profesi • Kelola konten ramah anak SD (nama ceria, fakta seru, kelas minimal) beserta kategori minat',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Profesi'),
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
                  decoration: const InputDecoration(hintText: 'Cari profesi atau cita-cita...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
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
                width: 280,
                child: DropdownButtonFormField<int?>(
                  initialValue: _interestFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Filter Kategori Minat SD'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Kategori Minat', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ..._interestCats.map((c) => DropdownMenuItem(
                          value: asInt(c['id']),
                          child: Text(c['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _interestFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat katalog profesi...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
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
                    DataColumn(label: Text('Profesi / Judul SD')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Child Mode')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _careers.map((c) {
                    final kidTitle = c['kid_friendly_title']?.toString();
                    final kidVisible = c['is_kid_visible'] != false;
                    return DataRow(cells: [
                      DataCell(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(kidTitle?.isNotEmpty == true ? kidTitle! : (c['title']?.toString() ?? '-'), style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (kidTitle?.isNotEmpty == true && kidTitle != c['title'])
                            Text(c['title']?.toString() ?? '', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                        ],
                      )),
                      DataCell(StatusBadge.info(c['category']?.toString() ?? '')),
                      DataCell(kidVisible
                          ? StatusBadge.success('Mulai Kls ${asInt(c['min_grade_level'], 1)} SD')
                          : StatusBadge.neutral('Tersembunyi')),
                      DataCell(c['is_active'] == true ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openForm(existing: c)),
                          IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archive(asInt(c['id']))),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Halaman $_page dari $_lastPage (Total $_total Profesi)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
              ),
            ],
          ],
        ],
      ),
    );
  }
}
