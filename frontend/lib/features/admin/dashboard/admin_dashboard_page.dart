import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  String _period = '30d';
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/sd/dashboard', queryParameters: {'period': _period});
      if (!mounted) return;
      setState(() {
        _data = res['data'] as Map<String, dynamic>?;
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

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const DelayedSkeletonView(
        tone: SkeletonTone.neutral,
        semanticLabel: 'Memuat statistik platform RuangTumbuh SD...',
        padding: EdgeInsets.all(24),
        skeleton: AdminDashboardSkeleton(),
      );
    }
    if (_error != null && _data == null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) return const EmptyStateView(icon: Icons.analytics_outlined, title: 'Data Tidak Tersedia', description: 'Tidak ada data statistik.');

    final kpis = _data!['kpis'] as Map<String, dynamic>? ?? {};
    final childrenByGrade = (_data!['children_by_grade'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final childrenByBand = (_data!['children_by_band'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final interestDist = (_data!['interest_distribution'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final abilityAvg = (_data!['ability_averages'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topCareers = (_data!['top_favorited_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final trend = (_data!['activity_trend'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final recentAudits = (_data!['recent_admin_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final isWide = MediaQuery.of(context).size.width >= 1040;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineRefreshBar(isRefreshing: _loading, label: 'Memperbarui statistik platform...'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: BoxDecoration(
                color: AdminPalette.surface,
                borderRadius: BorderRadius.circular(MajorFitRadius.md),
                border: Border.all(color: AdminPalette.border),
                boxShadow: MajorFitElevation.hairline,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: MajorFitColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Text(
                            'RINGKASAN OPERASIONAL • RUANGTUMBUH SD',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AdminPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Dashboard Statistik RuangTumbuh SD (Kelas 1–6)',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Pemantauan real-time akun orang tua, profil anak SD, aktivitas minat & kemampuan, serta panduan pendampingan',
                        style: TextStyle(fontSize: 13, color: AdminPalette.textMuted),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AdminPalette.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AdminPalette.border),
                    ),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final p in [('7d', '7 Hari'), ('30d', '30 Hari'), ('90d', '90 Hari'), ('all', 'Semua')])
                          ChoiceChip(
                            label: Text(p.$2),
                            selected: _period == p.$1,
                            showCheckmark: false,
                            selectedColor: AdminPalette.primary,
                            backgroundColor: Colors.transparent,
                            side: BorderSide.none,
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _period == p.$1 ? Colors.white : AdminPalette.textSecondary,
                            ),
                            onSelected: (_) {
                              setState(() => _period = p.$1);
                              _load();
                            },
                          ),
                        IconButton(
                          tooltip: 'Muat Ulang',
                          visualDensity: VisualDensity.compact,
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded, size: 19, color: AdminPalette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 6 SD KPI Cards
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 1100 ? 6 : (c.maxWidth >= 700 ? 3 : 2);
                final w = (c.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Akun Orang Tua',
                        value: '${asInt(kpis['total_parents'])}',
                        helper: '${asInt(kpis['active_parents'])} akun aktif',
                        icon: Icons.family_restroom_outlined,
                        iconColor: MajorFitColors.navy,
                        onTap: () => context.go('/admin/parents'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Profil Anak SD',
                        value: '${asInt(kpis['total_children'])}',
                        helper: 'Kelas 1–6 SD aktif',
                        icon: Icons.child_care_outlined,
                        iconColor: MajorFitColors.blue,
                        onTap: () => context.go('/admin/children'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Kenali Diriku',
                        value: '${asInt(kpis['interest_completed'])}',
                        helper: 'Sesi minat selesai',
                        icon: Icons.favorite_outline_rounded,
                        iconColor: MajorFitColors.violet,
                        onTap: () => context.go('/admin/sd-interests'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Asah Kemampuan',
                        value: '${asInt(kpis['ability_completed'])}',
                        helper: 'Tantangan selesai',
                        icon: Icons.extension_outlined,
                        iconColor: MajorFitColors.teal,
                        onTap: () => context.go('/admin/sd-challenges'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Tingkat Selesai',
                        value: '${asDouble(kpis['completion_rate']).toStringAsFixed(1)}%',
                        helper: '${asInt(kpis['completed_attempts'])}/${asInt(kpis['total_attempts'])} sesi tuntas',
                        icon: Icons.task_alt_rounded,
                        iconColor: MajorFitColors.success,
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Panduan Terbit',
                        value: '${asInt(kpis['published_guides'])}',
                        helper: '${asInt(kpis['total_activities_available'])} aktivitas aktif',
                        icon: Icons.menu_book_outlined,
                        iconColor: MajorFitColors.accentDark,
                        onTap: () => context.go('/admin/parent-guides'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Children Demographic by Grade 1-6 & Grade Bands
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Distribusi Siswa SD Berdasarkan Kelas & Kelompok Usia',
                    subtitle: 'Pemetaan profil anak aktif untuk memastikan keseimbangan konten Kelas 1–2, 3–4, dan 5–6',
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ...childrenByBand.map((b) => StatusBadge.info('Kelompok ${b['grade_band']}: ${asInt(b['total'])} anak')),
                      ...childrenByGrade.map((g) => StatusBadge.neutral('Kelas ${g['grade_level']} SD: ${asInt(g['total'])}')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Charts Row: SD Interest Distribution + SD Ability Averages
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildInterestChart(interestDist)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildAbilityChart(abilityAvg)),
                ],
              )
            else ...[
              _buildInterestChart(interestDist),
              const SizedBox(height: 16),
              _buildAbilityChart(abilityAvg),
            ],
            const SizedBox(height: 20),

            _buildTrendChart(trend),
            const SizedBox(height: 20),

            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: _buildTopCareersCard(topCareers)),
                  const SizedBox(width: 16),
                  Expanded(flex: 5, child: _buildRecentAuditCard(recentAudits)),
                ],
              )
            else ...[
              _buildTopCareersCard(topCareers),
              const SizedBox(height: 16),
              _buildRecentAuditCard(recentAudits),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInterestChart(List<Map<String, dynamic>> dist) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Distribusi Kategori Minat SD',
            subtitle: 'Rata-rata skor ternormalisasi dari modul Kenali Diriku',
          ),
          const SizedBox(height: 16),
          if (dist.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: Text('Belum ada hasil Kenali Diriku pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))),
            )
          else
            Column(
              children: dist.map((d) {
                final code = d['code']?.toString() ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScoreProgressBar(
                    label: '${d['name']} ($code) • ${asInt(d['dominant_count'])} dominan',
                    value: asDouble(d['average_score']),
                    color: interestCategoryColor(code),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildAbilityChart(List<Map<String, dynamic>> avgs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Rata-Rata Tantangan Kemampuan SD',
            subtitle: 'Capaian anak di domain Literasi, Numerasi, Logika, Spasial',
          ),
          const SizedBox(height: 16),
          if (avgs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: Text('Belum ada hasil Asah Kemampuanku pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))),
            )
          else
            Column(
              children: avgs.map((d) {
                final code = d['code']?.toString() ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScoreProgressBar(
                    label: '${d['name']} • ${asInt(d['sample_count'])} sampel',
                    value: asDouble(d['average_score']),
                    color: interestCategoryColor(code),
                    trailingText: '${asDouble(d['average_score']).toStringAsFixed(1)}%',
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildTrendChart(List<Map<String, dynamic>> trend) {
    final maxY = trend.fold<double>(
      4,
      (prev, e) {
        final m = [
          asDouble(e['new_parents']),
          asDouble(e['new_children']),
          asDouble(e['completed_activities']),
        ].reduce((a, b) => a > b ? a : b);
        return m > prev ? m + 2 : prev;
      },
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tren Pertumbuhan Keluarga & Aktivitas Anak', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('Pendaftaran orang tua, profil anak baru, dan aktivitas diselesaikan harian', style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                ],
              ),
              const Wrap(
                spacing: 10,
                children: [
                  StatusBadge(label: 'Orang Tua Baru', color: MajorFitColors.navy),
                  StatusBadge(label: 'Profil Anak', color: MajorFitColors.blue),
                  StatusBadge(label: 'Aktivitas Selesai', color: MajorFitColors.success),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= trend.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(trend[i]['label']?.toString() ?? '', style: const TextStyle(fontSize: 10.5, color: MajorFitColors.textMuted)),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.navy,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['new_parents']))),
                  ),
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.blue,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['new_children']))),
                  ),
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.success,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['completed_activities']))),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopCareersCard(List<Map<String, dynamic>> careers) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Cita-Cita Paling Banyak Difavoritkan Anak',
              action: TextButton(onPressed: () => context.go('/admin/careers'), child: const Text('Kelola Profesi')),
            ),
            const SizedBox(height: 12),
            if (careers.isEmpty)
              const Text('Belum ada cita-cita difavoritkan oleh anak SD.', style: TextStyle(color: MajorFitColors.textMuted))
            else
              ...careers.map((c) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(c['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(c['category']?.toString() ?? ''),
                    trailing: StatusBadge.warning('${asInt(c['total_saved'])} favorit'),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAuditCard(List<Map<String, dynamic>> logs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Aktivitas Administrasi Terbaru',
            action: TextButton(onPressed: () => context.go('/admin/audit-logs'), child: const Text('Audit Log')),
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            const Text('Belum ada catatan audit log.', style: TextStyle(color: MajorFitColors.textMuted))
          else
            ...logs.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.history_rounded, size: 17, color: MajorFitColors.navy),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l['description']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                            Text(
                              '${l['actor_name'] ?? 'Admin'} • ${l['action'] ?? ''} • ${formatIsoDate(l['created_at']?.toString(), withTime: true)}',
                              style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}
