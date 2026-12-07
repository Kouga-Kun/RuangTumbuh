import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChildAchievementsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/achievements');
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
    if (_loading) return const LoadingView(message: 'Membuka lemari lencanamu...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) return const EmptyStateView(icon: Icons.emoji_events_outlined, title: 'Kosong', description: 'Belum ada data pencapaian.');

    final totalStars = asInt(_data!['total_stars']);
    final unlockedCount = asInt(_data!['unlocked_count']);
    final totalCount = asInt(_data!['total_count'], 1);
    final badges = (_data!['badges'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final progress = totalCount > 0 ? (unlockedCount / totalCount).clamp(0.0, 1.0) : 0.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFD97706), Color(0xFFF59E0B)]),
                borderRadius: BorderRadius.circular(22),
              ),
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
                          Text('Pencapaian & Koleksi Lencanaku 🏆', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                          SizedBox(height: 4),
                          Text('Selesaikan petualangan dan jelajahi cita-cita untuk membuka semua lencana!', style: TextStyle(color: Colors.white, fontSize: 13.5)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 24),
                            const SizedBox(width: 6),
                            Text('$totalStars Bintang', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF92400E))),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Progress Lencana: $unlockedCount dari $totalCount terbuka', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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
