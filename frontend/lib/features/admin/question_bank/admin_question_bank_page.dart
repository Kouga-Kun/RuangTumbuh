import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class AdminQuestionBankPage extends ConsumerStatefulWidget {
  const AdminQuestionBankPage({super.key});

  @override
  ConsumerState<AdminQuestionBankPage> createState() => _AdminQuestionBankPageState();
}

class _AdminQuestionBankPageState extends ConsumerState<AdminQuestionBankPage> {
  static const List<String> _defaultSubjects = [
    'Matematika',
    'Bahasa Indonesia',
    'IPAS',
    'Bahasa Inggris',
    'Pendidikan Pancasila',
    'Penalaran dan Logika',
  ];

  static const List<String> _difficulties = ['Mudah', 'Menengah', 'Menantang'];

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  int _loadSeq = 0;

  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _items = [];
  int _currentPage = 1;
  int _lastPage = 1;
  int _totalMatched = 0;

  int? _gradeFilter;
  String? _subjectFilter;
  String? _topicFilter;
  String? _difficultyFilter;
  String _statusFilter = 'all';
  bool _flaggedOnly = false;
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
        '/admin/question-bank',
        queryParameters: {
          'page': targetPage,
          'per_page': 20,
          'review_status': _statusFilter,
          if (_gradeFilter != null) 'grade_level': _gradeFilter,
          if (_subjectFilter != null) 'subject': _subjectFilter,
          if (_topicFilter != null) 'topic': _topicFilter,
          if (_difficultyFilter != null) 'difficulty': _difficultyFilter,
          if (_flaggedOnly) 'flagged_only': 1,
          if (_search.isNotEmpty) 'search': _search,
        },
      );
      if (!mounted || seq != _loadSeq) return;
      final data = (res['data'] as Map<String, dynamic>?) ?? const {};
      final meta = (data['meta'] as Map<String, dynamic>?) ?? const {};
      setState(() {
        _summary = data['summary'] as Map<String, dynamic>?;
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
      _gradeFilter = null;
      _subjectFilter = null;
      _topicFilter = null;
      _difficultyFilter = null;
      _statusFilter = 'all';
      _flaggedOnly = false;
      _search = '';
    });
    _load(page: 1);
  }

  Widget _statusBadge(String status) {
    return switch (status) {
      'active' => StatusBadge.success('Aktif'),
      'needs_revision' => StatusBadge.warning('Perlu Perbaikan'),
      'archived' => StatusBadge.neutral('Diarsipkan'),
      _ => StatusBadge.info('Draft'),
    };
  }

  Color _difficultyColor(String diff) {
    return switch (diff) {
      'Mudah' => MajorFitColors.success,
      'Menengah' => MajorFitColors.warning,
      'Menantang' => const Color(0xFFE11D48),
      _ => MajorFitColors.info,
    };
  }

  Future<void> _quickToggleStatus(Map<String, dynamic> q, String targetStatus) async {
    final id = asInt(q['id']);
    final code = q['code']?.toString() ?? '#$id';
    if (targetStatus == 'active' && q['has_hard_flags'] == true) {
      showAppSnack(
        context,
        'Soal $code memiliki bendera QA (error). Buka "Edit / Review" untuk meninjau & memperbaiki terlebih dahulu.',
        isError: true,
      );
      return;
    }

    setState(() => _busyAction = true);
    try {
      await ref.read(apiClientProvider).put(
        '/admin/question-bank/$id',
        data: {'review_status': targetStatus},
      );
      if (mounted) {
        showAppSnack(context, 'Status soal $code diubah menjadi $targetStatus.');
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan Soal $code?'),
        content: const Text(
          'Pengarsipan bersifat non-destruktif (soft delete). Soal tidak akan muncul di sesi baru Child Mode, sedangkan riwayat & snapshot hasil anak sebelumnya tetap aman.',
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
    if (confirmed != true || !mounted) return;

    setState(() => _busyAction = true);
    try {
      await ref.read(apiClientProvider).delete('/admin/question-bank/$id');
      if (mounted) {
        showAppSnack(context, 'Soal $code berhasil diarsipkan.');
        await _load();
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _showDetailDialog(Map<String, dynamic> q) async {
    final options = ((q['options'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final correctOpt = q['correct_option']?.toString().toUpperCase() ?? '';
    final flags = ((q['quality_flags'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final status = q['review_status']?.toString() ?? 'draft';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Detail Soal ${q['code'] ?? ''}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
            ),
            _statusBadge(status),
          ],
        ),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge.info('Kelas ${asInt(q['grade_level'])} SD'),
                    StatusBadge.neutral(q['subject']?.toString() ?? ''),
                    StatusBadge.neutral(q['topic']?.toString() ?? ''),
                    StatusBadge(
                      label: q['difficulty']?.toString() ?? '',
                      color: _difficultyColor(q['difficulty']?.toString() ?? ''),
                    ),
                    if (q['is_enrichment'] == true) StatusBadge.warning('Pengayaan Kls 1–2'),
                  ],
                ),
                if (flags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...flags.map((f) {
                    final isErr = f['severity']?.toString() == 'error';
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isErr ? const Color(0xFFFEF2F2) : MajorFitColors.blueSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isErr ? const Color(0xFFFECACA) : MajorFitColors.blueBorder,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isErr ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                            size: 18,
                            color: isErr ? MajorFitColors.error : MajorFitColors.info,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${f['code']}: ${f['message']}',
                              style: TextStyle(
                                fontSize: 12.2,
                                color: isErr ? const Color(0xFF991B1B) : MajorFitColors.blueDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                const Text('Pertanyaan:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: MajorFitColors.textMuted)),
                const SizedBox(height: 4),
                Text(
                  q['question_text']?.toString() ?? '',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: MajorFitColors.navy, height: 1.45),
                ),
                const SizedBox(height: 12),
                const Text('Pilihan Jawaban:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: MajorFitColors.textMuted)),
                const SizedBox(height: 6),
                ...options.map((opt) {
                  final k = opt['key']?.toString().toUpperCase() ?? '';
                  final isKey = k == correctOpt;
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isKey ? const Color(0xFFECFDF5) : MajorFitColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isKey ? MajorFitColors.success : MajorFitColors.border,
                        width: isKey ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '$k. ',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: isKey ? const Color(0xFF047857) : MajorFitColors.navy,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            opt['text']?.toString() ?? '',
                            style: TextStyle(
                              fontWeight: isKey ? FontWeight.w700 : FontWeight.w500,
                              color: MajorFitColors.navy,
                            ),
                          ),
                        ),
                        if (isKey) StatusBadge.success('Kunci Jawaban'),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MajorFitColors.tealSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MajorFitColors.tealBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kunci: $correctOpt • Pembahasan:',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.3, color: MajorFitColors.tealDeep),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        q['explanation']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 13, color: MajorFitColors.navy, height: 1.45),
                      ),
                    ],
                  ),
                ),
                if ((q['review_notes']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Catatan Review: ${q['review_notes']}',
                    style: const TextStyle(fontSize: 12.2, color: MajorFitColors.textSecondary, fontStyle: FontStyle.italic),
                  ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Perlindungan Riwayat: Kunci & pembahasan hanya terlihat oleh Admin (serta anak/orang tua setelah sesi selesai). Mengedit soal tidak mengubah nilai sesi historis.',
                  style: TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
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
            label: const Text('Edit / Review'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditOrCreateDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final availableSubjects = ((_summary?['available_subjects'] as List?) ?? _defaultSubjects)
        .map((e) => e.toString())
        .toList();

    int grade = isEdit ? asInt(existing['grade_level'], 1) : (_gradeFilter ?? 1);
    String subject = isEdit ? (existing['subject']?.toString() ?? availableSubjects.first) : (_subjectFilter ?? availableSubjects.first);
    if (!availableSubjects.contains(subject)) availableSubjects.add(subject);
    String difficulty = isEdit ? (existing['difficulty']?.toString() ?? 'Mudah') : 'Mudah';
    String correctOption = isEdit ? (existing['correct_option']?.toString().toUpperCase() ?? 'A') : 'A';
    String reviewStatus = isEdit ? (existing['review_status']?.toString() ?? 'draft') : 'draft';
    bool clearHardFlags = false;

    final topicCtrl = TextEditingController(text: existing?['topic']?.toString() ?? '');
    final questionCtrl = TextEditingController(text: existing?['question_text']?.toString() ?? '');
    final optACtrl = TextEditingController(text: existing?['option_a']?.toString() ?? '');
    final optBCtrl = TextEditingController(text: existing?['option_b']?.toString() ?? '');
    final optCCtrl = TextEditingController(text: existing?['option_c']?.toString() ?? '');
    final optDCtrl = TextEditingController(text: existing?['option_d']?.toString() ?? '');
    final explCtrl = TextEditingController(text: existing?['explanation']?.toString() ?? '');
    final notesCtrl = TextEditingController(text: existing?['review_notes']?.toString() ?? '');
    final hasHardFlags = existing?['has_hard_flags'] == true;

    String? formErr;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(
            isEdit ? 'Edit & Review Soal ${existing['code'] ?? ''}' : 'Tambah Soal Baru',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
          ),
          content: SizedBox(
            width: 640,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (formErr != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(formErr!, style: const TextStyle(fontSize: 12.2, color: Color(0xFF991B1B))),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 145,
                        child: DropdownButtonFormField<int>(
                          initialValue: grade,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kelas SD', border: OutlineInputBorder(), isDense: true),
                          items: [1, 2, 3, 4, 5, 6]
                              .map((g) => DropdownMenuItem(value: g, child: Text('Kelas $g', overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: isEdit ? null : (v) => setDlg(() => grade = v ?? 1),
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: DropdownButtonFormField<String>(
                          initialValue: subject,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Mata Pelajaran', border: OutlineInputBorder(), isDense: true),
                          items: availableSubjects
                              .map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setDlg(() => subject = v ?? subject),
                        ),
                      ),
                      SizedBox(
                        width: 165,
                        child: DropdownButtonFormField<String>(
                          initialValue: difficulty,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kesulitan', border: OutlineInputBorder(), isDense: true),
                          items: _difficulties
                              .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setDlg(() => difficulty = v ?? 'Mudah'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: topicCtrl,
                    decoration: const InputDecoration(labelText: 'Topik / Materi', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: questionCtrl,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(labelText: 'Pertanyaan', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: optACtrl,
                    decoration: const InputDecoration(labelText: 'Opsi A', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: optBCtrl,
                    decoration: const InputDecoration(labelText: 'Opsi B', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: optCCtrl,
                    decoration: const InputDecoration(labelText: 'Opsi C', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: optDCtrl,
                    decoration: const InputDecoration(labelText: 'Opsi D', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: 175,
                        child: DropdownButtonFormField<String>(
                          initialValue: correctOption,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Kunci Jawaban', border: OutlineInputBorder(), isDense: true),
                          items: const ['A', 'B', 'C', 'D']
                              .map((o) => DropdownMenuItem(value: o, child: Text('Opsi $o', overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) => setDlg(() => correctOption = v ?? 'A'),
                        ),
                      ),
                      SizedBox(
                        width: 245,
                        child: DropdownButtonFormField<String>(
                          initialValue: reviewStatus,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Status Review', border: OutlineInputBorder(), isDense: true),
                          items: [
                            const DropdownMenuItem(value: 'draft', child: Text('Draft (Menunggu Review)', overflow: TextOverflow.ellipsis)),
                            const DropdownMenuItem(value: 'needs_revision', child: Text('Perlu Perbaikan', overflow: TextOverflow.ellipsis)),
                            const DropdownMenuItem(value: 'active', child: Text('Aktif (Tampil di Child Mode)', overflow: TextOverflow.ellipsis)),
                            if (isEdit) const DropdownMenuItem(value: 'archived', child: Text('Diarsipkan', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setDlg(() => reviewStatus = v ?? 'draft'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: explCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Pembahasan', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Catatan Review Admin/Guru (Opsional)', border: OutlineInputBorder(), isDense: true),
                  ),
                  if (isEdit && hasHardFlags) ...[
                    const SizedBox(height: 8),
                    Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Hapus bendera error QA (soal sudah saya perbaiki)', style: TextStyle(fontSize: 12.6)),
                        value: clearHardFlags,
                        onChanged: (v) => setDlg(() => clearHardFlags = v ?? false),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final opts = [optACtrl.text.trim(), optBCtrl.text.trim(), optCCtrl.text.trim(), optDCtrl.text.trim()];
                      if (topicCtrl.text.trim().isEmpty ||
                          questionCtrl.text.trim().isEmpty ||
                          explCtrl.text.trim().isEmpty ||
                          opts.any((o) => o.isEmpty)) {
                        setDlg(() => formErr = 'Semua kolom wajib (topik, pertanyaan, opsi A–D, pembahasan) harus diisi.');
                        return;
                      }
                      if (opts.toSet().length < 4) {
                        setDlg(() => formErr = 'Keempat opsi jawaban harus unik (case-sensitive).');
                        return;
                      }

                      setDlg(() {
                        saving = true;
                        formErr = null;
                      });

                      try {
                        final body = {
                          if (!isEdit) 'grade_level': grade,
                          'subject': subject,
                          'topic': topicCtrl.text.trim(),
                          'difficulty': difficulty,
                          'question_text': questionCtrl.text.trim(),
                          'option_a': opts[0],
                          'option_b': opts[1],
                          'option_c': opts[2],
                          'option_d': opts[3],
                          'correct_option': correctOption,
                          'explanation': explCtrl.text.trim(),
                          'review_status': reviewStatus,
                          'review_notes': notesCtrl.text.trim(),
                          if (clearHardFlags) 'clear_hard_flags': true,
                        };
                        if (isEdit) {
                          await ref.read(apiClientProvider).put('/admin/question-bank/${asInt(existing['id'])}', data: body);
                        } else {
                          await ref.read(apiClientProvider).post('/admin/question-bank', data: body);
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop(true);
                      } catch (e) {
                        setDlg(() {
                          saving = false;
                          formErr = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );

    topicCtrl.dispose();
    questionCtrl.dispose();
    optACtrl.dispose();
    optBCtrl.dispose();
    optCCtrl.dispose();
    optDCtrl.dispose();
    explCtrl.dispose();
    notesCtrl.dispose();

    if (saved == true && mounted) {
      showAppSnack(context, isEdit ? 'Soal berhasil diperbarui.' : 'Soal baru berhasil ditambahkan.');
      await _load();
    }
  }

  Future<void> _showBulkStatusDialog() async {
    int? scopeGrade = _gradeFilter;
    String? scopeSubject = _subjectFilter;
    String targetStatus = 'active';
    String sourceStatus = 'draft';
    final noteCtrl = TextEditingController();
    final availableSubjects = ((_summary?['available_subjects'] as List?) ?? _defaultSubjects)
        .map((e) => e.toString())
        .toList();
    bool busy = false;
    String? err;

    final resultMsg = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Aksi Status Massal Bank Soal', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Gunakan ini setelah meninjau soal draf. Soal berstatus "Perlu Perbaikan" (needs_revision) otomatis dilindungi agar tidak ikut aktif sebelum diperbaiki.',
                  style: TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 12),
                if (err != null) ...[
                  Text(err!, style: const TextStyle(color: MajorFitColors.error, fontSize: 12.2)),
                  const SizedBox(height: 8),
                ],
                DropdownButtonFormField<int?>(
                  initialValue: scopeGrade,
                  decoration: const InputDecoration(labelText: 'Cakupan Kelas', border: OutlineInputBorder(), isDense: true),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Semua Kelas (1–6)')),
                    ...[1, 2, 3, 4, 5, 6].map((g) => DropdownMenuItem<int?>(value: g, child: Text('Kelas $g SD'))),
                  ],
                  onChanged: (v) => setDlg(() => scopeGrade = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: scopeSubject,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Cakupan Mata Pelajaran', border: OutlineInputBorder(), isDense: true),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Semua Mata Pelajaran')),
                    ...availableSubjects.map((s) => DropdownMenuItem<String?>(value: s, child: Text(s))),
                  ],
                  onChanged: (v) => setDlg(() => scopeSubject = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: sourceStatus,
                  decoration: const InputDecoration(labelText: 'Dari Status', border: OutlineInputBorder(), isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Hanya Draft (disarankan)')),
                    DropdownMenuItem(value: 'active', child: Text('Hanya Aktif')),
                    DropdownMenuItem(value: 'all', child: Text('Semua (non-arsip)')),
                  ],
                  onChanged: (v) => setDlg(() => sourceStatus = v ?? 'draft'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: targetStatus,
                  decoration: const InputDecoration(labelText: 'Ubah ke Status', border: OutlineInputBorder(), isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Aktif (Setujui untuk Child Mode)')),
                    DropdownMenuItem(value: 'draft', child: Text('Draft (Nonaktifkan sementara)')),
                  ],
                  onChanged: (v) => setDlg(() => targetStatus = v ?? 'active'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Review (Opsional)',
                    hintText: 'Contoh: Sudah ditinjau tim guru SD batch 1',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.of(ctx).pop(), child: const Text('Batal')),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDlg(() {
                        busy = true;
                        err = null;
                      });
                      try {
                        final res = await ref.read(apiClientProvider).post(
                          '/admin/question-bank/bulk-status',
                          data: {
                            'target_status': targetStatus,
                            'source_status': sourceStatus,
                            'include_needs_revision': false,
                            'grade_level': ?scopeGrade,
                            'subject': ?scopeSubject,
                            if (noteCtrl.text.trim().isNotEmpty) 'review_notes': noteCtrl.text.trim(),
                          },
                        );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop(res['message']?.toString() ?? 'Status massal diperbarui.');
                        }
                      } catch (e) {
                        setDlg(() {
                          busy = false;
                          err = e.toString();
                        });
                      }
                    },
              child: Text(busy ? 'Memproses...' : 'Terapkan'),
            ),
          ],
        ),
      ),
    );
    noteCtrl.dispose();

    if (resultMsg != null && mounted) {
      showAppSnack(context, resultMsg);
      await _load(page: 1);
    }
  }

  Future<void> _showImportCsvDialog() async {
    Uint8List? pickedBytes;
    String? pickedFileName;
    final sourceCtrl = TextEditingController(text: 'MAJORFIT_INTERNAL_600_V1');
    bool updateExisting = false;
    bool strict600 = false;
    bool busy = false;
    String? statusMsg;
    bool isError = false;
    Map<String, dynamic>? lastSummary;
    bool didWrite = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Impor Bank Soal dari CSV (Idempoten)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Kolom wajib: kelas, nomor_soal, mata_pelajaran, topik, tingkat_kesulitan, pertanyaan, opsi_A, opsi_B, opsi_C, opsi_D, kunci_jawaban, pembahasan. Impor ulang file yang sama aman dan tidak membuat duplikat. Soal baru masuk sebagai draft / needs_revision.',
                    style: TextStyle(fontSize: 12.2, color: MajorFitColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final picked = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: const ['csv', 'txt'],
                              withData: true,
                            );
                            if (picked != null && picked.files.isNotEmpty) {
                              final f = picked.files.first;
                              setDlg(() {
                                pickedBytes = f.bytes;
                                pickedFileName = f.name;
                                statusMsg = null;
                                lastSummary = null;
                              });
                            }
                          },
                    icon: const Icon(Icons.upload_file_rounded),
                    label: Text(pickedFileName ?? 'Pilih File CSV (.csv)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: sourceCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kode Sumber (Kunci Idempoten)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Perbarui soal yang sudah ada bila isi berubah', style: TextStyle(fontSize: 12.6)),
                      subtitle: const Text('Biarkan tidak dicentang untuk melindungi suntingan admin.', style: TextStyle(fontSize: 11.4)),
                      value: updateExisting,
                      onChanged: (v) => setDlg(() => updateExisting = v ?? false),
                    ),
                  ),
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Wajib tepat 600 soal (100/kelas)', style: TextStyle(fontSize: 12.6)),
                      value: strict600,
                      onChanged: (v) => setDlg(() => strict600 = v ?? false),
                    ),
                  ),
                  if (statusMsg != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isError ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isError ? const Color(0xFFFECACA) : const Color(0xFFA7F3D0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            statusMsg!,
                            style: TextStyle(
                              fontSize: 12.3,
                              fontWeight: FontWeight.w700,
                              color: isError ? const Color(0xFF991B1B) : const Color(0xFF065F46),
                            ),
                          ),
                          if (lastSummary != null) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                StatusBadge.neutral('Total: ${asInt(lastSummary!['total_rows'])}'),
                                StatusBadge.success('Baru: ${asInt(lastSummary!['inserted_count'])}'),
                                StatusBadge.info('Update: ${asInt(lastSummary!['updated_count'])}'),
                                StatusBadge.neutral('Lewati: ${asInt(lastSummary!['skipped_count'])}'),
                                StatusBadge.warning('Perlu Revisi: ${asInt(lastSummary!['needs_revision_count'])}'),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
            OutlinedButton(
              onPressed: (busy || pickedBytes == null)
                  ? null
                  : () async {
                      setDlg(() {
                        busy = true;
                        statusMsg = null;
                      });
                      try {
                        final form = FormData.fromMap({
                          'file': MultipartFile.fromBytes(pickedBytes!, filename: pickedFileName ?? 'bank_soal.csv'),
                          'source_code': sourceCtrl.text.trim(),
                          'update_existing': updateExisting ? '1' : '0',
                          'strict_600': strict600 ? '1' : '0',
                          'dry_run': '1',
                        });
                        final res = await ref.read(apiClientProvider).post(
                          '/admin/question-bank/import-csv',
                          data: form,
                          options: Options(contentType: Headers.multipartFormDataContentType),
                        );
                        setDlg(() {
                          busy = false;
                          isError = false;
                          statusMsg = res['message']?.toString() ?? 'Pratinjau CSV valid.';
                          lastSummary = (res['data'] as Map?)?['summary'] as Map<String, dynamic>?;
                        });
                      } catch (e) {
                        setDlg(() {
                          busy = false;
                          isError = true;
                          statusMsg = e.toString();
                        });
                      }
                    },
              child: const Text('Pratinjau (Dry Run)'),
            ),
            FilledButton(
              onPressed: (busy || pickedBytes == null)
                  ? null
                  : () async {
                      setDlg(() {
                        busy = true;
                        statusMsg = null;
                      });
                      try {
                        final form = FormData.fromMap({
                          'file': MultipartFile.fromBytes(pickedBytes!, filename: pickedFileName ?? 'bank_soal.csv'),
                          'source_code': sourceCtrl.text.trim(),
                          'update_existing': updateExisting ? '1' : '0',
                          'strict_600': strict600 ? '1' : '0',
                          'dry_run': '0',
                        });
                        final res = await ref.read(apiClientProvider).post(
                          '/admin/question-bank/import-csv',
                          data: form,
                          options: Options(contentType: Headers.multipartFormDataContentType),
                        );
                        didWrite = true;
                        setDlg(() {
                          busy = false;
                          isError = false;
                          statusMsg = res['message']?.toString() ?? 'Impor CSV selesai.';
                          lastSummary = (res['data'] as Map?)?['summary'] as Map<String, dynamic>?;
                        });
                      } catch (e) {
                        setDlg(() {
                          busy = false;
                          isError = true;
                          statusMsg = e.toString();
                        });
                      }
                    },
              child: Text(busy ? 'Memproses...' : 'Jalankan Impor'),
            ),
          ],
        ),
      ),
    );
    sourceCtrl.dispose();

    if (didWrite && mounted) {
      await _load(page: 1);
    }
  }

  Future<void> _showBatchesDialog() async {
    try {
      final res = await ref.read(apiClientProvider).get('/admin/question-bank/batches');
      if (!mounted) return;
      final list = ((res['data'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Riwayat Batch Impor CSV', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          content: SizedBox(
            width: 600,
            child: list.isEmpty
                ? const Text('Belum ada riwayat impor CSV.')
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: list.map((b) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: MajorFitColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '#${b['id']} • ${b['file_name']} (${b['source_code']})',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Oleh: ${b['imported_by']} • ${formatIsoDate(b['imported_at']?.toString(), withTime: true)}',
                                style: const TextStyle(fontSize: 11.6, color: MajorFitColors.textMuted),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  StatusBadge.neutral('Baris: ${asInt(b['total_rows'])}'),
                                  StatusBadge.success('Baru: ${asInt(b['inserted_count'])}'),
                                  StatusBadge.info('Update: ${asInt(b['updated_count'])}'),
                                  StatusBadge.neutral('Lewati: ${asInt(b['skipped_count'])}'),
                                  StatusBadge.warning('Flag Revisi: ${asInt(b['flagged_count'])}'),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary ?? const <String, dynamic>{};
    final subjects = ((summary['available_subjects'] as List?) ?? _defaultSubjects).map((e) => e.toString()).toList();
    final topics = ((summary['available_topics'] as List?) ?? const []).map((e) => e.toString()).toList();
    final matrix = ((summary['matrix_by_grade'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final safeTopicFilter = (_topicFilter != null && topics.contains(_topicFilter)) ? _topicFilter : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Bank Soal Asah Kemampuanku',
            subtitle: 'Kelola 600+ butir soal pilihan ganda SD Kelas 1–6, tinjau bendera QA, setujui aktivasi, dan impor CSV secara idempoten.',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _busyAction ? null : _showBatchesDialog,
                  icon: const Icon(Icons.history_rounded, size: 17),
                  label: const Text('Riwayat Impor'),
                ),
                OutlinedButton.icon(
                  onPressed: _busyAction ? null : _showImportCsvDialog,
                  icon: const Icon(Icons.upload_file_rounded, size: 17),
                  label: const Text('Impor CSV'),
                ),
                OutlinedButton.icon(
                  onPressed: _busyAction ? null : _showBulkStatusDialog,
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  label: const Text('Setujui Massal'),
                ),
                FilledButton.icon(
                  onPressed: _busyAction ? null : () => _showEditOrCreateDialog(),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Tambah Soal'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Summary notice
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.tealSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.tealBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.verified_user_outlined, color: MajorFitColors.teal, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    summary['notice']?.toString() ??
                        'Soal impor awal berstatus draft / needs_revision (konten internal awal) sampai ditinjau dan disetujui Admin/Guru.',
                    style: const TextStyle(fontSize: 12.4, color: MajorFitColors.tealDeep, height: 1.4),
                  ),
                ),
              ],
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
                      label: 'Total Bank Soal',
                      value: '${asInt(summary['total_non_archived'])}',
                      helper: 'Non-arsip (Kls 1–6)',
                      icon: Icons.library_books_rounded,
                      iconColor: MajorFitColors.navy,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Aktif (Child Mode)',
                      value: '${asInt(summary['active'])}',
                      helper: 'Siap dikerjakan anak',
                      icon: Icons.check_circle_rounded,
                      iconColor: MajorFitColors.success,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Draft Review',
                      value: '${asInt(summary['draft'])}',
                      helper: 'Menunggu persetujuan',
                      icon: Icons.pending_actions_rounded,
                      iconColor: MajorFitColors.info,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Perlu Perbaikan',
                      value: '${asInt(summary['needs_revision'])}',
                      helper: '${asInt(summary['flagged_hard'])} bendera error',
                      icon: Icons.warning_amber_rounded,
                      iconColor: MajorFitColors.warning,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Diarsipkan',
                      value: '${asInt(summary['archived'])}',
                      helper: 'Snapshot tetap aman',
                      icon: Icons.archive_outlined,
                      iconColor: MajorFitColors.textMuted,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          // Collapsible distribution matrix Kelas 1–6 x 6 Mapel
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
                    'Ringkasan Distribusi per Kelas (1–6) & Mata Pelajaran',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.8, color: MajorFitColors.navy),
                  ),
                  subtitle: const Text(
                    'Format sel: Aktif / Total (tanda ! jika ada soal perlu perbaikan)',
                    style: TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
                  ),
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: DataTable(
                        headingRowHeight: 38,
                        dataRowMinHeight: 36,
                        dataRowMaxHeight: 40,
                        columnSpacing: 16,
                        columns: [
                          const DataColumn(label: Text('Kelas', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          ...subjects.map((s) => DataColumn(
                                label: Text(s, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                              )),
                          const DataColumn(label: Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                        ],
                        rows: matrix.map((m) {
                          final subjList = ((m['subjects'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
                          final byName = {for (final sr in subjList) sr['subject']?.toString() ?? '': sr};
                          return DataRow(
                            cells: [
                              DataCell(Text('Kelas ${asInt(m['grade_level'])}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                              ...subjects.map((s) {
                                final sr = byName[s];
                                if (sr == null) return const DataCell(Text('0/0', style: TextStyle(fontSize: 11.5)));
                                final act = asInt(sr['active']);
                                final tot = asInt(sr['total']);
                                final rev = asInt(sr['needs_revision']);
                                return DataCell(
                                  Text(
                                    rev > 0 ? '$act/$tot (!$rev)' : '$act/$tot',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: rev > 0 || act > 0 ? FontWeight.w700 : FontWeight.w500,
                                      color: rev > 0
                                          ? MajorFitColors.accentDark
                                          : (act == tot && tot > 0 ? const Color(0xFF047857) : MajorFitColors.textSecondary),
                                    ),
                                  ),
                                );
                              }),
                              DataCell(
                                Text(
                                  '${asInt(m['active'])}/${asInt(m['total'])}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: MajorFitColors.navy),
                                ),
                              ),
                            ],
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

          // Filters Container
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
                          hintText: 'Cari pertanyaan, topik, nomor...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 145,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _gradeFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kelas',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(value: null, child: Text('Semua', overflow: TextOverflow.ellipsis)),
                          ...[1, 2, 3, 4, 5, 6].map((g) => DropdownMenuItem<int?>(value: g, child: Text('Kelas $g', overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _gradeFilter = v;
                            _topicFilter = null;
                          });
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 195,
                      child: DropdownButtonFormField<String?>(
                        initialValue: _subjectFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Mata Pelajaran', border: OutlineInputBorder(), isDense: true),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Semua Mapel')),
                          ...subjects.map((s) => DropdownMenuItem<String?>(value: s, child: Text(s, overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _subjectFilter = v;
                            _topicFilter = null;
                          });
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 195,
                      child: DropdownButtonFormField<String?>(
                        initialValue: safeTopicFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Topik', border: OutlineInputBorder(), isDense: true),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Semua Topik')),
                          ...topics.map((t) => DropdownMenuItem<String?>(value: t, child: Text(t, overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) {
                          setState(() => _topicFilter = v);
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String?>(
                        initialValue: _difficultyFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kesulitan',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Semua', overflow: TextOverflow.ellipsis)),
                          ..._difficulties.map((d) => DropdownMenuItem<String?>(value: d, child: Text(d, overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) {
                          setState(() => _difficultyFilter = v);
                          _load(page: 1);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 195,
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Status Review',
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('Semua Status', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'draft', child: Text('Draft', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'needs_revision', child: Text('Perlu Perbaikan', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'active', child: Text('Aktif', overflow: TextOverflow.ellipsis)),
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
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: const Text('Hanya soal berbendera QA'),
                      selected: _flaggedOnly,
                      selectedColor: MajorFitColors.warningSoft,
                      onSelected: (v) {
                        setState(() => _flaggedOnly = v);
                        _load(page: 1);
                      },
                    ),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Menampilkan ${_items.length} dari $_totalMatched soal',
                          style: const TextStyle(fontSize: 12.2, color: MajorFitColors.textMuted),
                        ),
                        TextButton(onPressed: _resetFilters, child: const Text('Reset Filter')),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InlineRefreshBar(isRefreshing: _loading && _items.isNotEmpty, label: 'Memperbarui daftar bank soal...'),
          if (_loading && _items.isEmpty)
            DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat daftar bank soal...',
              minPlaceholderHeight: 380,
              skeleton: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(
                  6,
                  (i) => Padding(
                    padding: EdgeInsets.only(bottom: i == 5 ? 0 : 10),
                    child: const SkeletonCard(
                      padding: EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Wrap(
                                spacing: 6,
                                children: [
                                  SkeletonBox(width: 72, height: 22, borderRadius: 12),
                                  SkeletonBox(width: 96, height: 22, borderRadius: 12),
                                  SkeletonBox(width: 68, height: 22, borderRadius: 12),
                                ],
                              ),
                              SkeletonBox(width: 64, height: 22, borderRadius: 12),
                            ],
                          ),
                          SizedBox(height: 10),
                          SkeletonText(lines: 2, lineHeight: 13, lastLineWidthFactor: 0.72),
                          SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SkeletonButton(width: 70, height: 30, borderRadius: 8),
                              SizedBox(width: 8),
                              SkeletonButton(width: 64, height: 30, borderRadius: 8),
                            ],
                          ),
                        ],
                      ),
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
              title: 'Tidak Ada Soal yang Cocok',
              description: 'Ubah filter pencarian atau impor file CSV bank soal.',
            )
          else ...[
            ..._items.map((q) {
              final status = q['review_status']?.toString() ?? 'draft';
              final flags = ((q['quality_flags'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
              final hasHard = q['has_hard_flags'] == true;
              final isArchived = q['is_archived'] == true;
              final isActive = status == 'active';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasHard
                        ? const Color(0xFFFCA5A5)
                        : (isActive ? const Color(0xFFA7F3D0) : MajorFitColors.border),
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
                        StatusBadge(label: q['code']?.toString() ?? '#${q['id']}', color: MajorFitColors.navy),
                        _statusBadge(status),
                        StatusBadge.info(q['subject']?.toString() ?? ''),
                        StatusBadge.neutral(q['topic']?.toString() ?? ''),
                        StatusBadge(
                          label: q['difficulty']?.toString() ?? '',
                          color: _difficultyColor(q['difficulty']?.toString() ?? ''),
                        ),
                        if (q['is_enrichment'] == true) StatusBadge.warning('Pengayaan'),
                        if (hasHard)
                          const StatusBadge(label: 'Perlu Revisi QA', color: MajorFitColors.error)
                        else if (flags.isNotEmpty)
                          StatusBadge.info('${flags.length} catatan lintas kelas'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      q['question_text']?.toString() ?? '',
                      style: const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700, color: MajorFitColors.navy, height: 1.4),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Kunci: ${q['correct_option'] ?? '-'} • Kelas ${asInt(q['grade_level'])} SD',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF047857)),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            TextButton.icon(
                              onPressed: () => _showDetailDialog(q),
                              icon: const Icon(Icons.visibility_outlined, size: 16),
                              label: const Text('Detail'),
                            ),
                            TextButton.icon(
                              onPressed: _busyAction ? null : () => _showEditOrCreateDialog(existing: q),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                            if (!isArchived && !isActive)
                              TextButton.icon(
                                onPressed: _busyAction ? null : () => _quickToggleStatus(q, 'active'),
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 16, color: MajorFitColors.success),
                                label: const Text('Aktifkan', style: TextStyle(color: Color(0xFF047857))),
                              ),
                            if (isActive)
                              TextButton.icon(
                                onPressed: _busyAction ? null : () => _quickToggleStatus(q, 'draft'),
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
                  ],
                ),
              );
            }),

            // Pagination strip
            if (_lastPage > 1) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text(
                    'Halaman $_currentPage dari $_lastPage (Total $_totalMatched soal)',
                    style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary),
                  ),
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
