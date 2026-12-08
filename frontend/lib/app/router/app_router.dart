import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/auth_provider.dart';
import '../../features/admin/analytics/admin_analytics_page.dart';
import '../../features/admin/audit_logs/admin_audit_logs_page.dart';
import '../../features/admin/career_management/admin_careers_page.dart';
import '../../features/admin/children/admin_children_page.dart';
import '../../features/admin/dashboard/admin_dashboard_page.dart';
import '../../features/admin/home_activities/admin_home_activities_page.dart';
import '../../features/admin/interest_bank/admin_interest_exploration_page.dart';
import '../../features/admin/layout/admin_shell.dart';
import '../../features/admin/parent_guides/admin_parent_guides_page.dart';
import '../../features/admin/parents/admin_parents_page.dart';
import '../../features/admin/personality/admin_personality_education_page.dart';
import '../../features/admin/personality/admin_personality_questions_page.dart';
import '../../features/admin/question_bank/admin_question_bank_page.dart';
import '../../features/admin/sd_content/admin_sd_activities_page.dart';
import '../../features/admin/settings/admin_settings_page.dart';
import '../../features/auth/forbidden_page.dart';
import '../../features/auth/forgot_password_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/auth/reset_password_page.dart';
import '../../features/child/achievements/child_achievements_page.dart';
import '../../features/child/activity/child_activity_page.dart';
import '../../features/child/careers/child_careers_page.dart';
import '../../features/child/dashboard/child_dashboard_page.dart';
import '../../features/child/history/child_history_page.dart';
import '../../features/child/interest/child_interest_exploration_page.dart';
import '../../features/child/layout/child_mode_shell.dart';
import '../../features/child/personality/child_personality_page.dart';
import '../../features/child/question_bank/child_question_bank_page.dart';
import '../../features/landing/landing_page.dart';
import '../../features/parent/children/parent_children_page.dart';
import '../../features/parent/dashboard/parent_dashboard_page.dart';
import '../../features/parent/guides/parent_guides_page.dart';
import '../../features/parent/layout/parent_shell.dart';
import '../../features/parent/personality/parent_personality_page.dart';
import '../../features/parent/progress/parent_child_progress_page.dart';
import '../../features/parent/settings/parent_settings_page.dart';
import '../theme/majorfit_theme.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
    ref.listen<bool>(childModeLockedProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) {
      final auth = ref.read(authProvider);
      return Scaffold(
        backgroundColor: MajorFitColors.background,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
              border: Border.all(color: MajorFitColors.border),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.explore_off_outlined, size: 44, color: MajorFitColors.navy),
                const SizedBox(height: 16),
                const Text(
                  '404 — Halaman Tidak Ditemukan',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: MajorFitColors.textPrimary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Halaman yang Anda cari tidak tersedia pada RuangTumbuh versi SD.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: MajorFitColors.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  onPressed: () => context.go(auth.isAuthenticated ? auth.homeRoute : '/'),
                  icon: const Icon(Icons.home_outlined, size: 18),
                  label: Text(auth.isAuthenticated ? 'Kembali ke Dashboard' : 'Kembali ke Beranda'),
                ),
              ],
            ),
          ),
        ),
      );
    },
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (!auth.isInitialized) {
        return null;
      }

      const publicRoutes = {'/', '/login', '/register', '/forgot-password', '/reset-password'};
      final isPublic = publicRoutes.contains(loc);
      final isParentRoute = loc.startsWith('/parent');
      final isChildRoute = loc.startsWith('/child');
      final isAdminRoute = loc.startsWith('/admin');

      if (!auth.isAuthenticated) {
        if (isPublic) return null;
        return '/login';
      }

      if (isPublic) {
        return auth.homeRoute;
      }

      // Strict Role Route Guards (MajorFit SD: Parent & Admin)
      if (isAdminRoute && !auth.isAdmin) {
        return '/forbidden';
      }
      if ((isParentRoute || isChildRoute) && !auth.isParent) {
        return '/forbidden';
      }

      // Guard unowned /child/:childId URL directly on frontend (backend also enforces 403)
      if (auth.isParent && isChildRoute) {
        final rawId = state.pathParameters['childId'];
        final parsedId = int.tryParse(rawId ?? '');
        final ownedIds = auth.user?.children.map((c) => c.id).toSet() ?? const <int>{};
        if (parsedId == null || !ownedIds.contains(parsedId)) {
          return '/forbidden';
        }

        // Prevent switching to a sibling profile via direct URL while Child Mode is locked
        if (ref.read(childModeLockedProvider)) {
          final lockedChildId = ref.read(selectedChildIdProvider);
          if (lockedChildId != null && ownedIds.contains(lockedChildId) && parsedId != lockedChildId) {
            return '/child/$lockedChildId/dashboard';
          }
        }
      }

      // Prevent bypassing Child Mode lock via browser URL bar
      if (auth.isParent && isParentRoute && ref.read(childModeLockedProvider)) {
        final activeChildId = ref.read(selectedChildIdProvider) ??
            (auth.user?.children.isNotEmpty == true ? auth.user!.children.first.id : null);
        if (activeChildId != null) {
          return '/child/$activeChildId/dashboard';
        }
      }

      return null;
    },
    routes: [
      // Public Landing & Auth Routes
      GoRoute(path: '/', builder: (_, _) => const LandingPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordPage()),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => ResetPasswordPage(
          initialEmail: state.uri.queryParameters['email'],
          initialToken: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(path: '/forbidden', builder: (_, _) => const ForbiddenPage()),

      // Parent Portal ShellRoute (9 Focused Routes)
      ShellRoute(
        builder: (context, state, child) => ParentShell(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(path: '/parent/dashboard', builder: (_, _) => const ParentDashboardPage()),
          GoRoute(path: '/parent/children', builder: (_, _) => const ParentChildrenPage()),
          GoRoute(
            path: '/parent/progress',
            builder: (_, _) => const ParentChildProgressPage(section: ParentProgressSection.overview),
          ),
          GoRoute(
            path: '/parent/personality',
            builder: (_, state) => ParentPersonalityPage(
              initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/parent/activities',
            builder: (_, _) => const ParentChildProgressPage(section: ParentProgressSection.activities),
          ),
          GoRoute(
            path: '/parent/reports',
            builder: (_, _) => const ParentChildProgressPage(section: ParentProgressSection.reports),
          ),
          GoRoute(
            path: '/parent/recommendations',
            builder: (_, _) => const ParentChildProgressPage(section: ParentProgressSection.recommendations),
          ),
          GoRoute(path: '/parent/guides', builder: (_, _) => const ParentGuidesPage()),
          GoRoute(path: '/parent/settings', builder: (_, _) => const ParentSettingsPage()),
        ],
      ),

      // Child Mode ShellRoute (Adaptive SD Kelas 1–6 Modules)
      ShellRoute(
        builder: (context, state, child) {
          final childId = int.tryParse(state.pathParameters['childId'] ?? '') ?? 0;
          return ChildModeShell(
            childId: childId,
            currentLocation: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/child/:childId/dashboard',
            builder: (_, state) => ChildDashboardPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/kenali-diriku',
            builder: (_, state) => ChildActivityPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
              moduleType: 'interest_exploration',
            ),
          ),
          GoRoute(
            path: '/child/:childId/kenali-diriku/minatku',
            builder: (_, state) => ChildInterestExplorationPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/kenali-diriku/kepribadian',
            builder: (_, state) => ChildPersonalityPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/asah-kemampuanku',
            builder: (_, state) => ChildActivityPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
              moduleType: 'ability_challenge',
            ),
          ),
          GoRoute(
            path: '/child/:childId/asah-kemampuanku/bank-soal',
            builder: (_, state) => ChildQuestionBankPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/cita-citaku',
            builder: (_, state) => ChildCareersPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/pencapaian',
            builder: (_, state) => ChildAchievementsPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/child/:childId/riwayat',
            builder: (_, state) => ChildHistoryPage(
              childId: int.tryParse(state.pathParameters['childId'] ?? '') ?? 0,
            ),
          ),
        ],
      ),

      // Admin Console ShellRoute (16 Pure MajorFit SD Modules)
      ShellRoute(
        builder: (context, state, child) => AdminShell(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(path: '/admin/dashboard', builder: (_, _) => const AdminDashboardPage()),
          GoRoute(path: '/admin/parents', builder: (_, _) => const AdminParentsPage()),
          GoRoute(path: '/admin/children', builder: (_, _) => const AdminChildrenPage()),
          GoRoute(path: '/admin/sd-activities', builder: (_, _) => const AdminSdActivitiesPage()),
          GoRoute(
            path: '/admin/sd-interests',
            builder: (_, _) => const AdminSdActivitiesPage(
              fixedModuleType: 'interest_exploration',
              showInterestCategories: true,
            ),
          ),
          GoRoute(path: '/admin/interest-bank', builder: (_, _) => const AdminInterestExplorationPage()),
          GoRoute(
            path: '/admin/sd-challenges',
            builder: (_, _) => const AdminSdActivitiesPage(
              fixedModuleType: 'ability_challenge',
            ),
          ),
          GoRoute(path: '/admin/question-bank', builder: (_, _) => const AdminQuestionBankPage()),
          GoRoute(path: '/admin/careers', builder: (_, _) => const AdminCareersPage()),
          GoRoute(path: '/admin/parent-guides', builder: (_, _) => const AdminParentGuidesPage()),
          GoRoute(path: '/admin/home-activities', builder: (_, _) => const AdminHomeActivitiesPage()),
          GoRoute(path: '/admin/personality-questions', builder: (_, _) => const AdminPersonalityQuestionsPage()),
          GoRoute(path: '/admin/personality-education', builder: (_, _) => const AdminPersonalityEducationPage()),
          GoRoute(path: '/admin/analytics', builder: (_, _) => const AdminAnalyticsPage()),
          GoRoute(path: '/admin/audit-logs', builder: (_, _) => const AdminAuditLogsPage()),
          GoRoute(path: '/admin/settings', builder: (_, _) => const AdminSettingsPage()),
        ],
      ),
    ],
  );
});
