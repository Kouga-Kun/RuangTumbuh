import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/skeleton/skeleton.dart';

class AcademicBankProgressSection extends ConsumerStatefulWidget {
  final ChildProfileModel child;

  const AcademicBankProgressSection({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<AcademicBankProgressSection> createState() => _AcademicBankProgressSectionState();
}

class _AcademicBankProgressSectionState extends ConsumerState<AcademicBankProgressSection> {
  Map<String, dynamic>? _data;
  String? _selectedSubject;
  bool _loading = true;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AcademicBankProgressSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child.id != widget.child.id) {
      _selectedSubject = null;
      _data = null;
      _load();
    }
  }

  Future<void> _load({String? subject}) async {
    final seq = ++_requestSeq;
    final targetSubject = subject ?? _selectedSubject;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/parent/children/${widget.child.id}/question-bank/progress',
        queryParameters: {
          if (targetSubject != null && targetSubject.isNotEmpty) 'subject': targetSubject,
        },
      );
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _data = res['data'] as Map<String, dynamic>?;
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

  Future<void> _openSessionReviewDialog(int sessionId) async {
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var loaderOpen = true;
    void closeLoader() {
      if (!loaderOpen) return;
      loaderOpen = false;
      if (rootNavigator.mounted && rootNavigator.canPop()) {
        rootNavigator.pop();
      }
    }

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        title: SkeletonShimmerScope(
          tone: SkeletonTone.parent,
          semanticLabel: 'Memuat detail sesi latihan...',
          child: SkeletonBox(width: 240, height: 18, borderRadius: 6, tone: SkeletonTone.parent),
        ),
        content: SizedBox(
          width: 680,
          child: DelayedSkeletonView(
            tone: SkeletonTone.parent,
            semanticLabel: 'Memuat detail sesi latihan...',
            minPlaceholderHeight: 260,
            skeleton: SessionDetailDialogSkeleton(),
          ),
        ),
      ),
    ).whenComplete(() => loaderOpen = false);

    try {
      final res = await ref.read(apiClientProvider).get(
        '/parent/children/${widget.child.id}/question-bank/sessions/$sessionId',
      );
      closeLoader();
      if (!mounted) return;
      final detail = res['data'] as Map<String, dynamic>?;
      if (detail == null) return;

      final reviews = ((detail['review_items'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
      final score = (detail['score_percentage'] as num?)?.toDouble() ?? 0.0;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Detail Sesi • ${detail['subject_filter']?.toString() ?? 'Campuran Mapel'} (${score.toStringAsFixed(score % 1 == 0 ? 0 : 1)}%)',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge.info('Kelas ${asInt(detail['grade_level'])} SD'),
                      StatusBadge.success('${asInt(detail['correct_count'])}/${asInt(detail['answered_count'])} benar'),
                      StatusBadge.neutral(_formatDuration(detail['duration_seconds'] as int?)),
                      StatusBadge.neutral(formatIsoDate(detail['completed_at']?.toString(), withTime: true)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Snapshot soal & jawaban tersimpan permanen (tidak berubah jika soal diedit/diarsipkan admin).',
                    style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                  ),
                  const Divider(height: 20),
                  ...reviews.map((item) {
                    final ok = item['is_correct'] == true;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MajorFitColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ok ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (ok)
                                StatusBadge.success('No. ${asInt(item['order'])} • Benar')
                              else
                                StatusBadge.warning('No. ${asInt(item['order'])} • Perlu Latihan'),
                              StatusBadge.info(item['subject']?.toString() ?? ''),
                              StatusBadge.neutral(item['topic']?.toString() ?? ''),
                              StatusBadge.neutral(item['difficulty']?.toString() ?? ''),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item['question_text']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Jawaban ${widget.child.nickname}: ${item['selected_option']}. ${item['selected_option_text']}',
                            style: TextStyle(
                              fontSize: 12.6,
                              fontWeight: FontWeight.w600,
                              color: ok ? const Color(0xFF047857) : const Color(0xFFB45309),
                            ),
                          ),
                          if (!ok)
                            Text(
                              'Kunci jawaban: ${item['correct_option']}. ${item['correct_option_text']}',
                              style: const TextStyle(
                                fontSize: 12.6,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF047857),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            'Pembahasan: ${item['explanation'] ?? '-'}',
                            style: const TextStyle(fontSize: 12.3, color: MajorFitColors.textSecondary, height: 1.4),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      closeLoader();
      if (mounted) {
        showAppSnack(context, 'Gagal memuat detail sesi: $e', isError: true);
      }
    }
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) return '-';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '$s dtk';
    return '$m mnt $s dtk';
  }

  Color _masteryColor(String level) {
    return switch (level) {
      'mastered' => MajorFitColors.success,
      'developing' => MajorFitColors.teal,
      _ => MajorFitColors.warning,
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final availableSubjects = ((data?['available_subjects'] as List?) ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final hasData = data?['has_data'] == true;
    final disclaimer = (data?['disclaimer'] as Map<String, dynamic>?) ?? const {};
    final bankStatus = (data?['bank_status'] as Map<String, dynamic>?) ?? const {};

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.75), width: 1.3),
        boxShadow: MajorFitTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.analytics_rounded, color: MajorFitColors.teal, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Pengukuran Akademik Bank Soal — ${widget.child.nickname} (Kelas ${widget.child.gradeLevel} SD)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: MajorFitColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Memisahkan Nilai Pengerjaan, Penguasaan Kompetensi, dan Perkembangan Belajar pada tingkat kesulitan setara.',
                    style: TextStyle(fontSize: 12.6, color: MajorFitColors.textSecondary),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Muat ulang data akademik',
                onPressed: _loading ? null : () => _load(),
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filter subject chips
          if (availableSubjects.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Semua Mapel'),
                  selected: _selectedSubject == null,
                  selectedColor: MajorFitColors.tealSurface,
                  onSelected: (_) {
                    setState(() => _selectedSubject = null);
                    _load(subject: '');
                  },
                ),
                ...availableSubjects.map((s) {
                  return ChoiceChip(
                    label: Text(s),
                    selected: _selectedSubject == s,
                    selectedColor: MajorFitColors.tealSurface,
                    onSelected: (_) {
                      setState(() => _selectedSubject = s);
                      _load(subject: s);
                    },
                  );
                }),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Disclaimer strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: MajorFitColors.tealSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.7)),
            ),
            child: Text(
              disclaimer['text']?.toString() ??
                  'Hasil ini memisahkan nilai per sesi, penguasaan topik, dan perkembangan setara. Bukan ujian resmi, bukan label permanen, dan tidak membandingkan antar anak.',
              style: const TextStyle(fontSize: 12, color: MajorFitColors.tealDeep, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),

          InlineRefreshBar(isRefreshing: _loading && _data != null, color: MajorFitColors.teal),
          if (_loading && _data == null)
            const DelayedSkeletonView(
              tone: SkeletonTone.parent,
              semanticLabel: 'Memuat perkembangan bank soal anak...',
              minPlaceholderHeight: 240,
              skeleton: ParentEmbeddedSectionSkeleton(kpiCount: 3, barCount: 5),
            )
          else if (_error != null && _data == null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (!hasData && !_loading)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data?['empty_message']?.toString() ??
                        '${widget.child.nickname} belum menyelesaikan sesi latihan Bank Soal Asah Kemampuanku.',
                    style: const TextStyle(fontSize: 13.3, color: MajorFitColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge.success('${asInt(bankStatus['active_count'])} soal aktif (Kelas ${widget.child.gradeLevel})'),
                      if (asInt(bankStatus['pending_review_count']) > 0)
                        StatusBadge.info('${asInt(bankStatus['pending_review_count'])} menunggu review admin'),
                    ],
                  ),
                ],
              ),
            )
          else
            _buildSeparatedAnalytics(data!),
        ],
      ),
    );
  }

  Widget _buildSeparatedAnalytics(Map<String, dynamic> data) {
    final scores = (data['session_scores'] as Map<String, dynamic>?) ?? const {};
    final mastery = (data['competency_mastery'] as Map<String, dynamic>?) ?? const {};
    final progress = (data['learning_progress'] as Map<String, dynamic>?) ?? const {};
    final recs = ((data['practice_recommendations'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final recentSessions = ((scores['recent_sessions'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final bySubject = ((mastery['by_subject'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final masteredTopics = ((mastery['mastered_topics'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final developingTopics = ((mastery['developing_topics'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final needsPracticeTopics = ((mastery['needs_practice_topics'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final trends = ((progress['comparable_trends'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final mismatch = progress['difficulty_mismatch_detected'] == true;
    final mismatchWarning = progress['comparison_warning']?.toString();

    final latestPct = (scores['latest_score_percentage'] as num?)?.toDouble();
    final avgPct = (scores['average_session_percentage'] as num?)?.toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- A. NILAI PENGERJAAN ---
        _subHeader('A. Nilai Pengerjaan (Riwayat Sesi)', 'Rumus: (jawaban benar / soal dijawab) × 100%'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _miniStat('Sesi Selesai', '${asInt(scores['total_sessions'])}'),
            _miniStat('Soal Dijawab', '${asInt(scores['total_correct'])}/${asInt(scores['total_questions_answered'])} benar'),
            _miniStat('Nilai Terbaru', latestPct != null ? '${latestPct.toStringAsFixed(latestPct % 1 == 0 ? 0 : 1)}%' : '-'),
            _miniStat('Rata-Rata Sesi', avgPct != null ? '${avgPct.toStringAsFixed(avgPct % 1 == 0 ? 0 : 1)}%' : '-'),
            _miniStat('Rata-Rata Durasi', _formatDuration(scores['average_duration_seconds'] as int?)),
          ],
        ),
        const SizedBox(height: 10),
        ...recentSessions.take(6).map((s) {
          final pct = (s['score_percentage'] as num?)?.toDouble() ?? 0.0;
          final sid = asInt(s['id']);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: MajorFitColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 19,
                  backgroundColor: MajorFitColors.tealSurfaceEnd,
                  child: Text(
                    '${pct.round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: MajorFitColors.tealDeep),
                  ),
                ),
                title: Text(
                  s['subject_filter']?.toString() ?? 'Campuran Semua Mapel',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.3),
                ),
                subtitle: Text(
                  '${asInt(s['correct_count'])}/${asInt(s['answered_count'])} benar • '
                  'Dominan: ${s['dominant_difficulty'] ?? '-'} • '
                  '${_formatDuration(s['duration_seconds'] as int?)} • '
                  '${formatIsoDate(s['completed_at']?.toString(), withTime: true)}',
                  style: const TextStyle(fontSize: 11.8),
                ),
                trailing: const Icon(Icons.visibility_outlined, size: 18, color: MajorFitColors.teal),
                onTap: () => _openSessionReviewDialog(sid),
              ),
            ),
          );
        }),

        const Divider(height: 28),

        // --- B. PENGUASAAN KOMPETENSI ---
        _subHeader('B. Penguasaan Kompetensi (Mata Pelajaran & Topik)', 'Mengelompokkan topik yang sudah mantap dan yang perlu latihan lanjutan'),
        const SizedBox(height: 8),
        if ((mastery['summary_narrative']?.toString() ?? '').isNotEmpty) ...[
          Text(
            mastery['summary_narrative'].toString(),
            style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 10),
        ],
        ...bySubject.map((sb) {
          final pct = (sb['percentage'] as num?)?.toDouble() ?? 0.0;
          final level = sb['mastery_level']?.toString() ?? 'needs_practice';
          final lowSample = sb['low_sample'] == true;
          final isEnrich = sb['is_enrichment'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      sb['subject']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.3, color: MajorFitColors.navy),
                    ),
                    if (isEnrich) StatusBadge.warning('Pengayaan'),
                    StatusBadge(
                      label: '${sb['mastery_label']} • ${asInt(sb['correct'])}/${asInt(sb['answered'])} (${pct.round()}%)',
                      color: _masteryColor(level),
                    ),
                    if (lowSample) StatusBadge.neutral('Sampel masih sedikit'),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: MajorFitColors.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation<Color>(_masteryColor(level)),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (ctx, constraints) {
            final twoCol = constraints.maxWidth >= 680;
            final left = _topicBucketCard(
              title: 'Sudah Dikuasai Baik (≥ 80%)',
              color: MajorFitColors.success,
              items: masteredTopics,
              emptyText: 'Belum ada topik dengan akurasi ≥ 80%.',
            );
            final right = _topicBucketCard(
              title: 'Perlu Latihan Lanjutan (< 65%)',
              color: MajorFitColors.warning,
              items: needsPracticeTopics,
              emptyText: 'Tidak ada topik di bawah 65% saat ini.',
            );
            if (twoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 12),
                  Expanded(child: right),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                left,
                const SizedBox(height: 10),
                right,
              ],
            );
          },
        ),
        if (developingTopics.isNotEmpty) ...[
          const SizedBox(height: 10),
          _topicBucketCard(
            title: 'Sedang Berkembang (65–79%)',
            color: MajorFitColors.teal,
            items: developingTopics,
            emptyText: '',
          ),
        ],

        const Divider(height: 28),

        // --- C. PERKEMBANGAN BELAJAR (SETARA) ---
        _subHeader(
          'C. Perkembangan Belajar (Perbandingan Setara)',
          progress['methodology_note']?.toString() ??
              'Hanya membandingkan sesi pada mata pelajaran dan tingkat kesulitan yang sama.',
        ),
        const SizedBox(height: 10),
        if (mismatch && mismatchWarning != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: MajorFitColors.warningSoft.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MajorFitColors.amberBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_rounded, size: 18, color: MajorFitColors.accentDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    mismatchWarning,
                    style: const TextStyle(fontSize: 12.2, color: MajorFitColors.amberDeep, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (trends.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: const Text(
              'Belum ada minimal 2 sesi dengan mata pelajaran dan tingkat kesulitan yang sama untuk dihitung tren perkembangannya secara adil.',
              style: TextStyle(fontSize: 12.6, color: MajorFitColors.textMuted),
            ),
          )
        else
          ...trends.map((tr) {
            final status = tr['trend_status']?.toString() ?? 'steady';
            final delta = (tr['delta_percentage'] as num?)?.toDouble() ?? 0.0;
            final deltaStr = '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(delta % 1 == 0 ? 0 : 1)}%';
            final badgeColor = status == 'improving'
                ? MajorFitColors.success
                : (status == 'needs_support' ? MajorFitColors.warning : MajorFitColors.info);
            final pts = ((tr['points'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MajorFitColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${tr['subject']} • Tingkat ${tr['difficulty']}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.3, color: MajorFitColors.navy),
                      ),
                      StatusBadge(label: '${tr['trend_label']} ($deltaStr)', color: badgeColor),
                      StatusBadge.neutral('${asInt(tr['session_count'])} sesi setara'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pts.asMap().entries.map((e) {
                      final p = e.value;
                      final pct = (p['percentage'] as num?)?.toDouble() ?? 0.0;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Text(
                          'S${e.key + 1}: ${pct.round()}% (${asInt(p['correct'])}/${asInt(p['answered'])})',
                          style: const TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }),

        if (recs.isNotEmpty) ...[
          const Divider(height: 28),
          _subHeader('D. Rekomendasi Latihan Lanjutan', 'Saran pendampingan berdasarkan hasil latihan nyata anak'),
          const SizedBox(height: 8),
          ...recs.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: MajorFitColors.blueSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MajorFitColors.blueBorder.withValues(alpha: 0.7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r['title']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: MajorFitColors.blueDeep),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      r['description']?.toString() ?? '',
                      style: const TextStyle(fontSize: 12.3, color: MajorFitColors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              )),
        ],
      ],
    );
  }

  Widget _subHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.2, color: MajorFitColors.navy),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: MajorFitColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: MajorFitColors.navy)),
        ],
      ),
    );
  }

  Widget _topicBucketCard({
    required String title,
    required Color color,
    required List<Map<String, dynamic>> items,
    required String emptyText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.6, color: color == MajorFitColors.warning ? MajorFitColors.amberDeep : color),
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            Text(emptyText, style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: items.take(10).map((t) {
                final pct = ((t['percentage'] as num?) ?? 0).round();
                final low = t['low_sample'] == true ? ' *' : '';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    '${t['topic']} (${t['subject']}) • $pct%$low',
                    style: const TextStyle(fontSize: 11.6, fontWeight: FontWeight.w600, color: MajorFitColors.navy),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
