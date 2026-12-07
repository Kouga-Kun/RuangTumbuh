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

class ChildPersonalityPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildPersonalityPage({super.key, required this.childId});

  @override
  ConsumerState<ChildPersonalityPage> createState() => _ChildPersonalityPageState();
}

class _ChildPersonalityPageState extends ConsumerState<ChildPersonalityPage> {
  static const Color _accentColor = Color(0xFF7C3AED);

  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _activeSession;
  Map<int, int> _selectedOptions = {};
  int _questionIdx = 0;
  Map<String, dynamic>? _viewingResult;

  bool _loading = true;
  bool _loadingQuestion = false;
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
  void didUpdateWidget(covariant ChildPersonalityPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      SpeechHelper.stop();
      _overview = null;
      _activeSession = null;
      _viewingResult = null;
      _selectedOptions = {};
      _questionIdx = 0;
      _loadingQuestion = false;
      _loadOverview();
    }
  }

  @override
  void dispose() {
    SpeechHelper.stop();
    super.dispose();
  }

  String get _gradeBand {
    final fromSession = _activeSession?['grade_band_snapshot']?.toString();
    if (fromSession != null && fromSession.isNotEmpty) return fromSession;
    final fromOverview = (_overview?['child'] as Map?)?['grade_band']?.toString();
    if (fromOverview != null && fromOverview.isNotEmpty) return fromOverview;
    final userChild = ref.read(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    return userChild?.gradeBand ?? '3-4';
  }

  bool get _isLower => _gradeBand == '1-2';
  bool get _isUpper => _gradeBand == '5-6';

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
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/personality/overview');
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

  Future<void> _startSession({bool forceNew = false}) async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _loadingQuestion = true;
      _error = null;
      _viewingResult = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/personality/sessions',
        data: {'force_new': forceNew},
      );
      final session = res['data'] as Map<String, dynamic>;
      final saved = <int, int>{};
      for (final a in (session['answers'] as List?)?.whereType<Map<String, dynamic>>() ?? const <Map<String, dynamic>>[]) {
        saved[asInt(a['question_id'])] = asInt(a['option_id']);
      }
      final questions = (session['questions'] as List?) ?? [];
      final savedIdx = asInt(session['current_question_index'], 0).clamp(0, questions.isEmpty ? 0 : questions.length - 1);

      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _activeSession = session;
        _selectedOptions = saved;
        _questionIdx = savedIdx;
        _loading = false;
        _loadingQuestion = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _loadingQuestion = false;
      });
    }
  }

  Future<void> _selectOption(int questionId, int optionId) async {
    final sessionId = _activeSession?['id'];
    if (sessionId == null || _submitting || _savingAnswer) return;
    final previous = _selectedOptions[questionId];
    setState(() {
      _selectedOptions[questionId] = optionId;
      _savingAnswer = true;
    });
    try {
      await ref.read(apiClientProvider).put(
        '/children/${widget.childId}/personality/sessions/$sessionId/answers',
        data: {
          'current_question_index': _questionIdx,
          'answers': [
            {'question_id': questionId, 'option_id': optionId},
          ],
        },
      );
    } catch (e) {
      if (!mounted) return;
      if (_activeSession?['id'] == sessionId && _selectedOptions[questionId] == optionId) {
        setState(() {
          if (previous == null) {
            _selectedOptions.remove(questionId);
          } else {
            _selectedOptions[questionId] = previous;
          }
        });
      }
      showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingAnswer = false);
    }
  }

  Future<void> _submitSession() async {
    final session = _activeSession;
    if (session == null || _submitting) return;
    final questions = (session['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (_selectedOptions.length < questions.length) {
      final remaining = questions.length - _selectedOptions.length;
      showAppSnack(context, 'Masih ada $remaining cerita yang belum dipilih ya! Yuk lengkapi dulu.', isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/personality/sessions/${session['id']}/submit',
      );
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>?;
      final result = data?['result'] as Map<String, dynamic>?;
      SpeechHelper.stop();
      setState(() {
        _activeSession = null;
        _viewingResult = result;
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Color _parseHex(String? hex) {
    if (hex == null || hex.isEmpty) return _accentColor;
    final cleaned = hex.replaceFirst('#', '');
    final val = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return val != null ? Color(val) : _accentColor;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _loadingQuestion) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan cerita Kenali Kepribadianku...',
        padding: const EdgeInsets.all(22),
        scrollable: true,
        skeleton: SkeletonQuestion(
          optionCount: 4,
          showStoryBanner: true,
          isLowerGrade: _isLower,
          tintColor: _accentColor,
        ),
      );
    }
    if (_loading && _overview == null) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan cerita Kenali Kepribadianku...',
        padding: const EdgeInsets.all(22),
        skeleton: ChildExplorationOverviewSkeleton(
          tintColor: _accentColor,
          cardCount: 2,
          isLowerGrade: _isLower,
        ),
      );
    }
    if (_error != null && _overview == null) {
      return ErrorStateView(message: _error!, onRetry: _loadOverview);
    }
    if (_error != null && _activeSession == null && _viewingResult == null) {
      return ErrorStateView(message: _error!, onRetry: _loadOverview);
    }
    if (_viewingResult != null) {
      return _buildKidResultView(_viewingResult!);
    }
    if (_activeSession != null) {
      return _buildQuestionPlayer(_activeSession!);
    }
    return _buildIntroView();
  }

  Widget _buildIntroView() {
    final child = _overview?['child'] as Map<String, dynamic>?;
    final nickname = child?['nickname']?.toString() ?? 'Teman Hebat';
    final inProgress = _overview?['in_progress_session'] as Map<String, dynamic>?;
    final latestResult = _overview?['latest_result'] as Map<String, dynamic>?;
    final totalQuestions = asInt(_overview?['questions_per_session'], 12);
    final completedCount = asInt(_overview?['completed_sessions_count'], 0);

    final heroGreeting = _isLower
        ? 'Hai $nickname! Yuk Kenali Kebiasaanmu! 🌈'
        : (_isUpper
            ? 'Kenali Kepribadianku & Kebiasaanmu ✨'
            : 'Kenali Kepribadianku 🌟');

    final introDesc = _isLower
        ? 'Pilih jawaban yang paling bikin kamu nyaman saat bermain dan belajar. Tidak ada jawaban benar atau salah!'
        : (_isUpper
            ? 'Jawab 12 skenario singkat tentang caramu berinteraksi, menghadapi hal baru, bekerja sama, dan menyampaikan perasaan. Tidak ada jawaban benar atau salah — pilih yang paling menggambarkan dirimu saat ini.'
            : 'Ikuti 12 cerita pendek seru tentang kegiatan sehari-hari! Tidak ada nilai benar atau salah — cukup pilih yang paling terasa nyaman untukmu.');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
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
          Container(
            padding: EdgeInsets.all(_isLower ? 24 : 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _accentColor.withValues(alpha: 0.3), width: 1.6),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusBadge(label: 'Bagian dari Kenali Diriku', color: _accentColor, icon: Icons.favorite_rounded),
                        StatusBadge.info(gradeBandLabel(_gradeBand)),
                      ],
                    ),
                    if (_audioEnabled)
                      AudioNarrationButton(
                        text: '$heroGreeting $introDesc',
                        label: 'Dengarkan Petunjuk',
                        large: _isLower,
                        color: _accentColor,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  heroGreeting,
                  style: TextStyle(
                    fontSize: _isLower ? 25 : 22,
                    fontWeight: FontWeight.w900,
                    color: MajorFitColors.navy,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  introDesc,
                  style: TextStyle(
                    fontSize: _isLower ? 15.5 : 14,
                    color: MajorFitColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusBadge.info('$totalQuestions Pertanyaan Ringan', icon: Icons.quiz_outlined),
                    StatusBadge.success('Tidak Ada Benar / Salah', icon: Icons.check_circle_outline_rounded),
                    const StatusBadge(label: '6 Topik Kebiasaan', color: MajorFitColors.teal, icon: Icons.auto_awesome_rounded),
                    if (completedCount > 0)
                      StatusBadge.neutral('Sudah dicoba $completedCount kali'),
                  ],
                ),
                const SizedBox(height: 18),
                if (inProgress != null) ...[
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: MajorFitColors.amberSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MajorFitColors.amberBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bookmark_added_outlined, color: MajorFitColors.accentDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kamu punya cerita yang belum selesai (${asInt(inProgress['answered_count'])} dari ${asInt(inProgress['total_questions'], totalQuestions)} terjawab). Yuk lanjutkan!',
                            style: TextStyle(fontSize: _isLower ? 14.5 : 13, fontWeight: FontWeight.w600, color: MajorFitColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _accentColor,
                        padding: EdgeInsets.symmetric(
                          horizontal: _isLower ? 24 : 20,
                          vertical: _isLower ? 16 : 13,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => _startSession(forceNew: false),
                      icon: Icon(inProgress != null ? Icons.play_arrow_rounded : Icons.auto_awesome_rounded),
                      label: Text(
                        inProgress != null
                            ? 'Lanjutkan Eksplorasi'
                            : (latestResult != null ? 'Coba Eksplorasi Lagi' : 'Mulai Kenali Kepribadianku'),
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: _isLower ? 16 : 14),
                      ),
                    ),
                    if (inProgress != null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: _isLower ? 16 : 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => _startSession(forceNew: true),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Mulai Baru dari Awal'),
                      ),
                    if (latestResult != null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: _isLower ? 16 : 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => setState(() => _viewingResult = latestResult),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Lihat Hasil Terakhirku'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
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
                  '6 Hal Seru yang Akan Kamu Ceritakan:',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: _isLower ? 16 : 14.5, color: MajorFitColors.navy),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    StatusBadge(label: 'Cara Bermain & Berteman', color: Color(0xFF2563EB), icon: Icons.diversity_3_rounded),
                    StatusBadge(label: 'Saat Bertemu Hal Baru', color: Color(0xFF0D9488), icon: Icons.explore_rounded),
                    StatusBadge(label: 'Kegiatan yang Bikin Nyaman', color: Color(0xFF9333EA), icon: Icons.palette_rounded),
                    StatusBadge(label: 'Belajar Mandiri & Bersama', color: Color(0xFFD97706), icon: Icons.handyman_rounded),
                    StatusBadge(label: 'Saat Menemui Tantangan', color: Color(0xFFEA580C), icon: Icons.extension_rounded),
                    StatusBadge(label: 'Cara Menyampaikan Perasaan', color: Color(0xFF059669), icon: Icons.favorite_rounded),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionPlayer(Map<String, dynamic> session) {
    final questions = (session['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (questions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.quiz_outlined,
        title: 'Pertanyaan Belum Tersedia',
        description: 'Bank pertanyaan untuk jenjang kelas ini sedang disiapkan.',
      );
    }

    final q = questions[_questionIdx];
    final qId = asInt(q['id']);
    final options = (q['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final selectedOptId = _selectedOptions[qId];
    final dimColor = _parseHex(q['dimension_color']?.toString());
    final dimLabel = q['dimension_kid_label']?.toString() ?? 'Kenali Diriku';
    final story = q['context_story']?.toString() ?? '';
    final prompt = q['prompt_text']?.toString() ?? '';
    final audioText = (q['audio_transcript']?.toString().isNotEmpty == true)
        ? q['audio_transcript'].toString()
        : (story.isNotEmpty ? '$story $prompt' : prompt);
    final isLast = _questionIdx == questions.length - 1;
    final progress = questions.isEmpty ? 0.0 : (_selectedOptions.length / questions.length).clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      SpeechHelper.stop();
                      setState(() => _activeSession = null);
                      _loadOverview();
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Simpan & Kembali'),
                  ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: '${_selectedOptions.length}/${questions.length} terjawab',
                        color: MajorFitColors.teal,
                      ),
                      Text(
                        'Pertanyaan ${_questionIdx + 1} dari ${questions.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: _isLower ? 15.5 : 13.5,
                          color: dimColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: _isLower ? 12 : 9,
                  backgroundColor: dimColor.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(dimColor),
                ),
              ),
              const SizedBox(height: 16),

              // Kartu Pertanyaan
              Container(
                padding: EdgeInsets.all(_isLower ? 24 : 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: dimColor.withValues(alpha: 0.35), width: 1.6),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        StatusBadge(
                          label: dimLabel,
                          color: dimColor,
                          icon: illustrationIcon(q['illustration_key']?.toString()),
                        ),
                        if (_audioEnabled)
                          AudioNarrationButton(
                            text: audioText,
                            label: 'Bacakan',
                            large: _isLower,
                            color: dimColor,
                          ),
                      ],
                    ),
                    if (story.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: dimColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          story,
                          style: TextStyle(
                            fontSize: _isLower ? 15.5 : 14,
                            height: 1.45,
                            color: MajorFitColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      prompt,
                      style: TextStyle(
                        fontSize: _isLower ? 21 : (_isUpper ? 18 : 19),
                        fontWeight: FontWeight.w800,
                        color: MajorFitColors.navy,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tidak ada jawaban benar atau salah — pilih yang paling terasa cocok denganmu.',
                      style: TextStyle(fontSize: _isLower ? 13.5 : 12.2, color: MajorFitColors.textMuted),
                    ),
                    const SizedBox(height: 16),

                    // Tombol Pilihan Besar & Ramah Anak
                    ...options.map((opt) {
                      final optId = asInt(opt['id']);
                      final isSelected = selectedOptId == optId;
                      final label = opt['option_label']?.toString() ?? '';
                      final text = opt['option_text']?.toString() ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: Material(
                          color: isSelected ? dimColor.withValues(alpha: 0.12) : MajorFitColors.background,
                          borderRadius: BorderRadius.circular(_isLower ? 18 : 14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(_isLower ? 18 : 14),
                            onTap: _savingAnswer ? null : () => _selectOption(qId, optId),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: EdgeInsets.symmetric(
                                horizontal: _isLower ? 18 : 15,
                                vertical: _isLower ? 18 : 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(_isLower ? 18 : 14),
                                border: Border.all(
                                  color: isSelected ? dimColor : MajorFitColors.border,
                                  width: isSelected ? 2.2 : 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: _isLower ? 38 : 32,
                                    height: _isLower ? 38 : 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected ? dimColor : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: isSelected ? dimColor : MajorFitColors.borderStrong),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: _isLower ? 16 : 13.5,
                                        color: isSelected ? Colors.white : MajorFitColors.navy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Text(
                                      text,
                                      style: TextStyle(
                                        fontSize: _isLower ? 16.5 : 14.5,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                        color: MajorFitColors.textPrimary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(Icons.check_circle_rounded, color: dimColor, size: _isLower ? 26 : 22),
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

              // Navigasi Sebelumnya / Berikutnya / Selesai
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: _isLower ? 14 : 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _questionIdx > 0
                        ? () {
                            SpeechHelper.stop();
                            setState(() => _questionIdx--);
                          }
                        : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Sebelumnya'),
                  ),
                  if (!isLast)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: dimColor,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: _isLower ? 14 : 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        SpeechHelper.stop();
                        setState(() => _questionIdx++);
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Selanjutnya', style: TextStyle(fontWeight: FontWeight.w800)),
                    )
                  else
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: MajorFitColors.success,
                        padding: EdgeInsets.symmetric(horizontal: 22, vertical: _isLower ? 14 : 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _submitting ? null : _submitSession,
                      icon: const Icon(Icons.celebration_rounded, size: 18),
                      label: Text(
                        _submitting ? 'Menyimpan...' : 'Selesai & Lihat Ceritaku!',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tampilan hasil ramah anak: TANPA label introvert/ekstrovert/ambivert/omnivert, TANPA persen, TANPA peringkat.
  Widget _buildKidResultView(Map<String, dynamic> result) {
    final title = result['title']?.toString() ?? 'Yuk, Kenali Kebiasaan dan Dirimu!';
    final summary = result['summary']?.toString() ?? '';
    final highlights = (result['comfort_highlights'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final newSitNote = result['new_situation_note']?.toString() ?? '';
    final suggestions = (result['activity_suggestions'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final kidNote = result['kid_note']?.toString() ??
        'Setiap anak itu unik! Kebiasaan dan hal yang membuatmu nyaman bisa terus berkembang seiring waktu.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Container(
            padding: EdgeInsets.all(_isLower ? 26 : 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _accentColor.withValues(alpha: 0.35), width: 1.8),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: MajorFitColors.violetSurfaceEnd,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, color: _accentColor, size: 32),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: _isLower ? 23 : 20,
                              fontWeight: FontWeight.w900,
                              color: MajorFitColors.navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const StatusBadge(label: 'Refleksi Kebiasaan Selesai', color: MajorFitColors.success, icon: Icons.check_circle_rounded),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_audioEnabled) ...[
                  AudioNarrationButton(
                    text: '$title. $summary $newSitNote $kidNote',
                    label: 'Dengarkan Ceritaku',
                    large: _isLower,
                    color: _accentColor,
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MajorFitColors.violetSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MajorFitColors.violetBorder),
                  ),
                  child: Text(
                    summary,
                    style: TextStyle(fontSize: _isLower ? 16 : 14.5, height: 1.55, color: MajorFitColors.textPrimary),
                  ),
                ),
                if (highlights.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Hal yang Membuatmu Nyaman Hari Ini:',
                    style: TextStyle(fontSize: _isLower ? 17 : 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                  ),
                  const SizedBox(height: 10),
                  ...highlights.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.stars_rounded, size: 20, color: MajorFitColors.accentDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(h, style: TextStyle(fontSize: _isLower ? 15.5 : 14, height: 1.45)),
                            ),
                          ],
                        ),
                      )),
                ],
                if (newSitNote.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MajorFitColors.tealSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MajorFitColors.tealBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.explore_rounded, color: MajorFitColors.teal, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Saat Bertemu Kegiatan Baru:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: MajorFitColors.tealDeep)),
                              const SizedBox(height: 3),
                              Text(newSitNote, style: TextStyle(fontSize: _isLower ? 15 : 13.8, height: 1.45)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Ide Seru untuk Mengenal Dirimu Lebih Jauh:',
                    style: TextStyle(fontSize: _isLower ? 17 : 15.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                  ),
                  const SizedBox(height: 10),
                  ...suggestions.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb_rounded, size: 19, color: _accentColor),
                            const SizedBox(width: 10),
                            Expanded(child: Text(s, style: TextStyle(fontSize: _isLower ? 15 : 13.8, height: 1.45))),
                          ],
                        ),
                      )),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MajorFitColors.blueSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    kidNote,
                    style: const TextStyle(fontSize: 12.8, fontStyle: FontStyle.italic, color: MajorFitColors.blueDeep, height: 1.45),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _accentColor),
                      onPressed: () => context.go('/child/${widget.childId}/kenali-diriku'),
                      icon: const Icon(Icons.favorite_rounded, size: 18),
                      label: const Text('Kembali ke Kenali Diriku'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _startSession(forceNew: true),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Cerita Lagi Lain Kali / Ulangi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
