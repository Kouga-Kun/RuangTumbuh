import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/interest_bank/admin_interest_exploration_page.dart';
import 'package:majorfit_web/features/child/interest/child_interest_exploration_page.dart';
import 'package:majorfit_web/features/parent/progress/widgets/interest_exploration_132_section.dart';

class _Interest132FakeApi extends ApiClient {
  bool hasInProgress = false;
  int savedCalls = 0;
  bool submitted = false;

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/children/301/interest-exploration/overview') {
      return {
        'success': true,
        'data': {
          'child': {
            'id': 301,
            'nickname': 'Rafi',
            'grade_level': 2,
            'grade_band': '1-2',
            'audio_enabled': false,
            'total_stars': 15,
          },
          'module_title': 'Kenali Minatku',
          'module_subtitle': 'Yuk cerita kegiatan apa yang seru untuk kamu coba!',
          'cycle': {
            'grade_band': '1-2',
            'cycle_number': 1,
            'completed_full_cycles': 0,
            'sessions_completed_in_cycle': 1,
            'target_sessions_in_cycle': 4,
            'next_session_in_cycle': 2,
            'questions_per_session': 11,
            'total_active_in_band': 44,
            'answered_unique_in_cycle': 11,
            'remaining_in_cycle': 33,
            'can_start': true,
          },
          'domains_preview': [
            {'code': 'REA', 'short_name': 'Praktik', 'kid_label': 'Membuat & Merakit', 'color_hex': '#D97706'},
            {'code': 'ART', 'short_name': 'Seni', 'kid_label': 'Menggambar & Berkarya', 'color_hex': '#9333EA'},
            {'code': 'DIG', 'short_name': 'Digital', 'kid_label': 'Teknologi & Karya Digital', 'color_hex': '#4F46E5'},
          ],
          'in_progress_session': hasInProgress
              ? {
                  'id': 888,
                  'cycle_number': 1,
                  'session_in_cycle': 2,
                  'total_questions': 2,
                  'answered_count': 1,
                  'current_question_index': 1,
                }
              : null,
          'latest_kid_result': null,
          'recent_sessions': const [],
          'notice': 'Eksplorasi ketertarikan awal, bukan ujian.',
        },
      };
    }

    if (path == '/children/301/interest-exploration/sessions/888') {
      return {
        'success': true,
        'data': {
          'completed': false,
          'status': 'in_progress',
          'session': _sampleSession(answeredFirst: true),
        },
      };
    }

    if (path == '/parent/children/301/interest-exploration/summary') {
      return {
        'success': true,
        'data': {
          'child': {'id': 301, 'nickname': 'Rafi', 'grade_level': 2, 'current_grade_band': '1-2'},
          'viewing_grade_band': '1-2',
          'is_viewing_archived_band': false,
          'available_history_bands': ['1-2'],
          'has_data': true,
          'in_progress_session': null,
          'last_explored_at': '2026-12-06T12:00:00Z',
          'overview_metrics': {
            'sessions_completed_in_band': 2,
            'current_cycle_number': 1,
            'sessions_in_current_cycle': 2,
            'target_sessions_per_cycle': 4,
            'total_questions_in_band': 44,
            'questions_answered_total': 22,
            'valid_answers_total': 18,
            'null_answers_total': 4,
            'completeness_percentage': 50.0,
          },
          'summary_narrative': 'Dari 2 sesi Kenali Minatku, Rafi mulai menunjukkan ketertarikan pada Seni & Kreativitas.',
          'riasec_domains': [
            {
              'code': 'ART',
              'name': 'Artistic - Seni dan Kreativitas',
              'short_name': 'Seni & Kreativitas',
              'color_hex': '#9333EA',
              'interest_score': 88.89,
              'valid_answers_count': 3,
              'null_answers_count': 1,
              'total_answers_count': 4,
              'is_preliminary': false,
              'can_show_tendency': true,
              'meets_pdf_threshold': true,
              'interpretation_code': 'consistent_interest',
              'interpretation_label': 'Ketertarikan cukup konsisten',
              'interpretation_description': 'Anak cukup konsisten tertarik berkarya.',
              'related_riasec_codes': const [],
            },
            {
              'code': 'INV',
              'name': 'Investigative - Penelitian dan Penemuan',
              'short_name': 'Penelitian & Penemuan',
              'color_hex': '#2563EB',
              'interest_score': null,
              'valid_answers_count': 0,
              'null_answers_count': 2,
              'total_answers_count': 2,
              'is_preliminary': true,
              'can_show_tendency': false,
              'meets_pdf_threshold': false,
              'interpretation_code': 'insufficient_data',
              'interpretation_label': 'Data belum cukup',
              'interpretation_description': 'Respons Belum tahu / belum pernah mencoba tidak dihitung sebagai 0.',
              'related_riasec_codes': const [],
            },
          ],
          'context_domains': [
            {
              'code': 'DIG',
              'name': 'Teknologi dan Digital',
              'short_name': 'Teknologi & Digital',
              'color_hex': '#4F46E5',
              'interest_score': 83.33,
              'valid_answers_count': 2,
              'null_answers_count': 0,
              'total_answers_count': 2,
              'is_preliminary': false,
              'can_show_tendency': true,
              'meets_pdf_threshold': false,
              'interpretation_code': 'emerging_tendency',
              'interpretation_label': 'Kecenderungan mulai terlihat',
              'interpretation_description': 'Konteks tambahan, bukan RIASEC baru.',
              'related_riasec_codes': ['REA', 'INV', 'ART'],
            },
          ],
          'emerging_domains': [
            {'short_name': 'Seni & Kreativitas', 'interest_score': 88.89, 'valid_answers_count': 3},
          ],
          'needs_exploration_domains': [
            {'short_name': 'Penelitian & Penemuan', 'valid_answers_count': 0, 'null_answers_count': 2},
          ],
          'trend_over_time': {
            'has_trend': true,
            'note': 'Perubahan skor kumulatif lintas sesi.',
            'domains': [
              {
                'code': 'ART',
                'short_name': 'Seni & Kreativitas',
                'color_hex': '#9333EA',
                'delta': 16.7,
                'direction_label': 'Ketertarikan Menguat',
                'points': [
                  {'session_label': 'S1 (C1)', 'score': 66.7},
                  {'session_label': 'S2 (C1)', 'score': 83.3},
                ],
              },
            ],
          },
          'sessions_history': [
            {
              'id': 801,
              'grade_band': '1-2',
              'is_current_band': true,
              'cycle_number': 1,
              'session_in_cycle': 1,
              'valid_answered_count': 9,
              'null_answered_count': 2,
              'completed_at': '2026-12-06T11:00:00Z',
            },
          ],
          'recommended_activities': [
            {
              'domain_short_name': 'Seni & Kreativitas',
              'color_hex': '#9333EA',
              'reason_badge': 'Mendukung Ketertarikan',
              'reason': 'Anak mulai tertarik pada kegiatan menggambar.',
              'activities': ['Menggambar bebas di kanvas', 'Membuat kolase kertas warna'],
              'linked_home_template': {
                'title': 'Melukis Kanvas Imajinasi',
                'duration_label': '25 menit',
              },
            },
          ],
          'scoring_methodology': {
            'no_double_counting_note': 'Lima bidang tambahan bukan tipe RIASEC baru dan tidak menggandakan skor.',
            'disclaimer': 'Skor menggambarkan ketertarikan anak saat ini, bukan ukuran kecerdasan.',
          },
        },
      };
    }

    if (path == '/parent/children/302/interest-exploration/summary') {
      return {
        'success': true,
        'data': {
          'child': {'id': 302, 'nickname': 'Alya', 'grade_level': 4, 'current_grade_band': '3-4'},
          'viewing_grade_band': '3-4',
          'is_viewing_archived_band': false,
          'available_history_bands': ['3-4'],
          'has_data': false,
          'overview_metrics': {'total_questions_in_band': 44},
          'summary_narrative': 'Alya belum menyelesaikan sesi Kenali Minatku pada kelompok kelas 3-4 SD.',
          'scoring_methodology': {'disclaimer': 'Data terpisah per profil anak.'},
        },
      };
    }

    if (path == '/admin/interest-exploration/questions') {
      return {
        'success': true,
        'data': {
          'summary': {
            'total_non_archived': 132,
            'active': 132,
            'inactive': 0,
            'archived': 0,
            'domains_count': 11,
            'active_by_band': {'1-2': 44, '3-4': 44, '5-6': 44},
            'domains': [
              {'code': 'REA', 'name': 'Realistic - Praktik dan Keterampilan', 'short_name': 'Praktik & Keterampilan', 'domain_group': 'riasec'},
              {'code': 'DIG', 'name': 'Teknologi dan Digital', 'short_name': 'Teknologi & Digital', 'domain_group': 'context_extension'},
            ],
            'matrix_active': [
              {'code': 'REA', 'short_name': 'Praktik & Keterampilan', 'domain_group': 'riasec', '1-2': 4, '3-4': 4, '5-6': 4, 'total': 12},
              {'code': 'DIG', 'short_name': 'Teknologi & Digital', 'domain_group': 'context_extension', '1-2': 4, '3-4': 4, '5-6': 4, 'total': 12},
            ],
            'source_notice': 'Materi awal Versi 1.0 (132 pertanyaan, PDF MajorFit).',
          },
          'response_scale': _adminScale(),
          'items': [
            {
              'id': 1,
              'code': 'MF-MIN-G12-REA-01',
              'grade_band': '1-2',
              'item_number': 1,
              'domain_code': 'REA',
              'domain_name': 'Realistic - Praktik dan Keterampilan',
              'domain_short_name': 'Praktik & Keterampilan',
              'domain_group': 'riasec',
              'domain_color_hex': '#D97706',
              'related_riasec_codes': const [],
              'question_text': 'Kamu mendapat balok susun. Seberapa tertarik kamu mencoba membuat menara yang tinggi dan kokoh?',
              'response_options': _adminScale(),
              'is_active': true,
              'is_archived': false,
              'answers_count': 3,
            },
          ],
          'meta': {'current_page': 1, 'last_page': 3, 'per_page': 44, 'total': 132},
        },
      };
    }

    if (path == '/auth/me') {
      return {'success': true, 'data': null};
    }

    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, Options? options}) async {
    if (path == '/children/301/interest-exploration/sessions') {
      return {
        'success': true,
        'data': {
          'resumed': false,
          'completed': false,
          'session': _sampleSession(answeredFirst: false),
        },
      };
    }
    if (path == '/children/301/interest-exploration/sessions/888/submit') {
      submitted = true;
      return {
        'success': true,
        'data': {
          'session_id': 888,
          'cycle_number': 1,
          'session_in_cycle': 2,
          'completeness_percentage': 50.0,
          'stars_earned': 3,
          'headline': 'Hebat! Kamu sudah menyelesaikan sesi eksplorasi minat!',
          'message': 'Sepertinya kamu mulai tertarik pada kegiatan membuat & merakit.',
          'encouragement': 'Ayo coba kegiatan lain untuk menemukan hal-hal baru yang kamu sukai!',
          'session_highlights': {
            'very_interested': [
              {'domain_code': 'REA', 'kid_label': 'Membuat & Merakit'},
            ],
            'interested': const [],
            'new_to_explore': [
              {'domain_code': 'ART', 'kid_label': 'Menggambar & Berkarya'},
            ],
          },
          'emerging_activities': [
            {'code': 'REA', 'kid_label': 'Membuat & Merakit', 'color_hex': '#D97706', 'interpretation_label': 'Kecenderungan mulai terlihat'},
          ],
          'fun_activity_ideas': [
            {
              'domain_kid_label': 'Membuat & Merakit',
              'color_hex': '#D97706',
              'reason_badge': 'Mendukung Ketertarikan',
              'activities': ['Menyusun menara dari balok susun'],
            },
          ],
          'disclaimer': 'Ini bukan ujian dan tidak ada jawaban benar atau salah.',
        },
      };
    }
    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(String path, {dynamic data}) async {
    if (path.endsWith('/answers')) {
      savedCalls++;
    }
    return {'success': true, 'data': {}};
  }

  Map<String, dynamic> _sampleSession({required bool answeredFirst}) {
    return {
      'id': 888,
      'grade_level': 2,
      'grade_band': '1-2',
      'cycle_number': 1,
      'session_in_cycle': 2,
      'status': 'in_progress',
      'total_questions': 2,
      'answered_count': answeredFirst ? 1 : 0,
      'current_question_index': answeredFirst ? 1 : 0,
      'response_options': const [
        {'code': 'very_interested', 'label': 'Sangat ingin mencoba', 'emoji': '🌟'},
        {'code': 'interested', 'label': 'Tertarik mencoba', 'emoji': '😊'},
        {'code': 'unknown_not_tried', 'label': 'Belum tahu / belum pernah mencoba', 'emoji': '🤔'},
        {'code': 'not_interested', 'label': 'Belum tertarik saat ini', 'emoji': '🙂'},
      ],
      'questions': const [
        {
          'order': 1,
          'question_id': 11,
          'code': 'MF-MIN-G12-REA-01',
          'domain_code': 'REA',
          'domain_kid_label': 'Membuat & Merakit',
          'domain_color_hex': '#D97706',
          'question_text': 'Kamu mendapat balok susun. Seberapa tertarik kamu mencoba membuat menara?',
        },
        {
          'order': 2,
          'question_id': 12,
          'code': 'MF-MIN-G12-ART-01',
          'domain_code': 'ART',
          'domain_kid_label': 'Menggambar & Berkarya',
          'domain_color_hex': '#9333EA',
          'question_text': 'Kamu mendapat kertas dan krayon. Seberapa tertarik kamu menggambar bebas?',
        },
      ],
      'answers': answeredFirst
          ? const [
              {'question_id': 11, 'question_order': 1, 'response_code': 'very_interested'},
            ]
          : const [],
    };
  }

  List<Map<String, dynamic>> _adminScale() => const [
        {'code': 'very_interested', 'label': 'Sangat ingin mencoba', 'score': 3, 'is_scored': true, 'emoji': '🌟'},
        {'code': 'interested', 'label': 'Tertarik mencoba', 'score': 2, 'is_scored': true, 'emoji': '😊'},
        {'code': 'unknown_not_tried', 'label': 'Belum tahu / belum pernah mencoba', 'score': null, 'is_scored': false, 'emoji': '🤔'},
        {'code': 'not_interested', 'label': 'Belum tertarik saat ini', 'score': 0, 'is_scored': true, 'emoji': '🙂'},
      ];
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpWrapped(
    WidgetTester tester,
    Widget child,
    ApiClient api, {
    Size size = const Size(1440, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ChildInterestExplorationPage completes 1-question-at-a-time flow without weights or overflow', (tester) async {
    final api = _Interest132FakeApi();
    await pumpWrapped(tester, const ChildInterestExplorationPage(childId: 301), api, size: const Size(390, 844));

    expect(find.text('Kenali Minatku ✨'), findsOneWidget);
    expect(find.text('11 / 44 pertanyaan'), findsOneWidget);

    await tester.ensureVisible(find.textContaining('Mulai Eksplorasi'));
    await tester.tap(find.textContaining('Mulai Eksplorasi'));
    await tester.pumpAndSettle();

    expect(find.text('Pertanyaan 1 dari 2'), findsOneWidget);
    expect(find.textContaining('balok susun'), findsOneWidget);
    expect(find.textContaining('Nilai:'), findsNothing); // No weights in Child Mode!

    await tester.tap(find.text('Sangat ingin mencoba'));
    await tester.pumpAndSettle();
    expect(api.savedCalls, 1);

    await tester.ensureVisible(find.text('Selanjutnya'));
    await tester.tap(find.text('Selanjutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Pertanyaan 2 dari 2'), findsOneWidget);
    // Navigate back & forward cleanly
    await tester.ensureVisible(find.text('Sebelumnya'));
    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan 1 dari 2'), findsOneWidget);

    await tester.ensureVisible(find.text('Selanjutnya'));
    await tester.tap(find.text('Selanjutnya'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Belum tahu / belum pernah mencoba'));
    await tester.pumpAndSettle();
    expect(api.savedCalls, 2);

    await tester.ensureVisible(find.text('Selesai Eksplorasi!'));
    await tester.tap(find.text('Selesai Eksplorasi!'));
    await tester.pumpAndSettle();

    expect(api.submitted, isTrue);
    expect(find.text('Hebat! Kamu sudah menyelesaikan sesi eksplorasi minat!'), findsOneWidget);
    expect(find.text('Menyusun menara dari balok susun'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChildInterestExplorationPage displays and resumes in-progress session', (tester) async {
    final api = _Interest132FakeApi()..hasInProgress = true;
    await pumpWrapped(tester, const ChildInterestExplorationPage(childId: 301), api, size: const Size(820, 1024));

    expect(find.textContaining('Yuk Lanjutkan Sesi 2'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan Eksplorasi').first);
    await tester.pumpAndSettle();

    expect(find.text('Pertanyaan 2 dari 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('InterestExploration132Section renders 6 RIASEC + 5 context domains, NULL state, trend, and isolates siblings', (tester) async {
    final api = _Interest132FakeApi();
    final rafi = ChildProfileModel.fromJson({
      'id': 301,
      'nickname': 'Rafi',
      'grade_level': 2,
      'grade_band': '1-2',
      'avatar_code': 'star',
      'theme_color': 'sky',
      'total_stars': 15,
    });
    final alya = ChildProfileModel.fromJson({
      'id': 302,
      'nickname': 'Alya',
      'grade_level': 4,
      'grade_band': '3-4',
      'avatar_code': 'rocket',
      'theme_color': 'teal',
      'total_stars': 20,
    });

    await pumpWrapped(
      tester,
      SingleChildScrollView(child: InterestExploration132Section(child: rafi)),
      api,
      size: const Size(390, 844),
    );

    expect(find.text('6 Bidang Kerangka Dasar RIASEC'), findsOneWidget);
    expect(find.text('5 Bidang Konteks Eksplorasi Tambahan (Bukan Tipe RIASEC Baru)'), findsOneWidget);
    expect(find.text('Belum dinilai'), findsOneWidget); // NULL-only INV domain!
    expect(find.text('88.9%'), findsOneWidget);
    expect(find.textContaining('Irisan RIASEC: REA, INV, ART'), findsOneWidget);
    expect(find.text('Perubahan Kecenderungan dari Waktu ke Waktu'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch child -> Rafi's data disappears completely!
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: Scaffold(body: SingleChildScrollView(child: InterestExploration132Section(child: alya))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Alya belum menyelesaikan sesi Kenali Minatku'), findsOneWidget);
    expect(find.text('6 Bidang Kerangka Dasar RIASEC'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AdminInterestExplorationPage renders 132 metrics, filters, and detail weight dialog across all viewports without overflow', (tester) async {
    final api = _Interest132FakeApi();
    for (final size in const [Size(1440, 900), Size(820, 1024), Size(390, 844)]) {
      await pumpWrapped(tester, const AdminInterestExplorationPage(), api, size: size);
      expect(find.text('Bank Pertanyaan Kenali Minatku (132)'), findsOneWidget);
      expect(find.text('MF-MIN-G12-REA-01'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await pumpWrapped(tester, const AdminInterestExplorationPage(), api, size: const Size(1440, 900));
    await tester.ensureVisible(find.text('Detail & Bobot').first);
    await tester.tap(find.text('Detail & Bobot').first);
    await tester.pumpAndSettle();

    expect(find.text('Detail MF-MIN-G12-REA-01'), findsOneWidget);
    expect(find.text('NULL (Tidak dihitung sebagai 0)'), findsOneWidget);
    expect(find.text('Nilai: 3 (Dihitung)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChildInterestExplorationPage completion buttons stay visible with proper contrast and working navigation across Child themes and viewports', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final viewports = <Size>[
      const Size(1440, 900),
      const Size(1024, 768),
      const Size(768, 1024),
      const Size(390, 844),
    ];

    Future<GoRouter> pumpAndCompleteSession(
      WidgetTester tester, {
      required ChildThemeSpec spec,
      required Size size,
      required String keySuffix,
    }) async {
      tester.view.physicalSize = size;
      final api = _Interest132FakeApi();
      final router = GoRouter(
        initialLocation: '/child/301/kenali-diriku/minatku',
        routes: [
          GoRoute(
            path: '/child/301/kenali-diriku/minatku',
            builder: (_, _) => const Scaffold(body: ChildInterestExplorationPage(childId: 301)),
          ),
          GoRoute(
            path: '/child/301/kenali-diriku',
            builder: (_, _) => const Scaffold(body: Center(child: Text('KENALI_DIRIKU_HUB'))),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('minatku_result_$keySuffix'),
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp.router(
            theme: MajorFitTheme.buildChild(spec),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.textContaining('Mulai Eksplorasi'));
      await tester.tap(find.textContaining('Mulai Eksplorasi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sangat ingin mencoba'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Selanjutnya'));
      await tester.tap(find.text('Selanjutnya'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tertarik mencoba'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Selesai Eksplorasi!'));
      await tester.tap(find.text('Selesai Eksplorasi!'));
      await tester.pumpAndSettle();

      return router;
    }

    // Check across all 4 responsive viewports and distinct Child themes
    for (var i = 0; i < viewports.length; i++) {
      final size = viewports[i];
      final spec = kChildThemeSpecs[i % kChildThemeSpecs.length];
      await pumpAndCompleteSession(
        tester,
        spec: spec,
        size: size,
        keySuffix: '${spec.code}_${size.width.toInt()}',
      );

      final primaryFinder = find.byKey(const ValueKey('interest_result_back_to_minatku_button'));
      final secondaryFinder = find.byKey(const ValueKey('interest_result_to_kenali_diriku_button'));

      expect(primaryFinder, findsOneWidget);
      expect(secondaryFinder, findsOneWidget);

      // Verify labels and icons are rendered inside both buttons (no empty button)
      expect(find.descendant(of: primaryFinder, matching: find.text('Kembali ke Kenali Minatku')), findsOneWidget);
      expect(find.descendant(of: primaryFinder, matching: find.byIcon(Icons.explore_rounded)), findsOneWidget);
      expect(find.descendant(of: secondaryFinder, matching: find.text('Ke Kenali Diriku')), findsOneWidget);
      expect(find.descendant(of: secondaryFinder, matching: find.byIcon(Icons.arrow_back_rounded)), findsOneWidget);

      // Regression guard: ensure EVERY button in completion view has visible content
      for (final btnFinder in [primaryFinder, secondaryFinder]) {
        final rect = tester.getRect(btnFinder);
        expect(rect.height, greaterThanOrEqualTo(48.0));
        expect(rect.width, greaterThan(120.0));
      }

      // Regression guard: OutlinedButton must NOT inherit solid white background under white foreground text
      final secondaryMaterial = tester.widget<Material>(
        find.descendant(of: secondaryFinder, matching: find.byType(Material)).first,
      );
      final bg = secondaryMaterial.color;
      expect(bg, isNotNull);
      expect(bg, isNot(Colors.white), reason: 'Secondary button must not be white-on-white in ${spec.code} theme');
      expect((bg!.a * 255).round(), lessThan(200), reason: 'Secondary button should use translucent dark frost over gradient');

      final secondaryButton = tester.widget<ButtonStyleButton>(secondaryFinder);
      final fg = secondaryButton.style?.foregroundColor?.resolve(<WidgetState>{});
      expect(fg, Colors.white);
      expect(bg, isNot(fg));

      // On wider layouts both buttons align to identical height
      if (size.width >= 768) {
        final pRect = tester.getRect(primaryFinder);
        final sRect = tester.getRect(secondaryFinder);
        expect(pRect.height, closeTo(sRect.height, 0.5));
      }

      expect(tester.takeException(), isNull, reason: 'Overflow at ${size.width}px');
    }

    // Verify primary button returns to Kenali Minatku overview
    await pumpAndCompleteSession(
      tester,
      spec: kChildThemeSpecs.first,
      size: const Size(1280, 900),
      keySuffix: 'nav_primary',
    );
    await tester.tap(find.byKey(const ValueKey('interest_result_back_to_minatku_button')));
    await tester.pumpAndSettle();
    expect(find.text('Kenali Minatku ✨'), findsOneWidget);

    // Verify secondary button navigates to Kenali Diriku hub
    await pumpAndCompleteSession(
      tester,
      spec: kChildThemeSpecs[1], // Galaxy dark canvas
      size: const Size(1280, 900),
      keySuffix: 'nav_secondary',
    );
    await tester.tap(find.byKey(const ValueKey('interest_result_to_kenali_diriku_button')));
    await tester.pumpAndSettle();
    expect(find.text('KENALI_DIRIKU_HUB'), findsOneWidget);
  });
}
