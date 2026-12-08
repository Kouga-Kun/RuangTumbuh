import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/majorfit_theme.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/skeleton/skeleton.dart';

class InterestExploration132Section extends ConsumerStatefulWidget {
  final ChildProfileModel child;

  const InterestExploration132Section({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<InterestExploration132Section> createState() => _InterestExploration132SectionState();
}

class _InterestExploration132SectionState extends ConsumerState<InterestExploration132Section> {
  Map<String, dynamic>? _data;
  String? _selectedBand;
  bool _loading = true;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant InterestExploration132Section oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child.id != widget.child.id || oldWidget.child.gradeBand != widget.child.gradeBand) {
      _selectedBand = null;
      _data = null;
      _load();
    }
  }

  Future<void> _load({String? gradeBand}) async {
    final seq = ++_requestSeq;
    final targetBand = gradeBand ?? _selectedBand;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/parent/children/${widget.child.id}/interest-exploration/summary',
        queryParameters: {
          if (targetBand != null && targetBand.isNotEmpty) 'grade_band': targetBand,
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

  Color _parseHex(String? hex, {Color fallback = MajorFitColors.blue}) {
    if (hex == null || hex.isEmpty) return fallback;
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final val = int.tryParse('FF$cleaned', radix: 16);
    return val != null ? Color(val) : fallback;
  }

  Color _interpColor(String code) {
    return switch (code) {
      'consistent_interest' => MajorFitColors.success,
      'emerging_tendency' => MajorFitColors.blue,
      'early_signal' => MajorFitColors.info,
      'low_current_interest' => MajorFitColors.textMuted,
      _ => MajorFitColors.warning,
    };
  }

  Future<void> _openSessionDetailDialog(int sessionId) async {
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
          semanticLabel: 'Memuat detail sesi eksplorasi minat...',
          child: SkeletonBox(width: 240, height: 18, borderRadius: 6, tone: SkeletonTone.parent),
        ),
        content: SizedBox(
          width: 680,
          child: DelayedSkeletonView(
            tone: SkeletonTone.parent,
            semanticLabel: 'Memuat detail sesi eksplorasi minat...',
            minPlaceholderHeight: 260,
            skeleton: SessionDetailDialogSkeleton(),
          ),
        ),
      ),
    ).whenComplete(() => loaderOpen = false);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/parent/children/${widget.child.id}/interest-exploration/sessions/$sessionId',
      );
      closeLoader();
      if (!mounted) return;
      final detail = res['data'] as Map<String, dynamic>?;
      if (detail == null) return;

      final answers = ((detail['answers'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Riwayat Sesi ${asInt(detail['session_in_cycle'], 1)} (Siklus ${asInt(detail['cycle_number'], 1)}) • Kelas ${detail['grade_band']}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
          ),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusBadge.info('${asInt(detail['answered_count'])} jawaban'),
                      StatusBadge.success('${asInt(detail['valid_answered_count'])} bernilai'),
                      StatusBadge.warning('${asInt(detail['null_answered_count'])} belum pernah dicoba (NULL)'),
                      StatusBadge.neutral(formatIsoDate(detail['completed_at']?.toString(), withTime: true)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Snapshot teks pertanyaan disimpan permanen; respons "Belum tahu / belum pernah mencoba" tidak dihitung sebagai nilai 0.',
                    style: TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
                  ),
                  const Divider(height: 18),
                  ...answers.map((a) {
                    final isCounted = a['is_counted'] == true;
                    final scoreVal = a['response_score'];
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
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusBadge.neutral('No. ${asInt(a['order'])} • ${a['question_code'] ?? ''}'),
                              StatusBadge.info(a['domain_name']?.toString() ?? ''),
                              if (isCounted)
                                StatusBadge.success('Nilai internal: $scoreVal / 3')
                              else
                                StatusBadge.warning('NULL (Tidak dihitung)'),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            a['question_text']?.toString() ?? '',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MajorFitColors.navy),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Respons ${widget.child.nickname}: ${a['response_label'] ?? '-'}',
                            style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: MajorFitColors.textSecondary),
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
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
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

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final hasData = data?['has_data'] == true;
    final bands = ((data?['available_history_bands'] as List?) ?? const []).map((e) => e.toString()).toList();
    final viewingBand = data?['viewing_grade_band']?.toString() ?? widget.child.gradeBand;
    final isArchivedBand = data?['is_viewing_archived_band'] == true;
    final inProgress = data?['in_progress_session'] as Map<String, dynamic>?;
    final metrics = (data?['overview_metrics'] as Map<String, dynamic>?) ?? const {};
    final methodology = (data?['scoring_methodology'] as Map<String, dynamic>?) ?? const {};
    final lastExplored = data?['last_explored_at']?.toString();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MajorFitColors.blueBorder.withValues(alpha: 0.8), width: 1.3),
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
                      const Icon(Icons.explore_rounded, color: MajorFitColors.blue, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Kenali Minatku (11 Bidang • 132 Pertanyaan) — ${widget.child.nickname}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Eksplorasi ketertarikan bertahap (Kelas ${widget.child.gradeLevel} SD • Kelompok ${widget.child.gradeBand})'
                    '${lastExplored != null ? ' • Terakhir: ${formatIsoDate(lastExplored, withTime: true)}' : ''}',
                    style: const TextStyle(fontSize: 12.4, color: MajorFitColors.textSecondary),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Muat ulang ringkasan minat',
                onPressed: _loading ? null : () => _load(),
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          if (bands.length > 1) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Riwayat Kelompok Kelas:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MajorFitColors.textSecondary)),
                ...bands.map((b) => ChoiceChip(
                      label: Text(b == widget.child.gradeBand ? 'Kelas $b (Saat ini)' : 'Kelas $b (Arsip)'),
                      selected: viewingBand == b,
                      selectedColor: MajorFitColors.blueSoft,
                      onSelected: (_) {
                        setState(() => _selectedBand = b);
                        _load(gradeBand: b);
                      },
                    )),
              ],
            ),
          ],
          const SizedBox(height: 12),

          // Non-diagnostic disclaimer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: MajorFitColors.blueSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MajorFitColors.blueBorder.withValues(alpha: 0.7)),
            ),
            child: Text(
              methodology['disclaimer']?.toString() ??
                  'Skor menggambarkan respons ketertarikan anak saat ini, bukan ukuran kemampuan, kecerdasan, atau label bakat permanen. Respons "Belum tahu / belum pernah mencoba" tidak dihitung sebagai nilai 0.',
              style: const TextStyle(fontSize: 12, color: MajorFitColors.blueDeep, height: 1.4),
            ),
          ),

          if (isArchivedBand) ...[
            const SizedBox(height: 8),
            StatusBadge.neutral('Menampilkan riwayat tersimpan kelompok kelas $viewingBand SD (tidak dihapus saat anak naik kelas).'),
          ],

          if (inProgress != null && !isArchivedBand) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MajorFitColors.warningSoft.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MajorFitColors.amberBorder),
              ),
              child: Text(
                'Sesi berlangsung: Siklus ${asInt(inProgress['cycle_number'], 1)} Sesi ${asInt(inProgress['session_in_cycle'], 1)} '
                '(${asInt(inProgress['answered_count'])}/${asInt(inProgress['total_questions'])} terjawab — dapat dilanjutkan anak di Child Mode).',
                style: const TextStyle(fontSize: 12.2, color: MajorFitColors.amberDeep, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 14),

          InlineRefreshBar(isRefreshing: _loading && _data != null, color: MajorFitColors.blue),
          if (_loading && _data == null)
            const DelayedSkeletonView(
              tone: SkeletonTone.parent,
              semanticLabel: 'Memuat ringkasan 11 bidang eksplorasi minat...',
              minPlaceholderHeight: 260,
              skeleton: ParentEmbeddedSectionSkeleton(kpiCount: 3, barCount: 6),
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
                    data?['summary_narrative']?.toString() ??
                        '${widget.child.nickname} belum menyelesaikan sesi Kenali Minatku pada kelompok kelas $viewingBand SD.',
                    style: const TextStyle(fontSize: 13.2, color: MajorFitColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge.info('${asInt(metrics['total_questions_in_band'], 44)} pertanyaan siap (Kelas $viewingBand)'),
                      StatusBadge.neutral('4 sesi × 11 bidang'),
                    ],
                  ),
                ],
              ),
            )
          else
            _buildFullReport(data!, metrics, methodology),
        ],
      ),
    );
  }

  Widget _buildFullReport(
    Map<String, dynamic> data,
    Map<String, dynamic> metrics,
    Map<String, dynamic> methodology,
  ) {
    final riasec = ((data['riasec_domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final contextDomains = ((data['context_domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final emerging = ((data['emerging_domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final needsExp = ((data['needs_exploration_domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final trend = (data['trend_over_time'] as Map<String, dynamic>?) ?? const {};
    final trendDomains = ((trend['domains'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final history = ((data['sessions_history'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
    final ideas = ((data['recommended_activities'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();

    final completeness = (metrics['completeness_percentage'] as num?)?.toDouble() ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Key Metrics Strip
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _statPill('Sesi Selesai', '${asInt(metrics['sessions_completed_in_band'])}'),
            _statPill('Siklus Saat Ini', 'C${asInt(metrics['current_cycle_number'], 1)} (${asInt(metrics['sessions_in_current_cycle'])}/${asInt(metrics['target_sessions_per_cycle'], 4)})'),
            _statPill('Total Dijawab', '${asInt(metrics['questions_answered_total'])} soal'),
            _statPill('Respons Bernilai', '${asInt(metrics['valid_answers_total'])}'),
            _statPill('Belum Pernah Coba (NULL)', '${asInt(metrics['null_answers_total'])}'),
            _statPill('Kelengkapan Siklus', '${completeness.round()}%'),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          data['summary_narrative']?.toString() ?? '',
          style: const TextStyle(fontSize: 13.1, color: MajorFitColors.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 14),

        // 2. Highlight buckets: Emerging vs Needs Exploration
        LayoutBuilder(
          builder: (ctx, constraints) {
            final twoCol = constraints.maxWidth >= 680;
            final left = _bucketCard(
              title: 'Kecenderungan Mulai Terlihat (≥ 2 respons valid)',
              color: MajorFitColors.success,
              items: emerging.map((e) => '${e['short_name']} • ${(e['interest_score'] as num).toStringAsFixed(0)}% (${asInt(e['valid_answers_count'])} valid)').toList(),
              emptyText: 'Belum ada bidang dengan ≥ 2 respons bernilai dan kecenderungan positif. Selesaikan minimal 2 sesi agar pola awal muncul.',
            );
            final right = _bucketCard(
              title: 'Masih Membutuhkan Eksplorasi / Pengalaman Baru',
              color: MajorFitColors.warning,
              items: needsExp.map((e) {
                final nullCnt = asInt(e['null_answers_count']);
                final valCnt = asInt(e['valid_answers_count']);
                return '${e['short_name']} ($valCnt valid${nullCnt > 0 ? ', $nullCnt belum coba' : ''})';
              }).toList(),
              emptyText: 'Seluruh 11 bidang sudah memiliki cukup respons awal!',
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
              children: [left, const SizedBox(height: 10), right],
            );
          },
        ),
        const Divider(height: 28),

        // 3. 6 RIASEC Domains
        const Text(
          '6 Bidang Kerangka Dasar RIASEC',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.3, color: MajorFitColors.navy),
        ),
        const SizedBox(height: 2),
        const Text(
          'Rumus: (Total nilai respons valid / (Jumlah respons valid × 3)) × 100 — jawaban NULL tidak masuk pembagi.',
          style: TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
        ),
        const SizedBox(height: 10),
        ...riasec.map(_buildDomainBarRow),

        const SizedBox(height: 14),
        // 4. 5 Context Extension Domains
        const Text(
          '5 Bidang Konteks Eksplorasi Tambahan (Bukan Tipe RIASEC Baru)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.3, color: MajorFitColors.navy),
        ),
        const SizedBox(height: 2),
        Text(
          methodology['no_double_counting_note']?.toString() ??
              'Memperluas konteks aktivitas anak. Setiap soal hanya dihitung pada 1 bidang utamanya tanpa menggandakan skor RIASEC.',
          style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
        ),
        const SizedBox(height: 10),
        ...contextDomains.map(_buildDomainBarRow),

        // 5. Trend Over Time
        const Divider(height: 28),
        const Text(
          'Perubahan Kecenderungan dari Waktu ke Waktu',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.3, color: MajorFitColors.navy),
        ),
        const SizedBox(height: 2),
        Text(
          trend['note']?.toString() ?? '',
          style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
        ),
        const SizedBox(height: 10),
        if (trendDomains.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: const Text(
              'Selesaikan minimal 2 sesi pada kelompok kelas yang sama agar perubahan skor antar sesi dapat dibandingkan.',
              style: TextStyle(fontSize: 12.4, color: MajorFitColors.textMuted),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: trendDomains.map((td) {
              final delta = (td['delta'] as num?)?.toDouble() ?? 0.0;
              final deltaStr = '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(delta % 1 == 0 ? 0 : 1)}%';
              final color = _parseHex(td['color_hex']?.toString());
              final pts = ((td['points'] as List?) ?? const []).whereType<Map<String, dynamic>>().toList();
              return Container(
                width: 280,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MajorFitColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(td['short_name']?.toString() ?? '', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.6, color: color)),
                        StatusBadge.neutral('${td['direction_label']} ($deltaStr)'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: pts.map((p) {
                        final sc = p['score'] as num?;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Text(
                            '${p['session_label']}: ${sc != null ? '${sc.round()}%' : 'NULL'}',
                            style: const TextStyle(fontSize: 10.8, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),

        // 6. Session History
        if (history.isNotEmpty) ...[
          const Divider(height: 28),
          const Text(
            'Riwayat Sesi Eksplorasi Minat',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.3, color: MajorFitColors.navy),
          ),
          const SizedBox(height: 8),
          ...history.take(8).map((s) {
            final sid = asInt(s['id']);
            final isCur = s['is_current_band'] == true;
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
                    radius: 18,
                    backgroundColor: MajorFitColors.blueSoft,
                    child: Text(
                      'S${asInt(s['session_in_cycle'], 1)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: MajorFitColors.blueDeep),
                    ),
                  ),
                  title: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Siklus ${asInt(s['cycle_number'], 1)} • Sesi ${asInt(s['session_in_cycle'], 1)} (Kelas ${s['grade_band']})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      if (!isCur) StatusBadge.neutral('Arsip kelas lama'),
                    ],
                  ),
                  subtitle: Text(
                    '${asInt(s['valid_answered_count'])} bernilai • ${asInt(s['null_answered_count'])} belum pernah coba (NULL) • '
                    '${formatIsoDate(s['completed_at']?.toString(), withTime: true)}',
                    style: const TextStyle(fontSize: 11.6),
                  ),
                  trailing: const Icon(Icons.visibility_outlined, size: 18, color: MajorFitColors.blue),
                  onTap: () => _openSessionDetailDialog(sid),
                ),
              ),
            );
          }),
        ],

        // 7. Integrated Activity Ideas
        if (ideas.isNotEmpty) ...[
          const Divider(height: 28),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ide Kegiatan Beragam (Terintegrasi Rekomendasi Rumah)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.3, color: MajorFitColors.navy),
                  ),
                  Text(
                    'Menggabungkan bidang yang diminati dan bidang baru agar anak tidak terkunci pada satu pilihan.',
                    style: TextStyle(fontSize: 11.8, color: MajorFitColors.textMuted),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/parent/recommendations'),
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
                label: const Text('Buka 7 Ide Kegiatan Rumah'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: ideas.take(4).map((idea) {
              final color = _parseHex(idea['color_hex']?.toString());
              final acts = ((idea['activities'] as List?) ?? const []).map((e) => e.toString()).toList();
              final tpl = idea['linked_home_template'] as Map<String, dynamic>?;
              return Container(
                width: 310,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusBadge(label: idea['domain_short_name']?.toString() ?? '', color: color),
                        StatusBadge.neutral(idea['reason_badge']?.toString() ?? ''),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(idea['reason']?.toString() ?? '', style: const TextStyle(fontSize: 11.8, color: MajorFitColors.textSecondary)),
                    const SizedBox(height: 6),
                    ...acts.take(2).map((a) => Text('• $a', style: const TextStyle(fontSize: 12.1, height: 1.38))),
                    if (tpl != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Terkait bank rumah: "${tpl['title']}" (${tpl['duration_label']})',
                        style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: color),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildDomainBarRow(Map<String, dynamic> d) {
    final score = (d['interest_score'] as num?)?.toDouble();
    final validCnt = asInt(d['valid_answers_count']);
    final nullCnt = asInt(d['null_answers_count']);
    final totalCnt = asInt(d['total_answers_count']);
    final isPrelim = d['is_preliminary'] == true;
    final meetsPdf = d['meets_pdf_threshold'] == true;
    final color = _parseHex(d['color_hex']?.toString());
    final interpCode = d['interpretation_code']?.toString() ?? 'insufficient_data';
    final interpLabel = d['interpretation_label']?.toString() ?? 'Data belum cukup';
    final related = ((d['related_riasec_codes'] as List?) ?? const []).map((e) => e.toString()).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Text(
                d['name']?.toString() ?? '',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.2, color: MajorFitColors.navy),
              ),
              StatusBadge(label: interpLabel, color: _interpColor(interpCode)),
              if (meetsPdf) StatusBadge.success('≥3 valid (mantap)'),
              if (validCnt == 2) StatusBadge.info('2 valid (awal)'),
              if (related.isNotEmpty) StatusBadge.neutral('Irisan RIASEC: ${related.join(', ')}'),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: score != null ? (score / 100).clamp(0.0, 1.0) : 0.0,
                    minHeight: 8,
                    backgroundColor: MajorFitColors.border.withValues(alpha: 0.6),
                    valueColor: AlwaysStoppedAnimation<Color>(score != null ? color : MajorFitColors.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                score != null
                    ? '${score.toStringAsFixed(score % 1 == 0 ? 0 : 1)}%${isPrelim ? ' *' : ''}'
                    : 'Belum dinilai',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.6,
                  color: score != null ? color : MajorFitColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Dijawab: $totalCnt • Bernilai: $validCnt • Belum pernah coba (NULL): $nullCnt'
            '${isPrelim && score != null ? ' • *Baru 1 jawaban bernilai (belum dianggap kecenderungan)' : ''}',
            style: const TextStyle(fontSize: 11.4, color: MajorFitColors.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            d['interpretation_description']?.toString() ?? '',
            style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary, height: 1.38),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: MajorFitColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.8, color: MajorFitColors.textMuted)),
          const SizedBox(height: 1),
          Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: MajorFitColors.navy)),
        ],
      ),
    );
  }

  Widget _bucketCard({
    required String title,
    required Color color,
    required List<String> items,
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
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.4,
              color: color == MajorFitColors.warning ? MajorFitColors.amberDeep : color,
            ),
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            Text(emptyText, style: const TextStyle(fontSize: 11.9, color: MajorFitColors.textMuted, height: 1.4))
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: items.map((t) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: color.withValues(alpha: 0.35)),
                    ),
                    child: Text(t, style: const TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600, color: MajorFitColors.navy)),
                  )).toList(),
            ),
        ],
      ),
    );
  }
}
