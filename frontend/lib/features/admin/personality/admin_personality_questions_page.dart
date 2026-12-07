import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class _OptionDraft {
  final int? id;
  final TextEditingController textCtrl;
  final TextEditingController behaviorCtrl;
  String tendencyCode;
  String? socialSignal;

  _OptionDraft({
    this.id,
    String text = '',
    String behavior = '',
    required this.tendencyCode,
    this.socialSignal,
  })  : textCtrl = TextEditingController(text: text),
        behaviorCtrl = TextEditingController(text: behavior);

  void dispose() {
    textCtrl.dispose();
    behaviorCtrl.dispose();
  }
}

class AdminPersonalityQuestionsPage extends ConsumerStatefulWidget {
  const AdminPersonalityQuestionsPage({super.key});

  @override
  ConsumerState<AdminPersonalityQuestionsPage> createState() => _AdminPersonalityQuestionsPageState();
}

class _AdminPersonalityQuestionsPageState extends ConsumerState<AdminPersonalityQuestionsPage> {
  static const List<(String?, String)> _socialSignalChoices = [
    (null, 'Tidak ada sinyal spektrum'),
    ('introvert_leaning', 'Tenang / mandiri / kelompok kecil'),
    ('extrovert_leaning', 'Ramai / interaksi kelompok'),
    ('balanced', 'Campuran / seimbang'),
    ('situational', 'Bergantung pada situasi'),
  ];

  List<Map<String, dynamic>> _dimensions = [];
  List<Map<String, dynamic>> _questions = [];
  Map<String, int> _activeByBand = const {'1-2': 0, '3-4': 0, '5-6': 0};
  String _search = '';
  String? _bandFilter;
  int? _dimFilter;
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
      final api = ref.read(apiClientProvider);
      if (_dimensions.isEmpty) {
        final dRes = await api.get('/admin/personality/dimensions');
        _dimensions = (dRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      }
      final qRes = await api.get(
        '/admin/personality/questions',
        queryParameters: {
          if (_search.isNotEmpty) 'search': _search,
          if (_bandFilter != null) 'grade_band': _bandFilter,
          if (_dimFilter != null) 'dimension_id': _dimFilter,
        },
      );
      if (!mounted || seq != _loadSeq) return;
      final meta = qRes['meta'] as Map<String, dynamic>?;
      final cov = meta?['active_count_by_band'] as Map<String, dynamic>?;
      setState(() {
        _questions = (qRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  List<Map<String, dynamic>> _tendenciesForDim(int dimId) {
    final dim = _dimensions.where((d) => asInt(d['id']) == dimId).firstOrNull;
    return (dim?['tendencies'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? const [];
  }

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    if (_dimensions.isEmpty) {
      showAppSnack(context, 'Daftar dimensi belum tersedia.', isError: true);
      return;
    }

    int dimId = existing != null ? asInt(existing['dimension_id']) : asInt(_dimensions.first['id']);
    String band = existing?['grade_band']?.toString() ?? '1-2';
    bool isActive = existing == null ? true : existing['is_active'] == true;
    final storyCtrl = TextEditingController(text: existing?['context_story']?.toString() ?? '');
    final promptCtrl = TextEditingController(text: existing?['prompt_text']?.toString() ?? '');
    bool saving = false;

    final initialTendencies = _tendenciesForDim(dimId);
    final defaultTend = initialTendencies.isNotEmpty ? initialTendencies.first['code'].toString() : '';

    final existingOpts = (existing?['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final drafts = existingOpts.isNotEmpty
        ? existingOpts
            .map((o) => _OptionDraft(
                  id: asInt(o['id']),
                  text: o['option_text']?.toString() ?? '',
                  behavior: o['behavior_summary']?.toString() ?? '',
                  tendencyCode: o['tendency_code']?.toString() ?? defaultTend,
                  socialSignal: o['social_spectrum_signal']?.toString(),
                ))
            .toList()
        : List.generate(
            4,
            (i) => _OptionDraft(
              tendencyCode: i < initialTendencies.length ? initialTendencies[i]['code'].toString() : defaultTend,
            ),
          );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final dimTendencies = _tendenciesForDim(dimId);
          final labels = ['A', 'B', 'C', 'D'];
          return AlertDialog(
            title: Text(existing == null ? 'Tambah Pertanyaan Kepribadian' : 'Edit Pertanyaan Kepribadian'),
            content: SizedBox(
              width: 680,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<int>(
                            initialValue: dimId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Dimensi Kepribadian *'),
                            items: _dimensions
                                .map((d) => DropdownMenuItem<int>(
                                      value: asInt(d['id']),
                                      child: Text(d['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setModalState(() {
                                dimId = v;
                                final nextT = _tendenciesForDim(v);
                                if (nextT.isNotEmpty) {
                                  for (int i = 0; i < drafts.length; i++) {
                                    drafts[i].tendencyCode = nextT[i % nextT.length]['code'].toString();
                                  }
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            initialValue: band,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Kelompok Kelas *'),
                            items: const [
                              DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD')),
                              DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD')),
                              DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD')),
                            ],
                            onChanged: (v) => setModalState(() => band = v ?? '1-2'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: storyCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Cerita / Situasi Pengantar (opsional)',
                        hintText: 'Cocok untuk skenario pendek kelas 3–4 dan 5–6 SD.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: promptCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Teks Pertanyaan (perilaku konkret, tanpa benar/salah) *',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Pilihan Jawaban (${drafts.length} opsi • min 3, maks 4) *',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        if (drafts.length < 4)
                          TextButton.icon(
                            onPressed: () => setModalState(() {
                              final fallback = dimTendencies.isNotEmpty ? dimTendencies.first['code'].toString() : '';
                              drafts.add(_OptionDraft(tendencyCode: fallback));
                            }),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Tambah Opsi'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (int i = 0; i < drafts.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MajorFitColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                StatusBadge.info('Opsi ${labels[i]}'),
                                const Spacer(),
                                if (drafts.length > 3)
                                  IconButton(
                                    tooltip: 'Hapus opsi',
                                    icon: const Icon(Icons.close_rounded, size: 16),
                                    onPressed: () => setModalState(() {
                                      final removed = drafts.removeAt(i);
                                      removed.dispose();
                                    }),
                                  ),
                              ],
                            ),
                            TextField(
                              controller: drafts[i].textCtrl,
                              decoration: const InputDecoration(labelText: 'Teks Pilihan Jawaban (ramah anak) *'),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: drafts[i].behaviorCtrl,
                              decoration: const InputDecoration(labelText: 'Ringkasan Perilaku (untuk orang tua) *'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: dimTendencies.any((t) => t['code'] == drafts[i].tendencyCode)
                                        ? drafts[i].tendencyCode
                                        : (dimTendencies.isNotEmpty ? dimTendencies.first['code'].toString() : null),
                                    isExpanded: true,
                                    decoration: const InputDecoration(labelText: 'Pemetaan Kecenderungan *'),
                                    items: dimTendencies
                                        .map((t) => DropdownMenuItem<String>(
                                              value: t['code'].toString(),
                                              child: Text(t['label'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) => setModalState(() => drafts[i].tendencyCode = v ?? ''),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: _socialSignalChoices.any((s) => s.$1 == drafts[i].socialSignal)
                                        ? drafts[i].socialSignal
                                        : null,
                                    isExpanded: true,
                                    decoration: const InputDecoration(labelText: 'Sinyal Spektrum (opsional)'),
                                    items: _socialSignalChoices
                                        .map((s) => DropdownMenuItem<String?>(
                                              value: s.$1,
                                              child: Text(s.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) => setModalState(() => drafts[i].socialSignal = v),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const Text(
                      'Catatan: Sinyal "omnivert" sengaja tidak tersedia karena hanya merupakan istilah populer untuk materi edukasi, bukan hasil asesmen.',
                      style: TextStyle(fontSize: 11.2, color: MajorFitColors.textMuted, fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 6),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Aktifkan Pertanyaan'),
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
                        if (promptCtrl.text.trim().length < 8 ||
                            drafts.length < 3 ||
                            drafts.any((d) => d.textCtrl.text.trim().length < 3 || d.behaviorCtrl.text.trim().length < 5)) {
                          if (mounted) {
                            showAppSnack(context, 'Lengkapi pertanyaan dan minimal 3 opsi beserta ringkasan perilakunya.', isError: true);
                          }
                          return;
                        }
                        setModalState(() => saving = true);
                        try {
                          final api = ref.read(apiClientProvider);
                          final payload = {
                            'dimension_id': dimId,
                            'grade_band': band,
                            'context_story': storyCtrl.text.trim().isEmpty ? null : storyCtrl.text.trim(),
                            'prompt_text': promptCtrl.text.trim(),
                            'is_active': isActive,
                            'options': [
                              for (int i = 0; i < drafts.length; i++)
                                {
                                  if (drafts[i].id != null) 'id': drafts[i].id,
                                  'option_label': labels[i],
                                  'option_text': drafts[i].textCtrl.text.trim(),
                                  'behavior_summary': drafts[i].behaviorCtrl.text.trim(),
                                  'tendency_code': drafts[i].tendencyCode,
                                  'social_spectrum_signal': drafts[i].socialSignal,
                                },
                            ],
                          };
                          if (existing == null) {
                            await api.post('/admin/personality/questions', data: payload);
                          } else {
                            await api.put('/admin/personality/questions/${existing['id']}', data: payload);
                          }
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) setModalState(() => saving = false);
                          if (mounted) showAppSnack(context, e.toString(), isError: true);
                        }
                      },
                child: Text(saving ? 'Menyimpan...' : 'Simpan Pertanyaan'),
              ),
            ],
          );
        },
      ),
    );

    storyCtrl.dispose();
    promptCtrl.dispose();
    for (final d in drafts) {
      d.dispose();
    }

    if (saved == true && mounted) {
      showAppSnack(context, 'Pertanyaan kepribadian berhasil disimpan.');
      _load();
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> q) async {
    try {
      await ref.read(apiClientProvider).put(
        '/admin/personality/questions/${asInt(q['id'])}',
        data: {'is_active': !(q['is_active'] == true)},
      );
      if (mounted) showAppSnack(context, 'Status pertanyaan diperbarui.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(int id) async {
    try {
      final res = await ref.read(apiClientProvider).delete('/admin/personality/questions/$id');
      if (mounted) showAppSnack(context, res['message']?.toString() ?? 'Pertanyaan diarsipkan secara aman.');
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
            title: 'Bank Pertanyaan Kepribadian',
            subtitle: 'Kelola pertanyaan eksplorasi 6 dimensi (tanpa benar/salah, pengarsipan aman menjaga riwayat anak)',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Pertanyaan'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              StatusBadge.info('Aktif Kelas 1–2: ${_activeByBand['1-2'] ?? 0} soal'),
              StatusBadge.info('Aktif Kelas 3–4: ${_activeByBand['3-4'] ?? 0} soal'),
              StatusBadge.info('Aktif Kelas 5–6: ${_activeByBand['5-6'] ?? 0} soal'),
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
                  decoration: const InputDecoration(hintText: 'Cari pertanyaan atau kode...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), _load);
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<int?>(
                  initialValue: _dimFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Filter Dimensi'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua 6 Dimensi')),
                    ..._dimensions.map((d) => DropdownMenuItem<int?>(
                          value: asInt(d['id']),
                          child: Text(d['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() => _dimFilter = v);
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
          InlineRefreshBar(isRefreshing: _loading && _questions.isNotEmpty, label: 'Memperbarui bank pertanyaan kepribadian...'),
          if (_loading && _questions.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat bank pertanyaan kepribadian...',
              minPlaceholderHeight: 360,
              skeleton: SkeletonTable(columns: 7, rows: 7, columnFlexes: [4, 2, 1, 1, 1, 2, 1], showPagination: false),
            )
          else if (_error != null && _questions.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_questions.isEmpty)
            const EmptyStateView(
              icon: Icons.psychology_outlined,
              title: 'Belum Ada Pertanyaan',
              description: 'Tambahkan pertanyaan baru atau reset filter.',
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
                    DataColumn(label: Text('Pertanyaan')),
                    DataColumn(label: Text('Dimensi')),
                    DataColumn(label: Text('Kelas')),
                    DataColumn(label: Text('Opsi')),
                    DataColumn(label: Text('Dipakai')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _questions.map((q) {
                    final dim = q['dimension'] as Map<String, dynamic>?;
                    final active = q['is_active'] == true;
                    final optCount = (q['options'] as List?)?.length ?? 0;
                    final usedCount = asInt(q['answers_count']);
                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 300,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(q['prompt_text']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.8)),
                                Text(q['code']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                              ],
                            ),
                          ),
                        ),
                        DataCell(Text(dim?['name']?.toString() ?? '-', style: const TextStyle(fontSize: 12.2))),
                        DataCell(StatusBadge.neutral('Kelas ${q['grade_band']}')),
                        DataCell(Text('$optCount opsi', style: const TextStyle(fontSize: 12.2))),
                        DataCell(Text('$usedCount jwb', style: const TextStyle(fontSize: 12.2))),
                        DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif')),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: active ? 'Nonaktifkan' : 'Aktifkan',
                                icon: Icon(active ? Icons.toggle_on_rounded : Icons.toggle_off_outlined, color: active ? MajorFitColors.success : MajorFitColors.textMuted),
                                onPressed: () => _toggleActive(q),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined, size: 19, color: MajorFitColors.blue),
                                onPressed: () => _openForm(existing: q),
                              ),
                              IconButton(
                                tooltip: 'Arsipkan (riwayat tetap aman)',
                                icon: const Icon(Icons.archive_outlined, size: 19, color: MajorFitColors.error),
                                onPressed: () => _archive(asInt(q['id'])),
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
