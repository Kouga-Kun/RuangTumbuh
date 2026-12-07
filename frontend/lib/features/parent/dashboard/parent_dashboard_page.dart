import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../child/widgets/child_helpers.dart';

class ParentDashboardPage extends ConsumerStatefulWidget {
  const ParentDashboardPage({super.key});

  @override
  ConsumerState<ParentDashboardPage> createState() => _ParentDashboardPageState();
}

class _ParentDashboardPageState extends ConsumerState<ParentDashboardPage> {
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
      final res = await ref.read(apiClientProvider).get('/parent/dashboard');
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

  void _openChildMode(int childId) {
    enterChildModeSession(ref, childId);
    context.go('/child/$childId/dashboard');
  }

  void _openChildProgress(int childId, {String route = '/parent/progress'}) {
    ref.read(selectedChildIdProvider.notifier).state = childId;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat ringkasan perkembangan keluarga...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) {
      return const EmptyStateView(
        icon: Icons.family_restroom_rounded,
        title: 'Belum Ada Data',
        description: 'Silakan muat ulang halaman Dashboard Orang Tua.',
      );
    }

    final parent = _data!['parent'] as Map<String, dynamic>? ?? {};
    final summary = _data!['summary'] as Map<String, dynamic>? ?? {};
    final children = (_data!['children'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final recentLogs = (_data!['recent_family_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final guides = (_data!['featured_guides'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final isWide = MediaQuery.of(context).size.width >= 980;
    final hasPin = parent['has_pin'] == true;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Welcome Hero Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MajorFitColors.navy, Color(0xFF1E40AF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: MajorFitTheme.subtleShadow,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'MajorFit SD • Pendampingan Potensi Anak Kelas 1–6',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Halo, ${parent['name'] ?? 'Orang Tua'}!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pilih profil anak di bawah untuk memulai Child Mode bersama buah hati, atau pantau perkembangan minat, kemampuan, dan rekomendasi belajar dari rumah.',
                          style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => context.go('/parent/children'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MajorFitColors.accent,
                          foregroundColor: MajorFitColors.navyDark,
                        ),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Kelola Profil Anak'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/parent/guides'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: const Text('Panduan Orang Tua'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (!hasPin) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: MajorFitColors.warningSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.amberBorder),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_outline_rounded, color: MajorFitColors.amberDeep, size: 20),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Disarankan mengatur PIN Orang Tua (4–6 digit) agar anak tidak keluar dari Child Mode secara tidak sengaja.',
                            style: TextStyle(color: MajorFitColors.amberDeep, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => context.go('/parent/settings'),
                      child: const Text('Atur PIN Sekarang'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // 4 Family KPI Cards
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Profil Anak Aktif',
                        value: '${asInt(summary['total_children'])}',
                        helper: 'Dikelola dalam satu akun keluarga',
                        icon: Icons.child_care_rounded,
                        iconColor: MajorFitColors.blue,
                        onTap: () => context.go('/parent/children'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Total Bintang Anak',
                        value: '${asInt(summary['total_stars_all_children'])}',
                        helper: 'Bintang apresiasi dari seluruh aktivitas',
                        icon: Icons.star_rounded,
                        iconColor: MajorFitColors.accentDark,
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Aktivitas Selesai',
                        value: '${asInt(summary['total_activities_completed'])}',
                        helper: 'Kenali Diriku & Asah Kemampuanku',
                        icon: Icons.task_alt_rounded,
                        iconColor: MajorFitColors.success,
                        onTap: () => context.go('/parent/activities'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Lencana Diraih',
                        value: '${asInt(summary['total_badges_unlocked'])}',
                        helper: 'Pencapaian positif buah hati',
                        icon: Icons.emoji_events_rounded,
                        iconColor: MajorFitColors.violet,
                        onTap: () => context.go('/parent/progress'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Multi-Child Profile Cards Section
            SectionHeader(
              title: 'Profil Anak & Akses Child Mode',
              subtitle: 'Setiap anak memiliki pengalaman belajar sesuai jenjang kelas SD dan riwayat perkembangan terpisah',
              action: FilledButton.icon(
                onPressed: () => context.go('/parent/children'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Profil Anak'),
              ),
            ),
            const SizedBox(height: 14),
            if (children.isEmpty)
              EmptyStateView(
                icon: Icons.child_friendly_rounded,
                title: 'Belum Ada Profil Anak',
                description: 'Tambahkan profil anak SD (Kelas 1–6) terlebih dahulu untuk memulai Child Mode dan memantau perkembangannya.',
                actionLabel: 'Tambah Profil Anak Pertama',
                onAction: () => context.go('/parent/children'),
              )
            else
              LayoutBuilder(
                builder: (ctx, c) {
                  final cols = c.maxWidth >= 1020 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
                  final w = (c.maxWidth - (cols - 1) * 16) / cols;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: children.map((child) {
                      return SizedBox(
                        width: w,
                        child: _ChildOverviewCard(
                          child: child,
                          onEnterChildMode: () => _openChildMode(asInt(child['id'])),
                          onViewProgress: () => _openChildProgress(asInt(child['id'])),
                          onViewRecommendations: () => _openChildProgress(asInt(child['id']), route: '/parent/recommendations'),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            const SizedBox(height: 24),

            // Bottom Row: Recent Family Timeline + Featured Parent Guides
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: _buildRecentActivitiesCard(recentLogs)),
                  const SizedBox(width: 18),
                  Expanded(flex: 5, child: _buildFeaturedGuidesCard(guides)),
                ],
              )
            else ...[
              _buildRecentActivitiesCard(recentLogs),
              const SizedBox(height: 18),
              _buildFeaturedGuidesCard(guides),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitiesCard(List<Map<String, dynamic>> logs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Aktivitas Keluarga Terbaru',
            action: TextButton(
              onPressed: () => context.go('/parent/activities'),
              child: const Text('Lihat Semua'),
            ),
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada aktivitas anak yang tercatat. Ajak buah hati mencoba Child Mode!',
                  style: TextStyle(color: MajorFitColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...logs.take(6).map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MajorFitColors.blueLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          l['event_type'] == 'badge_unlocked'
                              ? Icons.emoji_events_rounded
                              : l['event_type'] == 'career_favorited'
                                  ? Icons.favorite_rounded
                                  : Icons.stars_rounded,
                          size: 18,
                          color: MajorFitColors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l['child_nickname'] ?? 'Anak'}: ${l['title'] ?? ''}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            if ((l['subtitle']?.toString() ?? '').isNotEmpty)
                              Text(
                                l['subtitle'].toString(),
                                style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary),
                              ),
                            Text(
                              formatIsoDate(l['occurred_at']?.toString(), withTime: true),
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

  Widget _buildFeaturedGuidesCard(List<Map<String, dynamic>> guides) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Panduan Pendampingan Orang Tua',
            action: TextButton(
              onPressed: () => context.go('/parent/guides'),
              child: const Text('Buka Pustaka'),
            ),
          ),
          const SizedBox(height: 12),
          if (guides.isEmpty)
            const Text('Belum ada panduan tersedia.', style: TextStyle(color: MajorFitColors.textMuted))
          else
            ...guides.map((g) => InkWell(
                  onTap: () => context.go('/parent/guides'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MajorFitColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            StatusBadge.info(shortGradeBandLabel(g['target_grade_band']?.toString())),
                            StatusBadge.neutral('${asInt(g['read_time_minutes'], 4)} mnt baca'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          g['title']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.textPrimary),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          g['summary']?.toString() ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

class _ChildOverviewCard extends StatelessWidget {
  final Map<String, dynamic> child;
  final VoidCallback onEnterChildMode;
  final VoidCallback onViewProgress;
  final VoidCallback onViewRecommendations;

  const _ChildOverviewCard({
    required this.child,
    required this.onEnterChildMode,
    required this.onViewProgress,
    required this.onViewRecommendations,
  });

  @override
  Widget build(BuildContext context) {
    final palette = childThemePalette(child['theme_color']?.toString());
    final latestInterest = child['latest_interest'] as Map<String, dynamic>?;
    final latestAbility = child['latest_ability'] as Map<String, dynamic>?;
    final domCats = (latestInterest?['dominant_categories'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
        boxShadow: MajorFitTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ChildAvatarBadge(avatarCode: child['avatar_code']?.toString(), size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child['nickname']?.toString() ?? 'Anak',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: MajorFitColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Kelas ${child['grade_level']} SD • ${shortGradeBandLabel(child['grade_band']?.toString())}',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: palette.primary),
                    ),
                    if ((child['school_name']?.toString() ?? '').isNotEmpty)
                      Text(
                        child['school_name'].toString(),
                        style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: MajorFitColors.accentSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: MajorFitColors.accentDark, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${asInt(child['total_stars'])}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.amberDeep, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge.neutral('${asInt(child['activities_completed'])} Aktivitas'),
              StatusBadge.info('${asInt(child['achievements_count'])} Lencana'),
              StatusBadge.warning('${asInt(child['favorite_careers_count'])} Cita-Cita'),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.canvas,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (domCats.isNotEmpty) ...[
                  const Text('Minat Menonjol:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MajorFitColors.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: domCats.take(2).map((d) {
                      final color = interestCategoryColor(d['code']?.toString());
                      return StatusBadge(
                        label: d['name']?.toString() ?? '',
                        color: color,
                      );
                    }).toList(),
                  ),
                ] else
                  const Text(
                    'Belum menyelesaikan eksplorasi Kenali Diriku.',
                    style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                  ),
                const SizedBox(height: 8),
                if (latestAbility != null)
                  Text(
                    'Asah Kemampuanku terbaru: ${asDouble(latestAbility['overall_score']).toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: MajorFitColors.navy),
                  )
                else
                  const Text(
                    'Belum mencoba tantangan Asah Kemampuanku.',
                    style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onEnterChildMode,
              style: FilledButton.styleFrom(backgroundColor: palette.primary),
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: Text('Masuk Child Mode (${child['nickname']})'),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onViewProgress,
                icon: const Icon(Icons.insights_rounded, size: 16),
                label: const Text('Perkembangan'),
              ),
              TextButton.icon(
                onPressed: onViewRecommendations,
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
                label: const Text('Pendampingan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
