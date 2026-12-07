import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/majorfit_components.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class ChildHistoryPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildHistoryPage({super.key, required this.childId});

  @override
  ConsumerState<ChildHistoryPage> createState() => _ChildHistoryPageState();
}

class _ChildHistoryPageState extends ConsumerState<ChildHistoryPage> {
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
  void didUpdateWidget(covariant ChildHistoryPage oldWidget) {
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
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/history');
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
        semanticLabel: 'Membuka buku catatan petualanganmu...',
        padding: EdgeInsets.all(22),
        skeleton: ChildHistorySkeleton(),
      );
    }
    if (_error != null && _data == null) {
      return ErrorStateView(message: _error!, onRetry: () => _load(clearExisting: true));
    }
    if (_data == null) return const EmptyStateView(icon: Icons.auto_stories_outlined, title: 'Kosong', description: 'Belum ada riwayat.');

    final results = (_data!['results'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final logs = (_data!['logs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final spec = ChildThemeExtension.of(context);
    return RefreshIndicator(
      onRefresh: () => _load(clearExisting: false),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineRefreshBar(isRefreshing: _loading, color: spec.primary),
            GeometricHeroBanner(
              gradientColors: spec.heroGradient,
              glowColor: spec.glowPrimary,
              borderRadius: MajorFitRadius.xxl,
              padding: const EdgeInsets.all(22),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buku Riwayat Petualanganku 📖',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Semua misi hebat dan bintang yang sudah kamu raih tersimpan rapi di sini!',
                    style: TextStyle(fontSize: 15.5, color: Colors.white, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (results.isEmpty && logs.isEmpty)
              const EmptyStateView(
                icon: Icons.auto_stories_rounded,
                title: 'Belum Ada Catatan Petualangan',
                description: 'Yuk selesaikan misi pertamamu di Kenali Diriku atau Asah Kemampuanku!',
              )
            else ...[
              if (results.isNotEmpty) ...[
                Text(
                  'Misi yang Sudah Selesai',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: spec.canvasTextColor),
                ),
                const SizedBox(height: 10),
                ...results.map((r) {
                  final act = r['activity'] as Map<String, dynamic>?;
                  final isInterest = r['module_type'] == 'interest_exploration';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              act?['kid_title']?.toString() ?? (isInterest ? 'Kenali Diriku' : 'Asah Kemampuanku'),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                            ),
                            StatusBadge.warning('+${asInt(r['stars_earned'])} Bintang ⭐'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(r['kid_feedback']?.toString() ?? '', style: const TextStyle(fontSize: 14, height: 1.45)),
                        const SizedBox(height: 6),
                        Text(formatIsoDate(r['calculated_at']?.toString(), withTime: true),
                            style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
              ],
              if (logs.isNotEmpty) ...[
                Text(
                  'Jejak Aktivitasku',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: spec.canvasTextColor),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: logs.map((l) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              radius: 16,
                              backgroundColor: Color(0xFFFEF3C7),
                              child: Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 18),
                            ),
                            title: Text(l['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            subtitle: Text(l['subtitle']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                            trailing: Text(formatIsoDate(l['occurred_at']?.toString(), withTime: true),
                                style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                          )).toList(),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
