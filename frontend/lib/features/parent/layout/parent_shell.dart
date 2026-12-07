import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../child/widgets/child_helpers.dart';

class ParentNavItem {
  final String label;
  final String route;
  final IconData icon;
  final IconData activeIcon;

  const ParentNavItem({
    required this.label,
    required this.route,
    required this.icon,
    required this.activeIcon,
  });
}

const List<ParentNavItem> kParentNavItems = [
  ParentNavItem(
    label: 'Dashboard Orang Tua',
    route: '/parent/dashboard',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  ParentNavItem(
    label: 'Profil Anak',
    route: '/parent/children',
    icon: Icons.child_care_outlined,
    activeIcon: Icons.child_care_rounded,
  ),
  ParentNavItem(
    label: 'Perkembangan & Minat',
    route: '/parent/progress',
    icon: Icons.insights_outlined,
    activeIcon: Icons.insights_rounded,
  ),
  ParentNavItem(
    label: 'Kenali Kepribadian',
    route: '/parent/personality',
    icon: Icons.psychology_outlined,
    activeIcon: Icons.psychology_rounded,
  ),
  ParentNavItem(
    label: 'Riwayat Aktivitas',
    route: '/parent/activities',
    icon: Icons.history_outlined,
    activeIcon: Icons.history_rounded,
  ),
  ParentNavItem(
    label: 'Laporan Berkala',
    route: '/parent/reports',
    icon: Icons.assignment_outlined,
    activeIcon: Icons.assignment_rounded,
  ),
  ParentNavItem(
    label: 'Rekomendasi Belajar',
    route: '/parent/recommendations',
    icon: Icons.lightbulb_outline_rounded,
    activeIcon: Icons.lightbulb_rounded,
  ),
  ParentNavItem(
    label: 'Panduan Orang Tua',
    route: '/parent/guides',
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book_rounded,
  ),
  ParentNavItem(
    label: 'Pengaturan & Privasi',
    route: '/parent/settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
  ),
];

class ParentShell extends ConsumerWidget {
  final String currentLocation;
  final Widget child;

  const ParentShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  String _currentPageTitle() {
    for (final item in kParentNavItems) {
      if (currentLocation == item.route || currentLocation.startsWith('${item.route}/')) {
        return item.label;
      }
    }
    return 'Dashboard Orang Tua MajorFit';
  }

  void _enterChildMode(BuildContext context, WidgetRef ref, ChildProfileModel childProfile) {
    enterChildModeSession(ref, childProfile.id);
    context.go('/child/${childProfile.id}/dashboard');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final user = ref.watch(authProvider).user;
    final children = user?.children ?? const <ChildProfileModel>[];

    final sidebar = _ParentSidebar(
      currentLocation: currentLocation,
      onNavigate: (route) {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go(route);
      },
      onLogout: () async {
        ref.read(childModeLockedProvider.notifier).state = false;
        ref.read(selectedChildIdProvider.notifier).state = null;
        await ref.read(authProvider.notifier).logout();
        if (context.mounted) context.go('/login');
      },
    );

    return Scaffold(
      backgroundColor: MajorFitColors.dashboardCanvas,
      drawer: isDesktop ? null : Drawer(width: 280, child: sidebar),
      body: Row(
        children: [
          if (isDesktop) SizedBox(width: 268, child: sidebar),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 70,
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 16),
                  decoration: const BoxDecoration(
                    color: MajorFitColors.surface,
                    border: Border(bottom: BorderSide(color: MajorFitColors.border)),
                  ),
                  child: Row(
                    children: [
                      if (!isDesktop) ...[
                        Builder(
                          builder: (ctx) => IconButton(
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(Icons.menu_rounded, color: MajorFitColors.navy),
                            tooltip: 'Buka Menu Orang Tua',
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentPageTitle(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: MajorFitColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user != null)
                              Text(
                                'Akun Orang Tua • ${children.length} Profil Anak Terdaftar',
                                style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (children.isNotEmpty)
                        PopupMenuButton<ChildProfileModel>(
                          tooltip: 'Masuk Child Mode',
                          offset: const Offset(0, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          onSelected: (c) => _enterChildMode(context, ref, c),
                          itemBuilder: (_) => children
                              .map(
                                (c) => PopupMenuItem<ChildProfileModel>(
                                  value: c,
                                  child: Row(
                                    children: [
                                      ChildAvatarBadge(avatarCode: c.avatarCode, size: 32),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(c.nickname, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                            Text('Kelas ${c.gradeLevel} SD • ${c.totalStars} bintang',
                                                style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.play_arrow_rounded, color: MajorFitColors.blue),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: width >= 640 ? 14 : 10, vertical: 9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF0284C7)]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 17),
                                if (width >= 640) ...[
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Masuk Child Mode',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.arrow_drop_down_rounded, color: Colors.white, size: 20),
                                ],
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(width: 10),
                      if (user != null)
                        InkWell(
                          onTap: () => context.go('/parent/settings'),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: MajorFitColors.blueLight,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: MajorFitColors.blueSoft),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: MajorFitColors.navy,
                                  child: Text(
                                    user.initials,
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (width >= 760) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    user.name,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MajorFitColors.navy),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentSidebar extends ConsumerWidget {
  final String currentLocation;
  final void Function(String route) onNavigate;
  final VoidCallback onLogout;

  const _ParentSidebar({
    required this.currentLocation,
    required this.onNavigate,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Container(
      decoration: const BoxDecoration(
        color: MajorFitColors.surface,
        border: Border(right: BorderSide(color: MajorFitColors.border)),
      ),
      child: Column(
        children: [
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: MajorFitColors.border)),
            ),
            child: const MajorFitLogo(badgeText: 'ORANG TUA'),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              itemCount: kParentNavItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 3),
              itemBuilder: (context, index) {
                final item = kParentNavItems[index];
                final isSelected = currentLocation == item.route || currentLocation.startsWith('${item.route}/');

                return Material(
                  color: isSelected ? MajorFitColors.blueLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onNavigate(item.route),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 20,
                            color: isSelected ? MajorFitColors.blue : MajorFitColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? MajorFitColors.navy : MajorFitColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isSelected)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: MajorFitColors.blue,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user != null)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: MajorFitColors.navy,
                        child: Text(
                          user.initials,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MajorFitColors.error,
                    side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: const Text('Keluar', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
