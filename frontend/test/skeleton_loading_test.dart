import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/core/widgets/skeleton/skeleton.dart';
import 'package:majorfit_web/features/admin/analytics/admin_analytics_page.dart';
import 'package:majorfit_web/features/admin/audit_logs/admin_audit_logs_page.dart';
import 'package:majorfit_web/features/admin/career_management/admin_careers_page.dart';
import 'package:majorfit_web/features/admin/children/admin_children_page.dart';
import 'package:majorfit_web/features/admin/dashboard/admin_dashboard_page.dart';
import 'package:majorfit_web/features/admin/home_activities/admin_home_activities_page.dart';
import 'package:majorfit_web/features/admin/interest_bank/admin_interest_exploration_page.dart';
import 'package:majorfit_web/features/admin/parent_guides/admin_parent_guides_page.dart';
import 'package:majorfit_web/features/admin/parents/admin_parents_page.dart';
import 'package:majorfit_web/features/admin/personality/admin_personality_education_page.dart';
import 'package:majorfit_web/features/admin/personality/admin_personality_questions_page.dart';
import 'package:majorfit_web/features/admin/question_bank/admin_question_bank_page.dart';
import 'package:majorfit_web/features/admin/sd_content/admin_sd_activities_page.dart';
import 'package:majorfit_web/features/admin/settings/admin_settings_page.dart';
import 'package:majorfit_web/features/child/achievements/child_achievements_page.dart';
import 'package:majorfit_web/features/child/activity/child_activity_page.dart';
import 'package:majorfit_web/features/child/careers/child_careers_page.dart';
import 'package:majorfit_web/features/child/dashboard/child_dashboard_page.dart';
import 'package:majorfit_web/features/child/history/child_history_page.dart';
import 'package:majorfit_web/features/child/interest/child_interest_exploration_page.dart';
import 'package:majorfit_web/features/child/personality/child_personality_page.dart';
import 'package:majorfit_web/features/child/question_bank/child_question_bank_page.dart';
import 'package:majorfit_web/features/parent/children/parent_children_page.dart';
import 'package:majorfit_web/features/parent/dashboard/parent_dashboard_page.dart';
import 'package:majorfit_web/features/parent/personality/parent_personality_page.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';
import 'package:majorfit_web/features/parent/settings/parent_settings_page.dart';
import 'package:majorfit_web/main.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _ControlledFakeApiClient extends ApiClient {
  Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? query)? onGet;
  Future<Map<String, dynamic>> Function(String path, dynamic data)? onPost;

  _ControlledFakeApiClient({this.onGet, this.onPost});

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (onGet != null) {
      return onGet!(path, queryParameters);
    }
    return <String, dynamic>{'data': <String, dynamic>{}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, Options? options}) async {
    if (onPost != null) {
      return onPost!(path, data);
    }
    return <String, dynamic>{'data': <String, dynamic>{}};
  }
}

const _parentUser = UserModel(
  id: 1,
  name: 'Ibu Nadia',
  email: 'ibu.nadia@parent.majorfit.id',
  role: 'parent',
  status: 'active',
  children: [
    ChildProfileModel(id: 101, nickname: 'Alya', gradeLevel: 4, gradeBand: '3-4', totalStars: 40),
    ChildProfileModel(id: 102, nickname: 'Bima', gradeLevel: 2, gradeBand: '1-2', totalStars: 25),
  ],
);

const _adminUser = UserModel(
  id: 99,
  name: 'Admin MajorFit',
  email: 'admin@major.fit',
  role: 'admin',
  status: 'active',
);

Widget _wrapApp({
  required Widget child,
  required ApiClient api,
  AuthState? authState,
  ThemeData? theme,
  bool disableAnimations = false,
}) {
  final effectiveAuth = authState ??
      const AuthState(
        isInitialized: true,
        user: _parentUser,
        token: 'tok',
      );
  return ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(api),
      authProvider.overrideWith((ref) => _StubAuthNotifier(ref.read(apiClientProvider), effectiveAuth)),
    ],
    child: MaterialApp(
      theme: theme ?? MajorFitTheme.build(),
      builder: (context, appChild) {
        if (!disableAnimations) return appChild!;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: appChild!,
        );
      },
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('All 12 reusable skeleton components and page presets render without overflow across 1440, 1024, 768, and 390px in light and dark mode', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final viewports = [
      const Size(1440, 900),
      const Size(1024, 768),
      const Size(768, 1024),
      const Size(390, 844),
    ];

    for (final size in viewports) {
      tester.view.physicalSize = size;
      for (final brightness in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.light ? MajorFitTheme.build() : ThemeData.dark(useMaterial3: true),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(size: size, disableAnimations: true),
                child: const SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: SkeletonShimmerScope(
                    semanticLabel: 'Uji semua komponen skeleton',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SkeletonBox(height: 20),
                        SizedBox(height: 8),
                        SkeletonText(lines: 3),
                        SizedBox(height: 8),
                        SkeletonCircle(size: 40),
                        SizedBox(height: 8),
                        SkeletonImage(height: 90, showIconHint: true),
                        SizedBox(height: 8),
                        SkeletonCard(child: SkeletonText(lines: 2)),
                        SizedBox(height: 8),
                        SkeletonListItem(subtitleLines: 2),
                        SizedBox(height: 8),
                        SkeletonTable(columns: 6, rows: 3, showToolbar: true),
                        SizedBox(height: 8),
                        SkeletonStatisticCard(),
                        SizedBox(height: 8),
                        SkeletonChart(type: SkeletonChartType.bar, height: 120, showLegend: true),
                        SizedBox(height: 8),
                        SkeletonChart(type: SkeletonChartType.horizontalBar, height: 120),
                        SizedBox(height: 8),
                        SkeletonChart(type: SkeletonChartType.line, height: 120),
                        SizedBox(height: 8),
                        SkeletonChart(type: SkeletonChartType.pie, height: 140),
                        SizedBox(height: 8),
                        SkeletonProfile(),
                        SizedBox(height: 8),
                        SkeletonQuestion(optionCount: 4, gridOptionsOnWide: true, showStoryBanner: true),
                        SizedBox(height: 8),
                        SkeletonButton(width: 140),
                        SizedBox(height: 8),
                        SkeletonPaginationFooter(itemCount: 2),
                        SizedBox(height: 12),
                        AdminDashboardSkeleton(),
                        SizedBox(height: 12),
                        AdminAnalyticsSkeleton(),
                        SizedBox(height: 12),
                        AdminCardsGridSkeleton(itemCount: 2, showImage: true),
                        SizedBox(height: 12),
                        AdminDetailDialogSkeleton(sections: 2),
                        SizedBox(height: 12),
                        SettingsFormSkeleton(cardCount: 1),
                        SizedBox(height: 12),
                        ParentDashboardSkeleton(),
                        SizedBox(height: 12),
                        ParentChildrenGridSkeleton(count: 2),
                        SizedBox(height: 12),
                        ParentProgressOverviewSkeleton(includeHeader: true),
                        SizedBox(height: 12),
                        ParentActivitiesHistorySkeleton(),
                        SizedBox(height: 12),
                        ParentReportsSkeleton(),
                        SizedBox(height: 12),
                        ParentRecommendationsSkeleton(),
                        SizedBox(height: 12),
                        ParentPersonalitySkeleton(),
                        SizedBox(height: 12),
                        ParentEmbeddedSectionSkeleton(),
                        SizedBox(height: 12),
                        SessionDetailDialogSkeleton(),
                        SizedBox(height: 12),
                        GuideArticleDialogSkeleton(),
                        SizedBox(height: 12),
                        ChildDashboardSkeleton(isLowerGrade: true),
                        SizedBox(height: 12),
                        ChildExplorationOverviewSkeleton(showSubjectChips: true, cardCount: 2),
                        SizedBox(height: 12),
                        ChildCareerGridSkeleton(itemCount: 2, showReasonBox: true),
                        SizedBox(height: 12),
                        CareerDetailDialogSkeleton(),
                        SizedBox(height: 12),
                        ChildAchievementsSkeleton(),
                        SizedBox(height: 12),
                        ChildHistorySkeleton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Anti-flicker: fast API response (< 180ms) skips skeleton completely with zero pending timers', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final gate = Completer<void>();
    final api = _ControlledFakeApiClient(
      onGet: (path, _) async {
        await gate.future;
        return {
          'data': {'results': [], 'logs': []},
        };
      },
    );

    await tester.pumpWidget(_wrapApp(api: api, child: const ChildHistoryPage(childId: 101)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(ChildHistorySkeleton), findsNothing);

    // Complete request before 180ms threshold
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ChildHistorySkeleton), findsNothing);
    expect(find.text('Belum Ada Catatan Petualangan'), findsOneWidget);
  });

  testWidgets('Slow loading (>= 180ms) shows skeleton, then clears cleanly on success, error+retry, and empty state', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    var mode = 'fail';
    var gate = Completer<void>();

    final api = _ControlledFakeApiClient(
      onGet: (path, _) async {
        await gate.future;
        if (mode == 'fail') {
          throw Exception('Koneksi server bermasalah');
        }
        if (mode == 'empty') {
          return {'data': <Map<String, dynamic>>[]};
        }
        return {
          'data': [
            {
              'id': 1,
              'name': 'Ibu Sari',
              'email': 'sari@example.com',
              'child_profiles_count': 2,
              'parental_consents_count': 2,
              'status': 'active',
            },
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        };
      },
    );

    await tester.pumpWidget(_wrapApp(
      api: api,
      authState: const AuthState(isInitialized: true, user: _adminUser, token: 'tok'),
      child: const AdminParentsPage(),
    ));

    // Before 180ms: no skeleton
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(SkeletonTable), findsNothing);

    // After 180ms: SkeletonTable visible
    await tester.pump(const Duration(milliseconds: 140));
    expect(find.byType(SkeletonTable), findsOneWidget);

    // Error stops skeleton and renders ErrorStateView + Coba Lagi
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonTable), findsNothing);
    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    // Retry -> Empty state
    mode = 'empty';
    gate = Completer<void>();
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byType(SkeletonTable), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonTable), findsNothing);
    expect(find.text('Belum Ada Akun Orang Tua'), findsOneWidget);

    // Filter reload -> Success state
    mode = 'data';
    gate = Completer<void>();
    await tester.enterText(find.byType(TextField).first, 'Sari');
    await tester.pump(const Duration(milliseconds: 600));
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ibu Sari'), findsOneWidget);
    expect(find.byType(SkeletonTable), findsNothing);
  });

  testWidgets('Refresh keeps existing data visible with InlineRefreshBar instead of clearing to full skeleton', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    Completer<void>? refreshGate;
    var callCount = 0;

    final api = _ControlledFakeApiClient(
      onGet: (path, _) async {
        callCount++;
        if (callCount > 1 && refreshGate != null) {
          await refreshGate.future;
        }
        return {
          'data': {
            'kpis': {
              'total_parents': callCount == 1 ? 12 : 15,
              'total_children': 20,
              'total_activities_completed': 48,
              'active_careers': 200,
            },
            'children_by_band': [],
            'children_by_grade': [],
            'interest_distribution': [],
            'ability_averages': [],
            'top_favorited_careers': [],
            'top_viewed_careers': [],
          },
        };
      },
    );

    await tester.pumpWidget(_wrapApp(
      api: api,
      authState: const AuthState(isInitialized: true, user: _adminUser, token: 'tok'),
      child: const AdminAnalyticsPage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Analitik & Laporan Platform RuangTumbuh SD'), findsOneWidget);
    expect(find.byType(AdminAnalyticsSkeleton), findsNothing);

    // Switch period filter -> triggers refresh while keeping existing analytics visible
    refreshGate = Completer<void>();
    await tester.tap(find.text('7 Hari'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byType(AdminAnalyticsSkeleton), findsNothing);
    expect(find.text('Memperbarui laporan analitik...'), findsOneWidget);

    refreshGate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Memperbarui laporan analitik...'), findsNothing);
  });

  testWidgets('ParentChildProgressPage clears previous child data and shows skeleton when switching child profiles', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final bimaGate = Completer<void>();
    final api = _ControlledFakeApiClient(
      onGet: (path, _) async {
        if (path == '/parent/children') {
          return {
            'data': [
              {'id': 101, 'nickname': 'Alya', 'grade_level': 4, 'grade_band': '3-4', 'total_stars': 40},
              {'id': 102, 'nickname': 'Bima', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 25},
            ],
          };
        }
        if (path == '/parent/children/101/summary') {
          return {
            'data': {
              'child': {'id': 101, 'nickname': 'Alya', 'grade_level': 4, 'grade_band': '3-4'},
              'activity_logs': [
                {'id': 1, 'title': 'Misi Khusus Alya 999', 'activity_type': 'interest', 'created_at': '2026-12-01T10:00:00Z'},
              ],
              'results': [],
              'recent_activities': [
                {'id': 1, 'title': 'Misi Khusus Alya 999', 'module_label': 'Kenali Diriku', 'completed_at': '2026-12-01T10:00:00Z'},
              ],
            },
          };
        }
        if (path == '/parent/children/102/summary') {
          await bimaGate.future;
          return {
            'data': {
              'child': {'id': 102, 'nickname': 'Bima', 'grade_level': 2, 'grade_band': '1-2'},
              'activity_logs': [
                {'id': 2, 'title': 'Petualangan Bima 777', 'activity_type': 'ability', 'created_at': '2026-12-02T10:00:00Z'},
              ],
              'results': [],
              'recent_activities': [
                {'id': 2, 'title': 'Petualangan Bima 777', 'module_label': 'Asah Kemampuanku', 'completed_at': '2026-12-02T10:00:00Z'},
              ],
            },
          };
        }
        return {'data': {}};
      },
    );

    await tester.pumpWidget(_wrapApp(
      api: api,
      child: const ParentChildProgressPage(section: ParentProgressSection.activities),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Buka Child Mode (Alya)'), findsOneWidget);

    // Switch to Bima -> Alya's summary immediately cleared & Bima's skeleton shown after 180ms
    await tester.tap(find.text('Bima (Kls 2)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.textContaining('Misi Khusus Alya 999'), findsNothing);
    expect(find.byType(ParentActivitiesHistorySkeleton), findsOneWidget);

    bimaGate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ParentActivitiesHistorySkeleton), findsNothing);
    expect(find.text('Buka Child Mode (Bima)'), findsOneWidget);
  });

  testWidgets('Accessibility & Reduced Motion: skeleton blocks taps and disables shimmer ticker when disableAnimations is true', (tester) async {
    var tapped = false;
    double? observedProgress;

    await tester.pumpWidget(
      MaterialApp(
        theme: MajorFitTheme.build(),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600), disableAnimations: true),
          child: Scaffold(
            body: SkeletonShimmerScope(
              semanticLabel: 'Sedang memuat daftar profesi...',
              child: Builder(
                builder: (ctx) {
                  observedProgress = SkeletonShimmerScope.progressOf(ctx);
                  return GestureDetector(
                    onTap: () => tapped = true,
                    child: const SkeletonButton(width: 160, height: 48),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(observedProgress, isNull);

    await tester.tap(find.byType(SkeletonButton), warnIfMissed: false);
    expect(tapped, isFalse);
    expect(find.bySemanticsLabel('Sedang memuat daftar profesi...'), findsOneWidget);
  });

  testWidgets('MajorFitApp shows AppSessionBootstrapSkeleton while auth session is initializing', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _ControlledFakeApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((ref) => _StubAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: false),
              )),
        ],
        child: const MajorFitApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byType(AppSessionBootstrapSkeleton), findsOneWidget);
    expect(find.byType(SkeletonStatisticCard), findsWidgets);
  });

  testWidgets('Every async Admin, Parent, and Child page displays a tailored skeleton after 180ms when pending without overflow', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final pending = Completer<Map<String, dynamic>>();
    final api = _ControlledFakeApiClient(onGet: (_, _) => pending.future);

    final pages = <(String, Widget, AuthState)>[
      ('AdminDashboardPage', const AdminDashboardPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminParentsPage', const AdminParentsPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminChildrenPage', const AdminChildrenPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminSdActivitiesPage', const AdminSdActivitiesPage(showInterestCategories: true), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminInterestExplorationPage', const AdminInterestExplorationPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminQuestionBankPage', const AdminQuestionBankPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminCareersPage', const AdminCareersPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminParentGuidesPage', const AdminParentGuidesPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminHomeActivitiesPage', const AdminHomeActivitiesPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminPersonalityQuestionsPage', const AdminPersonalityQuestionsPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminPersonalityEducationPage', const AdminPersonalityEducationPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminAnalyticsPage', const AdminAnalyticsPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminAuditLogsPage', const AdminAuditLogsPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('AdminSettingsPage', const AdminSettingsPage(), const AuthState(isInitialized: true, user: _adminUser, token: 't')),
      ('ParentDashboardPage', const ParentDashboardPage(), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentChildrenPage', const ParentChildrenPage(), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentChildProgressOverview', const ParentChildProgressPage(section: ParentProgressSection.overview), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentChildProgressReports', const ParentChildProgressPage(section: ParentProgressSection.reports), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentChildProgressRecommendations', const ParentChildProgressPage(section: ParentProgressSection.recommendations), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentPersonalityPage', const ParentPersonalityPage(), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ParentSettingsPage', const ParentSettingsPage(), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildDashboardPage', const ChildDashboardPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildActivityInterest', const ChildActivityPage(childId: 101, moduleType: 'interest_exploration'), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildActivityAbility', const ChildActivityPage(childId: 101, moduleType: 'ability_challenge'), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildInterestExplorationPage', const ChildInterestExplorationPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildPersonalityPage', const ChildPersonalityPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildQuestionBankPage', const ChildQuestionBankPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildCareersPage', const ChildCareersPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildAchievementsPage', const ChildAchievementsPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
      ('ChildHistoryPage', const ChildHistoryPage(childId: 101), const AuthState(isInitialized: true, user: _parentUser, token: 't')),
    ];

    for (final (name, page, auth) in pages) {
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(name),
          child: _wrapApp(api: api, authState: auth, child: page, disableAnimations: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        find.byType(SkeletonShimmerScope),
        findsWidgets,
        reason: '$name should render a SkeletonShimmerScope while API request is pending past 180ms',
      );
      expect(tester.takeException(), isNull, reason: '$name threw layout exception during skeleton');
    }

    // Unmount cleanly so no pending delayed timers remain
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ChildActivityPage shows SkeletonQuestion while starting a question attempt', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final startGate = Completer<Map<String, dynamic>>();
    final api = _ControlledFakeApiClient(
      onGet: (path, _) async => {
        'data': [
          {
            'id': 77,
            'title': 'Petualangan Minat Seru',
            'description': 'Ayo kenal aktivitas favoritmu!',
            'module_type': 'interest_exploration',
            'grade_band': '3-4',
            'questions_count': 5,
            'estimated_minutes': 5,
            'stars_reward': 10,
          },
        ],
      },
      onPost: (path, _) => startGate.future,
    );

    await tester.pumpWidget(_wrapApp(
      api: api,
      child: const ChildActivityPage(childId: 101, moduleType: 'interest_exploration'),
    ));
    await tester.pumpAndSettle();

    final startBtn = find.textContaining('Mulai').first;
    await tester.ensureVisible(startBtn);
    await tester.tap(startBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(find.byType(SkeletonQuestion), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
