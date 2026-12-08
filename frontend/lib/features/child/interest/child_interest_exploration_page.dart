import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/speech_helper.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../layout/child_mode_shell.dart';
import '../widgets/child_helpers.dart';

class ChildInterestExplorationPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildInterestExplorationPage({super.key, required this.childId});

  @override
  ConsumerState<ChildInterestExplorationPage> createState() => _ChildInterestExplorationPageState();
}

class _ChildInterestExplorationPageState extends ConsumerState<ChildInterestExplorationPage> {
  static const Color _accentColor = Color(0xFF2563EB);
  static const Color _accentSoft = Color(0xFFEFF6FF);
  static const Color _accentBorder = Color(0xFF93C5FD);

  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _activeSession;
  Map<int, String> _selectedResponses = {};
  int _questionIdx = 0;
  Map<String, dynamic>? _viewingResult;

  bool _loading = true;
  bool _starting = false;
  bool _savingAnswer = false;
  bool _submitting = false;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  @override
  void didUpdateWidget(covariant ChildInterestExplorationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      SpeechHelper.stop();
      _overview = null;
      _activeSession = null;
      _viewingResult = null;
      _selectedResponses = {};
      _questionIdx = 0;
      _loadOverview();
    }
  }

  @override
  void dispose() {
    SpeechHelper.stop();
    super.dispose();
  }

  String get _gradeBand {
    final fromSess = _activeSession?['grade_band']?.toString();
    if (fromSess != null && fromSess.isNotEmpty) return fromSess;
    final fromOverview = (_overview?['child'] as Map?)?['grade_band']?.toString();
    if (fromOverview != null && fromOverview.isNotEmpty) return fromOverview;
    final userChild = ref.read(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    return userChild?.gradeBand ?? '3-4';
  }

  bool get _isLower => _gradeBand == '1-2';

  bool get _audioEnabled {
    final fromOverview = (_overview?['child'] as Map?)?['audio_enabled'];
    if (fromOverview is bool) return fromOverview;
    final userChild = ref.read(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    return userChild?.audioEnabled ?? true;
  }

  Color _parseHexColor(String? hex, {Color fallback = _accentColor}) {
    if (hex == null || hex.isEmpty) return fallback;
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  Future<void> _loadOverview() async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/interest-exploration/overview',
      );
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _overview = res['data'] as Map<String, dynamic>?;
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

  Future<void> _startOrResume({bool forceNew = false}) async {
    setState(() => _starting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/interest-exploration/sessions',
        data: {'force_new': forceNew},
      );
      if (!mounted) return;
      final data = (res['data'] as Map<String, dynamic>?) ?? const {};
      if (data['completed'] == true && data['result'] is Map<String, dynamic>) {
        setState(() {
          _viewingResult = data['result'] as Map<String, dynamic>;
          _activeSession = null;
          _starting = false;
        });
        return;
      }
      final sess = data['session'] as Map<String, dynamic>?;
      if (sess != null) {
        _hydrateSession(sess);
      } else {
        setState(() => _starting = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _resumeById(int sessionId) async {
    setState(() => _starting = true);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/interest-exploration/sessions/$sessionId',
      );
      if (!mounted) return;
      final data = (res['data'] as Map<String, dynamic>?) ?? const {};
      if (data['completed'] == true && data['result'] is Map<String, dynamic>) {
        setState(() {
          _viewingResult = data['result'] as Map<String, dynamic>;
          _activeSession = null;
          _starting = false;
        });
        return;
      }
      final sess = data['session'] as Map<String, dynamic>?;
      if (sess != null) {
        _hydrateSession(sess);
      } else {
        setState(() => _starting = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  void _hydrateSession(Map<String, dynamic> sess) {
    final saved = <int, String>{};
    for (final a in ((sess['answers'] as List?) ?? const []).whereType<Map<String, dynamic>>()) {
      final qid = asInt(a['question_id']);
      final code = a['response_code']?.toString() ?? '';
      if (qid > 0 && code.isNotEmpty) {
        saved[qid] = code;
      }
    }
    final questions = (sess['questions'] as List?) ?? const [];
    final idx = asInt(sess['current_question_index']);
    final safeIdx = questions.isEmpty ? 0 : idx.clamp(0, questions.length - 1);

    setState(() {
      _activeSession = sess;
      _selectedResponses = saved;
      _questionIdx = safeIdx;
      _viewingResult = null;
      _starting = false;
    });
  }

  Future<void> _chooseResponse(int questionId, String responseCode) async {
    final sess = _activeSession;
    if (sess == null || _submitting) return;

    final prev = _selectedResponses[questionId];
    setState(() {
      _selectedResponses[questionId] = responseCode;
      _savingAnswer = true;
    });

    try {
      final sid = asInt(sess['id']);
      await ref.read(apiClientProvider).put(
        '/children/${widget.childId}/interest-exploration/sessions/$sid/answers',
        data: {
          'answers': [
            {
              'question_id': questionId,
              'response_code': responseCode,
            },
          ],
          'current_question_index': _questionIdx,
        },
      );
      if (!mounted) return;
      setState(() => _savingAnswer = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (prev == null) {
          _selectedResponses.remove(questionId);
        } else {
          _selectedResponses[questionId] = prev;
        }
        _savingAnswer = false;
      });
      showAppSnack(context, 'Gagal menyimpan pilihan: $e', isError: true);
    }
  }

  Future<void> _submitSession() async {
    final sess = _activeSession;
    if (sess == null || _submitting || _savingAnswer) return;

    final questions = ((sess['questions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final missingIdx = questions.indexWhere((q) => !_selectedResponses.containsKey(asInt(q['question_id'])));
    if (missingIdx != -1) {
      final missingCnt = questions.where((q) => !_selectedResponses.containsKey(asInt(q['question_id']))).length;
      setState(() => _questionIdx = missingIdx);
      showAppSnack(
        context,
        'Masih ada $missingCnt pertanyaan yang belum dipilih. Yuk lanjut dari nomor ${missingIdx + 1}!',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      SpeechHelper.stop();
      final sid = asInt(sess['id']);
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/interest-exploration/sessions/$sid/submit',
      );
      if (!mounted) return;
      final result = res['data'] as Map<String, dynamic>?;
      ref.read(authProvider.notifier).refreshUser();
      setState(() {
        _activeSession = null;
        _viewingResult = result;
        _submitting = false;
      });
      _silentRefreshOverview();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _silentRefreshOverview() async {
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/interest-exploration/overview',
      );
      if (!mounted) return;
      setState(() => _overview = res['data'] as Map<String, dynamic>?);
    } catch (_) {}
  }

  Future<void> _openPastSession(int sessionId) async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/interest-exploration/sessions/$sessionId/result',
      );
      if (!mounted) return;
      setState(() {
        _viewingResult = res['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _overview == null && _activeSession == null && _viewingResult == null) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan eksplorasi Kenali Minatku...',
        padding: const EdgeInsets.all(22),
        skeleton: ChildExplorationOverviewSkeleton(
          tintColor: _accentColor,
          cardCount: 4,
          isLowerGrade: _isLower,
        ),
      );
    }
    if (_error != null && _overview == null && _activeSession == null && _viewingResult == null) {
      return ErrorStateView(message: _error!, onRetry: _loadOverview);
    }

    if (_activeSession != null) {
      return _buildPlayerView(_activeSession!);
    }
    if (_viewingResult != null) {
      return _buildResultView(_viewingResult!);
    }
    return _buildOverviewView();
  }

  Widget _buildOverviewView() {
    final data = _overview ?? const <String, dynamic>{};
    final child = (data['child'] as Map<String, dynamic>?) ?? const {};
    final cycle = (data['cycle'] as Map<String, dynamic>?) ?? const {};
    final domains = ((data['domains_preview'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final inProgress = data['in_progress_session'] as Map<String, dynamic>?;
    final latestResult = data['latest_kid_result'] as Map<String, dynamic>?;
    final recent = ((data['recent_sessions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final gradeBand = child['grade_band']?.toString() ?? _gradeBand;
    final gradeLevel = asInt(child['grade_level'], 1);
    final cycleNo = asInt(cycle['cycle_number'], 1);
    final doneInCycle = asInt(cycle['sessions_completed_in_cycle']);
    final targetSessions = asInt(cycle['target_sessions_in_cycle'], 4);
    final nextSessionNo = asInt(cycle['next_session_in_cycle'], 1);
    final answeredUnique = asInt(cycle['answered_unique_in_cycle']);
    final totalActive = asInt(cycle['total_active_in_band'], 44);
    final qPerSession = asInt(cycle['questions_per_session'], 11);
    final fullCycles = asInt(cycle['completed_full_cycles']);
    final canStart = cycle['can_start'] != false;
    final cyclePct = totalActive > 0 ? (answeredUnique / totalActive).clamp(0.0, 1.0) : 0.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (context.findAncestorWidgetOfExactType<ChildModeShell>() == null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/child/${widget.childId}/kenali-diriku'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Kembali ke Kenali Diriku'),
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // Cheerful Hero Banner
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _heroPill('KELAS $gradeLevel SD • KELOMPOK $gradeBand'),
                        _heroPill('$qPerSession Pertanyaan / Sesi'),
                        _heroPill('Tanpa Benar / Salah'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Kenali Minatku ✨',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: _isLower ? 26 : 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data['module_subtitle']?.toString() ??
                          'Yuk ceritakan kegiatan seru yang ingin kamu coba! Setiap sesi hanya 11 pertanyaan ringan.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.94),
                        fontSize: _isLower ? 15.5 : 14,
                        height: 1.45,
                      ),
                    ),
                    if (_audioEnabled) ...[
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: AudioNarrationButton(
                          text: 'Selamat datang di Kenali Minatku! Di sini kamu akan memilih apakah kamu ingin mencoba kegiatan seru. Tidak ada jawaban benar atau salah. Kalau belum pernah mencoba, pilih saja Belum tahu atau belum pernah mencoba!',
                          label: 'Dengarkan Petunjuk',
                          large: _isLower,
                          color: _accentColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // In-progress resume banner
              if (inProgress != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Icon(Icons.play_circle_filled_rounded, color: Color(0xFFD97706)),
                          Text(
                            'Yuk Lanjutkan Sesi ${asInt(inProgress['session_in_cycle'], 1)} (Siklus ${asInt(inProgress['cycle_number'], 1)})!',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF92400E)),
                          ),
                          StatusBadge.warning(
                            '${asInt(inProgress['answered_count'])} / ${asInt(inProgress['total_questions'])} terjawab',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pilihanmu sebelumnya sudah tersimpan aman. Kamu bisa melanjutkan kapan saja.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF78350F)),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
                            onPressed: _starting ? null : () => _resumeById(asInt(inProgress['id'])),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Lanjutkan Eksplorasi'),
                          ),
                          if (canStart)
                            OutlinedButton(
                              onPressed: _starting ? null : () => _startOrResume(forceNew: true),
                              child: const Text('Mulai Sesi Baru'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 4-Session Progressive Cycle Card
              Container(
                padding: EdgeInsets.all(_isLower ? 22 : 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _accentBorder, width: 1.5),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Perjalanan Eksplorasi • Siklus $cycleNo',
                          style: TextStyle(
                            fontSize: _isLower ? 19 : 16.5,
                            fontWeight: FontWeight.w800,
                            color: MajorFitColors.navy,
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge.info('$answeredUnique / $totalActive pertanyaan'),
                            if (fullCycles > 0) StatusBadge.success('$fullCycles siklus tuntas'),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tidak perlu menjawab $totalActive pertanyaan sekaligus! Cukup $qPerSession pertanyaan per sesi (1 dari setiap bidang), lalu lanjutkan lagi lain waktu.',
                      style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: cyclePct,
                        minHeight: 10,
                        backgroundColor: _accentSoft,
                        valueColor: const AlwaysStoppedAnimation<Color>(_accentColor),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(targetSessions.clamp(1, 6), (idx) {
                        final num = idx + 1;
                        final done = num <= doneInCycle;
                        final isNext = num == nextSessionNo;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: done
                                ? const Color(0xFFECFDF5)
                                : (isNext ? _accentSoft : MajorFitColors.surfaceAlt),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: done
                                  ? MajorFitColors.success
                                  : (isNext ? _accentColor : MajorFitColors.border),
                              width: isNext ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                done
                                    ? Icons.check_circle_rounded
                                    : (isNext ? Icons.stars_rounded : Icons.circle_outlined),
                                size: 16,
                                color: done
                                    ? MajorFitColors.success
                                    : (isNext ? _accentColor : MajorFitColors.textMuted),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Sesi $num',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.6,
                                  color: done
                                      ? const Color(0xFF047857)
                                      : (isNext ? _accentColor : MajorFitColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _accentColor,
                          padding: EdgeInsets.symmetric(vertical: _isLower ? 16 : 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: (!canStart || _starting)
                            ? null
                            : () => _startOrResume(forceNew: false),
                        icon: _starting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.explore_rounded),
                        label: Text(
                          _starting
                              ? 'Menyiapkan Pertanyaan...'
                              : (inProgress != null
                                  ? 'Lanjutkan Eksplorasi'
                                  : 'Mulai Eksplorasi • Sesi $nextSessionNo ($qPerSession Pertanyaan)'),
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: _isLower ? 16 : 14.5),
                        ),
                      ),
                    ),
                    if (latestResult != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => setState(() => _viewingResult = latestResult),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('Lihat Ringkasan Eksplorasi Terakhir'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 11 Bidang Preview
              if (domains.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${domains.length} Bidang Kegiatan yang Akan Kamu Jelajahi',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: MajorFitColors.navy),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: domains.map((d) {
                          final color = _parseHexColor(d['color_hex']?.toString());
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: color.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              d['kid_label']?.toString() ?? d['short_name']?.toString() ?? '',
                              style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: color),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: MajorFitColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: MajorFitColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data['notice']?.toString() ??
                            'Kenali Minatku adalah eksplorasi ketertarikan awal, bukan ujian atau tes psikologi.',
                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              if (recent.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Riwayat Sesi Eksplorasiku',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 8),
                ...recent.map((s) {
                  final sid = asInt(s['id']);
                  final prevBand = s['is_previous_band'] == true;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _accentSoft,
                          child: Text(
                            'S${asInt(s['session_in_cycle'], 1)}',
                            style: const TextStyle(color: _accentColor, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ),
                        title: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Siklus ${asInt(s['cycle_number'], 1)} • Sesi ${asInt(s['session_in_cycle'], 1)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.8),
                            ),
                            if (prevBand)
                              StatusBadge.neutral('Kelas ${s['grade_band']} (Sebelumnya)'),
                          ],
                        ),
                        subtitle: Text(
                          '${asInt(s['answered_count'])} pertanyaan selesai • +${asInt(s['stars_earned'], 3)} ⭐ • '
                          '${formatIsoDate(s['completed_at']?.toString(), withTime: true)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openPastSession(sid),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerView(Map<String, dynamic> sess) {
    final questions = ((sess['questions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final options = ((sess['response_options'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    if (questions.isEmpty) {
      return EmptyStateView(
        icon: Icons.explore_off_rounded,
        title: 'Tidak Ada Pertanyaan',
        description: 'Silakan kembali dan mulai ulang sesi eksplorasi.',
        actionLabel: 'Kembali',
        onAction: () => setState(() => _activeSession = null),
      );
    }

    final safeIdx = _questionIdx.clamp(0, questions.length - 1);
    final current = questions[safeIdx];
    final qId = asInt(current['question_id']);
    final qText = current['question_text']?.toString() ?? '';
    final domKidLabel = current['domain_kid_label']?.toString() ?? current['domain_short_name']?.toString() ?? '';
    final domColor = _parseHexColor(current['domain_color_hex']?.toString());
    final chosenCode = _selectedResponses[qId];
    final answeredCount = questions.where((q) => _selectedResponses.containsKey(asInt(q['question_id']))).length;
    final progress = (safeIdx + 1) / questions.length;
    final isLast = safeIdx == questions.length - 1;

    final effectiveOptions = options.isNotEmpty
        ? options
        : const [
            {'code': 'very_interested', 'label': 'Sangat ingin mencoba', 'emoji': '🌟'},
            {'code': 'interested', 'label': 'Tertarik mencoba', 'emoji': '😊'},
            {'code': 'unknown_not_tried', 'label': 'Belum tahu / belum pernah mencoba', 'emoji': '🤔'},
            {'code': 'not_interested', 'label': 'Belum tertarik saat ini', 'emoji': '🙂'},
          ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: _submitting
                        ? null
                        : () {
                            SpeechHelper.stop();
                            setState(() => _activeSession = null);
                            _loadOverview();
                          },
                    icon: const Icon(Icons.pause_circle_outline_rounded, size: 18),
                    label: const Text('Simpan & Keluar'),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge.info('Pertanyaan ${safeIdx + 1} dari ${questions.length}'),
                      StatusBadge.neutral('Sesi ${asInt(sess['session_in_cycle'], 1)} • Siklus ${asInt(sess['cycle_number'], 1)}'),
                      if (_savingAnswer) StatusBadge.success('Menyimpan...'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: _isLower ? 12 : 9,
                  backgroundColor: _accentSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(domColor),
                ),
              ),
              const SizedBox(height: 12),

              // Question step jump strip (1..11)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: questions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final itemQid = asInt(questions[idx]['question_id']);
                    final isDone = _selectedResponses.containsKey(itemQid);
                    final isCurrent = idx == safeIdx;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _submitting
                          ? null
                          : () {
                              SpeechHelper.stop();
                              setState(() => _questionIdx = idx);
                            },
                      child: Container(
                        width: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent ? _accentColor : (isDone ? _accentSoft : Colors.white),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent
                                ? _accentColor
                                : (isDone ? _accentColor.withValues(alpha: 0.55) : MajorFitColors.border),
                            width: isCurrent ? 2 : 1.1,
                          ),
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.8,
                            color: isCurrent ? Colors.white : (isDone ? _accentColor : MajorFitColors.textSecondary),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Single-question cheerful card
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: domColor.withValues(alpha: 0.35), width: 1.8),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(label: domKidLabel, color: domColor),
                        StatusBadge.neutral('Tidak ada benar / salah'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      qText,
                      style: TextStyle(
                        fontSize: _isLower ? 21 : 18,
                        fontWeight: FontWeight.w800,
                        color: MajorFitColors.navy,
                        height: 1.5,
                      ),
                    ),
                    if (_audioEnabled) ...[
                      const SizedBox(height: 12),
                      AudioNarrationButton(
                        text: 'Pertanyaan ${safeIdx + 1} dari ${questions.length}. $qText',
                        label: 'Bacakan Pertanyaan',
                        large: _isLower,
                        color: domColor,
                      ),
                    ],
                    const SizedBox(height: 20),

                    // 4 neutral, large response buttons (NO right/wrong, NO numeric weights!)
                    ...effectiveOptions.map((opt) {
                      final code = opt['code']?.toString() ?? '';
                      final label = opt['label']?.toString() ?? '';
                      final emoji = opt['emoji']?.toString() ?? '✨';
                      final selected = chosenCode == code;

                      return Padding(
                        padding: EdgeInsets.only(bottom: _isLower ? 12 : 10),
                        child: Material(
                          color: selected ? _accentSoft : MajorFitColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _submitting ? null : () => _chooseResponse(qId, code),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: _isLower ? 18 : 16,
                                vertical: _isLower ? 17 : 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected ? _accentColor : MajorFitColors.border,
                                  width: selected ? 2.2 : 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(emoji, style: TextStyle(fontSize: _isLower ? 24 : 20)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: _isLower ? 16.5 : 15,
                                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                        color: MajorFitColors.navy,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(Icons.check_circle_rounded, color: _accentColor, size: 22),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Footer Navigation
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: safeIdx > 0 && !_submitting
                        ? () {
                            SpeechHelper.stop();
                            setState(() => _questionIdx = safeIdx - 1);
                          }
                        : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Sebelumnya'),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (!isLast)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: _accentColor),
                          onPressed: _submitting
                              ? null
                              : () {
                                  SpeechHelper.stop();
                                  setState(() => _questionIdx = safeIdx + 1);
                                },
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: const Text('Selanjutnya'),
                        ),
                      if (isLast || answeredCount == questions.length)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          ),
                          onPressed: (_submitting || _savingAnswer) ? null : _submitSession,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: Text(_submitting ? 'Menyimpan...' : 'Selesai Eksplorasi!'),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultView(Map<String, dynamic> result) {
    final highlights = (result['session_highlights'] as Map<String, dynamic>?) ?? const {};
    final veryInterested = ((highlights['very_interested'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final interested = ((highlights['interested'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final newToExplore = ((highlights['new_to_explore'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final emerging = ((result['emerging_activities'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final ideas = ((result['fun_activity_ideas'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final completeness = (result['completeness_percentage'] as num?)?.toDouble() ?? 0.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Celebration banner (NO numeric grade / NO ranking!)
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF0D9488)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _heroPill('SESI ${asInt(result['session_in_cycle'], 1)} • SIKLUS ${asInt(result['cycle_number'], 1)}'),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '+${asInt(result['stars_earned'], 3)} Bintang ⭐',
                            style: const TextStyle(
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        _heroPill('Kelengkapan: ${completeness.round()}%'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      result['headline']?.toString() ?? 'Hebat! Kamu sudah mencoba mengenali hal-hal yang menarik bagimu.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: _isLower ? 23 : 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result['message']?.toString() ?? '',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.96),
                        fontSize: _isLower ? 15.5 : 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      result['encouragement']?.toString() ?? 'Ayo coba kegiatan lain untuk menemukan hal-hal baru yang kamu sukai!',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey('interest_result_back_to_minatku_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _accentColor,
                            overlayColor: _accentColor.withValues(alpha: 0.08),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          onPressed: () {
                            setState(() => _viewingResult = null);
                            _loadOverview();
                          },
                          icon: const Icon(Icons.explore_rounded, size: 19),
                          label: const Text('Kembali ke Kenali Minatku'),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('interest_result_to_kenali_diriku_button'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0x380F172A),
                            foregroundColor: Colors.white,
                            overlayColor: Colors.white.withValues(alpha: 0.16),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.78), width: 1.5),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          onPressed: () => context.go('/child/${widget.childId}/kenali-diriku'),
                          icon: const Icon(Icons.arrow_back_rounded, size: 19),
                          label: const Text('Ke Kenali Diriku'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Highlights from THIS session
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cerita Pilihanmu di Sesi Ini',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: MajorFitColors.navy),
                    ),
                    const SizedBox(height: 12),
                    if (veryInterested.isNotEmpty) ...[
                      const Text('🌟 Sangat Ingin Dicoba:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: veryInterested.map((x) => StatusBadge.success(x['kid_label']?.toString() ?? '')).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (interested.isNotEmpty) ...[
                      const Text('😊 Tertarik Mencoba:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: interested.map((x) => StatusBadge.info(x['kid_label']?.toString() ?? '')).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (newToExplore.isNotEmpty) ...[
                      const Text('🤔 Hal Baru yang Belum Pernah Dicoba (Seru untuk Dikenalkan!):', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: newToExplore.map((x) => StatusBadge.warning(x['kid_label']?.toString() ?? '')).toList(),
                      ),
                    ],
                    if (veryInterested.isEmpty && interested.isEmpty && newToExplore.isEmpty)
                      const Text(
                        'Terima kasih sudah menjawab jujur! Tidak apa-apa kalau kamu belum tertarik hari ini—minat bisa berubah saat mencoba hal baru.',
                        style: TextStyle(fontSize: 13.2, color: MajorFitColors.textSecondary),
                      ),
                  ],
                ),
              ),

              if (emerging.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _accentSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _accentBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kegiatan yang Mulai Terlihat Menarik Bagimu',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: MajorFitColors.navy),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Muncul setelah kamu memberi minimal 2 jawaban bernilai pada bidang yang sama.',
                        style: TextStyle(fontSize: 12, color: MajorFitColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: emerging.map((e) {
                          final color = _parseHexColor(e['color_hex']?.toString());
                          return StatusBadge(
                            label: '${e['kid_label']} • ${e['interpretation_label']}',
                            color: color,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],

              if (ideas.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Ide Kegiatan Seru untuk Dicoba Bersama Orang Tua',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 8),
                ...ideas.map((idea) {
                  final color = _parseHexColor(idea['color_hex']?.toString());
                  final acts = ((idea['activities'] as List?) ?? const []).map((e) => e.toString()).toList();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            StatusBadge(label: idea['domain_kid_label']?.toString() ?? '', color: color),
                            StatusBadge.neutral(idea['reason_badge']?.toString() ?? ''),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...acts.map((a) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('• ', style: TextStyle(fontWeight: FontWeight.w900, color: color)),
                                  Expanded(child: Text(a, style: const TextStyle(fontSize: 13.2, height: 1.4))),
                                ],
                              ),
                            )),
                      ],
                    ),
                  );
                }),
              ],

              const SizedBox(height: 10),
              Text(
                result['disclaimer']?.toString() ??
                    'Ini bukan ujian dan tidak ada jawaban benar atau salah. Hasil lengkapnya sudah tersimpan untuk dilihat Ayah/Ibu.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.4),
      ),
    );
  }
}
