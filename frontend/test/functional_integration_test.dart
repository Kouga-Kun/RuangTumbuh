import 'dart:async';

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
import 'package:majorfit_web/features/child/activity/child_activity_page.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';
import 'package:majorfit_web/main.dart';

class _StaticAuthNotifier extends AuthNotifier {
  _StaticAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _FunctionalFakeApi extends ApiClient {
  bool failSaveAnswer = false;
  Completer<void>? child101SummaryGate;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (path == '/auth/me') {
      return {
        'success': true,
        'data': {
          'user': {
            'id': 10,
            'name': 'Ibu Nadia',
            'email': 'ibu.nadia@parent.majorfit.id',
            'role': 'parent',
            'status': 'active',
            'parent_profile': {'relationship_type': 'ibu', 'has_pin': true},
            'children': [
              {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 20},
              {'id': 102, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'total_stars': 40},
            ],
          },
        },
      };
    }

    if (path == '/children/101/dashboard') {
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 20, 'audio_enabled': true},
          'stats': {'total_stars': 20, 'activities_completed': 1, 'badges_unlocked': 1, 'badges_total': 8, 'favorite_careers': 0},
          'activities': [],
          'recent_badges': [],
          'recent_activities': [],
        },
      };
    }

    if (path == '/children/102/dashboard') {
      return {
        'success': true,
        'data': {
          'child': {'id': 102, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'total_stars': 40, 'audio_enabled': false},
          'stats': {'total_stars': 40, 'activities_completed': 2, 'badges_unlocked': 2, 'badges_total': 8, 'favorite_careers': 1},
          'activities': [],
          'recent_badges': [],
          'recent_activities': [],
        },
      };
    }

    if (path == '/children/101/activities') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'code': 'SD_KENALI_DIRI_12',
            'module_type': 'interest_exploration',
            'grade_band': '1-2',
            'title': 'Kenali Diriku (Kelas 1–2 SD)',
            'kid_title': 'Ayo Pilih yang Paling Kamu Suka!',
            'description': 'Eksplorasi minat awal.',
            'instructions': 'Pilih gambar kesukaanmu.',
            'estimated_minutes': 4,
            'reward_stars': 15,
            'questions_count': 2,
          },
        ],
      };
    }

    if (path == '/parent/children') {
      return {
        'success': true,
        'data': [
          {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 20},
          {'id': 102, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'total_stars': 40},
        ],
      };
    }

    if (path == '/parent/children/101/summary') {
      if (child101SummaryGate != null) {
        await child101SummaryGate!.future;
      }
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 20},
          'latest_interest': {
            'parent_summary': 'RINGKASAN KHUSUS RAFI',
            'dominant_categories': [],
            'details': [],
          },
          'latest_ability': null,
          'interest_history': [],
          'ability_history': [],
          'recommendation': null,
          'reports': [],
          'activity_logs': [],
          'achievements': [],
          'favorite_careers': [],
        },
      };
    }

    if (path == '/parent/children/102/summary') {
      return {
        'success': true,
        'data': {
          'child': {'id': 102, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'total_stars': 40},
          'latest_interest': {
            'parent_summary': 'RINGKASAN KHUSUS DAFA',
            'dominant_categories': [],
            'details': [],
          },
          'latest_ability': null,
          'interest_history': [],
          'ability_history': [],
          'recommendation': null,
          'reports': [],
          'activity_logs': [],
          'achievements': [],
          'favorite_careers': [],
        },
      };
    }

    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, dynamic options}) async {
    if (path == '/children/101/activities/1/attempts') {
      return {
        'success': true,
        'data': {
          'id': 500,
          'child_profile_id': 101,
          'activity_id': 1,
          'module_type': 'interest_exploration',
          'grade_band': '1-2',
          'status': 'in_progress',
          'current_question_index': 0,
          'answers': [],
          'questions': [
            {
              'id': 11,
              'prompt_text': 'Kegiatan mana yang kamu suka?',
              'options': [
                {'id': 1011, 'option_label': 'A', 'option_text': 'Menggambar pelangi'},
                {'id': 1012, 'option_label': 'B', 'option_text': 'Mengamati tanaman'},
              ],
            },
            {
              'id': 12,
              'prompt_text': 'Permainan mana yang seru?',
              'options': [
                {'id': 1021, 'option_label': 'A', 'option_text': 'Puzzle angka'},
                {'id': 1022, 'option_label': 'B', 'option_text': 'Merakit balok'},
              ],
            },
          ],
        },
      };
    }
    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(String path, {dynamic data}) async {
    if (failSaveAnswer && path.contains('/answers')) {
      throw ApiException('Tidak dapat terhubung ke server MajorFit.');
    }
    return {'success': true, 'data': {'answered_count': 1}};
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Locked Child Mode blocks jumping to sibling profile URL within same family', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      parentProfile: ParentProfileModel(relationshipType: 'ibu', hasPin: true),
      children: [
        ChildProfileModel(id: 101, nickname: 'Rafi', gradeLevel: 2, gradeBand: '1-2', totalStars: 20),
        ChildProfileModel(id: 102, nickname: 'Dafa', gradeLevel: 6, gradeBand: '5-6', totalStars: 40),
      ],
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(_FunctionalFakeApi()),
        authProvider.overrideWith((ref) => _StaticAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(isInitialized: true, user: parentUser, token: 'tok'),
            )),
      ],
    );
    addTearDown(container.dispose);

    container.read(selectedChildIdProvider.notifier).state = 101;
    container.read(childModeLockedProvider.notifier).state = true;

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MajorFitApp()),
    );
    await tester.pumpAndSettle();

    // Child locked in Rafi (101) tries to open sibling Dafa (102) via direct URL
    container.read(appRouterProvider).go('/child/102/dashboard');
    await tester.pumpAndSettle();

    // MUST stay locked on Rafi (101), never showing Dafa's greeting!
    expect(find.text('Halo, Rafi! 👋'), findsOneWidget);
    expect(find.text('Semangat Belajar, Dafa!'), findsNothing);
  });

  testWidgets('Parent with zero children trying direct /child/101/dashboard gets 403 Forbidden', (tester) async {
    const emptyParent = UserModel(
      id: 20,
      name: 'Orang Tua Baru',
      email: 'baru@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      children: [],
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(_FunctionalFakeApi()),
        authProvider.overrideWith((ref) => _StaticAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(isInitialized: true, user: emptyParent, token: 'tok'),
            )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MajorFitApp()),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go('/child/101/dashboard');
    await tester.pumpAndSettle();

    expect(find.text('403 — Akses Ditolak'), findsOneWidget);
  });

  testWidgets('ChildActivityPage rolls back selected option when saving answer to API fails', (tester) async {
    const parentUser = UserModel(
      id: 10,
      name: 'Ibu Nadia',
      email: 'ibu.nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      children: [
        ChildProfileModel(id: 101, nickname: 'Rafi', gradeLevel: 2, gradeBand: '1-2', totalStars: 20),
      ],
    );

    final api = _FunctionalFakeApi()..failSaveAnswer = true;

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((ref) => _StaticAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true, user: parentUser, token: 'tok'),
              )),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(
            body: ChildActivityPage(childId: 101, moduleType: 'interest_exploration'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Start activity (scroll into view below featured Kenali Minatku & Kenali Kepribadianku cards)
    await tester.ensureVisible(find.text('Mulai Petualangan!'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Petualangan!'));
    await tester.pumpAndSettle();

    // Tap Option A while API is offline/failing
    await tester.tap(find.text('Menggambar pelangi'));
    await tester.pumpAndSettle();

    // Must NOT keep checkmark selected after save failure!
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(find.textContaining('Tidak dapat terhubung ke server'), findsOneWidget);
  });

  testWidgets('ParentChildProgressPage ignores stale slow response after switching child profile', (tester) async {
    final slowGate = Completer<void>();
    final api = _FunctionalFakeApi()..child101SummaryGate = slowGate;

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(
            body: ParentChildProgressPage(section: ParentProgressSection.overview),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // Switch immediately to Dafa (102) while Rafi (101) request is still pending
    await tester.tap(find.text('Dafa (Kls 6)'));
    await tester.pumpAndSettle();
    expect(find.text('RINGKASAN KHUSUS DAFA'), findsOneWidget);

    // Now Rafi's slow response resolves late -> MUST NOT overwrite Dafa's data!
    slowGate.complete();
    await tester.pumpAndSettle();
    expect(find.text('RINGKASAN KHUSUS DAFA'), findsOneWidget);
    expect(find.text('RINGKASAN KHUSUS RAFI'), findsNothing);
  });

  test('AuthNotifier restores locked Child Mode across refresh and clears keys on logout', () async {
    SharedPreferences.setMockInitialValues({
      'majorfit_auth_token': 'persisted-tok',
      kSelectedChildPrefsKey: 101,
      kChildModeLockedPrefsKey: true,
    });

    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(_FunctionalFakeApi())],
    );
    addTearDown(container.dispose);

    // Trigger provider creation & wait for bootstrap() async completion
    final notifier = container.read(authProvider.notifier);
    await notifier.bootstrap();

    expect(container.read(authProvider).isAuthenticated, isTrue);
    expect(container.read(selectedChildIdProvider), 101);
    expect(container.read(childModeLockedProvider), isTrue);

    // Logout must clear both in-memory state and persisted SharedPreferences keys
    await notifier.logout();
    final prefs = await SharedPreferences.getInstance();
    expect(container.read(authProvider).isAuthenticated, isFalse);
    expect(container.read(selectedChildIdProvider), isNull);
    expect(container.read(childModeLockedProvider), isFalse);
    expect(prefs.getString('majorfit_auth_token'), isNull);
    expect(prefs.getInt(kSelectedChildPrefsKey), isNull);
    expect(prefs.getBool(kChildModeLockedPrefsKey), isNull);

    // Tampered/unowned child ID in storage must NOT restore Child Mode lock on refresh
    SharedPreferences.setMockInitialValues({
      'majorfit_auth_token': 'persisted-tok',
      kSelectedChildPrefsKey: 999,
      kChildModeLockedPrefsKey: true,
    });
    await notifier.bootstrap();
    final prefsAfterTamper = await SharedPreferences.getInstance();
    expect(container.read(selectedChildIdProvider), isNull);
    expect(container.read(childModeLockedProvider), isFalse);
    expect(prefsAfterTamper.getInt(kSelectedChildPrefsKey), isNull);
    expect(prefsAfterTamper.getBool(kChildModeLockedPrefsKey), isNull);
  });
}
