import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/router/app_router.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/layout/admin_shell.dart';
import 'package:majorfit_web/features/auth/register_page.dart';
import 'package:majorfit_web/features/child/dashboard/child_dashboard_page.dart';
import 'package:majorfit_web/features/child/layout/child_mode_shell.dart';
import 'package:majorfit_web/features/parent/dashboard/parent_dashboard_page.dart';
import 'package:majorfit_web/features/parent/layout/parent_shell.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';
import 'package:majorfit_web/main.dart';

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient();

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (path == '/parent/dashboard') {
      return {
        'success': true,
        'data': {
          'parent': {
            'id': 10,
            'name': 'Ibu Nadia',
            'email': 'ibu.nadia@parent.majorfit.id',
            'relationship_type': 'ibu',
            'has_pin': true,
          },
          'summary': {
            'total_children': 2,
            'total_stars_all_children': 85,
            'total_activities_completed': 4,
            'total_badges_unlocked': 3,
          },
          'children': [
            {
              'id': 101,
              'nickname': 'Rafi',
              'grade_level': 2,
              'grade_band': '1-2',
              'school_name': 'SDN Menteng 01',
              'avatar_code': 'astronaut',
              'theme_color': 'sky',
              'audio_enabled': true,
              'total_stars': 45,
              'activities_completed': 2,
              'achievements_count': 2,
              'favorite_careers_count': 2,
              'latest_interest': {
                'dominant_categories': [
                  {'code': 'NATURE', 'name': 'Alam & Sains', 'score': 90},
                ],
              },
              'latest_ability': {'overall_score': 85.0},
            },
            {
              'id': 102,
              'nickname': 'Dafa',
              'grade_level': 6,
              'grade_band': '5-6',
              'school_name': 'SDN Menteng 01',
              'avatar_code': 'scientist',
              'theme_color': 'teal',
              'audio_enabled': false,
              'total_stars': 40,
              'activities_completed': 2,
              'achievements_count': 1,
              'favorite_careers_count': 3,
              'latest_interest': null,
              'latest_ability': null,
            },
          ],
          'recent_family_activities': [
            {
              'id': 1,
              'child_id': 101,
              'child_nickname': 'Rafi',
              'event_type': 'activity_completed',
              'title': 'Menyelesaikan Petualangan Hobiku!',
              'subtitle': '+20 bintang',
              'occurred_at': '2026-12-06T08:00:00Z',
            },
          ],
          'featured_guides': [
            {
              'id': 1,
              'title': 'Mendampingi Anak Kelas 1–2 Mengenal Hobi Lewat Bermain',
              'summary': 'Tips praktis mendampingi anak usia awal tanpa tekanan.',
              'target_grade_band': '1-2',
              'read_time_minutes': 4,
            },
          ],
        },
      };
    }

    if (path == '/parent/children') {
      return {
        'success': true,
        'data': [
          {
            'id': 101,
            'nickname': 'Rafi',
            'grade_level': 2,
            'grade_band': '1-2',
            'avatar_code': 'astronaut',
            'theme_color': 'sky',
            'audio_enabled': true,
            'total_stars': 45,
          },
          {
            'id': 102,
            'nickname': 'Dafa',
            'grade_level': 6,
            'grade_band': '5-6',
            'avatar_code': 'explorer',
            'theme_color': 'teal',
            'audio_enabled': false,
            'total_stars': 40,
          },
        ],
      };
    }

    if (path == '/parent/children/101/summary') {
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 45},
          'latest_interest': null,
          'latest_ability': null,
          'interest_history': [],
          'ability_history': [],
          'recommendation': null,
          'reports': [
            {
              'id': 1,
              'period_label': 'Laporan 30 Hari Terakhir (06 Dec 2026)',
              'period_start': '2026-11-06',
              'period_end': '2026-12-06',
              'grade_level_snapshot': 2,
              'activities_completed': 2,
              'stars_earned': 35,
              'growth_notes': 'Dalam 30 hari terakhir, Rafi menyelesaikan 2 aktivitas dan mengumpulkan 35 bintang.',
              'interest_snapshot': {
                'result_id': 11,
                'dominant_categories': [
                  {'code': 'NATURE', 'name': 'Alam & Sains', 'score': 90},
                ],
              },
              'ability_snapshot': {
                'result_id': 12,
                'overall_score': 85.0,
              },
              'parent_action_items': ['Ajak anak menanam kacang hijau di pot kecil.'],
              'generated_at': '2026-12-06T08:30:00Z',
            },
          ],
          'activity_logs': [],
          'achievements': [],
          'favorite_careers': [],
        },
      };
    }

    if (path == '/children/102/dashboard') {
      return {
        'success': true,
        'data': {
          'child': {
            'id': 102,
            'nickname': 'Dafa',
            'grade_level': 6,
            'grade_band': '5-6',
            'avatar_code': 'explorer',
            'theme_color': 'teal',
            'audio_enabled': false,
            'total_stars': 40,
          },
          'stats': {
            'total_stars': 40,
            'activities_completed': 2,
            'badges_unlocked': 2,
            'badges_total': 8,
            'favorite_careers': 3,
          },
          'activities': [],
          'latest_interest': null,
          'latest_ability': null,
          'recent_badges': [],
          'recent_activities': [],
        },
      };
    }

    if (path == '/children/101/dashboard') {
      return {
        'success': true,
        'data': {
          'child': {
            'id': 101,
            'nickname': 'Rafi',
            'grade_level': 2,
            'grade_band': '1-2',
            'avatar_code': 'astronaut',
            'theme_color': 'sky',
            'audio_enabled': true,
            'total_stars': 45,
          },
          'stats': {
            'total_stars': 45,
            'activities_completed': 2,
            'badges_unlocked': 2,
            'badges_total': 8,
            'favorite_careers': 2,
          },
          'activities': [],
          'latest_interest': {
            'kid_feedback': 'Wah hebat sekali, Rafi! Kamu tampak suka Alam & Sains!',
          },
          'latest_ability': null,
          'recent_badges': [
            {'title': 'Langkah Pertama', 'icon_key': 'star'},
          ],
          'recent_activities': [],
        },
      };
    }

    return {'success': true, 'data': {}};
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Unauthenticated visitor sees MajorFit SD Landing Page and protected routes redirect to Login', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true),
              )),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MajorFitApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('RuangTumbuh'), findsAtLeastNWidgets(1));

      // Visiting protected Parent Dashboard redirects to unified Login page
      container.read(appRouterProvider).go('/parent/dashboard');
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke RuangTumbuh'), findsOneWidget);
      expect(find.text('Daftar Sekarang'), findsOneWidget);
    }
  });

  testWidgets('ParentShell and ParentDashboardPage render multi-child cards & menu items cleanly across viewports', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      parentProfile: ParentProfileModel(relationshipType: 'ibu', hasPin: true),
      children: [
        ChildProfileModel(id: 101, nickname: 'Rafi', gradeLevel: 2, gradeBand: '1-2', totalStars: 45),
        ChildProfileModel(id: 102, nickname: 'Dafa', gradeLevel: 6, gradeBand: '5-6', totalStars: 40),
      ],
    );

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authProvider.overrideWith((ref) => _FakeAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(isInitialized: true, user: parentUser, token: 'parent-token'),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const ParentShell(
              currentLocation: '/parent/dashboard',
              child: ParentDashboardPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Ibu Nadia!'), findsOneWidget);
      expect(find.text('Rafi'), findsAtLeastNWidgets(1));
      expect(find.text('Dafa'), findsAtLeastNWidgets(1));
      expect(find.text('Masuk Child Mode (Rafi)'), findsOneWidget);
    }
  });

  testWidgets('ChildModeShell and ChildDashboardPage render adaptive Kelas 1-2 UI with audio narration cleanly', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      parentProfile: ParentProfileModel(relationshipType: 'ibu', hasPin: true),
      children: [
        ChildProfileModel(id: 101, nickname: 'Rafi', gradeLevel: 2, gradeBand: '1-2', audioEnabled: true, totalStars: 45),
      ],
    );

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authProvider.overrideWith((ref) => _FakeAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(isInitialized: true, user: parentUser, token: 'parent-token'),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const ChildModeShell(
              childId: 101,
              currentLocation: '/child/101/dashboard',
              child: ChildDashboardPage(childId: 101),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Rafi! 👋'), findsOneWidget);
      expect(find.text('Dengarkan Sapaan'), findsOneWidget);
      expect(find.text('Kenali Diriku'), findsAtLeastNWidgets(1));
      expect(find.text('Asah Kemampuanku'), findsAtLeastNWidgets(1));
      expect(find.text('Jelajahi Cita-citaku'), findsAtLeastNWidgets(1));
    }
  });

  testWidgets('Route guard blocks Parent from Admin routes and locks Parent inside Child Mode when locked', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      parentProfile: ParentProfileModel(relationshipType: 'ibu', hasPin: true),
      children: [
        ChildProfileModel(id: 101, nickname: 'Rafi', gradeLevel: 2, gradeBand: '1-2', totalStars: 45),
      ],
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(_FakeApiClient()),
        authProvider.overrideWith((ref) => _FakeAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(isInitialized: true, user: parentUser, token: 'parent-token'),
            )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MajorFitApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Parent attempting Admin route -> 403 Forbidden
    container.read(appRouterProvider).go('/admin/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('403 — Akses Ditolak'), findsOneWidget);
    expect(find.text('Kembali ke Dashboard Orang Tua'), findsOneWidget);

    // Locked Child Mode prevents jumping back to /parent/dashboard via URL
    container.read(selectedChildIdProvider.notifier).state = 101;
    container.read(childModeLockedProvider.notifier).state = true;
    container.read(appRouterProvider).go('/parent/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('Halo, Rafi! 👋'), findsOneWidget);

    // Direct URL to unowned child ID (999) is blocked with 403 Forbidden
    container.read(appRouterProvider).go('/child/999/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('403 — Akses Ditolak'), findsOneWidget);
  });

  testWidgets('AdminShell renders dark enterprise layout with pure MajorFit SD modules and ZERO legacy SMA/SMK items', (tester) async {
    const admin = UserModel(
      id: 1,
      name: 'Administrator MajorFit',
      email: 'admin@majorfit.id',
      role: 'admin',
      status: 'active',
    );

    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true, user: admin, token: 'admin-token'),
              )),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const AdminShell(
            currentLocation: '/admin/parents',
            child: Center(child: Text('Admin SD Enterprise Workspace')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ADMIN'), findsOneWidget);
    expect(find.text('Admin Console'), findsOneWidget);
    expect(find.text('DASHBOARD'), findsOneWidget);
    expect(find.text('MANAJEMEN PENGGUNA'), findsOneWidget);
    expect(find.text('KONTEN ANAK SD'), findsOneWidget);
    expect(find.text('BANK PERTANYAAN'), findsOneWidget);
    expect(find.text('REKOMENDASI & PANDUAN'), findsOneWidget);
    expect(find.text('ANALITIK & KEAMANAN'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
    expect(find.text('Admin SD Enterprise Workspace'), findsOneWidget);

    // Ensure ZERO legacy SMA/SMK navigation items remain anywhere in kAdminNavGroups
    final allLabels = kAdminNavGroups.expand((g) => g.items.map((i) => i.label)).toList();
    final allRoutes = kAdminNavGroups.expand((g) => g.items.map((i) => i.route)).toList();
    final allGroupTitles = kAdminNavGroups.map((g) => g.title).toList();
    expect(allGroupTitles, isNot(contains('ARSIP LEGACY SMA/SMK')));
    for (final forbidden in ['Jurusan', 'Universitas', 'Beasiswa', 'RIASEC', 'Siswa SMA/SMK', 'Arsip']) {
      expect(allLabels.any((l) => l.contains(forbidden)), isFalse, reason: 'Legacy label "$forbidden" should be removed');
    }
    for (final legacyRoute in ['/admin/students', '/admin/majors', '/admin/universities', '/admin/scholarships', '/admin/riasec', '/admin/academic-tests', '/admin/questions', '/admin/recommendation-settings', '/admin/major-profiles']) {
      expect(allRoutes, isNot(contains(legacyRoute)));
    }
  });

  testWidgets('Route guard blocks Admin from Parent routes with 403 Forbidden and returns 404 for removed legacy URLs', (tester) async {
    const admin = UserModel(
      id: 1,
      name: 'Administrator MajorFit',
      email: 'admin@majorfit.id',
      role: 'admin',
      status: 'active',
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(_FakeApiClient()),
        authProvider.overrideWith((ref) => _FakeAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(isInitialized: true, user: admin, token: 'admin-token'),
            )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MajorFitApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Admin attempting Parent route -> 403 Forbidden
    container.read(appRouterProvider).go('/parent/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('403 — Akses Ditolak'), findsOneWidget);
    expect(find.text('Kembali ke Admin Dashboard'), findsOneWidget);

    // Removed legacy student URL -> 404 fallback page
    container.read(appRouterProvider).go('/student/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('404 — Halaman Tidak Ditemukan'), findsOneWidget);

    // Removed legacy admin URL -> 404 fallback page
    container.read(appRouterProvider).go('/admin/majors');
    await tester.pumpAndSettle();
    expect(find.text('404 — Halaman Tidak Ditemukan'), findsOneWidget);
  });

  testWidgets('RegisterPage renders Parent registration form & first child setup cleanly across 1440, 820, and 390px', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((ref) => _FakeAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(isInitialized: true),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const RegisterPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun Orang Tua / Wali'), findsOneWidget);
      expect(find.text('Persetujuan Orang Tua / Wali (Wajib)'), findsOneWidget);
    }
  });

  testWidgets('ParentChildProgressPage reports section shows explicit date range and data sources across viewports', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient()),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(
              body: ParentChildProgressPage(section: ParentProgressSection.reports),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Laporan Perkembangan Berkala'), findsOneWidget);
      expect(find.textContaining('Rentang data:'), findsOneWidget);
      expect(find.textContaining('Sumber Minat (#11)'), findsOneWidget);
      expect(find.textContaining('Sumber Kemampuan (#12)'), findsOneWidget);
    }
  });

  testWidgets('ChildDashboardPage adapts UI differently for Kelas 5-6 (Dafa) vs Kelas 1-2 across desktop, tablet, and mobile', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      parentProfile: ParentProfileModel(relationshipType: 'ibu', hasPin: true),
      children: [
        ChildProfileModel(id: 102, nickname: 'Dafa', gradeLevel: 6, gradeBand: '5-6', audioEnabled: false, totalStars: 40),
      ],
    );

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient()),
            authProvider.overrideWith((ref) => _FakeAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(isInitialized: true, user: parentUser, token: 'parent-token'),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const ChildModeShell(
              childId: 102,
              currentLocation: '/child/102/dashboard',
              child: ChildDashboardPage(childId: 102),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Semangat Belajar, Dafa!'), findsOneWidget);
      expect(find.text('Dengarkan Sapaan'), findsNothing);
      expect(find.text('Arena Petualangan RuangTumbuh'), findsOneWidget);
    }
  });
}
