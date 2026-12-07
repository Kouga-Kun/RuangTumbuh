import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class AdminPersonalityEducationPage extends ConsumerStatefulWidget {
  const AdminPersonalityEducationPage({super.key});

  @override
  ConsumerState<AdminPersonalityEducationPage> createState() => _AdminPersonalityEducationPageState();
}

class _AdminPersonalityEducationPageState extends ConsumerState<AdminPersonalityEducationPage> {
  List<Map<String, dynamic>> _materials = [];
  String _search = '';
  String? _typeFilter;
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

  List<String> _splitLines(String raw) =>
      raw.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  String _joinLines(dynamic list) =>
      list is List ? list.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).join('\n') : '';

  Future<void> _load() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/admin/personality/education',
        queryParameters: {
          if (_search.isNotEmpty) 'search': _search,
          if (_typeFilter != null) 'section_type': _typeFilter,
        },
      );
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _materials = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final subtitleCtrl = TextEditingController(text: existing?['subtitle']?.toString() ?? '');
    final summaryCtrl = TextEditingController(text: existing?['summary']?.toString() ?? '');
    final noticeCtrl = TextEditingController(text: existing?['popular_term_notice']?.toString() ?? '');
    final charsCtrl = TextEditingController(text: _joinLines(existing?['characteristics']));
    final examplesCtrl = TextEditingController(text: _joinLines(existing?['child_behavior_examples']));
    final mythsCtrl = TextEditingController(text: _joinLines(existing?['common_misunderstandings']));
    final potentialsCtrl = TextEditingController(text: _joinLines(existing?['positive_potentials']));
    final needsCtrl = TextEditingController(text: _joinLines(existing?['comfort_needs']));
    final guidanceCtrl = TextEditingController(text: _joinLines(existing?['parent_guidance']));
    final activitiesCtrl = TextEditingController(text: _joinLines(existing?['suggested_activities']));

    String sectionType = existing?['section_type']?.toString() ?? 'spectrum_term';
    String? termKey = existing?['term_key']?.toString();
    bool isPopularOnly = existing?['is_popular_term_only'] == true;
    bool isActive = existing == null ? true : existing['is_active'] == true;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Materi Edukasi Kepribadian' : 'Edit Materi Edukasi Kepribadian'),
          content: SizedBox(
            width: 640,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Materi *')),
                  const SizedBox(height: 10),
                  TextField(controller: subtitleCtrl, decoration: const InputDecoration(labelText: 'Subjudul (opsional)')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: sectionType,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Jenis Bagian *'),
                          items: const [
                            DropdownMenuItem(value: 'intro', child: Text('Pengantar Kepribadian')),
                            DropdownMenuItem(value: 'spectrum_term', child: Text('Istilah Spektrum / Pola')),
                            DropdownMenuItem(value: 'myth_vs_fact', child: Text('Introvert vs Pemalu')),
                            DropdownMenuItem(value: 'mixed_tendency', child: Text('Kecenderungan Campuran')),
                            DropdownMenuItem(value: 'parenting_guide', child: Text('Panduan Pendampingan')),
                            DropdownMenuItem(value: 'practical_tips', child: Text('Tips Praktis')),
                          ],
                          onChanged: (v) => setModalState(() => sectionType = v ?? 'spectrum_term'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: termKey,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Istilah Terkait (opsional)'),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Umum')),
                            DropdownMenuItem(value: 'introvert', child: Text('Introvert')),
                            DropdownMenuItem(value: 'ekstrovert', child: Text('Ekstrovert')),
                            DropdownMenuItem(value: 'ambivert', child: Text('Ambivert')),
                            DropdownMenuItem(value: 'omnivert', child: Text('Omnivert (Istilah Populer)')),
                            DropdownMenuItem(value: 'situational', child: Text('Pola Situasional')),
                          ],
                          onChanged: (v) => setModalState(() {
                            termKey = v;
                            if (v == 'omnivert') isPopularOnly = true;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: summaryCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Ringkasan Sederhana (non-diagnostik) *')),
                  const SizedBox(height: 10),
                  TextField(controller: charsCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Karakteristik Umum (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: examplesCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Contoh Perilaku Anak (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: mythsCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Hal yang Sering Disalahpahami (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: potentialsCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Potensi Positif (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: needsCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Kebutuhan Kenyamanan (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: guidanceCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Saran Pendampingan Orang Tua (1 poin per baris)')),
                  const SizedBox(height: 10),
                  TextField(controller: activitiesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Contoh Kegiatan Bersama (1 poin per baris)')),
                  const SizedBox(height: 8),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tandai sebagai Istilah Populer (Bukan Kategori Baku)'),
                      value: termKey == 'omnivert' ? true : isPopularOnly,
                      onChanged: termKey == 'omnivert' ? null : (v) => setModalState(() => isPopularOnly = v),
                    ),
                  ),
                  if (isPopularOnly || termKey == 'omnivert')
                    TextField(
                      controller: noticeCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Catatan Penegasan Istilah Populer'),
                    ),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tampilkan di Parent Dashboard'),
                      value: isActive,
                      onChanged: (v) => setModalState(() => isActive = v),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (titleCtrl.text.trim().length < 3 || summaryCtrl.text.trim().length < 10) {
                        if (mounted) showAppSnack(context, 'Judul dan ringkasan materi wajib diisi.', isError: true);
                        return;
                      }
                      setModalState(() => saving = true);
                      try {
                        final api = ref.read(apiClientProvider);
                        final payload = {
                          'title': titleCtrl.text.trim(),
                          'subtitle': subtitleCtrl.text.trim().isEmpty ? null : subtitleCtrl.text.trim(),
                          'section_type': sectionType,
                          'term_key': termKey,
                          'summary': summaryCtrl.text.trim(),
                          'is_popular_term_only': termKey == 'omnivert' ? true : isPopularOnly,
                          'popular_term_notice': noticeCtrl.text.trim().isEmpty ? null : noticeCtrl.text.trim(),
                          'characteristics': _splitLines(charsCtrl.text),
                          'child_behavior_examples': _splitLines(examplesCtrl.text),
                          'common_misunderstandings': _splitLines(mythsCtrl.text),
                          'positive_potentials': _splitLines(potentialsCtrl.text),
                          'comfort_needs': _splitLines(needsCtrl.text),
                          'parent_guidance': _splitLines(guidanceCtrl.text),
                          'suggested_activities': _splitLines(activitiesCtrl.text),
                          'is_active': isActive,
                        };
                        if (existing == null) {
                          await api.post('/admin/personality/education', data: payload);
                        } else {
                          await api.put('/admin/personality/education/${existing['id']}', data: payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) setModalState(() => saving = false);
                        if (mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Materi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      showAppSnack(context, 'Materi edukasi kepribadian berhasil disimpan.');
      _load();
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> m) async {
    try {
      await ref.read(apiClientProvider).put(
        '/admin/personality/education/${asInt(m['id'])}',
        data: {'is_active': !(m['is_active'] == true)},
      );
      if (mounted) showAppSnack(context, 'Status materi diperbarui.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/personality/education/$id');
      if (mounted) showAppSnack(context, 'Materi edukasi diarsipkan.');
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
            title: 'Materi Edukasi Kepribadian',
            subtitle: 'Kelola edukasi introvert, ekstrovert, ambivert, omnivert (istilah populer non-baku), dan pola situasional untuk orang tua',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Materi'),
            ),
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
                  decoration: const InputDecoration(hintText: 'Cari judul materi...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), _load);
                  },
                ),
              ),
              for (final f in [
                (null, 'Semua'),
                ('spectrum_term', 'Istilah Spektrum'),
                ('intro', 'Pengantar'),
                ('myth_vs_fact', 'vs Pemalu'),
                ('parenting_guide', 'Pendampingan'),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _typeFilter == f.$1,
                  onSelected: (_) {
                    setState(() => _typeFilter = f.$1);
                    _load();
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _materials.isNotEmpty, label: 'Memperbarui materi edukasi...'),
          if (_loading && _materials.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat materi edukasi kepribadian...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 5, rows: 6, columnFlexes: [3, 2, 2, 2, 1], showPagination: false),
            )
          else if (_error != null && _materials.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_materials.isEmpty)
            const EmptyStateView(icon: Icons.menu_book_outlined, title: 'Belum Ada Materi', description: 'Tambahkan materi edukasi baru.')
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
                    DataColumn(label: Text('Judul Materi')),
                    DataColumn(label: Text('Tipe / Istilah')),
                    DataColumn(label: Text('Sifat Istilah')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _materials.map((m) {
                    final active = m['is_active'] == true;
                    final popOnly = m['is_popular_term_only'] == true;
                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 300,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(m['title']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                Text(m['slug']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                              ],
                            ),
                          ),
                        ),
                        DataCell(Text('${m['section_type']}${m['term_key'] != null ? ' • ${m['term_key']}' : ''}', style: const TextStyle(fontSize: 12.2))),
                        DataCell(
                          popOnly
                              ? const StatusBadge(label: 'Populer (Non-Asesmen)', color: MajorFitColors.accentDark)
                              : StatusBadge.info('Edukasi Umum'),
                        ),
                        DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif')),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: active ? 'Nonaktifkan' : 'Aktifkan',
                                icon: Icon(active ? Icons.toggle_on_rounded : Icons.toggle_off_outlined, color: active ? MajorFitColors.success : MajorFitColors.textMuted),
                                onPressed: () => _toggleActive(m),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined, size: 19, color: MajorFitColors.blue),
                                onPressed: () => _openForm(existing: m),
                              ),
                              IconButton(
                                tooltip: 'Arsipkan',
                                icon: const Icon(Icons.archive_outlined, size: 19, color: MajorFitColors.error),
                                onPressed: () => _archive(asInt(m['id'])),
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
