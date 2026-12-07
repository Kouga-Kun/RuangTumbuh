import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/speech_helper.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../widgets/child_helpers.dart';

class ChildActivityPage extends ConsumerStatefulWidget {
  final int childId;
  final String moduleType; // 'interest_exploration' or 'ability_challenge'

  const ChildActivityPage({
    super.key,
    required this.childId,
    required this.moduleType,
  });

  @override
  ConsumerState<ChildActivityPage> createState() => _ChildActivityPageState();
}

class _ChildActivityPageState extends ConsumerState<ChildActivityPage> {
  List<Map<String, dynamic>> _activities = [];
  Map<String, dynamic>? _activeAttempt;
  Map<int, int> _selectedOptions = {};
  int _questionIdx = 0;
  bool _showHint = false;
  Map<String, dynamic>? _completedOutcome;

  bool _loading = true;
  bool _loadingQuestion = false;
  bool _hasLoadedList = false;
  bool _savingAnswer = false;
  bool _submitting = false;
  String? _error;
  int _requestSeq = 0;

  bool get _isInterest => widget.moduleType == 'interest_exploration';
  Color get _moduleColor => _isInterest ? const Color(0xFF9333EA) : const Color(0xFF0D9488);

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void didUpdateWidget(covariant ChildActivityPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId || oldWidget.moduleType != widget.moduleType) {
      _activeAttempt = null;
      _completedOutcome = null;
      _activities = [];
      _hasLoadedList = false;
      _loadingQuestion = false;
      _loadActivities(clearExisting: true);
    }
  }

  @override
  void dispose() {
    SpeechHelper.stop();
    super.dispose();
  }

  Future<void> _loadActivities({bool clearExisting = false}) async {
    final seq = ++_requestSeq;
    setState(() {
      if (clearExisting) {
        _activities = [];
        _hasLoadedList = false;
      }
      _loading = true;
      _loadingQuestion = false;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/children/${widget.childId}/activities',
        queryParameters: {'module_type': widget.moduleType},
      );
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _activities = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _hasLoadedList = true;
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

  Future<void> _startActivity(int activityId, {bool forceNew = false}) async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _loadingQuestion = true;
      _error = null;
      _completedOutcome = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/activities/$activityId/attempts',
        data: {'force_new': forceNew},
      );
      final attempt = res['data'] as Map<String, dynamic>;
      final savedAnswers = <int, int>{};
      for (final a in (attempt['answers'] as List?)?.whereType<Map<String, dynamic>>() ?? const <Map<String, dynamic>>[]) {
        savedAnswers[asInt(a['question_id'])] = asInt(a['option_id']);
      }
      final questions = (attempt['questions'] as List?) ?? [];
      final savedIdx = asInt(attempt['current_question_index'], 0).clamp(0, questions.isEmpty ? 0 : questions.length - 1);

      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _activeAttempt = attempt;
        _selectedOptions = savedAnswers;
        _questionIdx = savedIdx;
        _showHint = false;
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
    final attemptId = _activeAttempt?['id'];
    if (attemptId == null || _submitting || _savingAnswer) return;
    final previousOption = _selectedOptions[questionId];
    setState(() {
      _selectedOptions[questionId] = optionId;
      _savingAnswer = true;
    });
    try {
      await ref.read(apiClientProvider).put(
        '/children/${widget.childId}/attempts/$attemptId/answers',
        data: {
          'current_question_index': _questionIdx,
          'answers': [
            {'question_id': questionId, 'option_id': optionId},
          ],
        },
      );
    } catch (e) {
      if (!mounted) return;
      // Roll back optimistic selection if backend save failed (never show false success)
      if (_activeAttempt?['id'] == attemptId && _selectedOptions[questionId] == optionId) {
        setState(() {
          if (previousOption == null) {
            _selectedOptions.remove(questionId);
          } else {
            _selectedOptions[questionId] = previousOption;
          }
        });
      }
      showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingAnswer = false);
    }
  }

  Future<void> _submitAttempt() async {
    if (_activeAttempt == null || _submitting) return;
    final questions = (_activeAttempt!['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (_selectedOptions.length < questions.length) {
      showAppSnack(context, 'Yuk jawab semua pertanyaan dulu ya!', isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        '/children/${widget.childId}/attempts/${_activeAttempt!['id']}/submit',
      );
      await ref.read(authProvider.notifier).refreshUser();
      if (!mounted) return;
      setState(() {
        _completedOutcome = res['data'] as Map<String, dynamic>?;
        _activeAttempt = null;
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(authProvider).user?.children.where((c) => c.id == widget.childId).firstOrNull;
    final isLower = child?.isLowerGrade ?? false;
    if (_loading && _loadingQuestion) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan pertanyaan misi...',
        padding: const EdgeInsets.all(22),
        scrollable: true,
        skeleton: SkeletonQuestion(
          optionCount: 4,
          isLowerGrade: isLower,
          tintColor: _moduleColor,
        ),
      );
    }
    if (_loading && !_hasLoadedList) {
      return DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Menyiapkan misi seru untukmu...',
        padding: const EdgeInsets.all(22),
        skeleton: ChildExplorationOverviewSkeleton(
          tintColor: _moduleColor,
          isLowerGrade: isLower,
        ),
      );
    }
    if (_error != null && !_hasLoadedList && _activeAttempt == null) {
      return ErrorStateView(message: _error!, onRetry: () => _loadActivities(clearExisting: true));
    }
    if (_error != null && _activeAttempt == null && _completedOutcome == null) {
      return ErrorStateView(message: _error!, onRetry: () => _loadActivities());
    }
    if (_completedOutcome != null) return _buildCelebrationView(_completedOutcome!);
    if (_activeAttempt != null) return _buildQuestionPlayer(_activeAttempt!);

    return _buildActivityList();
  }

  Widget _buildActivityList() {
    final user = ref.watch(authProvider).user;
    final child = user?.children.where((c) => c.id == widget.childId).firstOrNull;
    final isLower = child?.isLowerGrade ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _moduleColor.withValues(alpha: 0.3), width: 1.6),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isInterest ? 'Kenali Diriku 💜' : 'Asah Kemampuanku 🧩',
                        style: TextStyle(fontSize: isLower ? 26 : 22, fontWeight: FontWeight.w900, color: _moduleColor),
                      ),
                      const SizedBox(height: 6),
                      StatusBadge(
                        label: gradeBandLabel(child?.gradeBand),
                        color: _moduleColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isInterest
                            ? 'Tidak ada jawaban benar atau salah! Pilih hal yang paling membuatmu senang dan bersemangat.'
                            : 'Ayo pecahkan teka-teki seru sesuai kelasmu! Kamu akan mendapat bintang atas setiap usahamu.',
                        style: TextStyle(fontSize: isLower ? 15.5 : 14, color: MajorFitColors.textSecondary, height: 1.45),
                      ),
                    ],
                  ),
                ),
                if (child?.audioEnabled != false)
                  AudioNarrationButton(
                    text: _isInterest
                        ? 'Selamat datang di Kenali Diriku! Tidak ada jawaban salah, pilih saja kegiatan yang paling kamu sukai!'
                        : 'Selamat datang di Asah Kemampuanku! Ayo mainkan teka-teki seru dan kumpulkan banyak bintang!',
                    label: 'Dengarkan Petunjuk',
                    large: isLower,
                    color: _moduleColor,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_isInterest) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: EdgeInsets.all(isLower ? 22 : 18),
              decoration: BoxDecoration(
                color: MajorFitColors.blueSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: MajorFitColors.blueBorder, width: 1.6),
                boxShadow: MajorFitTheme.subtleShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(isLower ? 15 : 12),
                        decoration: BoxDecoration(
                          color: MajorFitColors.blueSurfaceEnd,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.explore_rounded, color: MajorFitColors.blue, size: isLower ? 32 : 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Kenali Minatku ✨',
                                  style: TextStyle(fontSize: isLower ? 20 : 17.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                                ),
                                StatusBadge(label: '11 Bidang • Kelas ${child?.gradeBand ?? ''}', color: MajorFitColors.blue),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isLower
                                  ? 'Yuk cerita kegiatan apa yang seru untuk kamu coba! Hanya 11 pertanyaan ringan setiap sesi, tanpa jawaban salah.'
                                  : 'Eksplorasi 11 bidang kegiatan (6 RIASEC + 5 konteks tambahan) secara bertahap: 4 sesi × 11 pertanyaan tanpa pengulangan.',
                              style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary, height: 1.45),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge.info('11 Pertanyaan / Sesi'),
                                StatusBadge.success('4 Sesi = 44 Soal'),
                                StatusBadge.neutral('Tanpa Benar / Salah'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MajorFitColors.blue,
                      padding: EdgeInsets.symmetric(horizontal: isLower ? 22 : 18, vertical: isLower ? 14 : 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => context.go('/child/${widget.childId}/kenali-diriku/minatku'),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      'Buka Kenali Minatku',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: isLower ? 15.5 : 14),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: EdgeInsets.all(isLower ? 22 : 18),
              decoration: BoxDecoration(
                color: MajorFitColors.violetSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: MajorFitColors.violetBorder, width: 1.6),
                boxShadow: MajorFitTheme.subtleShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(isLower ? 15 : 12),
                        decoration: BoxDecoration(
                          color: MajorFitColors.violetSurfaceEnd,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.auto_awesome_rounded, color: MajorFitColors.violet, size: isLower ? 32 : 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Kenali Kepribadianku 🌟',
                                  style: TextStyle(fontSize: isLower ? 20 : 17.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                                ),
                                const StatusBadge(label: 'Eksplorasi Kebiasaan', color: MajorFitColors.violet),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isLower
                                  ? 'Ceritakan cara bermain, berteman, dan hal-hal yang membuatmu nyaman! Tidak ada jawaban benar atau salah.'
                                  : 'Kenali kebiasaanmu saat berinteraksi, menghadapi hal baru, bekerja sama, dan menyampaikan perasaan melalui 12 skenario ringan.',
                              style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary, height: 1.45),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge.info('12 Pertanyaan'),
                                StatusBadge.success('Tanpa Benar / Salah'),
                                StatusBadge.neutral('6 Dimensi Kebiasaan'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MajorFitColors.violet,
                      padding: EdgeInsets.symmetric(horizontal: isLower ? 22 : 18, vertical: isLower ? 14 : 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => context.go('/child/${widget.childId}/kenali-diriku/kepribadian'),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      'Buka Kenali Kepribadianku',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: isLower ? 15.5 : 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!_isInterest) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: EdgeInsets.all(isLower ? 22 : 18),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF99F6E4), width: 1.6),
                boxShadow: MajorFitTheme.subtleShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(isLower ? 15 : 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(Icons.library_books_rounded, color: _moduleColor, size: isLower ? 32 : 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Latihan Bank Soal Kelas ${child?.gradeLevel ?? ''} SD',
                                  style: TextStyle(fontSize: isLower ? 20 : 17.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                                ),
                                StatusBadge(label: 'Khusus Kelas ${child?.gradeLevel ?? '-'}', color: _moduleColor),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isLower
                                  ? 'Kerjakan soal pilihan ganda acak khusus untuk kelasmu! Setelah selesai, ada nilai dan pembahasan seru.'
                                  : 'Latihan soal pilihan ganda teracak dari 6 mata pelajaran sesuai kelasmu (anti-ulang, dinilai server, lengkap dengan pembahasan setelah selesai).',
                              style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary, height: 1.45),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge.info('5 / 10 / 15 / 20 Soal'),
                                StatusBadge.success('Acak & Anti-Ulang'),
                                StatusBadge.neutral('6 Mata Pelajaran'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _moduleColor,
                      padding: EdgeInsets.symmetric(horizontal: isLower ? 22 : 18, vertical: isLower ? 14 : 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => context.go('/child/${widget.childId}/asah-kemampuanku/bank-soal'),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      'Buka Latihan Bank Soal',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: isLower ? 15.5 : 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_activities.isEmpty)
            const EmptyStateView(
              icon: Icons.toys_rounded,
              title: 'Belum Ada Aktivitas Tersedia',
              description: 'Aktivitas untuk jenjang kelas ini sedang disiapkan.',
            )
          else
            ..._activities.map((a) {
              final inProg = a['in_progress_attempt'] as Map<String, dynamic>?;
              final latest = a['latest_result'] as Map<String, dynamic>?;
              final id = asInt(a['id']);
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: EdgeInsets.all(isLower ? 22 : 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _moduleColor.withValues(alpha: 0.28), width: 1.5),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.all(isLower ? 16 : 12),
                          decoration: BoxDecoration(
                            color: _moduleColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(illustrationIcon(a['illustration_key']?.toString()), color: _moduleColor, size: isLower ? 34 : 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a['kid_title']?.toString() ?? a['title']?.toString() ?? '',
                                style: TextStyle(fontSize: isLower ? 20 : 17.5, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                a['description']?.toString() ?? '',
                                style: TextStyle(fontSize: isLower ? 15 : 13.5, color: MajorFitColors.textSecondary, height: 1.4),
                              ),
                              if ((a['instructions']?.toString() ?? '').isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Cara main: ${a['instructions']}',
                                  style: TextStyle(fontSize: isLower ? 14 : 12.5, fontWeight: FontWeight.w600, color: _moduleColor),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  StatusBadge.info('${asInt(a['questions_count'])} Pertanyaan'),
                                  StatusBadge.neutral('~${asInt(a['estimated_minutes'], 5)} menit'),
                                  StatusBadge.warning('+${asInt(a['reward_stars'], 15)} Bintang', icon: Icons.star_rounded),
                                  if (latest != null) StatusBadge.success('Pernah Selesai'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _startActivity(id),
                          style: FilledButton.styleFrom(
                            backgroundColor: _moduleColor,
                            padding: EdgeInsets.symmetric(horizontal: isLower ? 24 : 18, vertical: isLower ? 15 : 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 22),
                          label: Text(
                            inProg != null
                                ? 'Lanjutkan (${asInt(inProg['answered_count'])}/${asInt(a['questions_count'])})'
                                : (latest != null ? 'Main Lagi!' : 'Mulai Petualangan!'),
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: isLower ? 16 : 14),
                          ),
                        ),
                        if (inProg != null)
                          OutlinedButton(
                            onPressed: () => _startActivity(id, forceNew: true),
                            child: const Text('Ulang dari Awal'),
                          ),
                        if ((a['audio_intro_text']?.toString() ?? '').isNotEmpty)
                          AudioNarrationButton(
                            text: a['audio_intro_text'].toString(),
                            label: 'Dengar Cerita',
                            large: isLower,
                            color: _moduleColor,
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildQuestionPlayer(Map<String, dynamic> attempt) {
    final questions = (attempt['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (questions.isEmpty) {
      return const EmptyStateView(icon: Icons.quiz_outlined, title: 'Soal Kosong', description: 'Aktivitas ini belum memiliki pertanyaan.');
    }
    final q = questions[_questionIdx];
    final qId = asInt(q['id']);
    final options = (q['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final isLower = attempt['grade_band']?.toString() == '1-2';
    final selectedOptId = _selectedOptions[qId];
    final isLast = _questionIdx == questions.length - 1;
    final audioScript = (q['audio_transcript']?.toString().isNotEmpty == true)
        ? q['audio_transcript'].toString()
        : (q['prompt_text']?.toString() ?? '');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Progress Bar
          Row(
            children: [
              TextButton.icon(
                onPressed: () {
                  SpeechHelper.stop();
                  setState(() => _activeAttempt = null);
                  _loadActivities();
                },
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Daftar Misi'),
              ),
              const Spacer(),
              Text(
                'Langkah ${_questionIdx + 1} dari ${questions.length}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: isLower ? 16 : 14, color: _moduleColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (_questionIdx + 1) / questions.length,
              minHeight: isLower ? 14 : 10,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(_moduleColor),
            ),
          ),
          const SizedBox(height: 18),

          // Question Card
          Container(
            padding: EdgeInsets.all(isLower ? 26 : 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _moduleColor.withValues(alpha: 0.3), width: 2),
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
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _moduleColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(illustrationIcon(q['illustration_key']?.toString()), color: _moduleColor, size: isLower ? 28 : 22),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Pertanyaan ${_questionIdx + 1}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: _moduleColor, fontSize: isLower ? 16 : 14),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AudioNarrationButton(
                          text: audioScript,
                          label: 'Bacakan Soal',
                          large: isLower,
                          color: _moduleColor,
                        ),
                        if ((q['hint_text']?.toString() ?? '').isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _showHint = !_showHint),
                            icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                            label: Text(_showHint ? 'Tutup Petunjuk' : 'Petunjuk'),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  q['prompt_text']?.toString() ?? '',
                  style: TextStyle(
                    fontSize: isLower ? 22 : 18.5,
                    fontWeight: FontWeight.w800,
                    color: MajorFitColors.textPrimary,
                    height: 1.45,
                  ),
                ),
                if (_showHint && (q['hint_text']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MajorFitColors.amberSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MajorFitColors.amberBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.tips_and_updates_rounded, color: MajorFitColors.amberPrimary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            q['hint_text'].toString(),
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: MajorFitColors.amberDeep),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Adaptive Option Tiles
                LayoutBuilder(
                  builder: (ctx, c) {
                    final useGrid = isLower && c.maxWidth >= 600 && options.length <= 4;
                    final tileW = useGrid ? (c.maxWidth - 14) / 2 : c.maxWidth;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: options.map((opt) {
                        final optId = asInt(opt['id']);
                        final selected = selectedOptId == optId;
                        return SizedBox(
                          width: tileW,
                          child: Material(
                            color: selected ? _moduleColor.withValues(alpha: 0.14) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _selectOption(qId, optId),
                              child: Container(
                                padding: EdgeInsets.all(isLower ? 20 : 15),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected ? _moduleColor : MajorFitColors.borderStrong,
                                    width: selected ? 2.5 : 1.3,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: isLower ? 44 : 36,
                                      height: isLower ? 44 : 36,
                                      decoration: BoxDecoration(
                                        color: selected ? _moduleColor : Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: _moduleColor.withValues(alpha: 0.4)),
                                      ),
                                      alignment: Alignment.center,
                                      child: opt['illustration_key'] != null
                                          ? Icon(
                                              illustrationIcon(opt['illustration_key']?.toString()),
                                              color: selected ? Colors.white : _moduleColor,
                                              size: isLower ? 24 : 20,
                                            )
                                          : Text(
                                              opt['option_label']?.toString() ?? '',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: isLower ? 17 : 14,
                                                color: selected ? Colors.white : _moduleColor,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        opt['option_text']?.toString() ?? '',
                                        style: TextStyle(
                                          fontSize: isLower ? 17 : 15,
                                          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                          color: MajorFitColors.textPrimary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                    if (isLower)
                                      IconButton(
                                        tooltip: 'Dengarkan pilihan',
                                        onPressed: () => SpeechHelper.speak(opt['option_text']?.toString() ?? ''),
                                        icon: Icon(Icons.volume_up_rounded, color: _moduleColor, size: 22),
                                      ),
                                    if (selected)
                                      Icon(Icons.check_circle_rounded, color: _moduleColor, size: isLower ? 28 : 22),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 22),

                // Navigation Footer
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _questionIdx > 0
                          ? () {
                              SpeechHelper.stop();
                              setState(() {
                                _questionIdx--;
                                _showHint = false;
                              });
                            }
                          : null,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: isLower ? 20 : 16, vertical: isLower ? 14 : 11),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text('Sebelumnya', style: TextStyle(fontSize: isLower ? 15 : 13.5, fontWeight: FontWeight.w700)),
                    ),
                    if (!isLast)
                      FilledButton.icon(
                        onPressed: selectedOptId != null
                            ? () {
                                SpeechHelper.stop();
                                setState(() {
                                  _questionIdx++;
                                  _showHint = false;
                                });
                              }
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: _moduleColor,
                          padding: EdgeInsets.symmetric(horizontal: isLower ? 26 : 20, vertical: isLower ? 15 : 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: Text('Lanjut', style: TextStyle(fontSize: isLower ? 16 : 14, fontWeight: FontWeight.w800)),
                      )
                    else
                      FilledButton.icon(
                        onPressed: (_submitting || _savingAnswer || _selectedOptions.length < questions.length) ? null : _submitAttempt,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          padding: EdgeInsets.symmetric(horizontal: isLower ? 26 : 20, vertical: isLower ? 15 : 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: _submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.stars_rounded),
                        label: Text(
                          _submitting ? 'Menghitung Bintang...' : 'Selesai & Ambil Bintang!',
                          style: TextStyle(fontSize: isLower ? 16 : 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCelebrationView(Map<String, dynamic> outcome) {
    final result = outcome['result'] as Map<String, dynamic>? ?? {};
    final newBadges = (outcome['new_achievements'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final starsEarned = asInt(result['stars_earned'], 15);
    final feedback = result['kid_feedback']?.toString() ?? 'Hebat sekali! Kamu berhasil menyelesaikan misi ini!';
    final dominant = (result['dominant_categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(color: Color(0xFFFEF3C7), shape: BoxShape.circle),
                  child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFD97706), size: 54),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Hore! Misi Selesai! 🎉',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: MajorFitColors.navy),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '+$starsEarned Bintang Baru! ⭐ (Total: ${asInt(outcome['child_total_stars'])})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF92400E)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  feedback,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, height: 1.55, color: MajorFitColors.textPrimary),
                ),
                const SizedBox(height: 14),
                AudioNarrationButton(text: feedback, label: 'Dengarkan Pujian', large: true, color: _moduleColor),
                if (dominant.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: dominant.map((d) {
                      final label = d['kid_label']?.toString() ?? d['name']?.toString() ?? '';
                      return StatusBadge(
                        label: label,
                        color: interestCategoryColor(d['code']?.toString()),
                      );
                    }).toList(),
                  ),
                ],
                if (newBadges.isNotEmpty) ...[
                  const Divider(height: 30),
                  const Text('Lencana Baru Terbuka! 🏅', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: newBadges.map((b) => Chip(
                          avatar: Icon(illustrationIcon(b['icon_key']?.toString()), color: MajorFitColors.amberPrimary),
                          backgroundColor: MajorFitColors.amberSurface,
                          label: Text('${b['title']} (+${asInt(b['stars_bonus'])} ⭐)', style: const TextStyle(fontWeight: FontWeight.w700)),
                        )).toList(),
                  ),
                ],
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.go('/child/${widget.childId}/dashboard'),
                      style: FilledButton.styleFrom(backgroundColor: _moduleColor),
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Kembali ke Berandaku'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/child/${widget.childId}/cita-citaku'),
                      icon: const Icon(Icons.rocket_launch_rounded),
                      label: const Text('Jelajahi Cita-citaku'),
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
