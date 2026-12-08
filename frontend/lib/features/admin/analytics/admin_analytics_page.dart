import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminAnalyticsPage extends ConsumerStatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  ConsumerState<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends ConsumerState<AdminAnalyticsPage> {
  String _period = '30d';
  Map<String, dynamic>? _sdReport;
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
      final api = ref.read(apiClientProvider);
      final res = await api.get('/admin/sd/dashboard', queryParameters: {'period': _period});
      if (!mounted) return;
      setState(() {
        _sdReport = res['data'] as Map<String, dynamic>?;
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Analitik & Laporan Platform RuangTumbuh SD',
            subtitle: 'Demografi kelas 1–6 SD, penyelesaian aktivitas anak, distribusi minat, kemampuan, kepribadian, dan cita-cita populer',
            action: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in [('7d', '7 Hari'), ('30d', '30 Hari'), ('90d', '90 Hari'), ('all', 'Semua')])
                  ChoiceChip(
                    label: Text(p.$2),
                    selected: _period == p.$1,
                    onSelected: (_) {
                      setState(() => _period = p.$1);
                      _load();
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_loading && _sdReport == null)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Menyusun laporan dan analitik dari database...',
              minPlaceholderHeight: 420,
              skeleton: AdminAnalyticsSkeleton(),
            )
          else if (_error != null && _sdReport == null)
            ErrorStateView(message: _error!, onRetry: _load)
          else ...[
            InlineRefreshBar(isRefreshing: _loading, label: 'Memperbarui laporan analitik...'),
            AnimatedOpacity(
              opacity: _loading ? 0.72 : 1.0,
              duration: const Duration(milliseconds: 160),
              child: _buildSdAnalytics(_sdReport ?? const {}),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSdAnalytics(Map<String, dynamic> data) {
    final kpis = data['kpis'] as Map<String, dynamic>? ?? {};
    final byBand = (data['children_by_band'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final byGrade = (data['children_by_grade'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final interest = (data['interest_distribution'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final ability = (data['ability_averages'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topCareers = (data['top_favorited_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topViewedCareers = (data['top_viewed_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SizedBox(
              width: 340,
              child: _card(
                title: 'Demografi Keluarga & Anak SD',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Orang Tua: ${asInt(kpis['total_parents'])} akun (${asInt(kpis['active_parents'])} aktif)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('Profil Anak SD: ${asInt(kpis['total_children'])} anak', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    const Text('Per Kelompok Jenjang:', style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 6, children: byBand.map((b) => StatusBadge.info('Kelas ${b['grade_band']}: ${b['total']}')).toList()),
                    const SizedBox(height: 10),
                    const Text('Per Kelas SD:', style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 6, children: byGrade.map((g) => StatusBadge.neutral('Kelas ${g['grade_level']}: ${g['total']}')).toList()),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 340,
              child: _card(
                title: 'Penyelesaian Aktivitas & Modul SD',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScoreProgressBar(
                      label: 'Tingkat Penyelesaian',
                      value: asDouble(kpis['completion_rate']),
                      color: MajorFitColors.success,
                    ),
                    const SizedBox(height: 12),
                    Text('Aktivitas SD: ${asInt(kpis['completed_attempts'])}/${asInt(kpis['total_attempts'])} sesi tuntas'),
                    const SizedBox(height: 5),
                    Text('Kenali Minatku (132): ${asInt(kpis['interest_132_completed'])} sesi tuntas'),
                    const SizedBox(height: 5),
                    Text('Kenali Kepribadianku: ${asInt(kpis['personality_completed'])} sesi tuntas'),
                    const SizedBox(height: 5),
                    Text('Asah Kemampuanku (600): ${asInt(kpis['ability_bank_completed'])} sesi tuntas'),
                    const SizedBox(height: 5),
                    Text('Konten Aktif: ${asInt(kpis['published_guides'])} panduan • ${asInt(kpis['home_activity_templates'])} kegiatan rumah • ${asInt(kpis['kid_visible_careers'])} profesi (${asInt(kpis['careers_mapped_11_domains'])} terpetakan 11 bidang)'),
                    const SizedBox(height: 5),
                    Text('Eksplorasi Profesi Dibuka: ${asInt(kpis['total_career_views'])} kali dilihat'),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 340,
              child: _card(
                title: 'Profesi Cita-Cita Terpopuler',
                child: topCareers.isEmpty
                    ? const Text('Belum ada cita-cita difavoritkan.', style: TextStyle(color: MajorFitColors.textMuted))
                    : Column(
                        children: topCareers.map((c) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(c['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(c['category']?.toString() ?? ''),
                              trailing: StatusBadge.warning('${asInt(c['total_saved'])} favorit'),
                            )).toList(),
                      ),
              ),
            ),
            SizedBox(
              width: 340,
              child: _card(
                title: 'Profesi Paling Sering Dieksplorasi',
                child: topViewedCareers.isEmpty
                    ? const Text('Belum ada riwayat pembukaan detail profesi.', style: TextStyle(color: MajorFitColors.textMuted))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Menunjukkan profesi yang pernah dilihat/dieksplorasi (bukan jaminan minat tetap).',
                            style: TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                          ),
                          const SizedBox(height: 6),
                          ...topViewedCareers.map((c) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(c['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${c['category'] ?? ''} • ${asInt(c['unique_children'])} anak'),
                                trailing: StatusBadge.info('${asInt(c['total_views'])}x dilihat'),
                              )),
                        ],
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _card(
          title: 'Distribusi Kategori Minat SD (Kenali Diriku)',
          child: interest.isEmpty
              ? const Text('Belum ada data minat pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))
              : Wrap(
                  spacing: 18,
                  runSpacing: 12,
                  children: interest.map((r) {
                    final code = r['code']?.toString() ?? '';
                    return SizedBox(
                      width: 280,
                      child: ScoreProgressBar(
                        label: '${r['name']} ($code) • ${asInt(r['dominant_count'])} dominan',
                        value: asDouble(r['average_score']),
                        color: interestCategoryColor(code),
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 18),
        _card(
          title: 'Rata-Rata Kemampuan Dasar SD (Asah Kemampuanku)',
          child: ability.isEmpty
              ? const Text('Belum ada data tantangan kemampuan pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))
              : Wrap(
                  spacing: 18,
                  runSpacing: 12,
                  children: ability.map((a) {
                    final code = a['code']?.toString() ?? '';
                    return SizedBox(
                      width: 280,
                      child: ScoreProgressBar(
                        label: '${a['name']} (${asInt(a['sample_count'])} sampel)',
                        value: asDouble(a['average_score']),
                        color: interestCategoryColor(code),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _card({required String title, required Widget child}) {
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
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
