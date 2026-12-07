import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';
import 'widgets/personality_education_view.dart';

class ParentPersonalityPage extends ConsumerStatefulWidget {
  final int initialTab;

  const ParentPersonalityPage({super.key, this.initialTab = 0});

  @override
  ConsumerState<ParentPersonalityPage> createState() => _ParentPersonalityPageState();
}

class _ParentPersonalityPageState extends ConsumerState<ParentPersonalityPage> {
  List<ChildProfileModel> _children = [];
  int? _activeChildId;
  Map<String, dynamic>? _childData;
  Map<String, dynamic>? _selectedResultDetail;
  Map<String, dynamic>? _educationData;
  String? _highlightedSlug;

  late int _tabIndex; // 0 = Hasil Anak, 1 = Pengamatan Orang Tua, 2 = Edukasi
  bool _loading = true;
  bool _loadingDetail = false;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 2);
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final childrenRes = await api.get('/parent/children');
      final eduRes = await api.get('/parent/personality-education');
      final list = ((childrenRes['data'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ChildProfileModel.fromJson)
          .toList();

      if (!mounted) return;
      _educationData = eduRes['data'] as Map<String, dynamic>?;

      if (list.isEmpty) {
        setState(() {
          _children = [];
          _activeChildId = null;
          _childData = null;
          _selectedResultDetail = null;
          _loading = false;
        });
        return;
      }

      final preferred = ref.read(selectedChildIdProvider);
      final chosenId = list.any((c) => c.id == preferred) ? preferred! : list.first.id;
      ref.read(selectedChildIdProvider.notifier).state = chosenId;

      setState(() {
        _children = list;
        _activeChildId = chosenId;
      });
      await _loadChildPersonality(chosenId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadChildPersonality(int childId, {bool? clearExisting}) async {
    final isSwitching = _activeChildId != null && _activeChildId != childId;
    final shouldClear = clearExisting ?? (isSwitching || _childData == null);
    final seq = ++_requestSeq;
    setState(() {
      if (shouldClear) _childData = null;
      _loading = true;
      _error = null;
      _activeChildId = childId;
      if (shouldClear) _selectedResultDetail = null;
    });
    ref.read(selectedChildIdProvider.notifier).state = childId;
    try {
      final res = await ref.read(apiClientProvider).get('/parent/children/$childId/personality');
      if (!mounted || seq != _requestSeq) return;
      final data = res['data'] as Map<String, dynamic>?;
      setState(() {
        _childData = data;
        _selectedResultDetail = data?['latest_result'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadHistorySnapshot(int childId, int resultId) async {
    setState(() => _loadingDetail = true);
    try {
      final res = await ref.read(apiClientProvider).get('/parent/children/$childId/personality/results/$resultId');
      if (!mounted || _activeChildId != childId) return;
      setState(() {
        _selectedResultDetail = res['data'] as Map<String, dynamic>?;
        _loadingDetail = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingDetail = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  void _openEducationTopic(String? slug) {
    setState(() {
      _highlightedSlug = slug;
      _tabIndex = 2;
    });
    if (slug != null && _educationData != null) {
      final mats = (_educationData!['materials'] as List?)?.whereType<Map<String, dynamic>>() ?? const [];
      final target = mats.where((m) => m['slug'] == slug).firstOrNull;
      if (target != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showPersonalityEducationDialog(context, target);
        });
      }
    }
  }

  Future<void> _openObservationDialog(ChildProfileModel child, {Map<String, dynamic>? existing}) async {
    final suggestedTags = ((_childData?['parent_observations'] as Map?)?['suggested_tags'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const [
          'Lebih nyaman bermain dengan beberapa teman',
          'Biasanya mengamati dahulu sebelum mencoba',
          'Senang menyelesaikan proyek sederhana secara mandiri',
          'Membutuhkan pendampingan ketika menghadapi tugas baru',
        ];

    final selectedTags = Set<String>.from(
      ((existing?['observed_tags'] as List?) ?? const []).map((e) => e.toString()),
    );
    final notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    String contextSetting = existing?['context_setting']?.toString() ?? 'rumah';
    String dimCode = existing?['dimension_code']?.toString() ?? 'GENERAL';
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null
              ? 'Tambah Pengamatan Orang Tua (${child.nickname})'
              : 'Edit Pengamatan Orang Tua'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MajorFitColors.blueSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MajorFitColors.blueSoft),
                    ),
                    child: const Text(
                      'Catatan ini disimpan terpisah dari jawaban eksplorasi anak dan tidak mengubah hasil anak.',
                      style: TextStyle(fontSize: 12, color: MajorFitColors.blueDeep),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: contextSetting,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Konteks Situasi'),
                          items: const [
                            DropdownMenuItem(value: 'rumah', child: Text('Di Rumah')),
                            DropdownMenuItem(value: 'sekolah', child: Text('Di Sekolah')),
                            DropdownMenuItem(value: 'lingkungan_baru', child: Text('Lingkungan Baru')),
                            DropdownMenuItem(value: 'bermain', child: Text('Saat Bermain')),
                            DropdownMenuItem(value: 'lainnya', child: Text('Lainnya')),
                          ],
                          onChanged: (v) => setModalState(() => contextSetting = v ?? 'rumah'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: dimCode,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Topik Dimensi'),
                          items: const [
                            DropdownMenuItem(value: 'GENERAL', child: Text('Umum')),
                            DropdownMenuItem(value: 'SOCIAL_INTERACTION', child: Text('Interaksi Sosial')),
                            DropdownMenuItem(value: 'NEW_SITUATIONS', child: Text('Situasi Baru')),
                            DropdownMenuItem(value: 'ACTIVITY_ENERGY', child: Text('Aktivitas & Energi')),
                            DropdownMenuItem(value: 'INDEPENDENCE_TEAMWORK', child: Text('Mandiri & Kerja Sama')),
                            DropdownMenuItem(value: 'CHALLENGE_RESPONSE', child: Text('Respons Tantangan')),
                            DropdownMenuItem(value: 'EMOTION_EXPRESSION', child: Text('Ekspresi Perasaan')),
                          ],
                          onChanged: (v) => setModalState(() => dimCode = v ?? 'GENERAL'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Poin Pengamatan Cepat (opsional):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: suggestedTags.map((tag) {
                      final active = selectedTags.contains(tag);
                      return FilterChip(
                        label: Text(tag, style: const TextStyle(fontSize: 11.8)),
                        selected: active,
                        onSelected: (v) => setModalState(() {
                          if (v) {
                            selectedTags.add(tag);
                          } else {
                            selectedTags.remove(tag);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Pengamatan Sehari-hari (opsional)',
                      hintText: 'Contoh: Hari ini saat berkunjung ke rumah saudara, anak mengamati dulu 10 menit lalu mulai akrab bermain balok berdua.',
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
                      if (selectedTags.isEmpty && notesCtrl.text.trim().isEmpty) {
                        if (mounted) {
                          showAppSnack(context, 'Pilih minimal 1 poin atau tulis catatan singkat.', isError: true);
                        }
                        return;
                      }
                      setModalState(() => saving = true);
                      try {
                        final api = ref.read(apiClientProvider);
                        final payload = {
                          'dimension_code': dimCode,
                          'context_setting': contextSetting,
                          'observed_tags': selectedTags.toList(),
                          'notes': notesCtrl.text.trim(),
                        };
                        if (existing == null) {
                          await api.post('/parent/children/${child.id}/personality/observations', data: payload);
                        } else {
                          await api.put('/parent/children/${child.id}/personality/observations/${existing['id']}', data: payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) setModalState(() => saving = false);
                        if (mounted) showAppSnack(context, e.toString(), isError: true);
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Pengamatan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      showAppSnack(context, 'Pengamatan orang tua berhasil disimpan.');
      await _loadChildPersonality(child.id);
    }
  }

  Future<void> _deleteObservation(ChildProfileModel child, int obsId) async {
    try {
      await ref.read(apiClientProvider).delete('/parent/children/${child.id}/personality/observations/$obsId');
      if (mounted) showAppSnack(context, 'Catatan pengamatan diarsipkan.');
      await _loadChildPersonality(child.id);
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Color _parseHex(String? hex) {
    if (hex == null || hex.isEmpty) return MajorFitColors.navy;
    final cleaned = hex.replaceFirst('#', '');
    final val = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return val != null ? Color(val) : MajorFitColors.navy;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _children.isEmpty && _educationData == null) {
      return const DelayedSkeletonView(
        tone: SkeletonTone.parent,
        semanticLabel: 'Memuat data Kenali Kepribadianku...',
        padding: EdgeInsets.all(24),
        scrollable: true,
        skeleton: ParentPersonalitySkeleton(includeHeader: true),
      );
    }
    if (_error != null && _children.isEmpty && _educationData == null) {
      return ErrorStateView(message: _error!, onRetry: _initAndLoad);
    }

    final activeChild = _children.isEmpty
        ? null
        : _children.firstWhere((c) => c.id == _activeChildId, orElse: () => _children.first);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Kenali Kepribadianku & Karakter Anak',
            subtitle: 'Eksplorasi kecenderungan perilaku, preferensi interaksi sosial, catatan orang tua terpisah, dan panduan edukasi non-diagnostik',
            action: activeChild != null
                ? FilledButton.icon(
                    onPressed: () {
                      enterChildModeSession(ref, activeChild.id);
                      context.go('/child/${activeChild.id}/kenali-diriku/kepribadian');
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                    label: Text('Buka di Child Mode (${activeChild.nickname})'),
                  )
                : null,
          ),
          const SizedBox(height: 14),

          // Child switcher (terlihat saat memiliki profil anak)
          if (_children.isNotEmpty && activeChild != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Pilih Anak:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.textSecondary)),
                  ..._children.map((ch) {
                    final selected = ch.id == activeChild.id;
                    final palette = childThemePalette(ch.themeColor);
                    return ChoiceChip(
                      avatar: ChildAvatarBadge(avatarCode: ch.avatarCode, size: 24),
                      label: Text('${ch.nickname} (Kls ${ch.gradeLevel})'),
                      selected: selected,
                      selectedColor: palette.soft,
                      onSelected: (_) {
                        if (ch.id != activeChild.id) {
                          _loadChildPersonality(ch.id, clearExisting: true);
                        }
                      },
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 3 Tab Bersih (Hasil Eksplorasi Anak | Pengamatan Orang Tua | Memahami Kepribadian)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _tabPill(0, Icons.insights_rounded, 'Hasil Eksplorasi Anak'),
              _tabPill(1, Icons.edit_note_rounded, 'Pengamatan Orang Tua'),
              _tabPill(2, Icons.menu_book_rounded, 'Memahami Kepribadian & Karakter Anak'),
            ],
          ),
          const SizedBox(height: 18),

          if (_tabIndex == 2)
            PersonalityEducationView(
              educationData: _educationData,
              highlightedTermSlug: _highlightedSlug,
            )
          else if (activeChild == null)
            EmptyStateView(
              icon: Icons.child_care_rounded,
              title: 'Belum Ada Profil Anak',
              description: 'Tambahkan profil anak terlebih dahulu, atau baca tab "Memahami Kepribadian & Karakter Anak".',
              actionLabel: 'Tambah Profil Anak',
              onAction: () => context.go('/parent/children'),
            )
          else if (_loading && _childData == null)
            DelayedSkeletonView(
              key: ValueKey('parent_pers_skel_${activeChild.id}'),
              tone: SkeletonTone.parent,
              semanticLabel: 'Memuat gambaran kepribadian ${activeChild.nickname}...',
              minPlaceholderHeight: 320,
              skeleton: const ParentPersonalitySkeleton(includeHeader: false),
            )
          else if (_error != null && _childData == null)
            ErrorStateView(message: _error!, onRetry: () => _loadChildPersonality(activeChild.id, clearExisting: true))
          else ...[
            InlineRefreshBar(isRefreshing: _loading, label: 'Memperbarui data kepribadian...'),
            if (_tabIndex == 0)
              _buildResultsTab(activeChild)
            else
              _buildObservationsTab(activeChild),
          ],
        ],
      ),
    );
  }

  Widget _tabPill(int index, IconData icon, String label) {
    final active = _tabIndex == index;
    return ChoiceChip(
      avatar: Icon(icon, size: 17, color: active ? Colors.white : MajorFitColors.navy),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: active ? Colors.white : MajorFitColors.navy,
        ),
      ),
      selected: active,
      selectedColor: MajorFitColors.navy,
      backgroundColor: MajorFitColors.surface,
      side: BorderSide(color: active ? MajorFitColors.navy : MajorFitColors.border),
      onSelected: (_) => setState(() => _tabIndex = index),
    );
  }

  Widget _buildResultsTab(ChildProfileModel child) {
    final incomplete = _childData?['incomplete_session'] as Map<String, dynamic>?;
    final result = _selectedResultDetail;
    final history = (_childData?['history'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final disclaimer = _childData?['disclaimer']?.toString() ??
        'Hasil ini merupakan gambaran eksploratif berdasarkan jawaban anak pada saat pengerjaan. Hasil ini bukan diagnosis maupun tes psikologi profesional.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (incomplete != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MajorFitColors.amberSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.amberBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hourglass_top_rounded, color: MajorFitColors.accentDark, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sesi ${child.nickname} belum selesai (${asInt(incomplete['answered_count'])}/${asInt(incomplete['total_questions'], 12)} pertanyaan terjawab). Hasil lengkap baru ditampilkan setelah seluruh pertanyaan diselesaikan.',
                    style: const TextStyle(fontSize: 13, color: MajorFitColors.textPrimary, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        if (_loadingDetail)
          const DelayedSkeletonView(
            tone: SkeletonTone.parent,
            semanticLabel: 'Memuat snapshot hasil eksplorasi...',
            minPlaceholderHeight: 260,
            skeleton: ParentPersonalitySkeleton(includeHeader: false),
          )
        else if (result == null)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              children: [
                const Icon(Icons.psychology_alt_outlined, size: 44, color: MajorFitColors.violet),
                const SizedBox(height: 10),
                Text(
                  '${child.nickname} Belum Menyelesaikan Kenali Kepribadianku',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ajak ${child.nickname} mengisi 12 pertanyaan cerita ringan di Child Mode (tanpa benar atau salah). Sementara itu, Anda dapat mencatat pengamatan harian atau membaca panduan spektrum kepribadian.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.3, color: MajorFitColors.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        enterChildModeSession(ref, child.id);
                        context.go('/child/${child.id}/kenali-diriku/kepribadian');
                      },
                      icon: const Icon(Icons.rocket_launch_rounded, size: 17),
                      label: Text('Mulai untuk ${child.nickname}'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _tabIndex = 2),
                      icon: const Icon(Icons.menu_book_outlined, size: 17),
                      label: const Text('Baca Materi Edukasi'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...[
          _buildResultDetailBody(child, result),
          if (history.length > 1) ...[
            const SizedBox(height: 16),
            _buildHistoryCard(child, history, asInt(result['id'])),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MajorFitColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: MajorFitColors.textMuted),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    result['disclaimer']?.toString() ?? disclaimer,
                    style: const TextStyle(fontSize: 12.2, height: 1.45, color: MajorFitColors.textSecondary, fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultDetailBody(ChildProfileModel child, Map<String, dynamic> result) {
    final social = result['social_interaction_overview'] as Map<String, dynamic>? ?? const {};
    final dims = (result['dimensions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final supportRecs = (result['parent_support_recommendations'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final contextNotes = (result['supportive_context_notes'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final calculatedAt = formatIsoDate(result['calculated_at']?.toString(), withTime: true);
    final relatedSlug = social['related_education_slug']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A. Ringkasan Kepribadian & Kebiasaan
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MajorFitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    'Ringkasan Kebiasaan & Kecenderungan ${child.nickname}',
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      const StatusBadge(label: 'Sumber: Jawaban Anak', color: MajorFitColors.violet),
                      StatusBadge.neutral('Kelas ${result['grade_level_snapshot'] ?? child.gradeLevel} SD'),
                      StatusBadge.neutral(calculatedAt),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MajorFitColors.blueSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.blueSoft),
                ),
                child: Text(
                  result['general_summary']?.toString() ?? '',
                  style: const TextStyle(fontSize: 13.8, height: 1.55, color: MajorFitColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // C. Gambaran Preferensi Interaksi Sosial + D. Tautan Edukasi
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MajorFitColors.tealBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: const [
                  Icon(Icons.diversity_3_rounded, color: MajorFitColors.teal, size: 20),
                  Text(
                    'Gambaran Preferensi Interaksi Sosial',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                  ),
                  StatusBadge(label: 'Bukan Label Permanen', color: MajorFitColors.teal),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Gambaran saat ini: ${social['headline'] ?? '-'}',
                style: const TextStyle(fontSize: 14.8, fontWeight: FontWeight.w800, color: MajorFitColors.tealDeep),
              ),
              const SizedBox(height: 6),
              Text(
                social['explanation']?.toString() ?? '',
                style: const TextStyle(fontSize: 13.5, height: 1.55, color: MajorFitColors.textPrimary),
              ),
              if ((social['educational_note']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: MajorFitColors.tealSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    social['educational_note'].toString(),
                    style: const TextStyle(fontSize: 12.6, height: 1.45, color: MajorFitColors.tealDeep),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openEducationTopic(relatedSlug),
                    icon: const Icon(Icons.menu_book_outlined, size: 17),
                    label: const Text('Pelajari Lebih Lanjut Tentang Kecenderungan Anak'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _tabIndex = 2),
                    child: const Text('Lihat Spektrum Introvert–Ekstrovert & Perbandingan Istilah'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // B. Enam Dimensi Eksplorasi
        const Text(
          'Enam Dimensi Eksplorasi Kepribadian',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (ctx, c) {
            final twoCol = c.maxWidth >= 820;
            if (!twoCol) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: dims.map((d) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _dimensionCard(d))).toList(),
              );
            }
            final rows = <Widget>[];
            for (int i = 0; i < dims.length; i += 2) {
              if (i + 1 < dims.length) {
                rows.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _dimensionCard(dims[i])),
                        const SizedBox(width: 12),
                        Expanded(child: _dimensionCard(dims[i + 1])),
                      ],
                    ),
                  ),
                );
              } else {
                rows.add(_dimensionCard(dims[i]));
              }
              if (i + 2 < dims.length) rows.add(const SizedBox(height: 12));
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
          },
        ),
        const SizedBox(height: 16),

        // E. Rekomendasi Pendampingan
        if (supportRecs.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saran Pendampingan Praktis di Rumah',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 10),
                ...supportRecs.map((tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 17, color: MajorFitColors.success),
                          const SizedBox(width: 8),
                          Expanded(child: Text(tip, style: const TextStyle(fontSize: 13.3, height: 1.45))),
                        ],
                      ),
                    )),
                if (contextNotes.isNotEmpty) ...[
                  const Divider(height: 18),
                  ...contextNotes.map((n) => Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: MajorFitColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Text(n, style: const TextStyle(fontSize: 12.4, color: MajorFitColors.textSecondary, height: 1.45)),
                      )),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _dimensionCard(Map<String, dynamic> d) {
    final col = _parseHex(d['color_hex']?.toString());
    final behaviors = (d['observed_behaviors'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final comfort = (d['comfort_conditions'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final tips = (d['parent_support_tips'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final note = d['non_diagnostic_note']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: col.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: col.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
                child: Icon(illustrationIcon(d['icon_key']?.toString()), color: col, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  d['name']?.toString() ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: MajorFitColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            d['tendency_summary']?.toString() ?? '',
            style: const TextStyle(fontSize: 13, height: 1.48, color: MajorFitColors.textPrimary),
          ),
          if (behaviors.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Perilaku yang Tergambar dari Jawaban:', style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800, color: MajorFitColors.textSecondary)),
            const SizedBox(height: 4),
            ...behaviors.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('• $b', style: const TextStyle(fontSize: 12.2, height: 1.4, color: MajorFitColors.textSecondary)),
                )),
          ],
          if (comfort.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Membantu Anak Nyaman: ${comfort.join(' ')}', style: TextStyle(fontSize: 12.2, color: col, fontWeight: FontWeight.w600, height: 1.4)),
          ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Saran Orang Tua: ${tips.join(' ')}', style: const TextStyle(fontSize: 12.2, color: MajorFitColors.textPrimary, height: 1.4)),
          ],
          if (note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(note, style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard(ChildProfileModel child, List<Map<String, dynamic>> history, int activeResultId) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat Sesi Eksplorasi Sebelumnya',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
            ),
            const SizedBox(height: 3),
            const Text(
              'Perbedaan jawaban antar-waktu mencerminkan pertumbuhan & perubahan situasi, bukan peningkatan atau penurunan kualitas kepribadian.',
              style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
            ),
            const SizedBox(height: 10),
            ...history.map((h) {
              final id = asInt(h['id']);
              final isSelected = id == activeResultId;
              return ListTile(
                dense: true,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                tileColor: isSelected ? MajorFitColors.blueSurface : null,
                leading: Icon(
                  isSelected ? Icons.radio_button_checked_rounded : Icons.history_rounded,
                  color: isSelected ? MajorFitColors.blue : MajorFitColors.textMuted,
                  size: 19,
                ),
                title: Text(
                  formatIsoDate(h['calculated_at']?.toString(), withTime: true),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                subtitle: Text(
                  'Kelas ${h['grade_level_snapshot']} SD • ${h['social_pattern_headline'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: TextButton(
                  onPressed: isSelected ? null : () => _loadHistorySnapshot(child.id, id),
                  child: Text(isSelected ? 'Sedang Dibuka' : 'Lihat'),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildObservationsTab(ChildProfileModel child) {
    final obsEnvelope = _childData?['parent_observations'] as Map<String, dynamic>?;
    final notice = obsEnvelope?['source_notice']?.toString() ??
        'Catatan di bawah bersumber dari pengamatan orang tua dan disimpan terpisah dari jawaban anak.';
    final items = (obsEnvelope?['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MajorFitColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Pengamatan Tambahan Orang Tua (${child.nickname})',
                subtitle: 'Simpan pengamatan keseharian secara terpisah dari jawaban eksplorasi anak',
                action: ElevatedButton.icon(
                  onPressed: () => _openObservationDialog(child),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Pengamatan'),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: MajorFitColors.amberSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MajorFitColors.amberBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.layers_outlined, size: 17, color: MajorFitColors.accentDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(notice, style: const TextStyle(fontSize: 12.4, color: MajorFitColors.textPrimary, height: 1.4)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          EmptyStateView(
            icon: Icons.edit_note_rounded,
            title: 'Belum Ada Catatan Pengamatan Orang Tua',
            description: 'Catat hal-hal yang Anda amati sehari-hari (mis. saat bermain dengan teman atau menghadapi tugas baru). Data ini terpisah dari jawaban ${child.nickname}.',
            actionLabel: 'Tambah Pengamatan Pertama',
            onAction: () => _openObservationDialog(child),
          )
        else
          ...items.map((obs) {
            final tags = (obs['observed_tags'] as List?)?.map((e) => e.toString()).toList() ?? [];
            final notes = obs['notes']?.toString() ?? '';
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            const StatusBadge(label: 'Sumber: Pengamatan Orang Tua', color: MajorFitColors.accentDark),
                            StatusBadge.neutral('Konteks: ${obs['context_setting'] ?? 'rumah'}'),
                            if ((obs['observed_on']?.toString() ?? '').isNotEmpty)
                              StatusBadge.neutral(formatIsoDate(obs['observed_on'].toString())),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, size: 18, color: MajorFitColors.blue),
                        onPressed: () => _openObservationDialog(child, existing: obs),
                      ),
                      IconButton(
                        tooltip: 'Arsipkan',
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: MajorFitColors.error),
                        onPressed: () => _deleteObservation(child, asInt(obs['id'])),
                      ),
                    ],
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: tags.map((t) => StatusBadge.info(t)).toList(),
                    ),
                  ],
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(notes, style: const TextStyle(fontSize: 13.3, height: 1.5, color: MajorFitColors.textPrimary)),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }
}
