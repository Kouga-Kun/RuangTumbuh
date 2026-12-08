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
    return 'Dashboard Orang Tua RuangTumbuh';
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

    return Theme(
      data: MajorFitTheme.buildParent(),
      child: Scaffold(
        backgroundColor: ParentPalette.canvas,
        drawer: isDesktop ? null : Drawer(width: 288, child: sidebar),
        body: Row(
          children: [
            if (isDesktop) SizedBox(width: 276, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 74,
                    padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 16),
                    decoration: const BoxDecoration(
                      color: ParentPalette.surface,
                      border: Border(bottom: BorderSide(color: ParentPalette.border)),
                    ),
                    child: Row(
                      children: [
                        if (!isDesktop) ...[
                          Builder(
                            builder: (ctx) => IconButton(
                              onPressed: () => Scaffold.of(ctx).openDrawer(),
                              icon: const Icon(Icons.menu_rounded, color: ParentPalette.primary),
                              tooltip: 'Buka Menu Orang Tua',
                            ),
                          ),
                          const SizedBox(width: 4),
                          RuangTumbuhLogo(
                            variant: width >= 560
                                ? RuangTumbuhLogoVariant.horizontal
                                : RuangTumbuhLogoVariant.symbol,
                            height: width >= 560 ? 26 : 28,
                            maxWidth: width >= 560 ? 128 : 28,
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentPageTitle(),
                                style: const TextStyle(
                                  fontSize: 19.5,
                                  fontWeight: FontWeight.w800,
                                  color: ParentPalette.textPrimary,
                                  letterSpacing: -0.25,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (user != null)
                                Text(
                                  'Akun Orang Tua • ${children.length} Profil Anak Terdaftar',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: ParentPalette.textMuted,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (children.isNotEmpty)
                          PopupMenuButton<ChildProfileModel>(
                            tooltip: 'Masuk Child Mode',
                            offset: const Offset(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: ParentPalette.border),
                            ),
                            onSelected: (c) => _enterChildMode(context, ref, c),
                            itemBuilder: (_) => children
                                .map(
                                  (c) {
                                    final spec = resolveChildThemeSpec(c.themeColor);
                                    return PopupMenuItem<ChildProfileModel>(
                                      value: c,
                                      child: Row(
                                        children: [
                                          ChildAvatarBadge(avatarCode: c.avatarCode, size: 34),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  c.nickname,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14.5,
                                                    color: ParentPalette.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  'Kelas ${c.gradeLevel} SD • ${spec.name}',
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: ParentPalette.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            width: 10,
                                            height: 10,
                                            margin: const EdgeInsets.only(right: 6),
                                            decoration: BoxDecoration(
                                              color: spec.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Icon(Icons.play_arrow_rounded, color: spec.primary),
                                        ],
                                      ),
                                    );
                                  },
                                )
                                .toList(),
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: width >= 640 ? 16 : 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: ParentPalette.primary,
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: MajorFitElevation.hairline,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.rocket_launch_rounded, color: Color(0xFFFBBF24), size: 18),
                                  if (width >= 640) ...[
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Masuk Child Mode',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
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
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(
                                color: ParentPalette.surfaceWarm,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: ParentPalette.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: ParentPalette.primary,
                                    child: Text(
                                      user.initials,
                                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (width >= 760) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      user.name,
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ParentPalette.primary),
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
                        constraints: const BoxConstraints(maxWidth: MajorFitSpacing.maxContentParent),
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
        color: ParentPalette.sidebarBg,
        border: Border(right: BorderSide(color: ParentPalette.border)),
      ),
      child: Column(
        children: [
          Container(
            height: 74,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ParentPalette.border)),
            ),
            child: const MajorFitLogo(badgeText: 'ORANG TUA'),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              children: [
                _groupLabel('UTAMA'),
                ...kParentNavItems.take(2).map((item) => _navTile(context, item)),
                const SizedBox(height: 12),
                _groupLabel('PERKEMBANGAN ANAK'),
                ...kParentNavItems.skip(2).take(4).map((item) => _navTile(context, item)),
                const SizedBox(height: 12),
                _groupLabel('PENDAMPINGAN & AKUN'),
                ...kParentNavItems.skip(6).map((item) => _navTile(context, item)),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ParentPalette.surfaceWarm,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ParentPalette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user != null)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: ParentPalette.primary,
                        child: Text(
                          user.initials,
                          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: ParentPalette.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(fontSize: 12, color: ParentPalette.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MajorFitColors.error,
                    side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.35)),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: const Text('Keluar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.85,
          color: ParentPalette.textMuted,
        ),
      ),
    );
  }

  Widget _navTile(BuildContext context, ParentNavItem item) {
    final isSelected = currentLocation == item.route || currentLocation.startsWith('${item.route}/');
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: isSelected ? ParentPalette.sidebarActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          hoverColor: ParentPalette.surfaceWarm,
          onTap: () => onNavigate(item.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: MajorFitMotion.resolve(context, MajorFitMotion.fast),
                  width: 3.5,
                  height: isSelected ? 20 : 0,
                  margin: EdgeInsets.only(right: isSelected ? 8 : 0),
                  decoration: BoxDecoration(
                    color: ParentPalette.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Icon(
                  isSelected ? item.activeIcon : item.icon,
                  size: 21,
                  color: isSelected ? ParentPalette.primary : ParentPalette.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? ParentPalette.primary : ParentPalette.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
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
