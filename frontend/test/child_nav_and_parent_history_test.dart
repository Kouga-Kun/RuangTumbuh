import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/child/dashboard/child_dashboard_page.dart';
import 'package:majorfit_web/features/child/layout/child_mode_shell.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';
import 'package:majorfit_web/features/parent/progress/widgets/parent_activity_history_card.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _HistoryFakeApiClient extends ApiClient {
  List<Map<String, dynamic>> interestHistory;
  List<Map<String, dynamic>> activityLogs;
  String themeColor;

  _HistoryFakeApiClient({
    this.interestHistory = const [],
    this.activityLogs = const [],
    this.themeColor = 'sky',
  });

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/parent/children') {
      return {
        'data': [
          {
            'id': 301,
            'nickname': 'Alya',
            'grade_level': 4,
            'grade_band': '3-4',
            'avatar_code': 'painter',
            'theme_color': themeColor,
            'total_stars': 120,
          },
        ],
      };
    }
    if (path == '/parent/children/301/summary') {
      return {
        'data': {
          'child': {'id': 301, 'nickname': 'Alya', 'grade_level': 4, 'grade_band': '3-4'},
          'interest_history': interestHistory,
          'ability_history': const [],
          'activity_logs': activityLogs,
        },
      };
    }
    if (path == '/children/301/dashboard') {
      return {
        'data': {
          'child': {
            'id': 301,
            'nickname': 'Alya',
            'grade_level': 4,
            'grade_band': '3-4',
            'avatar_code': 'painter',
            'theme_color': themeColor,
            'audio_enabled': true,
          },
          'stats': {
            'total_stars': 120,
            'activities_completed': 6,
            'badges_unlocked': 4,
            'badges_total': 10,
            'favorite_careers': 5,
          },
          'recent_badges': [],
        },
      };
    }
    return {'data': {}};
  }
}

UserModel _makeParent({String themeColor = 'sky'}) => UserModel(
      id: 1,
      name: 'Ibu Nadia',
      email: 'nadia@parent.majorfit.id',
      role: 'parent',
      status: 'active',
      children: [
        ChildProfileModel(
          id: 301,
          nickname: 'Alya',
          gradeLevel: 4,
          gradeBand: '3-4',
          avatarCode: 'painter',
          themeColor: themeColor,
          totalStars: 120,
        ),
      ],
    );

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Child Mode removes horizontal navbar across all 9 routes, viewports (1440/1024/768/390), and themes', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final routes = [
      ('/child/301/dashboard', null),
      ('/child/301/kenali-diriku', 'Kembali ke Beranda'),
      ('/child/301/kenali-diriku/minatku', 'Kembali ke Kenali Diriku'),
      ('/child/301/kenali-diriku/kepribadian', 'Kembali ke Kenali Diriku'),
      ('/child/301/asah-kemampuanku', 'Kembali ke Beranda'),
      ('/child/301/asah-kemampuanku/bank-soal', 'Kembali ke Asah Kemampuanku'),
      ('/child/301/cita-citaku', 'Kembali ke Beranda'),
      ('/child/301/pencapaian', 'Kembali ke Beranda'),
      ('/child/301/riwayat', 'Kembali ke Beranda'),
    ];

    final viewportsAndThemes = [
      (const Size(1440, 900), 'sky'),
      (const Size(1024, 768), 'galaxy'),
      (const Size(768, 1024), 'ocean'),
      (const Size(390, 844), 'sunset'),
    ];

    for (final (size, themeCode) in viewportsAndThemes) {
      tester.view.physicalSize = size;
      final api = _HistoryFakeApiClient(themeColor: themeCode);

      for (final (route, expectedBackLabel) in routes) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('${size.width}_${themeCode}_$route'),
            overrides: [
              apiClientProvider.overrideWithValue(api),
              authProvider.overrideWith((ref) => _StubAuthNotifier(
                    ref.read(apiClientProvider),
                    AuthState(isInitialized: true, token: 't', user: _makeParent(themeColor: themeCode)),
                  )),
            ],
            child: MaterialApp(
              home: ChildModeShell(
                childId: 301,
                currentLocation: route,
                child: const Center(child: Text('Konten Modul')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Horizontal navbar items MUST NEVER exist anywhere in ChildModeShell
        expect(find.text('Berandaku'), findsNothing, reason: 'Old navbar label found on $route at $size');
        expect(find.text('Riwayatku'), findsNothing, reason: 'Old navbar label found on $route at $size');
        expect(find.text('Asah Hebat'), findsNothing, reason: 'Old navbar label found on $route at $size');

        final backBtn = find.byKey(const ValueKey('child_mode_back_button'));
        if (expectedBackLabel == null) {
          expect(backBtn, findsNothing, reason: 'Dashboard should not display a back button');
        } else {
          expect(backBtn, findsOneWidget, reason: '$route should display back button');
          if (size.width >= 420) {
            expect(find.text(expectedBackLabel), findsOneWidget);
          } else {
            expect(find.text('Kembali'), findsOneWidget);
          }
        }
        expect(tester.takeException(), isNull, reason: 'Overflow on $route theme=$themeCode size=$size');
      }
    }
  });

  testWidgets('Child Mode full navigation flow works via Dashboard cards, Back button, and clickable top-bar profile', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _HistoryFakeApiClient(themeColor: 'forest');
    final router = GoRouter(
      initialLocation: '/child/301/dashboard',
      routes: [
        ShellRoute(
          builder: (_, state, child) => ChildModeShell(
            childId: 301,
            currentLocation: state.matchedLocation,
            child: child,
          ),
          routes: [
            GoRoute(path: '/child/301/dashboard', builder: (_, _) => const ChildDashboardPage(childId: 301)),
            GoRoute(path: '/child/301/kenali-diriku', builder: (_, _) => const Center(child: Text('PAGE_KENALI_DIRIKU'))),
            GoRoute(path: '/child/301/kenali-diriku/minatku', builder: (_, _) => const Center(child: Text('PAGE_MINATKU'))),
            GoRoute(path: '/child/301/kenali-diriku/kepribadian', builder: (_, _) => const Center(child: Text('PAGE_KEPRIBADIAN'))),
            GoRoute(path: '/child/301/asah-kemampuanku', builder: (_, _) => const Center(child: Text('PAGE_ASAH'))),
            GoRoute(path: '/child/301/asah-kemampuanku/bank-soal', builder: (_, _) => const Center(child: Text('PAGE_BANK_SOAL'))),
            GoRoute(path: '/child/301/cita-citaku', builder: (_, _) => const Center(child: Text('PAGE_CAREERS'))),
            GoRoute(path: '/child/301/pencapaian', builder: (_, _) => const Center(child: Text('PAGE_ACHIEVEMENTS'))),
            GoRoute(path: '/child/301/riwayat', builder: (_, _) => const Center(child: Text('PAGE_HISTORY'))),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((ref) => _StubAuthNotifier(
                ref.read(apiClientProvider),
                AuthState(isInitialized: true, token: 't', user: _makeParent(themeColor: 'forest')),
              )),
        ],
        child: MaterialApp.router(theme: MajorFitTheme.build(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // Dashboard has all 5 primary navigation cards including Pencapaian & Riwayat
    expect(find.text('Kenali Diriku'), findsOneWidget);
    expect(find.text('Asah Kemampuanku'), findsOneWidget);
    expect(find.text('Jelajahi Cita-citaku'), findsOneWidget);
    expect(find.text('Pencapaian & Lencana'), findsOneWidget);
    expect(find.text('Riwayat Petualanganku'), findsOneWidget);
    expect(find.byKey(const ValueKey('child_mode_back_button')), findsNothing);

    // Navigate to Pencapaian via dashboard card, then back to dashboard
    final badgeCard = find.text('Pencapaian & Lencana');
    await tester.ensureVisible(badgeCard);
    await tester.tap(badgeCard);
    await tester.pumpAndSettle();
    expect(find.text('PAGE_ACHIEVEMENTS'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('child_mode_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Arena Petualangan RuangTumbuh'), findsOneWidget);

    // Navigate to Riwayat via dashboard card, then back to dashboard
    final histCard = find.text('Riwayat Petualanganku');
    await tester.ensureVisible(histCard);
    await tester.tap(histCard);
    await tester.pumpAndSettle();
    expect(find.text('PAGE_HISTORY'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('child_mode_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Arena Petualangan RuangTumbuh'), findsOneWidget);

    // Deep nested sub-route: Minatku -> Back returns to Kenali Diriku -> Back returns to Dashboard
    router.go('/child/301/kenali-diriku/minatku');
    await tester.pumpAndSettle();
    expect(find.text('PAGE_MINATKU'), findsOneWidget);
    expect(find.text('Kembali ke Kenali Diriku'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('child_mode_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('PAGE_KENALI_DIRIKU'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('child_mode_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Arena Petualangan RuangTumbuh'), findsOneWidget);

    // Deep nested sub-route: Bank Soal -> Back returns to Asah Kemampuanku
    router.go('/child/301/asah-kemampuanku/bank-soal');
    await tester.pumpAndSettle();
    expect(find.text('PAGE_BANK_SOAL'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('child_mode_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('PAGE_ASAH'), findsOneWidget);

    // Tapping child's name in top bar returns to Dashboard from any feature page
    await tester.tap(find.text('Alya'));
    await tester.pumpAndSettle();
    expect(find.text('Arena Petualangan RuangTumbuh'), findsOneWidget);
  });

  testWidgets('Parent activity history cards have strictly identical full width, left/right alignment, and dynamic height for 1, 2, and 6 items across 1440/1024/768/390px', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final longItem = {
      'id': 1,
      'module_type': 'interest_exploration',
      'activity': {
        'title': 'Petualangan Eksplorasi Minat & Hobi Anak Sekolah Dasar Menyeluruh Semester Genap',
      },
      'stars_earned': 25,
      'calculated_at': '2026-12-07T09:30:00Z',
      'parent_summary':
          'Alya menunjukkan ketertarikan yang sangat konsisten pada aktivitas bereksperimen sains, menggambar cerita bergambar, serta bekerja sama dalam proyek kelompok kecil bersama teman sebaya di rumah maupun sekolah.',
      'interpretation':
          'Orang tua dapat memperkaya stimulasi melalui percobaan sains dapur sederhana dan jurnal gambar mingguan tanpa memberikan tekanan akademik.',
      'dominant_categories': [
        {'code': 'ART', 'name': 'Seni & Kreativitas', 'score': 92},
        {'code': 'NATURE', 'name': 'Alam & Sains', 'score': 88},
      ],
    };

    final shortItem = {
      'id': 2,
      'module_type': 'ability_challenge',
      'activity': {'title': 'Kuis'},
      'stars_earned': 10,
      'overall_score': 85,
      'calculated_at': '2026-12-06T14:00:00Z',
      'parent_summary': 'Bagus.',
    };

    final extraItems = List.generate(
      4,
      (i) => {
        'id': 10 + i,
        'module_type': i.isEven ? 'interest_132' : 'personality',
        'title': i == 0 ? 'Sesi ${i + 1}' : 'Aktivitas Eksplorasi Mingguan Tahap ${i + 1} — Pengamatan Mandiri',
        'stars_earned': 15 + i * 5,
        'calculated_at': '2026-12-0${i + 1}T11:15:00Z',
        'parent_summary': i == 1
            ? 'Ringkas.'
            : 'Anak menyelesaikan seluruh pertanyaan dengan antusias dan mulai berani menjelaskan alasan pilihannya.',
        if (i == 2) 'kid_feedback': 'Wah, kamu hebat sekali sudah mencoba semua cerita hari ini!',
      },
    );

    final sampleLogs = [
      {
        'id': 1,
        'event_type': 'activity_completed',
        'title': 'Menyelesaikan Eksplorasi Panjang Tentang Minat Sains dan Seni Kreatif Anak',
        'subtitle': '+25 bintang',
        'occurred_at': '2026-12-07T09:30:00Z',
      },
      {
        'id': 2,
        'event_type': 'badge_unlocked',
        'title': 'Lencana Baru',
        'subtitle': 'Penjelajah',
        'occurred_at': '2026-12-06T14:05:00Z',
      },
    ];

    final cases = <(String, List<Map<String, dynamic>>, Size)>[
      ('1_item_1440', [shortItem], const Size(1440, 900)),
      ('2_items_1440', [longItem, shortItem], const Size(1440, 900)),
      ('2_items_1024', [longItem, shortItem], const Size(1024, 768)),
      ('2_items_768', [longItem, shortItem], const Size(768, 1024)),
      ('2_items_390', [longItem, shortItem], const Size(390, 844)),
      ('6_items_1440', [longItem, shortItem, ...extraItems], const Size(1440, 2000)),
      ('6_items_390', [longItem, shortItem, ...extraItems], const Size(390, 2600)),
    ];

    for (final (label, items, size) in cases) {
      tester.view.physicalSize = size;
      final api = _HistoryFakeApiClient(
        interestHistory: items,
        activityLogs: sampleLogs,
      );

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('hist_case_$label'),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((ref) => _StubAuthNotifier(
                  ref.read(apiClientProvider),
                  AuthState(isInitialized: true, token: 't', user: _makeParent()),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.buildParent(),
            home: const Scaffold(
              body: ParentChildProgressPage(section: ParentProgressSection.activities),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cards = find.byType(ParentActivityHistoryCard);
      expect(cards, findsNWidgets(items.length), reason: 'Case $label card count mismatch');

      final firstRect = tester.getRect(cards.at(0));
      // Must fill parent panel width (far wider than short text width)
      expect(firstRect.width, greaterThan(size.width * 0.72), reason: 'Case $label first card not full width');

      for (int i = 1; i < items.length; i++) {
        final prevRect = tester.getRect(cards.at(i - 1));
        final rect = tester.getRect(cards.at(i));
        expect(rect.width, closeTo(firstRect.width, 0.01), reason: 'Case $label card #$i width differs');
        expect(rect.left, closeTo(firstRect.left, 0.01), reason: 'Case $label card #$i indented horizontally');
        expect(rect.right, closeTo(firstRect.right, 0.01), reason: 'Case $label card #$i right edge misaligned');
        expect(rect.top - prevRect.bottom, closeTo(12.0, 0.5), reason: 'Case $label card #$i gap inconsistent');
      }

      // Dynamic height check when comparing longItem vs shortItem
      if (items.length >= 2) {
        final longRect = tester.getRect(cards.at(0));
        final shortRect = tester.getRect(cards.at(1));
        expect(longRect.height, greaterThan(shortRect.height), reason: 'Case $label heights should adapt dynamically');
      }

      // Verify timeline cards also have identical width & alignment
      final logCards = find.byType(ParentActivityTimelineCard);
      expect(logCards, findsNWidgets(2));
      final log0 = tester.getRect(logCards.at(0));
      final log1 = tester.getRect(logCards.at(1));
      expect(log1.width, closeTo(log0.width, 0.01), reason: 'Case $label timeline card width differs');
      expect(log1.left, closeTo(log0.left, 0.01), reason: 'Case $label timeline card left differs');
      expect(log1.right, closeTo(log0.right, 0.01), reason: 'Case $label timeline card right differs');

      // Required content preserved on 2+ items
      if (items.length >= 2) {
        expect(find.descendant(of: cards.at(0), matching: find.text('Kenali Diriku • Minat')), findsOneWidget);
        expect(find.descendant(of: cards.at(1), matching: find.text('Asah Kemampuanku')), findsOneWidget);
        expect(find.descendant(of: cards.at(0), matching: find.text('+25 bintang')), findsOneWidget);
        expect(find.descendant(of: cards.at(1), matching: find.text('+10 bintang')), findsOneWidget);
        expect(find.descendant(of: cards.at(1), matching: find.text('Skor 85%')), findsOneWidget);
        expect(
          find.descendant(of: cards.at(0), matching: find.textContaining('Orang tua dapat memperkaya stimulasi')),
          findsOneWidget,
        );
      }

      expect(tester.takeException(), isNull, reason: 'Overflow in case $label');
    }
  });
}
