import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../widgets/child_helpers.dart';

class ChildDashboardPage extends ConsumerStatefulWidget {
  final int childId;

  const ChildDashboardPage({super.key, required this.childId});

  @override
  ConsumerState<ChildDashboardPage> createState() => _ChildDashboardPageState();
}

class _ChildDashboardPageState extends ConsumerState<ChildDashboardPage> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChildDashboardPage oldWidget) {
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
      final res = await ref.read(apiClientProvider).get('/children/${widget.childId}/dashboard');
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
    if (_loading) return const LoadingView(message: 'Menyiapkan arena petualanganmu...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) return const EmptyStateView(icon: Icons.rocket_launch_rounded, title: 'Data Kosong', description: 'Coba muat ulang halaman.');

    final child = _data!['child'] as Map<String, dynamic>? ?? {};
    final stats = _data!['stats'] as Map<String, dynamic>? ?? {};
    final latestInterest = _data!['latest_interest'] as Map<String, dynamic>?;
    final latestAbility = _data!['latest_ability'] as Map<String, dynamic>?;
    final recentBadges = (_data!['recent_badges'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final nickname = child['nickname']?.toString() ?? 'Teman';
    final gradeBand = child['grade_band']?.toString() ?? '3-4';
    final isLower = gradeBand == '1-2';
    final audioOn = child['audio_enabled'] != false;
    final palette = childThemePalette(child['theme_color']?.toString());

    final welcomeNarration = isLower
        ? 'Halo $nickname! Selamat datang di MajorFit! Yuk pilih petualangan hari ini: Kenali Diriku, Asah Kemampuanku, atau Jelajahi Cita-citaku!'
        : 'Halo $nickname! Ayo lanjutkan petualangan menemukan minat, mengasah kemampuan, dan mengenal cita-cita seru hari ini!';

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cheerful Hero Welcome Banner
            Container(
              padding: EdgeInsets.all(isLower ? 26 : 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.primary, palette.deep],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChildAvatarBadge(avatarCode: child['avatar_code']?.toString(), size: isLower ? 76 : 64),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isLower ? 'Halo, $nickname! 👋' : 'Semangat Belajar, $nickname!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isLower ? 26 : 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isLower
                                  ? 'Pilih kotak warna-warni di bawah untuk mulai bermain dan mengumpulkan bintang!'
                                  : 'Ayo kenali hobimu, pecahkan tantangan seru, dan kumpulkan bintang serta lencana hebat!',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: isLower ? 15 : 14,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (audioOn)
                    AudioNarrationButton(
                      text: welcomeNarration,
                      label: isLower ? 'Dengarkan Sapaan' : 'Bacakan',
                      large: isLower,
                      color: Colors.white,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Kid-Friendly Stats Row
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 820 ? 4 : 2;
                final w = (c.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _KidStatPill(
                      width: w,
                      icon: Icons.star_rounded,
                      color: const Color(0xFFD97706),
                      bg: const Color(0xFFFEF3C7),
                      value: '${asInt(stats['total_stars'])}',
                      label: 'Bintangku',
                    ),
                    _KidStatPill(
                      width: w,
                      icon: Icons.check_circle_rounded,
                      color: const Color(0xFF059669),
                      bg: const Color(0xFFD1FAE5),
                      value: '${asInt(stats['activities_completed'])}',
                      label: 'Misi Selesai',
                    ),
                    _KidStatPill(
                      width: w,
                      icon: Icons.emoji_events_rounded,
                      color: const Color(0xFF7C3AED),
                      bg: const Color(0xFFEDE9FE),
                      value: '${asInt(stats['badges_unlocked'])}/${asInt(stats['badges_total'])}',
                      label: 'Lencana',
                    ),
                    _KidStatPill(
                      width: w,
                      icon: Icons.favorite_rounded,
                      color: const Color(0xFFE11D48),
                      bg: const Color(0xFFFFE4E6),
                      value: '${asInt(stats['favorite_careers'])}',
                      label: 'Cita-Cita Favorit',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),

            // Main Adaptive Adventure Menu Cards
            Text(
              isLower ? 'Pilih Permainan Hari Ini:' : 'Arena Petualangan MajorFit',
              style: TextStyle(fontSize: isLower ? 21 : 18, fontWeight: FontWeight.w800, color: palette.deep),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = isLower
                    ? (c.maxWidth >= 780 ? 2 : 1)
                    : (c.maxWidth >= 960 ? 3 : (c.maxWidth >= 600 ? 2 : 1));
                final w = (c.maxWidth - (cols - 1) * 16) / cols;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _AdventureCard(
                      width: w,
                      large: isLower,
                      title: 'Kenali Diriku',
                      subtitle: isLower
                          ? 'Pilih gambar kegiatan yang paling kamu sukai!'
                          : 'Temukan hobi dan bidang minat yang paling bikin kamu semangat!',
                      cta: 'Ayo Mulai!',
                      icon: Icons.favorite_rounded,
                      color: const Color(0xFF9333EA),
                      bg: const Color(0xFFFAF5FF),
                      onTap: () => context.go('/child/${widget.childId}/kenali-diriku'),
                    ),
                    _AdventureCard(
                      width: w,
                      large: isLower,
                      title: 'Asah Kemampuanku',
                      subtitle: isLower
                          ? 'Main tebak angka, huruf, dan gambar seru!'
                          : 'Pecahkan teka-teki logika, berhitung, bahasa, dan bentuk!',
                      cta: 'Main Tantangan!',
                      icon: Icons.extension_rounded,
                      color: const Color(0xFF0D9488),
                      bg: const Color(0xFFF0FDFA),
                      onTap: () => context.go('/child/${widget.childId}/asah-kemampuanku'),
                    ),
                    _AdventureCard(
                      width: w,
                      large: isLower,
                      title: 'Jelajahi Cita-citaku',
                      subtitle: isLower
                          ? 'Kenalan dengan dokter, astronot, guru, dan profesi keren!'
                          : 'Eksplorasi profesi masa depan, fakta seru, dan simpan cita-citamu!',
                      cta: 'Lihat Cita-Cita!',
                      icon: Icons.rocket_launch_rounded,
                      color: const Color(0xFFEA580C),
                      bg: const Color(0xFFFFF7ED),
                      onTap: () => context.go('/child/${widget.childId}/cita-citaku'),
                    ),
                    _AdventureCard(
                      width: w,
                      large: isLower,
                      title: 'Pencapaian & Lencana',
                      subtitle: 'Lihat koleksi bintang dan lencana keren yang sudah kamu kumpulkan!',
                      cta: 'Lihat Lencana',
                      icon: Icons.emoji_events_rounded,
                      color: const Color(0xFFD97706),
                      bg: const Color(0xFFFFFBEB),
                      onTap: () => context.go('/child/${widget.childId}/pencapaian'),
                    ),
                    _AdventureCard(
                      width: w,
                      large: isLower,
                      title: 'Riwayat Petualanganku',
                      subtitle: 'Lihat kembali misi seru yang pernah kamu selesaikan.',
                      cta: 'Buka Riwayat',
                      icon: Icons.auto_stories_rounded,
                      color: const Color(0xFF0284C7),
                      bg: const Color(0xFFF0F9FF),
                      onTap: () => context.go('/child/${widget.childId}/riwayat'),
                    ),
                  ],
                );
              },
            ),

            // Kid Praise & Latest Discovery
            if (latestInterest != null || latestAbility != null || recentBadges.isNotEmpty) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan Hebat $nickname ✨',
                      style: TextStyle(fontSize: isLower ? 19 : 16.5, fontWeight: FontWeight.w800, color: palette.deep),
                    ),
                    const SizedBox(height: 12),
                    if (latestInterest != null && (latestInterest['kid_feedback']?.toString() ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '💜 ${latestInterest['kid_feedback']}',
                          style: TextStyle(fontSize: isLower ? 15.5 : 14, height: 1.45),
                        ),
                      ),
                    if (latestAbility != null && (latestAbility['kid_feedback']?.toString() ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          '🧩 ${latestAbility['kid_feedback']}',
                          style: TextStyle(fontSize: isLower ? 15.5 : 14, height: 1.45),
                        ),
                      ),
                    if (recentBadges.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: recentBadges.map((b) => Chip(
                              avatar: Icon(illustrationIcon(b['icon_key']?.toString()), size: 17, color: MajorFitColors.amberPrimary),
                              backgroundColor: MajorFitColors.amberSurface,
                              side: const BorderSide(color: MajorFitColors.amberBorder),
                              label: Text(b['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                            )).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KidStatPill extends StatelessWidget {
  final double width;
  final IconData icon;
  final Color color;
  final Color bg;
  final String value;
  final String label;

  const _KidStatPill({
    required this.width,
    required this.icon,
    required this.color,
    required this.bg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: color)),
                  Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: MajorFitColors.textSecondary), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdventureCard extends StatelessWidget {
  final double width;
  final bool large;
  final String title;
  final String subtitle;
  final String cta;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _AdventureCard({
    required this.width,
    required this.large,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(large ? 22 : 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: color.withValues(alpha: 0.35), width: 1.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(large ? 14 : 11),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: large ? 32 : 24),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: large ? 21 : 17.5,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: large ? 15 : 13.5,
                    color: MajorFitColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: large ? 18 : 14, vertical: large ? 11 : 8),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          cta,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: large ? 15 : 13),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 17),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
