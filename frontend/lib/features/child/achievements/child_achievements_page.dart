import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/majorfit_components.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../widgets/child_helpers.dart';

class ChildAchievementsPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildAchievementsPage({super.key, required this.childId});

  @override
  ConsumerState<ChildAchievementsPage> createState() => _ChildAchievementsPageState();
}

class _ChildAchievementsPageState extends ConsumerState<ChildAchievementsPage> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _load(clearExisting: true);
  }

  @override
  void didUpdateWidget(covariant ChildAchievementsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _load(clearExisting: true);
    }
  }

  Future<void> _load({bool clearExisting = false}) async {
    final seq = ++_requestSeq;
    setState(() {
      if (clearExisting) _data = null;
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/achievements');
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

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const DelayedSkeletonView(
        tone: SkeletonTone.child,
        semanticLabel: 'Membuka lemari lencanamu...',
        padding: EdgeInsets.all(22),
        skeleton: ChildAchievementsSkeleton(),
      );
    }
    if (_error != null && _data == null) {
      return ErrorStateView(message: _error!, onRetry: () => _load(clearExisting: true));
    }
    if (_data == null) return const EmptyStateView(icon: Icons.emoji_events_outlined, title: 'Kosong', description: 'Belum ada data pencapaian.');

    final totalStars = asInt(_data!['total_stars']);
    final unlockedCount = asInt(_data!['unlocked_count']);
    final totalCount = asInt(_data!['total_count'], 1);
    final badges = (_data!['badges'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final progress = totalCount > 0 ? (unlockedCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return RefreshIndicator(
      onRefresh: () => _load(clearExisting: false),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineRefreshBar(isRefreshing: _loading, color: const Color(0xFFD97706)),
            GeometricHeroBanner(
              gradientColors: const [Color(0xFFB45309), Color(0xFFD97706), Color(0xFFF59E0B)],
              glowColor: const Color(0xFFFEF08A),
              borderRadius: MajorFitRadius.xxl,
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 14,
                    runSpacing: 12,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pencapaian & Koleksi Lencanaku 🏆',
                            style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Selesaikan petualangan dan jelajahi cita-cita untuk membuka semua lencana!',
                            style: TextStyle(color: Colors.white, fontSize: 15, height: 1.45),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                          boxShadow: MajorFitElevation.card,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 24),
                            const SizedBox(width: 6),
                            Text(
                              '$totalStars Bintang',
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF78350F),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Progress Lencana: $unlockedCount dari $totalCount terbuka',
                    style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: MajorFitMotion.resolve(context, MajorFitMotion.progress),
                      curve: MajorFitMotion.standard,
                      builder: (_, val, _) => LinearProgressIndicator(
                        value: val,
                        minHeight: 13,
                        backgroundColor: Colors.white.withValues(alpha: 0.28),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: badges.map((b) {
                    final unlocked = b['unlocked'] == true;
                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: unlocked ? Colors.white : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: unlocked ? const Color(0xFFFCD34D) : MajorFitColors.border,
                            width: unlocked ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: unlocked ? const Color(0xFFFEF3C7) : const Color(0xFFE2E8F0),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                unlocked ? illustrationIcon(b['icon_key']?.toString()) : Icons.lock_outline_rounded,
                                color: unlocked ? const Color(0xFFD97706) : MajorFitColors.textMuted,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              b['title']?.toString() ?? '',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: unlocked ? MajorFitColors.textPrimary : MajorFitColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              b['description']?.toString() ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary, height: 1.4),
                            ),
                            const SizedBox(height: 10),
                            unlocked
                                ? StatusBadge.success('Terbuka (+${asInt(b['stars_bonus'])} ⭐)')
                                : StatusBadge.neutral('Bonus +${asInt(b['stars_bonus'])} ⭐'),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
