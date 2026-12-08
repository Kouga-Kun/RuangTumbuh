import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';
import 'widgets/academic_bank_progress_section.dart';
import 'widgets/home_activity_recommendations_section.dart';
import 'widgets/interest_exploration_132_section.dart';
import 'models/parent_activity_summary_model.dart';
import 'widgets/parent_activity_history_card.dart';
import 'widgets/parent_activity_summary_panel.dart';

enum ParentProgressSection {
  overview,
  activities,
  reports,
  recommendations,
}

class ParentChildProgressPage extends ConsumerStatefulWidget {
  final ParentProgressSection section;

  const ParentChildProgressPage({
    super.key,
    required this.section,
  });

  @override
  ConsumerState<ParentChildProgressPage> createState() => _ParentChildProgressPageState();
}

class _ParentChildProgressPageState extends ConsumerState<ParentChildProgressPage> {
  List<ChildProfileModel> _children = [];
  int? _activeChildId;
  Map<String, dynamic>? _summary;
  bool _loading = true;
  bool _actionBusy = false;
  String? _error;
  int _summaryRequestSeq = 0;

  @override
  void initState() {
    super.initState();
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
      final list = ((childrenRes['data'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ChildProfileModel.fromJson)
          .toList();

      if (!mounted) return;
      if (list.isEmpty) {
        setState(() {
          _children = [];
          _activeChildId = null;
          _summary = null;
          _loading = false;
        });
        return;
      }

      final preferredId = ref.read(selectedChildIdProvider);
      final chosenId = list.any((c) => c.id == preferredId) ? preferredId! : list.first.id;
      ref.read(selectedChildIdProvider.notifier).state = chosenId;

      setState(() {
        _children = list;
        _activeChildId = chosenId;
      });
      await _loadChildSummary(chosenId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadChildSummary(int childId, {bool? clearExisting}) async {
    final isSwitchingChild = _activeChildId != null && _activeChildId != childId;
    final shouldClear = clearExisting ?? (isSwitchingChild || _summary == null);
    final seq = ++_summaryRequestSeq;
    setState(() {
      if (shouldClear) _summary = null;
      _loading = true;
      _error = null;
      _activeChildId = childId;
    });
    ref.read(selectedChildIdProvider.notifier).state = childId;
    try {
      final res = await ref.read(apiClientProvider).get('/parent/children/$childId/summary');
      if (!mounted || seq != _summaryRequestSeq) return;
      setState(() {
        _summary = res['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _summaryRequestSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _generateReport(int days) async {
    final targetChildId = _activeChildId;
    if (targetChildId == null) return;
    setState(() => _actionBusy = true);
    try {
      await ref.read(apiClientProvider).post(
        '/parent/children/$targetChildId/reports/generate',
        data: {'days': days},
      );
      if (mounted) showAppSnack(context, 'Laporan perkembangan berkala berhasil dibuat.');
      if (mounted && _activeChildId == targetChildId) {
        await _loadChildSummary(targetChildId, clearExisting: false);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _refreshRecommendation() async {
    final targetChildId = _activeChildId;
    if (targetChildId == null) return;
    setState(() => _actionBusy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/parent/children/$targetChildId/home-activities/refresh');
      final msg = res['message']?.toString() ?? 'Rekomendasi pendampingan belajar diperbarui.';
      if (mounted) showAppSnack(context, msg);
      if (mounted && _activeChildId == targetChildId) {
        await _loadChildSummary(targetChildId, clearExisting: false);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  String _sectionTitle() {
    return switch (widget.section) {
      ParentProgressSection.overview => 'Ringkasan Perkembangan & Profil Minat Anak',
      ParentProgressSection.activities => 'Riwayat Aktivitas Anak',
      ParentProgressSection.reports => 'Laporan Perkembangan Berkala',
      ParentProgressSection.recommendations => 'Rekomendasi Pendampingan Belajar',
    };
  }

  String _sectionSubtitle() {
    return switch (widget.section) {
      ParentProgressSection.overview => 'Pantau minat menonjol, capaian kemampuan, lencana, dan cita-cita favorit buah hati Anda',
      ParentProgressSection.activities => 'Catatan lengkap sesi Kenali Diriku, Asah Kemampuanku, lencana, dan eksplorasi cita-cita',
      ParentProgressSection.reports => 'Buat dan arsipkan ringkasan perkembangan berkala (7, 30, atau 90 hari) untuk evaluasi pendampingan',
      ParentProgressSection.recommendations => 'Ide kegiatan di rumah dan tips belajar personal yang disesuaikan dengan kelas dan minat anak',
    };
  }

  Widget _sectionSkeleton({required bool includeHeader}) {
    return switch (widget.section) {
      ParentProgressSection.overview => ParentProgressOverviewSkeleton(includeHeader: includeHeader),
      ParentProgressSection.activities => ParentActivitiesHistorySkeleton(includeHeader: includeHeader),
      ParentProgressSection.reports => ParentReportsSkeleton(includeHeader: includeHeader),
      ParentProgressSection.recommendations => ParentRecommendationsSkeleton(includeHeader: includeHeader),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _children.isEmpty) {
      return DelayedSkeletonView(
        tone: SkeletonTone.parent,
        semanticLabel: 'Memuat data perkembangan anak...',
        padding: const EdgeInsets.all(24),
        scrollable: true,
        skeleton: _sectionSkeleton(includeHeader: true),
      );
    }
    if (_error != null && _children.isEmpty) {
      return ErrorStateView(message: _error!, onRetry: _initAndLoad);
    }
    if (_children.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyStateView(
          icon: Icons.child_care_rounded,
          title: 'Belum Ada Profil Anak',
          description: 'Tambahkan profil anak SD (Kelas 1–6) terlebih dahulu untuk memantau perkembangan dan rekomendasinya.',
          actionLabel: 'Tambah Profil Anak',
          onAction: () => context.go('/parent/children'),
        ),
      );
    }

    final activeChild = _children.firstWhere(
      (c) => c.id == _activeChildId,
      orElse: () => _children.first,
    );

    return RefreshIndicator(
      onRefresh: () => _loadChildSummary(activeChild.id, clearExisting: false),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: _sectionTitle(),
              subtitle: _sectionSubtitle(),
              action: FilledButton.icon(
                onPressed: () {
                  enterChildModeSession(ref, activeChild.id);
                  context.go('/child/${activeChild.id}/dashboard');
                },
                icon: const Icon(Icons.rocket_launch_rounded, size: 17),
                label: Text('Buka Child Mode (${activeChild.nickname})'),
              ),
            ),
            const SizedBox(height: 16),

            // Child Switcher Bar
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
                          _loadChildSummary(ch.id, clearExisting: true);
                        }
                      },
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (_loading && _summary == null)
              DelayedSkeletonView(
                key: ValueKey('parent_prog_skel_${activeChild.id}_${widget.section.name}'),
                tone: SkeletonTone.parent,
                semanticLabel: 'Memuat ringkasan ${activeChild.nickname}...',
                minPlaceholderHeight: 340,
                skeleton: _sectionSkeleton(includeHeader: false),
              )
            else if (_error != null && _summary == null)
              ErrorStateView(message: _error!, onRetry: () => _loadChildSummary(activeChild.id, clearExisting: true))
            else if (_summary != null) ...[
              InlineRefreshBar(
                isRefreshing: _loading || _actionBusy,
                label: 'Memperbarui data ${activeChild.nickname}...',
              ),
              AnimatedOpacity(
                opacity: _loading ? 0.72 : 1.0,
                duration: const Duration(milliseconds: 160),
                child: switch (widget.section) {
                  ParentProgressSection.overview => _buildOverviewSection(activeChild, _summary!),
                  ParentProgressSection.activities => _buildActivitiesSection(activeChild, _summary!),
                  ParentProgressSection.reports => _buildReportsSection(activeChild, _summary!),
                  ParentProgressSection.recommendations => _buildRecommendationsSection(activeChild, _summary!),
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection(ChildProfileModel child, Map<String, dynamic> data) {
    final latestInterest = data['latest_interest'] as Map<String, dynamic>?;
    final latestAbility = data['latest_ability'] as Map<String, dynamic>?;
    final achievements = (data['achievements'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final favoriteCareers = (data['favorite_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final interestDetails = (latestInterest?['details'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final abilityDetails = (latestAbility?['details'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final isWide = MediaQuery.of(context).size.width >= 960;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Child Quick Summary Strip
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 540 ? 2 : 1);
            final w = (c.maxWidth - (cols - 1) * 12) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: w,
                  child: MetricCard(
                    label: 'Jenjang Kelas',
                    value: 'Kelas ${child.gradeLevel} SD',
                    helper: gradeBandLabel(child.gradeBand),
                    icon: Icons.school_rounded,
                    iconColor: MajorFitColors.navy,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: MetricCard(
                    label: 'Total Bintang',
                    value: '${asInt((data['child'] as Map?)?['total_stars'], child.totalStars)} ⭐',
                    helper: 'Akumulasi apresiasi belajar',
                    icon: Icons.star_rounded,
                    iconColor: MajorFitColors.accentDark,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: MetricCard(
                    label: 'Lencana Terbuka',
                    value: '${achievements.length}',
                    helper: 'Badge pencapaian anak',
                    icon: Icons.emoji_events_rounded,
                    iconColor: MajorFitColors.violet,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: MetricCard(
                    label: 'Cita-Cita Favorit',
                    value: '${favoriteCareers.length}',
                    helper: 'Profesi yang diminati anak',
                    icon: Icons.favorite_rounded,
                    iconColor: const Color(0xFFE11D48),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),

        // Interest Profile + Ability Profile side-by-side
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildInterestCard(latestInterest, interestDetails)),
              const SizedBox(width: 16),
              Expanded(child: _buildAbilityCard(latestAbility, abilityDetails)),
            ],
          )
        else ...[
          _buildInterestCard(latestInterest, interestDetails),
          const SizedBox(height: 16),
          _buildAbilityCard(latestAbility, abilityDetails),
        ],
        const SizedBox(height: 18),

        // Achievements & Favorite Careers
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildAchievementsCard(achievements)),
              const SizedBox(width: 16),
              Expanded(child: _buildFavoriteCareersCard(favoriteCareers)),
            ],
          )
        else ...[
          _buildAchievementsCard(achievements),
          const SizedBox(height: 16),
          _buildFavoriteCareersCard(favoriteCareers),
        ],
        const SizedBox(height: 18),
        InterestExploration132Section(child: child),
        const SizedBox(height: 18),
        AcademicBankProgressSection(child: child),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MajorFitColors.violetSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MajorFitColors.violetBorder),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Eksplorasi Kenali Kepribadianku (Terpisah dari Skor Minat & Kemampuan)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: MajorFitColors.navy),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Lihat gambaran 6 dimensi kebiasaan ${child.nickname}, catat pengamatan orang tua terpisah, dan baca edukasi spektrum introvert–ekstrovert–ambivert.',
                      style: const TextStyle(fontSize: 12.6, color: MajorFitColors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/parent/personality'),
                icon: const Icon(Icons.psychology_outlined, size: 17),
                label: const Text('Buka Kenali Kepribadian'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInterestCard(Map<String, dynamic>? latest, List<Map<String, dynamic>> details) {
    final dominant = (latest?['dominant_categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final summaryModel = latest != null
        ? ParentActivitySummaryModel.fromResultMap({
            ...latest,
            'module_type': latest['module_type'] ?? 'interest_exploration',
          })
        : null;
    final summaryTone = ParentActivitySummaryPanel.resolveSummaryTone(
      summaryModel?.moduleType ?? 'interest_exploration',
    );
    return _panel(
      title: 'Profil Minat & Potensi (Kenali Diriku)',
      subtitle: latest != null ? 'Terakhir diperbarui: ${formatIsoDate(latest['calculated_at']?.toString(), withTime: true)}' : null,
      child: latest == null
          ? const Text('Anak belum menyelesaikan modul Kenali Diriku. Ajak anak mencobanya di Child Mode!', style: TextStyle(color: MajorFitColors.textMuted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dominant.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: dominant.map((d) => StatusBadge(label: '${d['name']} (${d['score']}%)', color: interestCategoryColor(d['code']?.toString()))).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                if (summaryModel != null && summaryModel.hasCompactContent) ...[
                  ParentActivitySummaryPanel(
                    model: summaryModel,
                    accentColor: summaryTone.accent,
                    surfaceTint: summaryTone.tint,
                    compact: true,
                  ),
                  const SizedBox(height: 14),
                ],
                ...details.map((d) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ScoreProgressBar(
                        label: d['domain_name']?.toString() ?? '',
                        value: asDouble(d['normalized_score']),
                        color: interestCategoryColor(d['domain_code']?.toString()),
                      ),
                    )),
              ],
            ),
    );
  }

  Widget _buildAbilityCard(Map<String, dynamic>? latest, List<Map<String, dynamic>> details) {
    final summaryModel = latest != null
        ? ParentActivitySummaryModel.fromResultMap({
            ...latest,
            'module_type': latest['module_type'] ?? 'ability_challenge',
          })
        : null;
    final summaryTone = ParentActivitySummaryPanel.resolveSummaryTone(
      summaryModel?.moduleType ?? 'ability_challenge',
    );
    return _panel(
      title: 'Profil Kemampuan Dasar (Asah Kemampuanku)',
      subtitle: latest != null ? 'Capaian Terbaru: ${asDouble(latest['overall_score']).toStringAsFixed(1)}%' : null,
      child: latest == null
          ? const Text('Anak belum mencoba tantangan Asah Kemampuanku. Ajak bermain teka-teki singkat di Child Mode!', style: TextStyle(color: MajorFitColors.textMuted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (summaryModel != null && summaryModel.hasCompactContent) ...[
                  ParentActivitySummaryPanel(
                    model: summaryModel,
                    accentColor: summaryTone.accent,
                    surfaceTint: summaryTone.tint,
                    compact: true,
                  ),
                  const SizedBox(height: 14),
                ],
                ...details.map((d) {
                  final cleanDetailNote = ActivitySummaryParser.sanitizeDisplayText(d['interpretation']);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScoreProgressBar(
                          label: d['domain_name']?.toString() ?? '',
                          value: asDouble(d['normalized_score']),
                          color: interestCategoryColor(d['domain_code']?.toString()),
                        ),
                        if (cleanDetailNote != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              cleanDetailNote,
                              style: const TextStyle(
                                fontSize: 14,
                                color: ParentPalette.textSecondary,
                                height: 1.48,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildAchievementsCard(List<Map<String, dynamic>> achievements) {
    return _panel(
      title: 'Lencana Pencapaian Anak (${achievements.length})',
      child: achievements.isEmpty
          ? const Text('Belum ada lencana terbuka. Lencana akan otomatis terbuka saat anak menyelesaikan aktivitas.', style: TextStyle(color: MajorFitColors.textMuted))
          : Wrap(
              spacing: 10,
              runSpacing: 10,
              children: achievements.map((a) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: MajorFitColors.amberSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: MajorFitColors.amberBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(illustrationIcon(a['icon_key']?.toString()), size: 18, color: MajorFitColors.amberPrimary),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(a['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          Text('+${asInt(a['stars_bonus'])} bintang', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildFavoriteCareersCard(List<Map<String, dynamic>> careers) {
    return _panel(
      title: 'Cita-Cita yang Disukai Anak (${careers.length})',
      child: careers.isEmpty
          ? const Text('Anak belum menyimpan profesi favorit di modul Jelajahi Cita-citaku.', style: TextStyle(color: MajorFitColors.textMuted))
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: careers.map((c) {
                final title = (c['kid_friendly_title']?.toString().isNotEmpty == true)
                    ? c['kid_friendly_title'].toString()
                    : (c['title']?.toString() ?? '');
                return StatusBadge.info(title, icon: Icons.favorite_rounded);
              }).toList(),
            ),
    );
  }

  Widget _buildActivitiesSection(ChildProfileModel child, Map<String, dynamic> data) {
    final interestHist = (data['interest_history'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final abilityHist = (data['ability_history'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final logs = (data['activity_logs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final allResults = [...interestHist, ...abilityHist];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          title: 'Riwayat Hasil Aktivitas ${child.nickname} (${allResults.length})',
          child: allResults.isEmpty
              ? const Text(
                  'Belum ada sesi aktivitas yang diselesaikan.',
                  style: TextStyle(color: ParentPalette.textMuted, fontSize: 15),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(allResults.length, (index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: index == allResults.length - 1 ? 0 : 12),
                      child: ParentActivityHistoryCard(result: allResults[index]),
                    );
                  }),
                ),
        ),
        const SizedBox(height: 18),
        _panel(
          title: 'Linimasa Aktivitas Anak (${logs.length})',
          child: logs.isEmpty
              ? const Text(
                  'Belum ada catatan aktivitas.',
                  style: TextStyle(color: ParentPalette.textMuted, fontSize: 15),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(logs.length, (index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: index == logs.length - 1 ? 0 : 10),
                      child: ParentActivityTimelineCard(log: logs[index]),
                    );
                  }),
                ),
        ),
      ],
    );
  }

  Widget _buildReportsSection(ChildProfileModel child, Map<String, dynamic> data) {
    final reports = (data['reports'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          title: 'Buat Laporan Perkembangan Baru untuk ${child.nickname}',
          subtitle: 'Sistem akan merangkum hasil eksplorasi minat, kemampuan, bintang, dan rencana aksi orang tua',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _actionBusy ? null : () => _generateReport(7),
                icon: const Icon(Icons.summarize_outlined, size: 17),
                label: const Text('Laporan 7 Hari'),
              ),
              FilledButton.icon(
                onPressed: _actionBusy ? null : () => _generateReport(30),
                icon: const Icon(Icons.assignment_add, size: 17),
                label: const Text('Laporan 30 Hari (Bulanan)'),
              ),
              OutlinedButton.icon(
                onPressed: _actionBusy ? null : () => _generateReport(90),
                icon: const Icon(Icons.calendar_month_outlined, size: 17),
                label: const Text('Laporan 90 Hari (Triwulan)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (reports.isEmpty)
          EmptyStateView(
            icon: Icons.assignment_outlined,
            title: 'Belum Ada Laporan Tersimpan',
            description: 'Klik tombol di atas untuk menyusun laporan perkembangan pertama bagi ${child.nickname}.',
          )
        else
          ...reports.map((rep) {
            final actions = (rep['parent_action_items'] as List?)?.map((e) => e.toString()).toList() ?? [];
            final interestSnap = rep['interest_snapshot'] as Map<String, dynamic>?;
            final abilitySnap = rep['ability_snapshot'] as Map<String, dynamic>?;
            final domCats = (interestSnap?['dominant_categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
            final periodStart = formatIsoDate(rep['period_start']?.toString());
            final periodEnd = formatIsoDate(rep['period_end']?.toString());
            final generatedAt = formatIsoDate(rep['generated_at']?.toString(), withTime: true);
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        const RuangTumbuhLogo(
                          variant: RuangTumbuhLogoVariant.horizontal,
                          height: 24,
                          maxWidth: 130,
                        ),
                        Text(
                          'Laporan Resmi Keluarga',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ParentPalette.textMuted.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: ParentPalette.divider),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rep['period_label']?.toString() ?? 'Laporan Perkembangan', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          const SizedBox(height: 2),
                          Text(
                            'Rentang data: $periodStart s.d. $periodEnd • Dibuat: $generatedAt',
                            style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          StatusBadge.info('Kelas ${rep['grade_level_snapshot']} SD'),
                          StatusBadge.success('${asInt(rep['activities_completed'])} aktivitas'),
                          StatusBadge.warning('+${asInt(rep['stars_earned'])} bintang'),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(rep['growth_notes']?.toString() ?? '', style: const TextStyle(fontSize: 13.5, height: 1.5, color: MajorFitColors.textPrimary)),
                  if (interestSnap != null || abilitySnap != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MajorFitColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: MajorFitColors.border),
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          if (domCats.isNotEmpty)
                            StatusBadge.info(
                              'Sumber Minat (#${interestSnap?['result_id'] ?? '-'}): ${domCats.take(2).map((d) => d['name']).join(' & ')}',
                            ),
                          if (abilitySnap != null)
                            StatusBadge.success(
                              'Sumber Kemampuan (#${abilitySnap['result_id'] ?? '-'}): ${asDouble(abilitySnap['overall_score']).toStringAsFixed(1)}%',
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (actions.isNotEmpty) ...[
                    const Divider(height: 22),
                    const Text('Rencana Aksi Pendampingan Orang Tua:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    ...actions.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_rounded, size: 16, color: MajorFitColors.success),
                              const SizedBox(width: 8),
                              Expanded(child: Text(item, style: const TextStyle(fontSize: 13, height: 1.4))),
                            ],
                          ),
                        )),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildRecommendationsSection(ChildProfileModel child, Map<String, dynamic> data) {
    final rec = data['recommendation'] as Map<String, dynamic>?;
    final homeRecEnvelope = data['home_activity_recommendations'] as Map<String, dynamic>?;
    final homeActs = (rec?['home_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final tips = (rec?['learning_tips'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final careers = (rec?['suggested_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final hasAnyHomeActivities = ((homeRecEnvelope?['items'] as List?)?.isNotEmpty == true) || homeActs.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _panel(
          title: 'Ringkasan Rekomendasi Pendampingan ${child.nickname}',
          subtitle: 'Kelas ${child.gradeLevel} SD (${gradeBandLabel(child.gradeBand)})',
          action: OutlinedButton.icon(
            onPressed: _actionBusy ? null : _refreshRecommendation,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(_actionBusy ? 'Memperbarui...' : 'Perbarui Rekomendasi'),
          ),
          child: (rec == null && !hasAnyHomeActivities)
              ? const Text(
                  'Rekomendasi akan terbentuk otomatis setelah anak menyelesaikan minimal 1 aktivitas Kenali Diriku atau Asah Kemampuanku.',
                  style: TextStyle(color: MajorFitColors.textMuted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rec != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MajorFitColors.blueSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.blueSoft),
                        ),
                        child: Text(rec['summary']?.toString() ?? '', style: const TextStyle(fontSize: 14, height: 1.55)),
                      )
                    else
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
                            const Icon(Icons.explore_outlined, size: 20, color: MajorFitColors.accentDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${child.nickname} belum menyelesaikan aktivitas Kenali Diriku atau Asah Kemampuanku. Sembari menunggu data personalisasi, orang tua dapat mencoba 7 ide kegiatan eksplorasi awal yang disesuaikan untuk Kelas ${child.gradeBand} SD di bawah ini.',
                                style: const TextStyle(fontSize: 13.5, height: 1.5, color: MajorFitColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    if (hasAnyHomeActivities)
                      HomeActivityRecommendationsSection(
                        child: child,
                        envelope: homeRecEnvelope,
                        fallbackItems: homeActs,
                      ),
                    if (tips.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text('Tips Pendampingan Belajar Orang Tua', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 10),
                      ...tips.map((tip) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.lightbulb_rounded, size: 18, color: MajorFitColors.accentDark),
                                const SizedBox(width: 8),
                                Expanded(child: Text(tip, style: const TextStyle(fontSize: 13.5, height: 1.45))),
                              ],
                            ),
                          )),
                    ],
                    if (careers.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Inspirasi Profesi untuk Dikenalkan Sambil Bercerita', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: careers.map((c) => SizedBox(
                              width: 280,
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: MajorFitColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: MajorFitColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    StatusBadge.neutral(c['category']?.toString() ?? ''),
                                    const SizedBox(height: 6),
                                    Text(
                                      c['description']?.toString() ?? '',
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            )).toList(),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _panel({required String title, String? subtitle, Widget? action, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: ParentPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ParentPalette.border),
        boxShadow: MajorFitElevation.cardWarm,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: title, subtitle: subtitle, action: action),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
