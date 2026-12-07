import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminSdActivitiesPage extends ConsumerStatefulWidget {
  final String? fixedModuleType; // null = all, 'interest_exploration', or 'ability_challenge'
  final bool showInterestCategories;

  const AdminSdActivitiesPage({
    super.key,
    this.fixedModuleType,
    this.showInterestCategories = false,
  });

  @override
  ConsumerState<AdminSdActivitiesPage> createState() => _AdminSdActivitiesPageState();
}

class _AdminSdActivitiesPageState extends ConsumerState<AdminSdActivitiesPage> {
  List<Map<String, dynamic>> _activities = [];
  List<Map<String, dynamic>> _categories = [];
  String? _gradeBandFilter;
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminSdActivitiesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fixedModuleType != widget.fixedModuleType || oldWidget.showInterestCategories != widget.showInterestCategories) {
      _activities = [];
      _hasLoaded = false;
      _load();
    }
  }

  Future<void> _load() async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final actRes = await api.get('/admin/sd-activities', queryParameters: {
        if (widget.fixedModuleType != null) 'module_type': widget.fixedModuleType,
        if (_gradeBandFilter != null) 'grade_band': _gradeBandFilter,
      });
      final catRes = await api.get('/admin/interest-categories');
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _activities = (actRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _categories = (catRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _hasLoaded = true;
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

  Future<void> _openCategoryDialog({Map<String, dynamic>? existing}) async {
    final codeCtrl = TextEditingController(text: existing?['code']?.toString() ?? '');
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final kidCtrl = TextEditingController(text: existing?['kid_label']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final parentCtrl = TextEditingController(text: existing?['parent_explanation']?.toString() ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Kategori Minat SD' : 'Edit Kategori: ${existing['name']}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null) ...[
                  TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Kode (cth: MUSIC, SPORT) *')),
                  const SizedBox(height: 12),
                ],
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Kategori (Orang Tua) *')),
                const SizedBox(height: 12),
                TextField(controller: kidCtrl, decoration: const InputDecoration(labelText: 'Label Ramah Anak *')),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Singkat')),
                const SizedBox(height: 12),
                TextField(controller: parentCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Penjelasan untuk Orang Tua')),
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
                  if (existing == null) 'code': codeCtrl.text.trim().toUpperCase(),
                  'name': nameCtrl.text.trim(),
                  'kid_label': kidCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'parent_explanation': parentCtrl.text.trim(),
                };
                if (existing == null) {
                  await api.post('/admin/interest-categories', data: payload);
                } else {
                  await api.put('/admin/interest-categories/${existing['id']}', data: payload);
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (mounted) showAppSnack(context, e.toString(), isError: true);
              }
            },
            child: const Text('Simpan Kategori'),
          ),
        ],
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Kategori minat SD berhasil disimpan.');
      _load();
    }
  }

  Future<void> _openActivityDialog({Map<String, dynamic>? existing}) async {
    final codeCtrl = TextEditingController(text: existing?['code']?.toString() ?? '');
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final kidTitleCtrl = TextEditingController(text: existing?['kid_title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final audioCtrl = TextEditingController(text: existing?['audio_intro_text']?.toString() ?? '');
    final starsCtrl = TextEditingController(text: (existing?['reward_stars'] ?? 20).toString());
    final minsCtrl = TextEditingController(text: (existing?['estimated_minutes'] ?? 5).toString());
    String moduleType = existing?['module_type']?.toString() ?? widget.fixedModuleType ?? 'interest_exploration';
    String gradeBand = existing?['grade_band']?.toString() ?? '1-2';
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Buat Aktivitas SD Baru' : 'Edit Aktivitas: ${existing['title']}'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null) ...[
                    TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Kode Aktivitas (cth: SD_MINAT_34) *')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: moduleType,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Modul'),
                      items: const [
                        DropdownMenuItem(value: 'interest_exploration', child: Text('Kenali Diriku (Eksplorasi Minat)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'ability_challenge', child: Text('Asah Kemampuanku (Tantangan Kemampuan)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setModalState(() => moduleType = v ?? 'interest_exploration'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: gradeBand,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kelompok Kelas SD *'),
                    items: const [
                      DropdownMenuItem(value: '1-2', child: Text('Kelas 1–2 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: '3-4', child: Text('Kelas 3–4 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: '5-6', child: Text('Kelas 5–6 SD', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setModalState(() => gradeBand = v ?? '1-2'),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Resmi (Admin/Orang Tua) *')),
                  const SizedBox(height: 12),
                  TextField(controller: kidTitleCtrl, decoration: const InputDecoration(labelText: 'Judul Ceria untuk Anak *')),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi')),
                  const SizedBox(height: 12),
                  TextField(controller: audioCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Teks Narasi Audio Pembuka')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: minsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Durasi (menit)'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: starsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hadiah Bintang'))),
                    ],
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
                      if ((existing == null && codeCtrl.text.trim().isEmpty) ||
                          titleCtrl.text.trim().length < 3 ||
                          kidTitleCtrl.text.trim().length < 3) {
                        if (mounted) showAppSnack(context, 'Lengkapi kode, judul resmi, dan judul anak (min. 3 karakter).', isError: true);
                        return;
                      }
                      setModalState(() => saving = true);
                      try {
                        final api = ref.read(apiClientProvider);
                        final payload = {
                          if (existing == null) 'code': codeCtrl.text.trim().toUpperCase(),
                          if (existing == null) 'module_type': moduleType,
                          'grade_band': gradeBand,
                          'title': titleCtrl.text.trim(),
                          'kid_title': kidTitleCtrl.text.trim(),
                          'description': descCtrl.text.trim(),
                          'audio_intro_text': audioCtrl.text.trim(),
                          'estimated_minutes': int.tryParse(minsCtrl.text.trim()) ?? 5,
                          'reward_stars': int.tryParse(starsCtrl.text.trim()) ?? 20,
                          'is_active': true,
                        };
                        if (existing == null) {
                          await api.post('/admin/sd-activities', data: payload);
                        } else {
                          await api.put('/admin/sd-activities/${existing['id']}', data: payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setModalState(() => saving = false);
                        if (mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Aktivitas'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Aktivitas SD berhasil disimpan.');
      _load();
    }
  }

  Future<void> _openQuestionsManager(Map<String, dynamic> activity) async {
    final id = asInt(activity['id']);
    final isAbility = activity['module_type'] == 'ability_challenge';

    Future<Map<String, dynamic>> fetchDetail() async {
      final res = await ref.read(apiClientProvider).get('/admin/sd-activities/$id');
      return (res['data'] as Map<String, dynamic>?) ?? activity;
    }

    late Map<String, dynamic> detail;
    try {
      detail = await fetchDetail();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
      return;
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final questions = (detail['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
          return AlertDialog(
            title: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                Text('Daftar Soal: ${detail['title']} (${questions.length})'),
                FilledButton.icon(
                  onPressed: () async {
                    final added = await _openAddQuestionDialog(id, isAbility);
                    if (added) {
                      final fresh = await fetchDetail();
                      setModalState(() => detail = fresh);
                      _load();
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Tambah Soal'),
                ),
              ],
            ),
            content: SizedBox(
              width: 680,
              height: 460,
              child: questions.isEmpty
                  ? const Center(child: Text('Belum ada pertanyaan pada aktivitas ini.'))
                  : ListView.separated(
                      itemCount: questions.length,
                      separatorBuilder: (_, _) => const Divider(height: 16),
                      itemBuilder: (_, idx) {
                        final q = questions[idx];
                        final opts = (q['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${idx + 1}. ${q['prompt_text']}',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Arsipkan soal',
                                  onPressed: () async {
                                    try {
                                      await ref.read(apiClientProvider).delete('/admin/sd-questions/${q['id']}');
                                      final fresh = await fetchDetail();
                                      setModalState(() => detail = fresh);
                                      _load();
                                    } catch (e) {
                                      if (mounted) showAppSnack(context, e.toString(), isError: true);
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: MajorFitColors.error),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: opts.map((o) {
                                final isCorrect = o['is_correct'] == true;
                                final cat = o['mapped_interest_category'] as Map<String, dynamic>?;
                                final tag = isAbility
                                    ? (isCorrect ? ' ✓ BENAR' : '')
                                    : (cat != null ? ' [${cat['code']}]' : '');
                                return Chip(
                                  backgroundColor: isCorrect ? MajorFitColors.successSoft : MajorFitColors.surfaceAlt,
                                  label: Text('${o['option_label']}. ${o['option_text']}$tag', style: const TextStyle(fontSize: 11.5)),
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            actions: [
              ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Selesai')),
            ],
          );
        },
      ),
    );
  }

  Future<bool> _openAddQuestionDialog(int activityId, bool isAbility) async {
    final promptCtrl = TextEditingController();
    final hintCtrl = TextEditingController();
    final optACtrl = TextEditingController();
    final optBCtrl = TextEditingController();
    final optCCtrl = TextEditingController();
    String skillDomain = 'LOGIC';
    int correctIndex = 0;
    int? catA = _categories.isNotEmpty ? asInt(_categories[0]['id']) : null;
    int? catB = _categories.length > 1 ? asInt(_categories[1]['id']) : catA;
    int? catC = _categories.length > 2 ? asInt(_categories[2]['id']) : catA;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(isAbility ? 'Tambah Soal Tantangan Kemampuan' : 'Tambah Soal Eksplorasi Minat'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: promptCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Teks Pertanyaan / Cerita *')),
                  const SizedBox(height: 10),
                  TextField(controller: hintCtrl, decoration: const InputDecoration(labelText: 'Petunjuk Ramah Anak (Opsional)')),
                  if (isAbility) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: skillDomain,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Domain Kemampuan'),
                      items: const [
                        DropdownMenuItem(value: 'LITERACY', child: Text('Literasi & Bahasa', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'NUMERACY', child: Text('Numerasi & Berhitung', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'LOGIC', child: Text('Logika & Pola', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'SPATIAL', child: Text('Spasial & Visual', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'CREATIVITY', child: Text('Kreativitas', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setModalState(() => skillDomain = v ?? 'LOGIC'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: correctIndex,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kunci Jawaban Benar (tersimpan aman di server)'),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Pilihan A Benar')),
                        DropdownMenuItem(value: 1, child: Text('Pilihan B Benar')),
                        DropdownMenuItem(value: 2, child: Text('Pilihan C Benar')),
                      ],
                      onChanged: (v) => setModalState(() => correctIndex = v ?? 0),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(controller: optACtrl, decoration: const InputDecoration(labelText: 'Pilihan A *')),
                  if (!isAbility && _categories.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: catA,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pemetaan Kategori Minat A'),
                      items: _categories
                          .map((c) => DropdownMenuItem<int?>(
                                value: asInt(c['id']),
                                child: Text('${c['name']} (${c['code']})', maxLines: 1, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() => catA = v),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(controller: optBCtrl, decoration: const InputDecoration(labelText: 'Pilihan B *')),
                  if (!isAbility && _categories.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: catB,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pemetaan Kategori Minat B'),
                      items: _categories
                          .map((c) => DropdownMenuItem<int?>(
                                value: asInt(c['id']),
                                child: Text('${c['name']} (${c['code']})', maxLines: 1, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() => catB = v),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(controller: optCCtrl, decoration: const InputDecoration(labelText: 'Pilihan C (Opsional)')),
                  if (!isAbility && _categories.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: catC,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pemetaan Kategori Minat C'),
                      items: _categories
                          .map((c) => DropdownMenuItem<int?>(
                                value: asInt(c['id']),
                                child: Text('${c['name']} (${c['code']})', maxLines: 1, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() => catC = v),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                try {
                  final opts = <Map<String, dynamic>>[
                    {
                      'option_label': 'A',
                      'option_text': optACtrl.text.trim(),
                      'is_correct': isAbility && correctIndex == 0,
                      'score_value': isAbility ? (correctIndex == 0 ? 1 : 0) : 3,
                      if (!isAbility) 'mapped_interest_category_id': catA,
                    },
                    {
                      'option_label': 'B',
                      'option_text': optBCtrl.text.trim(),
                      'is_correct': isAbility && correctIndex == 1,
                      'score_value': isAbility ? (correctIndex == 1 ? 1 : 0) : 3,
                      if (!isAbility) 'mapped_interest_category_id': catB,
                    },
                    if (optCCtrl.text.trim().isNotEmpty)
                      {
                        'option_label': 'C',
                        'option_text': optCCtrl.text.trim(),
                        'is_correct': isAbility && correctIndex == 2,
                        'score_value': isAbility ? (correctIndex == 2 ? 1 : 0) : 3,
                        if (!isAbility) 'mapped_interest_category_id': catC,
                      },
                  ];
                  await ref.read(apiClientProvider).post('/admin/sd-questions', data: {
                    'activity_id': activityId,
                    if (isAbility) 'skill_domain': skillDomain,
                    'prompt_text': promptCtrl.text.trim(),
                    'hint_text': hintCtrl.text.trim().isEmpty ? null : hintCtrl.text.trim(),
                    'question_format': isAbility ? 'puzzle_mcq' : 'story_choice',
                    'options': opts,
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Soal'),
            ),
          ],
        ),
      ),
    );
    return saved == true;
  }

  Future<void> _archiveActivity(int id) async {
    try {
      await ref.read(apiClientProvider).post('/admin/sd-activities/$id/archive');
      if (mounted) showAppSnack(context, 'Aktivitas SD diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = widget.showInterestCategories
        ? 'Manajemen Kategori & Pertanyaan Minat SD'
        : widget.fixedModuleType == 'ability_challenge'
            ? 'Manajemen Tantangan Kemampuan SD'
            : 'Manajemen Aktivitas SD (Kelas 1–6)';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: pageTitle,
            subtitle: 'Kelola aktivitas adaptif jenjang Kelas 1–2, 3–4, dan 5–6 SD beserta bank soal dan aturan penilaian server',
            action: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (widget.showInterestCategories)
                  OutlinedButton.icon(
                    onPressed: () => _openCategoryDialog(),
                    icon: const Icon(Icons.category_outlined, size: 17),
                    label: const Text('Tambah Kategori Minat'),
                  ),
                ElevatedButton.icon(
                  onPressed: () => _openActivityDialog(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Aktivitas SD'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _hasLoaded, label: 'Memperbarui konten aktivitas SD...'),
          if (_loading && !_hasLoaded)
            DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat konten aktivitas SD...',
              minPlaceholderHeight: 380,
              skeleton: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showInterestCategories) ...[
                    const AdminCardsGridSkeleton(itemCount: 3, desktopCols: 3, tabletCols: 2),
                    const SizedBox(height: 16),
                  ],
                  const SkeletonTable(columns: 6, rows: 6, columnFlexes: [3, 2, 1, 1, 2, 1], showPagination: false),
                ],
              ),
            )
          else if (_error != null && !_hasLoaded)
            ErrorStateView(message: _error!, onRetry: _load)
          else ...[
            if (widget.showInterestCategories) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kategori Minat SD (${_categories.length})', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _categories.map((cat) {
                        final col = interestCategoryColor(cat['code']?.toString());
                        return SizedBox(
                          width: 280,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: MajorFitColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: col.withValues(alpha: 0.35)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    StatusBadge(label: cat['code']?.toString() ?? '', color: col),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 17),
                                      onPressed: () => _openCategoryDialog(existing: cat),
                                    ),
                                  ],
                                ),
                                Text(cat['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                Text('Label Anak: ${cat['kid_label'] ?? ''}', style: TextStyle(fontSize: 12, color: col, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(cat['description']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in [(null, 'Semua Kelompok'), ('1-2', 'Kelas 1–2'), ('3-4', 'Kelas 3–4'), ('5-6', 'Kelas 5–6')])
                  ChoiceChip(
                    label: Text(b.$2),
                    selected: _gradeBandFilter == b.$1,
                    onSelected: (_) {
                      setState(() => _gradeBandFilter = b.$1);
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),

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
                    DataColumn(label: Text('Aktivitas')),
                    DataColumn(label: Text('Modul')),
                    DataColumn(label: Text('Kelas')),
                    DataColumn(label: Text('Soal')),
                    DataColumn(label: Text('Selesai')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _activities.map((a) {
                    final isInterest = a['module_type'] == 'interest_exploration';
                    final active = a['is_active'] == true && a['archived_at'] == null;
                    return DataRow(cells: [
                      DataCell(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(a['title']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${a['code']} • v${a['version'] ?? 1}', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                        ],
                      )),
                      DataCell(isInterest ? StatusBadge.info('Kenali Diriku') : StatusBadge.warning('Asah Kemampuanku')),
                      DataCell(StatusBadge.neutral('Kelas ${a['grade_band']}')),
                      DataCell(Text('${asInt(a['questions_count'])} soal')),
                      DataCell(Text('${asInt(a['results_count'])}x')),
                      DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.neutral('Arsip')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: () => _openQuestionsManager(a),
                            icon: const Icon(Icons.quiz_outlined, size: 16),
                            label: const Text('Kelola Soal'),
                          ),
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openActivityDialog(existing: a)),
                          if (active)
                            IconButton(
                              icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error),
                              onPressed: () => _archiveActivity(asInt(a['id'])),
                            ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
