import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminNavItem {
  final String label;
  final String group;
  final String route;
  final IconData icon;

  const AdminNavItem({
    required this.label,
    required this.group,
    required this.route,
    required this.icon,
  });
}

class AdminNavGroup {
  final String title;
  final List<AdminNavItem> items;

  const AdminNavGroup({required this.title, required this.items});
}

const List<AdminNavGroup> kAdminNavGroups = [
  AdminNavGroup(
    title: 'DASHBOARD',
    items: [
      AdminNavItem(
        label: 'Dashboard Statistik SD',
        group: 'Dashboard',
        route: '/admin/dashboard',
        icon: Icons.space_dashboard_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'MANAJEMEN PENGGUNA',
    items: [
      AdminNavItem(
        label: 'Akun Orang Tua',
        group: 'Manajemen Pengguna',
        route: '/admin/parents',
        icon: Icons.family_restroom_outlined,
      ),
      AdminNavItem(
        label: 'Profil Anak SD',
        group: 'Manajemen Pengguna',
        route: '/admin/children',
        icon: Icons.child_care_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'KONTEN ANAK SD',
    items: [
      AdminNavItem(
        label: 'Manajemen Aktivitas SD',
        group: 'Konten Anak SD',
        route: '/admin/sd-activities',
        icon: Icons.extension_outlined,
      ),
      AdminNavItem(
        label: 'Kategori & Soal Minat',
        group: 'Konten Anak SD',
        route: '/admin/sd-interests',
        icon: Icons.favorite_border_rounded,
      ),
      AdminNavItem(
        label: 'Tantangan Kemampuan',
        group: 'Konten Anak SD',
        route: '/admin/sd-challenges',
        icon: Icons.quiz_outlined,
      ),
      AdminNavItem(
        label: 'Katalog Profesi',
        group: 'Konten Anak SD',
        route: '/admin/careers',
        icon: Icons.work_history_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'BANK PERTANYAAN',
    items: [
      AdminNavItem(
        label: 'Bank Minatku (132)',
        group: 'Bank Pertanyaan',
        route: '/admin/interest-bank',
        icon: Icons.explore_outlined,
      ),
      AdminNavItem(
        label: 'Bank Soal Asah (600)',
        group: 'Bank Pertanyaan',
        route: '/admin/question-bank',
        icon: Icons.library_books_outlined,
      ),
      AdminNavItem(
        label: 'Bank Soal Kepribadian',
        group: 'Bank Pertanyaan',
        route: '/admin/personality-questions',
        icon: Icons.psychology_outlined,
      ),
      AdminNavItem(
        label: 'Edukasi Kepribadian',
        group: 'Bank Pertanyaan',
        route: '/admin/personality-education',
        icon: Icons.auto_stories_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'REKOMENDASI & PANDUAN',
    items: [
      AdminNavItem(
        label: 'Bank Kegiatan Rumah',
        group: 'Rekomendasi & Panduan',
        route: '/admin/home-activities',
        icon: Icons.home_work_outlined,
      ),
      AdminNavItem(
        label: 'Panduan Orang Tua',
        group: 'Rekomendasi & Panduan',
        route: '/admin/parent-guides',
        icon: Icons.menu_book_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'ANALITIK & KEAMANAN',
    items: [
      AdminNavItem(
        label: 'Analitik & Laporan',
        group: 'Analitik & Keamanan',
        route: '/admin/analytics',
        icon: Icons.analytics_outlined,
      ),
      AdminNavItem(
        label: 'Audit Log',
        group: 'Analitik & Keamanan',
        route: '/admin/audit-logs',
        icon: Icons.receipt_long_outlined,
      ),
      AdminNavItem(
        label: 'Pengaturan Platform',
        group: 'Analitik & Keamanan',
        route: '/admin/settings',
        icon: Icons.settings_outlined,
      ),
    ],
  ),
];

class AdminShell extends ConsumerWidget {
  final String currentLocation;
  final Widget child;

  const AdminShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  AdminNavItem? _currentItem() {
    for (final group in kAdminNavGroups) {
      for (final item in group.items) {
        if (currentLocation == item.route || currentLocation.startsWith('${item.route}/')) {
          return item;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1100;
    final user = ref.watch(authProvider).user;
    final current = _currentItem();

    Future<void> handleLogout() async {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go('/login');
    }

    final sidebar = _AdminEnterpriseSidebar(
      currentLocation: currentLocation,
      onNavigate: (route) {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go(route);
      },
    );

    return Theme(
      data: MajorFitTheme.buildAdmin(),
      child: Scaffold(
        backgroundColor: AdminPalette.canvas,
        drawer: isDesktop ? null : Drawer(width: 280, child: sidebar),
        body: Row(
          children: [
            if (isDesktop) SizedBox(width: 268, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 64,
                    padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 14),
                    decoration: const BoxDecoration(
                      color: AdminPalette.surface,
                      border: Border(bottom: BorderSide(color: AdminPalette.border)),
                    ),
                    child: Row(
                    children: [
                      if (!isDesktop) ...[
                        Builder(
                          builder: (ctx) => IconButton(
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(Icons.menu_rounded, color: MajorFitColors.navy),
                            tooltip: 'Buka Navigasi Admin',
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Row(
                          children: [
                            if (width >= 520 || current == null) ...[
                              InkWell(
                                onTap: () => context.go('/admin/dashboard'),
                                child: const Text(
                                  'Admin Console',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.textMuted,
                                  ),
                                ),
                              ),
                              if (current != null)
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Icon(Icons.chevron_right_rounded, size: 16, color: AdminPalette.textMuted),
                                ),
                            ],
                            if (current != null) ...[
                              if (width >= 920) ...[
                                Text(
                                  current.group,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AdminPalette.textSecondary,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Icon(Icons.chevron_right_rounded, size: 16, color: AdminPalette.textMuted),
                                ),
                              ],
                              Flexible(
                                child: Text(
                                  current.label,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: MajorFitColors.navy,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (user != null && width >= 640) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: MajorFitColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_user_outlined, size: 16, color: MajorFitColors.navy),
                              const SizedBox(width: 8),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: MajorFitColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: handleLogout,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MajorFitColors.error,
                          side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.35)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Logout', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: MajorFitSpacing.maxContentAdmin),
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

class _AdminEnterpriseSidebar extends StatelessWidget {
  final String currentLocation;
  final void Function(String route) onNavigate;

  const _AdminEnterpriseSidebar({
    required this.currentLocation,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AdminPalette.sidebarBg,
        border: Border(right: BorderSide(color: AdminPalette.sidebarBorder)),
      ),
      child: Column(
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AdminPalette.sidebarBorder)),
            ),
            child: const MajorFitLogo(darkSurface: true, badgeText: 'ADMIN', iconSize: 34),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              itemCount: kAdminNavGroups.length,
              itemBuilder: (context, groupIdx) {
                final group = kAdminNavGroups[groupIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          group.title,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...group.items.map((item) {
                        final selected = currentLocation == item.route || currentLocation.startsWith('${item.route}/');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Material(
                            color: selected ? AdminPalette.sidebarActiveFill : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              hoverColor: Colors.white.withValues(alpha: 0.06),
                              onTap: () => onNavigate(item.route),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: selected
                                        ? AdminPalette.sidebarActiveBar.withValues(alpha: 0.28)
                                        : Colors.transparent,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                                child: Row(
                                  children: [
                                    AnimatedContainer(
                                      duration: MajorFitMotion.resolve(context, MajorFitMotion.fast),
                                      width: 3,
                                      height: selected ? 18 : 0,
                                      margin: EdgeInsets.only(right: selected ? 8 : 0),
                                      decoration: BoxDecoration(
                                        color: AdminPalette.sidebarActiveBar,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                    Icon(
                                      item.icon,
                                      size: 18,
                                      color: selected ? AdminPalette.sidebarActiveBar : Colors.white60,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.76),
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
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: MajorFitColors.success, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    RuangTumbuhBrand.versionLabel,
                    style: TextStyle(color: Colors.white54, fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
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
