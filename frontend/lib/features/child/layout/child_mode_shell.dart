import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../widgets/child_helpers.dart';

class ChildNavTab {
  final String label;
  final String shortLabel;
  final String suffix;
  final IconData icon;
  final Color color;

  const ChildNavTab({
    required this.label,
    required this.shortLabel,
    required this.suffix,
    required this.icon,
    required this.color,
  });
}

const List<ChildNavTab> kChildNavTabs = [
  ChildNavTab(
    label: 'Berandaku',
    shortLabel: 'Beranda',
    suffix: 'dashboard',
    icon: Icons.home_rounded,
    color: Color(0xFF0284C7),
  ),
  ChildNavTab(
    label: 'Kenali Diriku',
    shortLabel: 'Kenali Diri',
    suffix: 'kenali-diriku',
    icon: Icons.favorite_rounded,
    color: Color(0xFF9333EA),
  ),
  ChildNavTab(
    label: 'Asah Kemampuanku',
    shortLabel: 'Asah Hebat',
    suffix: 'asah-kemampuanku',
    icon: Icons.extension_rounded,
    color: Color(0xFF0D9488),
  ),
  ChildNavTab(
    label: 'Jelajahi Cita-citaku',
    shortLabel: 'Cita-cita',
    suffix: 'cita-citaku',
    icon: Icons.rocket_launch_rounded,
    color: Color(0xFFEA580C),
  ),
  ChildNavTab(
    label: 'Pencapaian',
    shortLabel: 'Lencana',
    suffix: 'pencapaian',
    icon: Icons.emoji_events_rounded,
    color: Color(0xFFD97706),
  ),
  ChildNavTab(
    label: 'Riwayatku',
    shortLabel: 'Riwayat',
    suffix: 'riwayat',
    icon: Icons.auto_stories_rounded,
    color: Color(0xFF059669),
  ),
];

class ChildModeShell extends ConsumerWidget {
  final int childId;
  final String currentLocation;
  final Widget child;

  const ChildModeShell({
    super.key,
    required this.childId,
    required this.currentLocation,
    required this.child,
  });

  ChildProfileModel? _resolveChild(UserModel? user) {
    if (user == null) return null;
    for (final c in user.children) {
      if (c.id == childId) return c;
    }
    return null;
  }

  Future<void> _requestParentExit(BuildContext context, WidgetRef ref) async {
    final unlocked = await showParentPinExitDialog(context, ref);
    if (unlocked && context.mounted) {
      context.go('/parent/dashboard');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final childProfile = _resolveChild(user);
    final palette = childThemePalette(childProfile?.themeColor);
    final isLower = childProfile?.isLowerGrade ?? false;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: Column(
        children: [
          // Cheerful Top Bar
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width >= 840 ? 24 : 14,
              vertical: isLower ? 14 : 11,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: palette.border, width: 1.5)),
              boxShadow: [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ChildAvatarBadge(
                      avatarCode: childProfile?.avatarCode,
                      size: isLower ? 46 : 42,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                childProfile?.nickname ?? 'Child Mode',
                                style: TextStyle(
                                  fontSize: isLower ? 18 : 17,
                                  fontWeight: FontWeight.w800,
                                  color: palette.deep,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: palette.soft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  'Kelas ${childProfile?.gradeLevel ?? '-'} SD',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Mode Petualangan Anak • MajorFit SD',
                            style: TextStyle(fontSize: 11.5, color: palette.deep.withValues(alpha: 0.65)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 19),
                          const SizedBox(width: 5),
                          Text(
                            '${childProfile?.totalStars ?? 0} Bintang',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _requestParentExit(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F294A),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        backgroundColor: const Color(0xFFF8FAFC),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.lock_outline_rounded, size: 16),
                      label: Text(width >= 520 ? 'Mode Orang Tua' : 'Orang Tua', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Adaptive Colorful Navigation Strip
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: width >= 840 ? 24 : 12, vertical: 10),
            color: palette.soft.withValues(alpha: 0.55),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: kChildNavTabs.map((tab) {
                  final route = '/child/$childId/${tab.suffix}';
                  final selected = currentLocation == route || currentLocation.startsWith('$route/');
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Material(
                      color: selected ? tab.color : Colors.white,
                      borderRadius: BorderRadius.circular(isLower ? 18 : 14),
                      elevation: selected ? 2 : 0,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(isLower ? 18 : 14),
                        onTap: () => context.go(route),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isLower ? 18 : 14,
                            vertical: isLower ? 12 : 9,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(isLower ? 18 : 14),
                            border: Border.all(
                              color: selected ? tab.color : tab.color.withValues(alpha: 0.25),
                              width: selected ? 2 : 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                tab.icon,
                                size: isLower ? 22 : 18,
                                color: selected ? Colors.white : tab.color,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isLower ? tab.shortLabel : tab.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: isLower ? 14.5 : 13,
                                  color: selected ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Main Playful Child Workspace
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
