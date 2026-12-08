import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/network/api_client.dart';
import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/speech_helper.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../layout/child_mode_shell.dart';
import '../widgets/child_helpers.dart';

class ChildQuestionBankPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildQuestionBankPage({super.key, required this.childId});

  @override
  ConsumerState<ChildQuestionBankPage> createState() => _ChildQuestionBankPageState();
}

class _ChildQuestionBankPageState extends ConsumerState<ChildQuestionBankPage> {
  static const Color _accentColor = Color(0xFF0D9488);
  static const Color _accentSoft = Color(0xFFF0FDFA);
  static const Color _accentBorder = Color(0xFF99F6E4);

  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _activeSession;
  Map<int, String> _selectedAnswers = {};
  int _questionIdx = 0;
  Map<String, dynamic>? _viewingResult;
  String _reviewFilter = 'all';

  // Configurator state
  String? _selectedSubject;
  String? _selectedTopic;
  String? _selectedDifficulty;
  int _questionCount = 10;
  bool _allowRepeat = false;
  bool _showRepeatShortcut = false;
  String? _configError;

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
  void didUpdateWidget(covariant ChildQuestionBankPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      SpeechHelper.stop();
      _overview = null;
      _activeSession = null;
      _viewingResult = null;
      _selectedAnswers = {};
      _questionIdx = 0;
      _selectedSubject = null;
      _selectedTopic = null;
      _selectedDifficulty = null;
      _allowRepeat = false;
      _showRepeatShortcut = false;
      _configError = null;
      _loadOverview();
    }
  }

  @override
  void dispose() {
    SpeechHelper.stop();
    super.dispose();
  }

  int get _gradeLevel {
    final fromSession = _activeSession?['grade_level'];
    if (fromSession != null) return asInt(fromSession, 1);
    final fromOverview = (_overview?['child'] as Map?)?['grade_level'];
    if (fromOverview != null) return asInt(fromOverview, 1);
    final userChild = ref.read(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    return userChild?.gradeLevel ?? 1;
  }

  String get _gradeBand {
    final fromSession = _activeSession?['grade_band']?.toString();
    if (fromSession != null && fromSession.isNotEmpty) return fromSession;
    final fromOverview = (_overview?['child'] as Map?)?['grade_band']?.toString();
    if (fromOverview != null && fromOverview.isNotEmpty) return fromOverview;
    if (_gradeLevel <= 2) return '1-2';
    if (_gradeLevel <= 4) return '3-4';
    return '5-6';
  }

  bool get _isLower => _gradeBand == '1-2';

  bool get _audioEnabled {
    final fromOverview = (_overview?['child'] as Map?)?['audio_enabled'];
    if (fromOverview is bool) return fromOverview;
    final userChild = ref.read(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    return userChild?.audioEnabled ?? true;
  }

  Future<void> _loadOverview() async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/question-bank/overview');
      if (!mounted || seq != _requestSeq) return;
      final data = res['data'] as Map<String, dynamic>?;
      final pool = (data?['pool'] as Map<String, dynamic>?) ?? const {};
      final activeCount = asInt(pool['active_count']);
      var nextCount = _questionCount;
      if (activeCount > 0 && activeCount < nextCount) {
        if (activeCount >= 15) {
          nextCount = 15;
        } else if (activeCount >= 10) {
          nextCount = 10;
        } else if (activeCount >= 5) {
          nextCount = 5;
        } else if (activeCount >= 3) {
          nextCount = activeCount;
        }
      }
      setState(() {
        _overview = data;
        _questionCount = nextCount;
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

  Future<void> _resumeSession(int sessionId) async {
    setState(() {
      _starting = true;
      _configError = null;
      _showRepeatShortcut = false;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/question-bank/sessions/$sessionId');
      if (!mounted) return;
      final sess = res['data'] as Map<String, dynamic>?;
      if (sess == null) {
        setState(() => _starting = false);
        return;
      }
      if (sess['status']?.toString() == 'completed') {
        setState(() {
          _viewingResult = sess;
          _activeSession = null;
          _reviewFilter = 'all';
          _starting = false;
        });
        return;
      }
      _hydrateActiveSession(sess);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _configError = e.toString();
      });
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _startSession({bool forceNew = false, bool? allowRepeatOverride}) async {
    final useRepeat = allowRepeatOverride ?? _allowRepeat;
    setState(() {
      _starting = true;
      _configError = null;
      _showRepeatShortcut = false;
    });
    try {
      final payload = <String, dynamic>{
        'question_count': _questionCount,
        'allow_repeat': useRepeat,
        'force_new': forceNew,
        if (_selectedSubject != null) 'subject': _selectedSubject,
        if (_selectedTopic != null) 'topic': _selectedTopic,
        if (_selectedDifficulty != null) 'difficulty': _selectedDifficulty,
      };
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/question-bank/sessions',
        data: payload,
      );
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>?;
      final sess = data?['session'] as Map<String, dynamic>?;
      if (sess == null) {
        setState(() => _starting = false);
        return;
      }
      if (allowRepeatOverride != null) {
        _allowRepeat = allowRepeatOverride;
      }
      _hydrateActiveSession(sess);
    } on ApiException catch (e) {
      if (!mounted) return;
      final errCodeList = e.errors?['error_code'];
      final errCode = (errCodeList is List && errCodeList.isNotEmpty) ? errCodeList.first.toString() : '';
      setState(() {
        _starting = false;
        _configError = e.toString();
        _showRepeatShortcut = errCode == 'fresh_questions_exhausted';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _configError = e.toString();
      });
    }
  }

  void _hydrateActiveSession(Map<String, dynamic> sess) {
    final answersList = (sess['answers'] as List?)?.whereType<Map<String, dynamic>>() ?? const [];
    final mapped = <int, String>{};
    for (final a in answersList) {
      final qid = asInt(a['question_id']);
      final opt = a['selected_option']?.toString().toUpperCase() ?? '';
      if (qid > 0 && opt.isNotEmpty) {
        mapped[qid] = opt;
      }
    }
    final questions = (sess['questions'] as List?) ?? const [];
    final savedIdx = asInt(sess['current_question_index']);
    final safeIdx = questions.isEmpty ? 0 : savedIdx.clamp(0, questions.length - 1);

    setState(() {
      _activeSession = sess;
      _selectedAnswers = mapped;
      _questionIdx = safeIdx;
      _viewingResult = null;
      _starting = false;
      _configError = null;
      _showRepeatShortcut = false;
    });
  }

  Future<void> _selectOption(int questionId, String optionKey) async {
    final session = _activeSession;
    if (session == null || _submitting) return;

    final previous = _selectedAnswers[questionId];
    setState(() {
      _selectedAnswers[questionId] = optionKey;
      _savingAnswer = true;
    });

    try {
      final sessionId = asInt(session['id']);
      await ref.read(apiClientProvider).put(
        '/children/${widget.childId}/question-bank/sessions/$sessionId/answers',
        data: {
          'answers': [
            {
              'question_id': questionId,
              'selected_option': optionKey,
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
        if (previous == null) {
          _selectedAnswers.remove(questionId);
        } else {
          _selectedAnswers[questionId] = previous;
        }
        _savingAnswer = false;
      });
      showAppSnack(context, 'Gagal menyimpan jawaban: $e', isError: true);
    }
  }

  Future<void> _submitSession() async {
    final session = _activeSession;
    if (session == null || _submitting || _savingAnswer) return;

    final questions = ((session['questions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final unansweredIdx = questions.indexWhere((q) => !_selectedAnswers.containsKey(asInt(q['question_id'])));
    if (unansweredIdx != -1) {
      final missingCount = questions.where((q) => !_selectedAnswers.containsKey(asInt(q['question_id']))).length;
      setState(() => _questionIdx = unansweredIdx);
      showAppSnack(
        context,
        'Masih ada $missingCount soal yang belum dijawab. Yuk lengkapi mulai dari nomor ${unansweredIdx + 1}!',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      SpeechHelper.stop();
      final sessionId = asInt(session['id']);
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/question-bank/sessions/$sessionId/submit',
      );
      if (!mounted) return;
      final resultData = res['data'] as Map<String, dynamic>?;
      // Refresh stars in parent/auth shell state cleanly
      ref.read(authProvider.notifier).refreshUser();
      setState(() {
        _activeSession = null;
        _viewingResult = resultData;
        _reviewFilter = 'all';
        _submitting = false;
      });
      // Silently refresh overview in background for updated history & fresh counts
      _silentRefreshOverview();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _silentRefreshOverview() async {
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/question-bank/overview');
      if (!mounted) return;
      setState(() {
        _overview = res['data'] as Map<String, dynamic>?;
      });
    } catch (_) {}
  }

  Future<void> _openHistoryResult(int sessionId) async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/question-bank/sessions/$sessionId/result',
      );
      if (!mounted) return;
      setState(() {
        _viewingResult = res['data'] as Map<String, dynamic>?;
        _reviewFilter = 'all';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Color _difficultyColor(String difficulty) {
    return switch (difficulty) {
      'Mudah' => MajorFitColors.success,
      'Menengah' => MajorFitColors.warning,
      'Menantang' => const Color(0xFFE11D48),
      _ => MajorFitColors.info,
    };
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) return '-';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '$s detik';
    return '$m mnt $s dtk';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _overview == null && _activeSession == null && _viewingResult == null) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan Bank Soal Asah Kemampuanku...',
        padding: const EdgeInsets.all(22),
        skeleton: ChildExplorationOverviewSkeleton(
          tintColor: _accentColor,
          cardCount: 4,
          showSubjectChips: true,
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
    final pool = (data['pool'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final subjects = ((data['subjects'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final inProgress = data['in_progress_session'] as Map<String, dynamic>?;
    final recent = ((data['recent_sessions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final grade = asInt(pool['grade_level'], _gradeLevel);
    final activeCount = asInt(pool['active_count']);
    final freshCount = asInt(pool['fresh_active_count']);
    final draftCount = asInt(pool['draft_count']);
    final revCount = asInt(pool['needs_revision_count']);
    final canStart = pool['can_start'] == true;
    final availabilityMessage = pool['availability_message']?.toString();
    final difficultiesMap = (pool['difficulties'] as Map<String, dynamic>?) ?? const {};

    final activeSubjectRow = _selectedSubject == null
        ? null
        : subjects.where((s) => s['subject']?.toString() == _selectedSubject).firstOrNull;
    final topicsForSubject = activeSubjectRow == null
        ? const <Map<String, dynamic>>[]
        : ((activeSubjectRow['topics'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final availablePresets = <int>[];
    if (activeCount >= 3 && activeCount < 5) {
      availablePresets.add(activeCount);
    }
    for (final p in const [5, 10, 15, 20]) {
      if (activeCount == 0 || p <= activeCount) {
        availablePresets.add(p);
      }
    }
    if (availablePresets.isEmpty && activeCount >= 3) {
      availablePresets.add(activeCount);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back link (hidden when ChildModeShell already renders the unified back button)
              if (context.findAncestorWidgetOfExactType<ChildModeShell>() == null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/child/${widget.childId}/asah-kemampuanku'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Kembali ke Asah Kemampuanku'),
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // Hero Header
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'KHUSUS KELAS $grade SD',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$activeCount Soal Aktif • $freshCount Soal Baru',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data['module_title']?.toString() ?? 'Latihan Bank Soal Kelas $grade SD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: _isLower ? 24 : 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data['module_subtitle']?.toString() ??
                          'Soal pilihan ganda acak sesuai kelasmu! Selesaikan latihan untuk melihat nilai dan pembahasan.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: _isLower ? 15.5 : 13.8,
                        height: 1.45,
                      ),
                    ),
                    if (_audioEnabled) ...[
                      const SizedBox(height: 12),
                      AudioNarrationButton(
                        text: 'Selamat datang di Latihan Bank Soal Kelas $grade SD. Pilih mata pelajaran dan jumlah soal yang kamu inginkan, lalu tekan Mulai Latihan.',
                        label: 'Dengarkan Petunjuk',
                        large: _isLower,
                        color: const Color(0xFF0F766E),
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
                          const Text(
                            'Ada Latihan yang Belum Selesai!',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF92400E)),
                          ),
                          StatusBadge.warning(
                            '${asInt(inProgress['answered_count'])} / ${asInt(inProgress['question_count'])} terjawab',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Materi: ${inProgress['subject_filter']?.toString() ?? 'Campuran Semua Mapel'}'
                        '${inProgress['difficulty_filter'] != null ? ' • Tingkat ${inProgress['difficulty_filter']}' : ''}',
                        style: const TextStyle(fontSize: 13, color: Color(0xFF78350F)),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
                            onPressed: _starting ? null : () => _resumeSession(asInt(inProgress['id'])),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Lanjutkan Latihan'),
                          ),
                          if (canStart)
                            OutlinedButton(
                              onPressed: _starting ? null : () => _startSession(forceNew: true),
                              child: const Text('Mulai Sesi Baru'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Pool availability notice OR Configurator
              if (!canStart)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: MajorFitColors.warning.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.hourglass_top_rounded, color: MajorFitColors.warning),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Soal Kelas Ini Sedang Menunggu Review',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: MajorFitColors.navy),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        availabilityMessage ??
                            'Belum cukup soal aktif untuk Kelas $grade SD. Hubungi Admin atau Guru untuk meninjau dan mengaktifkan soal draf.',
                        style: const TextStyle(fontSize: 13.8, color: MajorFitColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          StatusBadge.success('$activeCount Aktif'),
                          StatusBadge.info('$draftCount Draf'),
                          if (revCount > 0) StatusBadge.warning('$revCount Perlu Perbaikan'),
                        ],
                      ),
                    ],
                  ),
                )
              else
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
                      Text(
                        'Atur Sesi Latihanmu',
                        style: TextStyle(
                          fontSize: _isLower ? 19 : 17,
                          fontWeight: FontWeight.w800,
                          color: MajorFitColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Soal dipilih acak tanpa pengulangan di dalam satu sesi dan memprioritaskan soal baru.',
                        style: TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                      ),
                      const SizedBox(height: 16),

                      // 1. Mata Pelajaran
                      const Text('1. Pilih Mata Pelajaran', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('Campuran ($activeCount)'),
                            selected: _selectedSubject == null,
                            selectedColor: _accentSoft,
                            onSelected: (_) => setState(() {
                              _selectedSubject = null;
                              _selectedTopic = null;
                              _configError = null;
                              _showRepeatShortcut = false;
                            }),
                          ),
                          ...subjects.where((s) => asInt(s['active_count']) > 0).map((s) {
                            final name = s['subject']?.toString() ?? '';
                            final cnt = asInt(s['active_count']);
                            final isEnrich = s['is_enrichment'] == true;
                            return ChoiceChip(
                              label: Text(isEnrich ? '$name • Pengayaan ($cnt)' : '$name ($cnt)'),
                              selected: _selectedSubject == name,
                              selectedColor: _accentSoft,
                              onSelected: (_) => setState(() {
                                _selectedSubject = name;
                                _selectedTopic = null;
                                _configError = null;
                                _showRepeatShortcut = false;
                              }),
                            );
                          }),
                        ],
                      ),

                      // Optional topic selector when single subject selected
                      if (_selectedSubject != null && topicsForSubject.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Text('Topik (Opsional)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String?>(
                          initialValue: _selectedTopic,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Semua Topik'),
                            ),
                            ...topicsForSubject.map((t) {
                              final tName = t['topic']?.toString() ?? '';
                              final tCnt = asInt(t['active_count']);
                              return DropdownMenuItem<String?>(
                                value: tName,
                                child: Text('$tName ($tCnt soal)', overflow: TextOverflow.ellipsis),
                              );
                            }),
                          ],
                          onChanged: (val) => setState(() {
                            _selectedTopic = val;
                            _configError = null;
                            _showRepeatShortcut = false;
                          }),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // 2. Tingkat Kesulitan
                      const Text('2. Tingkat Kesulitan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Semua Tingkat'),
                            selected: _selectedDifficulty == null,
                            selectedColor: _accentSoft,
                            onSelected: (_) => setState(() {
                              _selectedDifficulty = null;
                              _configError = null;
                              _showRepeatShortcut = false;
                            }),
                          ),
                          ...['Mudah', 'Menengah', 'Menantang'].map((d) {
                            final scopeDiffs = activeSubjectRow != null
                                ? ((activeSubjectRow['difficulties'] as Map<String, dynamic>?) ?? const {})
                                : difficultiesMap;
                            final cnt = asInt(scopeDiffs[d]);
                            return ChoiceChip(
                              label: Text('$d ($cnt)'),
                              selected: _selectedDifficulty == d,
                              selectedColor: _difficultyColor(d).withValues(alpha: 0.16),
                              onSelected: cnt == 0
                                  ? null
                                  : (_) => setState(() {
                                        _selectedDifficulty = d;
                                        _configError = null;
                                        _showRepeatShortcut = false;
                                      }),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3. Jumlah Soal
                      const Text('3. Jumlah Soal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: availablePresets.map((n) {
                          return ChoiceChip(
                            label: Text('$n Soal'),
                            selected: _questionCount == n,
                            selectedColor: _accentSoft,
                            onSelected: (_) => setState(() {
                              _questionCount = n;
                              _configError = null;
                              _showRepeatShortcut = false;
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Allow repeat toggle (wrapped in Material for clean ink)
                      Container(
                        decoration: BoxDecoration(
                          color: MajorFitColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            title: const Text(
                              'Izinkan soal ulang jika soal baru habis',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Secara default sistem selalu mengambil soal yang belum pernah dikerjakan terlebih dahulu.',
                              style: TextStyle(fontSize: 11.8),
                            ),
                            value: _allowRepeat,
                            onChanged: (v) => setState(() {
                              _allowRepeat = v;
                              _configError = null;
                              _showRepeatShortcut = false;
                            }),
                          ),
                        ),
                      ),

                      if (_configError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _configError!,
                                style: const TextStyle(fontSize: 12.8, color: Color(0xFF991B1B)),
                              ),
                              if (_showRepeatShortcut) ...[
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: _starting
                                      ? null
                                      : () => _startSession(forceNew: inProgress != null, allowRepeatOverride: true),
                                  icon: const Icon(Icons.replay_rounded, size: 16),
                                  label: const Text('Mulai dengan Soal Ulang Terlama'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accentColor,
                            padding: EdgeInsets.symmetric(vertical: _isLower ? 16 : 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: _starting
                              ? null
                              : () => _startSession(forceNew: inProgress != null),
                          icon: _starting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            _starting ? 'Menyiapkan Soal Acak...' : 'Mulai Latihan ($_questionCount Soal)',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: _isLower ? 16 : 14.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),
              // Subtle disclaimer notice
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
                            'Latihan ini menggunakan bank soal internal RuangTumbuh untuk membantu melatih pemahaman anak — bukan ujian resmi.',
                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              // Recent completed sessions
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Riwayat Latihan Bank Soal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 10),
                ...recent.map((s) {
                  final score = (s['score_percentage'] as num?)?.toDouble() ?? 0;
                  final sid = asInt(s['id']);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: CircleAvatar(
                          backgroundColor: _accentSoft,
                          child: Text(
                            '${score.round()}%',
                            style: const TextStyle(
                              color: _accentColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          s['subject_filter']?.toString() ?? 'Campuran Semua Mapel',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          '${asInt(s['correct_count'])}/${asInt(s['answered_count'])} benar • '
                          '${_formatDuration(s['duration_seconds'] as int?)} • '
                          '${formatIsoDate(s['completed_at']?.toString(), withTime: true)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openHistoryResult(sid),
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

  Widget _buildPlayerView(Map<String, dynamic> session) {
    final questions = ((session['questions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    if (questions.isEmpty) {
      return EmptyStateView(
        icon: Icons.quiz_outlined,
        title: 'Tidak Ada Soal pada Sesi Ini',
        description: 'Silakan kembali dan mulai sesi latihan baru.',
        actionLabel: 'Kembali',
        onAction: () => setState(() => _activeSession = null),
      );
    }

    final safeIdx = _questionIdx.clamp(0, questions.length - 1);
    final current = questions[safeIdx];
    final qId = asInt(current['question_id']);
    final qText = current['question_text']?.toString() ?? '';
    final subject = current['subject']?.toString() ?? '';
    final topic = current['topic']?.toString() ?? '';
    final difficulty = current['difficulty']?.toString() ?? 'Mudah';
    final isEnrichment = current['is_enrichment'] == true;
    final options = ((current['options'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final chosen = _selectedAnswers[qId];
    final answeredCount = questions.where((q) => _selectedAnswers.containsKey(asInt(q['question_id']))).length;
    final progress = questions.isEmpty ? 0.0 : answeredCount / questions.length;
    final isLast = safeIdx == questions.length - 1;
    final grade = asInt(session['grade_level'], _gradeLevel);

    final speakAll = StringBuffer('Soal nomor ${safeIdx + 1}. $qText ');
    for (final opt in options) {
      speakAll.write('Pilihan ${opt['key']}: ${opt['text']}. ');
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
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
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge(label: 'Kelas $grade SD', color: _accentColor),
                      StatusBadge.neutral('$answeredCount / ${questions.length} terjawab'),
                      if (_savingAnswer) StatusBadge.info('Menyimpan...'),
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
                  backgroundColor: _accentBorder.withValues(alpha: 0.45),
                  valueColor: const AlwaysStoppedAnimation<Color>(_accentColor),
                ),
              ),
              const SizedBox(height: 12),

              // Question number jump strip
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: questions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final itemQid = asInt(questions[idx]['question_id']);
                    final isAnswered = _selectedAnswers.containsKey(itemQid);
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
                          color: isCurrent
                              ? _accentColor
                              : (isAnswered ? _accentSoft : Colors.white),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent
                                ? _accentColor
                                : (isAnswered ? _accentColor.withValues(alpha: 0.6) : MajorFitColors.border),
                            width: isCurrent ? 2 : 1.2,
                          ),
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: isCurrent
                                ? Colors.white
                                : (isAnswered ? _accentColor : MajorFitColors.textSecondary),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Question Card (STRICTLY NO answer key or explanation!)
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _accentBorder, width: 1.5),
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
                        StatusBadge(label: 'Soal ${safeIdx + 1} / ${questions.length}', color: _accentColor),
                        StatusBadge.info(subject),
                        StatusBadge.neutral(topic),
                        StatusBadge(label: difficulty, color: _difficultyColor(difficulty)),
                        if (isEnrichment) StatusBadge.warning('Pengayaan'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      qText,
                      style: TextStyle(
                        fontSize: _isLower ? 20 : 17,
                        fontWeight: FontWeight.w800,
                        color: MajorFitColors.navy,
                        height: 1.5,
                      ),
                    ),
                    if (_audioEnabled) ...[
                      const SizedBox(height: 12),
                      AudioNarrationButton(
                        text: speakAll.toString(),
                        label: 'Bacakan Soal',
                        large: _isLower,
                        color: _accentColor,
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Options A–D
                    ...options.map((opt) {
                      final key = opt['key']?.toString().toUpperCase() ?? '';
                      final text = opt['text']?.toString() ?? '';
                      final isSelected = chosen == key;
                      return Padding(
                        padding: EdgeInsets.only(bottom: _isLower ? 12 : 10),
                        child: Material(
                          color: isSelected ? _accentSoft : MajorFitColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _submitting ? null : () => _selectOption(qId, key),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: _isLower ? 18 : 14,
                                vertical: _isLower ? 16 : 13,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? _accentColor : MajorFitColors.border,
                                  width: isSelected ? 2.2 : 1.2,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: _isLower ? 34 : 30,
                                    height: _isLower ? 34 : 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected ? _accentColor : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected ? _accentColor : MajorFitColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      key,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: _isLower ? 15 : 13.5,
                                        color: isSelected ? Colors.white : MajorFitColors.navy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        text,
                                        style: TextStyle(
                                          fontSize: _isLower ? 16.5 : 14.5,
                                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                          color: MajorFitColors.navy,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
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
                              : const Icon(Icons.check_circle_outline_rounded, size: 18),
                          label: Text(_submitting ? 'Menilai...' : 'Selesai & Lihat Nilai'),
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
    final score = (result['score_percentage'] as num?)?.toDouble() ?? 0.0;
    final correct = asInt(result['correct_count']);
    final answered = asInt(result['answered_count']);
    final wrong = asInt(result['wrong_count']);
    final stars = asInt(result['stars_earned']);
    final grade = asInt(result['grade_level'], _gradeLevel);
    final formula = result['score_formula']?.toString() ?? '($correct / $answered) × 100%';
    final message = result['supportive_message']?.toString() ?? 'Hebat sudah menyelesaikan latihan!';
    final subjBreakdown = ((result['subject_breakdown'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final diffBreakdown = ((result['difficulty_breakdown'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final allReviews = ((result['review_items'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final filteredReviews = allReviews.where((item) {
      if (_reviewFilter == 'correct') return item['is_correct'] == true;
      if (_reviewFilter == 'wrong') return item['is_correct'] != true;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width >= 600 ? 24 : 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Score Celebration Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0D9488), Color(0xFF059669)],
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
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'HASIL LATIHAN • KELAS $grade SD',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5),
                          ),
                        ),
                        if (stars > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '+$stars Bintang ⭐',
                              style: const TextStyle(
                                color: Color(0xFF92400E),
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 20,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${score.toStringAsFixed(score % 1 == 0 ? 0 : 1)}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$correct benar • $wrong perlu dipelajari (dari $answered soal)',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rumus nilai pengerjaan: $formula • Durasi: ${_formatDuration(result['duration_seconds'] as int?)}',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12.2),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.96),
                        fontSize: _isLower ? 15.5 : 14,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _accentColor,
                          ),
                          onPressed: () {
                            setState(() => _viewingResult = null);
                            _loadOverview();
                          },
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: const Text('Latihan Lagi', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                          ),
                          onPressed: () => context.go('/child/${widget.childId}/asah-kemampuanku'),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Ke Asah Kemampuanku'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Subject & difficulty breakdown
              if (subjBreakdown.isNotEmpty || diffBreakdown.isNotEmpty)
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
                      const Text(
                        'Ringkasan per Mata Pelajaran',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: MajorFitColors.navy),
                      ),
                      const SizedBox(height: 10),
                      ...subjBreakdown.map((sb) {
                        final pct = (sb['percentage'] as num?)?.toDouble() ?? 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      sb['subject']?.toString() ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    ),
                                  ),
                                  Text(
                                    '${asInt(sb['correct'])}/${asInt(sb['answered'])} (${pct.round()}%)',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: MajorFitColors.textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: (pct / 100).clamp(0.0, 1.0),
                                  minHeight: 8,
                                  backgroundColor: MajorFitColors.surfaceAlt,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    pct >= 80 ? MajorFitColors.success : (pct >= 65 ? _accentColor : MajorFitColors.warning),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      if (diffBreakdown.isNotEmpty) ...[
                        const Divider(height: 20),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: diffBreakdown.map((db) {
                            final d = db['difficulty']?.toString() ?? '';
                            return StatusBadge(
                              label: '$d: ${asInt(db['correct'])}/${asInt(db['answered'])} (${((db['percentage'] as num?) ?? 0).round()}%)',
                              color: _difficultyColor(d),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 18),

              // Pembahasan Section
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const Text(
                    'Pembahasan Soal',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text('Semua (${allReviews.length})'),
                        selected: _reviewFilter == 'all',
                        onSelected: (_) => setState(() => _reviewFilter = 'all'),
                      ),
                      ChoiceChip(
                        label: Text('Benar ($correct)'),
                        selected: _reviewFilter == 'correct',
                        onSelected: (_) => setState(() => _reviewFilter = 'correct'),
                      ),
                      ChoiceChip(
                        label: Text('Pelajari Lagi ($wrong)'),
                        selected: _reviewFilter == 'wrong',
                        onSelected: (_) => setState(() => _reviewFilter = 'wrong'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ...filteredReviews.map((item) {
                final isCorrect = item['is_correct'] == true;
                final order = asInt(item['order']);
                final selected = item['selected_option']?.toString() ?? '-';
                final selectedText = item['selected_option_text']?.toString() ?? '';
                final correctOpt = item['correct_option']?.toString() ?? '-';
                final correctText = item['correct_option_text']?.toString() ?? '';
                final explanation = item['explanation']?.toString() ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isCorrect ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isCorrect)
                            StatusBadge.success('No. $order • Benar')
                          else
                            StatusBadge.warning('No. $order • Pelajari Lagi'),
                          StatusBadge.info(item['subject']?.toString() ?? ''),
                          StatusBadge.neutral(item['topic']?.toString() ?? ''),
                          StatusBadge(
                            label: item['difficulty']?.toString() ?? '',
                            color: _difficultyColor(item['difficulty']?.toString() ?? ''),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['question_text']?.toString() ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: MajorFitColors.navy, height: 1.45),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Jawabanmu: $selected. $selectedText',
                        style: TextStyle(
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                          color: isCorrect ? const Color(0xFF047857) : const Color(0xFFB45309),
                        ),
                      ),
                      if (!isCorrect) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Jawaban tepat: $correctOpt. $correctText',
                          style: const TextStyle(
                            fontSize: 13.2,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pembahasan:',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.2, color: MajorFitColors.navy),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              explanation,
                              style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary, height: 1.45),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
