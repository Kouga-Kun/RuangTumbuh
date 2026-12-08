import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class AdminInterestExplorationPage extends ConsumerStatefulWidget {
  const AdminInterestExplorationPage({super.key});

  @override
  ConsumerState<AdminInterestExplorationPage> createState() => _AdminInterestExplorationPageState();
}

class _AdminInterestExplorationPageState extends ConsumerState<AdminInterestExplorationPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _loadSeq = 0;

  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _responseScale = [];
  List<Map<String, dynamic>> _items = [];
  int _currentPage = 1;
  int _lastPage = 1;
  int _totalMatched = 0;

  String? _bandFilter;
  String? _domainFilter;
  String _statusFilter = 'all';
  String _search = '';

  bool _loading = true;
  bool _busyAction = false;
  String? _error;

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

  Future<void> _load({int? page}) async {
    final seq = ++_loadSeq;
    final targetPage = page ?? _currentPage;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/admin/interest-exploration/questions',
        queryParameters: {
          'page': targetPage,
          'per_page': 44,
          'status': _statusFilter,
          'grade_band': ?_bandFilter,
          'domain_code': ?_domainFilter,
          if (_search.isNotEmpty) 'search': _search,
        },
      );
      if (!mounted || seq != _loadSeq) return;
      final data = (res['data'] as Map<String, dynamic>?) ?? const {};
      final meta = (data['meta'] as Map<String, dynamic>?) ?? const {};
      setState(() {
        _summary = data['summary'] as Map<String, dynamic>?;
        _responseScale = ((data['response_scale'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
        _items = ((data['items'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
        _currentPage = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _totalMatched = asInt(meta['total'], _items.length);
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

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _search = val.trim();
      _load(page: 1);
    });
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _bandFilter = null;
      _domainFilter = null;
      _statusFilter = 'all';
      _search = '';
    });
    _load(page: 1);
  }

  Color _parseHex(String? hex, {Color fallback = MajorFitColors.blue}) {
    if (hex == null || hex.isEmpty) return fallback;
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  Future<void> _toggleActive(Map<String, dynamic> q, bool nextActive) async {
    final id = asInt(q['id']);
    final code = q['code']?.toString() ?? '#$id';
    setState(() => _busyAction = true);
    try {
      await ref.read(apiClientProvider).put(
        '/admin/interest-exploration/questions/$id',
        data: {
          'is_active': nextActive,
          if (q['is_archived'] == true && nextActive) 'restore': true,
        },
      );
      if (mounted) {
        showAppSnack(context, 'Pertanyaan $code ${nextActive ? 'diaktifkan' : 'dinonaktifkan'}.');
        await _load();
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _archiveQuestion(Map<String, dynamic> q) async {
    final id = asInt(q['id']);
    final code = q['code']?.toString() ?? '#$id';
    final ansCnt = asInt(q['answers_count']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan Pertanyaan $code?'),
        content: Text(
          ansCnt > 0
              ? 'Pertanyaan ini sudah pernah dijawab $ansCnt kali. Pengarsipan bersifat non-destruktif (soft delete) sehingga histori jawaban anak tetap terjaga dan tidak rusak.'
              : 'Pertanyaan akan diarsipkan secara non-destruktif dan tidak muncul pada sesi baru anak.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MajorFitColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busyAction = true);
    try {
      final res = await ref.read(apiClientProvider).delete('/admin/interest-exploration/questions/$id');
      if (mounted) {
        showAppSnack(context, res['message']?.toString() ?? 'Pertanyaan diarsipkan.');
        await _load();
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _showDetailDialog(Map<String, dynamic> q) async {
    final opts = ((q['response_options'] as List?) ?? _responseScale).whereType<Map<String, dynamic>>().toList();
    final related = ((q['related_riasec_codes'] as List?) ?? const []).map((e) => e.toString()).toList();
    final isContext = q['domain_group']?.toString() == 'context_extension';
    final isArchived = q['is_archived'] == true;
    final isActive = q['is_active'] == true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Detail ${q['code'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            if (isArchived)
              StatusBadge.neutral('Diarsipkan')
            else if (isActive)
              StatusBadge.success('Aktif')
            else
              StatusBadge.warning('Nonaktif'),
          ],
        ),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge.info('Kelas ${q['grade_band']} SD'),
                    StatusBadge.neutral('Item #${asInt(q['item_number'], 1)}'),
                    StatusBadge(
                      label: q['domain_name']?.toString() ?? '',
                      color: _parseHex(q['domain_color_hex']?.toString()),
                    ),
                    StatusBadge.neutral(isContext ? 'Konteks Tambahan (Bukan RIASEC Baru)' : 'Kerangka RIASEC'),
                    StatusBadge.neutral('Dijawab: ${asInt(q['answers_count'])}×'),
                  ],
                ),
                if (related.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Irisan RIASEC (informasional saja, TIDAK menggandakan skor): ${related.join(', ')}',
                    style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 12),
                const Text('Teks Pertanyaan:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.2, color: MajorFitColors.textMuted)),
                const SizedBox(height: 4),
                Text(
                  q['question_text']?.toString() ?? '',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: MajorFitColors.navy, height: 1.45),
                ),
                const SizedBox(height: 14),
                const Text('Pilihan Respons & Pemetaan Bobot Penilaian (Server-Side):', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.2, color: MajorFitColors.textMuted)),
                const SizedBox(height: 6),
                ...opts.map((o) {
                  final isScored = o['is_scored'] == true;
                  final scoreVal = o['score'];
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: MajorFitColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${o['emoji'] ?? ''} ${o['label'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        if (isScored)
                          StatusBadge.info('Nilai: $scoreVal (Dihitung)')
                        else
                          StatusBadge.warning('NULL (Tidak dihitung sebagai 0)'),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                const Text(
                  'Perlindungan Data: Bobot angka tidak pernah dikirim ke Child Mode. Mengedit atau mengarsipkan pertanyaan tidak mengubah histori jawaban anak.',
                  style: TextStyle(fontSize: 11.4, color: MajorFitColors.textMuted),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _showEditOrCreateDialog(existing: q);
            },
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditOrCreateDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final domains = ((_summary?['domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    if (domains.isEmpty) {
      showAppSnack(context, 'Daftar bidang eksplorasi belum dimuat.', isError: true);
      return;
    }

    String domainCode = isEdit
        ? (existing['domain_code']?.toString() ?? domains.first['code'].toString())
        : (_domainFilter ?? domains.first['code'].toString());
    String gradeBand = isEdit ? (existing['grade_band']?.toString() ?? '1-2') : (_bandFilter ?? '1-2');
    bool isActive = isEdit ? (existing['is_active'] == true) : true;
    final textCtrl = TextEditingController(text: existing?['question_text']?.toString() ?? '');
    final itemCtrl = TextEditingController(text: isEdit ? '${asInt(existing['item_number'], 1)}' : '');
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(
            isEdit ? 'Edit Pertanyaan ${existing['code'] ?? ''}' : 'Tambah Pertanyaan Kenali Minatku',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (err != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(err!, style: const TextStyle(fontSize: 12.2, color: Color(0xFF991B1B))),
                    ),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: domainCode,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Bidang Eksplorasi', border: OutlineInputBorder(), isDense: true),
                    items: domains
                        .map((d) => DropdownMenuItem<String>(
                              value: d['code'].toString(),
                              child: Text('${d['code']} — ${d['name']}', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setDlg(() => domainCode = v ?? domainCode),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String>(
                          initialValue: gradeBand,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kelompok Kelas', border: OutlineInputBorder(), isDense: true),
                          items: const [
                            DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setDlg(() => gradeBand = v ?? gradeBand),
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: itemCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'No. Item',
                            hintText: 'Otomatis',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Teks Pertanyaan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Aktif (dapat muncul di sesi Child Mode)', style: TextStyle(fontSize: 13)),
                      value: isActive,
                      onChanged: (v) => setDlg(() => isActive = v),
                    ),
                  ),
                  if (isEdit && asInt(existing['answers_count']) > 0)
                    Text(
                      'Info: Pertanyaan ini sudah dijawab ${asInt(existing['answers_count'])}×. Perubahan hanya berlaku untuk sesi baru; histori lama tetap menggunakan snapshot teks asli.',
                      style: const TextStyle(fontSize: 11.6, color: MajorFitColors.textMuted),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final txt = textCtrl.text.trim();
                      if (txt.length < 8) {
                        setDlg(() => err = 'Teks pertanyaan minimal 8 karakter.');
                        return;
                      }
                      final itemNo = int.tryParse(itemCtrl.text.trim());
                      setDlg(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        final body = {
                          'domain_code': domainCode,
                          'grade_band': gradeBand,
                          'item_number': ?itemNo,
                          'question_text': txt,
                          'is_active': isActive,
                          if (isEdit && existing['is_archived'] == true && isActive) 'restore': true,
                        };
                        if (isEdit) {
                          await ref.read(apiClientProvider).put(
                            '/admin/interest-exploration/questions/${asInt(existing['id'])}',
                            data: body,
                          );
                        } else {
                          await ref.read(apiClientProvider).post(
                            '/admin/interest-exploration/questions',
                            data: body,
                          );
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop(true);
                      } catch (e) {
                        setDlg(() {
                          saving = false;
                          err = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );

    textCtrl.dispose();
    itemCtrl.dispose();

    if (saved == true && mounted) {
      showAppSnack(context, isEdit ? 'Pertanyaan berhasil diperbarui.' : 'Pertanyaan baru berhasil ditambahkan.');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary ?? const <String, dynamic>{};
    final domains = ((summary['domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final activeByBand = (summary['active_by_band'] as Map<String, dynamic>?) ?? const {};
    final matrix = ((summary['matrix_active'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Bank Pertanyaan Kenali Minatku (132)',
            subtitle: 'Kelola 132 pertanyaan eksplorasi minat SD kelas 1–6 (11 bidang: 6 RIASEC + 5 konteks tambahan) tanpa mengedit source code.',
            action: FilledButton.icon(
              onPressed: _busyAction ? null : () => _showEditOrCreateDialog(),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Tambah Pertanyaan'),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.blueSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.blueBorder),
            ),
            child: Text(
              summary['source_notice']?.toString() ??
                  'Materi awal Versi 1.0 (132 pertanyaan, bank instrumen RuangTumbuh). Perubahan teks tidak mengubah histori jawaban anak karena setiap sesi menyimpan snapshot.',
              style: const TextStyle(fontSize: 12.2, color: MajorFitColors.blueDeep, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),

          // Metric Cards
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 1020 ? 5 : (c.maxWidth >= 600 ? 3 : 2);
              final w = (c.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Total Bank',
                      value: '${asInt(summary['total_non_archived'])}',
                      helper: '${asInt(summary['domains_count'], 11)} bidang aktif',
                      icon: Icons.explore_rounded,
                      iconColor: MajorFitColors.navy,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Aktif',
                      value: '${asInt(summary['active'])}',
                      helper: '${asInt(summary['inactive'])} nonaktif • ${asInt(summary['archived'])} arsip',
                      icon: Icons.check_circle_rounded,
                      iconColor: MajorFitColors.success,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Kelas 1–2',
                      value: '${asInt(activeByBand['1-2'])}',
                      helper: 'Aktif (target 44)',
                      icon: Icons.child_care_rounded,
                      iconColor: MajorFitColors.blue,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Kelas 3–4',
                      value: '${asInt(activeByBand['3-4'])}',
                      helper: 'Aktif (target 44)',
                      icon: Icons.school_rounded,
                      iconColor: MajorFitColors.teal,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Kelas 5–6',
                      value: '${asInt(activeByBand['5-6'])}',
                      helper: 'Aktif (target 44)',
                      icon: Icons.auto_stories_rounded,
                      iconColor: MajorFitColors.violet,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          // Collapsible Matrix & Response Scale Reference
          if (matrix.isNotEmpty) ...[
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  title: const Text(
                    'Matriks 11 Bidang × 3 Kelompok Kelas & Skala Penilaian',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.6, color: MajorFitColors.navy),
                  ),
                  subtitle: const Text(
                    'Target standar PDF: 4 pertanyaan aktif per bidang per kelompok kelas (44/band = 132 total)',
                    style: TextStyle(fontSize: 11.6, color: MajorFitColors.textMuted),
                  ),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: DataTable(
                        headingRowHeight: 36,
                        dataRowMinHeight: 34,
                        dataRowMaxHeight: 38,
                        columnSpacing: 18,
                        columns: const [
                          DataColumn(label: Text('Kode', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          DataColumn(label: Text('Bidang Eksplorasi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          DataColumn(label: Text('Kelompok', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          DataColumn(label: Text('Kls 1–2', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                          DataColumn(label: Text('Kls 3–4', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                          DataColumn(label: Text('Kls 5–6', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                          DataColumn(label: Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                        ],
                        rows: matrix.map((m) {
                          final isCtx = m['domain_group']?.toString() == 'context_extension';
                          return DataRow(cells: [
                            DataCell(Text(m['code']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                            DataCell(Text(m['short_name']?.toString() ?? '', style: const TextStyle(fontSize: 12))),
                            DataCell(Text(isCtx ? 'Konteks Tambahan' : 'RIASEC', style: const TextStyle(fontSize: 11.5))),
                            DataCell(Text('${asInt(m['1-2'])}', style: const TextStyle(fontSize: 12))),
                            DataCell(Text('${asInt(m['3-4'])}', style: const TextStyle(fontSize: 12))),
                            DataCell(Text('${asInt(m['5-6'])}', style: const TextStyle(fontSize: 12))),
                            DataCell(Text('${asInt(m['total'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          ]);
                        }).toList(),
                      ),
                    ),
                    if (_responseScale.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: _responseScale.map((o) {
                            final scored = o['is_scored'] == true;
                            return StatusBadge(
                              label: '${o['label']} = ${scored ? o['score'] : 'NULL (tidak dinilai)'}',
                              color: scored ? MajorFitColors.blue : MajorFitColors.warning,
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Filters (all dropdowns with isExpanded: true & ellipsis!)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                          hintText: 'Cari kode atau teks pertanyaan...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: DropdownButtonFormField<String?>(
                        initialValue: _bandFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kelompok Kelas',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: const [
                          DropdownMenuItem<String?>(value: null, child: Text('Semua Kelas', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem<String?>(value: '1-2', child: Text('Kelas 1–2 SD', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem<String?>(value: '3-4', child: Text('Kelas 3–4 SD', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem<String?>(value: '5-6', child: Text('Kelas 5–6 SD', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) {
                          setState(() => _bandFilter = v);
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 240,
                      child: DropdownButtonFormField<String?>(
                        initialValue: _domainFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Bidang Minat',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Semua 11 Bidang', overflow: TextOverflow.ellipsis)),
                          ...domains.map((d) => DropdownMenuItem<String?>(
                                value: d['code'].toString(),
                                child: Text('${d['code']} — ${d['short_name']}', overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (v) {
                          setState(() => _domainFilter = v);
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('Semua Status', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'active', child: Text('Aktif', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'inactive', child: Text('Nonaktif', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'archived', child: Text('Diarsipkan', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) {
                          setState(() => _statusFilter = v ?? 'all');
                          _load(page: 1);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      'Menampilkan ${_items.length} dari $_totalMatched pertanyaan',
                      style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                    ),
                    TextButton(onPressed: _resetFilters, child: const Text('Reset Filter')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InlineRefreshBar(isRefreshing: _loading && _items.isNotEmpty, label: 'Memperbarui bank pertanyaan...'),
          if (_loading && _items.isEmpty)
            DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat bank pertanyaan Kenali Minatku...',
              minPlaceholderHeight: 380,
              skeleton: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(
                  6,
                  (i) => Padding(
                    padding: EdgeInsets.only(bottom: i == 5 ? 0 : 10),
                    child: const SkeletonListItem(
                      leadingSize: 38,
                      circleLeading: false,
                      subtitleLines: 2,
                      trailingWidth: 82,
                      padding: EdgeInsets.all(14),
                    ),
                  ),
                ),
              ),
            )
          else if (_error != null && _items.isEmpty)
            ErrorStateView(message: _error!, onRetry: () => _load())
          else if (_items.isEmpty)
            const EmptyStateView(
              icon: Icons.search_off_rounded,
              title: 'Tidak Ada Pertanyaan Cocok',
              description: 'Ubah filter pencarian atau tambahkan pertanyaan baru.',
            )
          else ...[
            ..._items.map((q) {
              final isArchived = q['is_archived'] == true;
              final isActive = q['is_active'] == true;
              final isCtx = q['domain_group']?.toString() == 'context_extension';
              final domColor = _parseHex(q['domain_color_hex']?.toString());
              final ansCnt = asInt(q['answers_count']);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive ? domColor.withValues(alpha: 0.35) : MajorFitColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(label: q['code']?.toString() ?? '', color: MajorFitColors.navy),
                        if (isArchived)
                          StatusBadge.neutral('Diarsipkan')
                        else if (isActive)
                          StatusBadge.success('Aktif')
                        else
                          StatusBadge.warning('Nonaktif'),
                        StatusBadge.info('Kelas ${q['grade_band']}'),
                        StatusBadge(label: '${q['domain_code']} • ${q['domain_short_name']}', color: domColor),
                        StatusBadge.neutral(isCtx ? 'Konteks' : 'RIASEC'),
                        if (ansCnt > 0) StatusBadge.neutral('Dijawab $ansCnt×'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      q['question_text']?.toString() ?? '',
                      style: const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700, color: MajorFitColors.navy, height: 1.42),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: () => _showDetailDialog(q),
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('Detail & Bobot'),
                        ),
                        TextButton.icon(
                          onPressed: _busyAction ? null : () => _showEditOrCreateDialog(existing: q),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                        ),
                        if (!isActive)
                          TextButton.icon(
                            onPressed: _busyAction ? null : () => _toggleActive(q, true),
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 16, color: MajorFitColors.success),
                            label: Text(isArchived ? 'Pulihkan' : 'Aktifkan', style: const TextStyle(color: Color(0xFF047857))),
                          ),
                        if (isActive)
                          TextButton.icon(
                            onPressed: _busyAction ? null : () => _toggleActive(q, false),
                            icon: const Icon(Icons.pause_circle_outline_rounded, size: 16, color: MajorFitColors.warning),
                            label: const Text('Nonaktifkan'),
                          ),
                        if (!isArchived)
                          TextButton.icon(
                            onPressed: _busyAction ? null : () => _archiveQuestion(q),
                            icon: const Icon(Icons.archive_outlined, size: 16, color: MajorFitColors.error),
                            label: const Text('Arsip', style: TextStyle(color: MajorFitColors.error)),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            if (_lastPage > 1) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text('Halaman $_currentPage dari $_lastPage (Total $_totalMatched pertanyaan)', style: const TextStyle(fontSize: 12.4, color: MajorFitColors.textSecondary)),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _currentPage > 1 && !_loading ? () => _load(page: _currentPage - 1) : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        label: const Text('Sebelumnya'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _currentPage < _lastPage && !_loading ? () => _load(page: _currentPage + 1) : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: const Text('Berikutnya'),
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
