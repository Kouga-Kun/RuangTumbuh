import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/question_bank/admin_question_bank_page.dart';
import 'package:majorfit_web/features/child/question_bank/child_question_bank_page.dart';
import 'package:majorfit_web/features/parent/progress/widgets/academic_bank_progress_section.dart';

class _QuestionBankFakeApi extends ApiClient {
  bool emptyActivePool = false;
  int savedCalls = 0;
  bool submitted = false;
  String? lastParentSubjectQuery;

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/children/201/question-bank/overview') {
      return {
        'success': true,
        'data': {
          'child': {
            'id': 201,
            'nickname': 'Rafi',
            'grade_level': 2,
            'grade_band': '1-2',
            'audio_enabled': false,
            'total_stars': 12,
          },
          'module_title': 'Latihan Bank Soal Kelas 2 SD',
          'module_subtitle': 'Soal pilihan ganda acak khusus untuk kelasmu!',
          'pool': {
            'grade_level': 2,
            'total_for_grade': 100,
            'active_count': emptyActivePool ? 0 : 10,
            'fresh_active_count': emptyActivePool ? 0 : 10,
            'answered_unique_count': 0,
            'draft_count': emptyActivePool ? 99 : 89,
            'needs_revision_count': 1,
            'difficulties': {'Mudah': emptyActivePool ? 0 : 6, 'Menengah': emptyActivePool ? 0 : 4, 'Menantang': 0},
            'can_start': !emptyActivePool,
            'availability_message': emptyActivePool
                ? 'Belum ada soal aktif untuk Kelas 2 SD. Saat ini terdapat 99 soal draf dan 1 soal perlu perbaikan.'
                : null,
          },
          'subjects': [
            {
              'subject': 'Matematika',
              'is_enrichment': false,
              'active_count': emptyActivePool ? 0 : 6,
              'difficulties': {'Mudah': 4, 'Menengah': 2, 'Menantang': 0},
              'topics': [
                {'topic': 'Perkalian', 'active_count': 6},
              ],
            },
            {
              'subject': 'IPAS',
              'is_enrichment': true,
              'active_count': emptyActivePool ? 0 : 4,
              'difficulties': {'Mudah': 2, 'Menengah': 2, 'Menantang': 0},
              'topics': [
                {'topic': 'Tumbuhan', 'active_count': 4},
              ],
            },
          ],
          'in_progress_session': null,
          'completed_sessions_count': 0,
          'recent_sessions': const [],
          'notice': 'Bank soal internal MajorFit, bukan ujian resmi sekolah.',
        },
      };
    }

    if (path == '/parent/children/201/question-bank/progress') {
      lastParentSubjectQuery = queryParameters?['subject']?.toString();
      return {
        'success': true,
        'data': {
          'child': {'id': 201, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2'},
          'subject_filter': lastParentSubjectQuery,
          'available_subjects': ['Matematika', 'Bahasa Indonesia', 'IPAS'],
          'has_data': true,
          'bank_status': {'active_count': 99, 'pending_review_count': 1},
          'disclaimer': {
            'text': 'Memisahkan nilai per sesi, penguasaan kompetensi, dan perkembangan setara.',
          },
          'session_scores': {
            'total_sessions': 2,
            'total_questions_answered': 10,
            'total_correct': 8,
            'latest_score_percentage': 60.0,
            'average_session_percentage': 80.0,
            'average_duration_seconds': 95,
            'recent_sessions': [
              {
                'id': 91,
                'subject_filter': 'Matematika',
                'answered_count': 5,
                'correct_count': 3,
                'score_percentage': 60.0,
                'dominant_difficulty': 'Menantang',
                'duration_seconds': 110,
                'completed_at': '2026-12-06T10:00:00Z',
              },
            ],
          },
          'competency_mastery': {
            'summary_narrative': 'Rafi menunjukkan pemahaman baik pada Penjumlahan.',
            'by_subject': [
              {
                'subject': 'Matematika',
                'is_enrichment': false,
                'answered': 10,
                'correct': 8,
                'percentage': 80.0,
                'mastery_level': 'mastered',
                'mastery_label': 'Sudah Dikuasai Baik',
                'low_sample': false,
              },
            ],
            'mastered_topics': [
              {'subject': 'Matematika', 'topic': 'Penjumlahan', 'percentage': 100.0, 'low_sample': false},
            ],
            'developing_topics': const [],
            'needs_practice_topics': [
              {'subject': 'Matematika', 'topic': 'Perkalian', 'percentage': 50.0, 'low_sample': false},
            ],
          },
          'learning_progress': {
            'has_comparable_trend': true,
            'difficulty_mismatch_detected': true,
            'comparison_warning': 'Tingkat kesulitan sesi terbaru (Menantang) berbeda dari sesi sebelumnya (Mudah).',
            'methodology_note': 'Hanya membandingkan sesi pada mapel dan kesulitan setara.',
            'comparable_trends': [
              {
                'subject': 'Matematika',
                'difficulty': 'Mudah',
                'session_count': 2,
                'delta_percentage': 20.0,
                'trend_status': 'improving',
                'trend_label': 'Menunjukkan Peningkatan',
                'points': [
                  {'session_id': 89, 'answered': 5, 'correct': 4, 'percentage': 80.0},
                  {'session_id': 90, 'answered': 5, 'correct': 5, 'percentage': 100.0},
                ],
              },
            ],
          },
          'practice_recommendations': [
            {
              'title': 'Ulangi topik Perkalian',
              'description': 'Diskusikan pembahasan bersama anak dengan contoh benda sehari-hari.',
            },
          ],
        },
      };
    }

    if (path == '/parent/children/202/question-bank/progress') {
      return {
        'success': true,
        'data': {
          'child': {'id': 202, 'nickname': 'Alya', 'grade_level': 4, 'grade_band': '3-4'},
          'available_subjects': ['Matematika'],
          'has_data': false,
          'bank_status': {'active_count': 99, 'pending_review_count': 1},
          'empty_message': 'Alya belum menyelesaikan sesi latihan Bank Soal Asah Kemampuanku.',
          'disclaimer': {'text': 'Data terpisah per profil anak.'},
        },
      };
    }

    if (path == '/admin/question-bank') {
      return {
        'success': true,
        'data': {
          'summary': {
            'total_non_archived': 600,
            'active': 0,
            'draft': 595,
            'needs_revision': 5,
            'archived': 0,
            'flagged_hard': 5,
            'flagged_info': 77,
            'available_subjects': ['Matematika', 'Bahasa Indonesia'],
            'available_topics': ['Membaca data sederhana'],
            'matrix_by_grade': [
              {
                'grade_level': 1,
                'total': 100,
                'active': 0,
                'draft': 98,
                'needs_revision': 2,
                'subjects': [
                  {'subject': 'Matematika', 'total': 20, 'active': 0, 'draft': 19, 'needs_revision': 1},
                  {'subject': 'Bahasa Indonesia', 'total': 20, 'active': 0, 'draft': 20, 'needs_revision': 0},
                ],
              },
            ],
            'notice': 'Soal impor awal berstatus draft / needs_revision sampai ditinjau Admin/Guru.',
          },
          'items': [
            {
              'id': 18,
              'code': 'K1-#18',
              'grade_level': 1,
              'source_question_number': 18,
              'subject': 'Matematika',
              'topic': 'Membaca data sederhana',
              'difficulty': 'Menengah',
              'question_text': 'Di keranjang ada 1 apel, 4 jeruk, dan 4 pisang. Buah yang jumlahnya paling banyak adalah ....',
              'option_a': 'apel',
              'option_b': 'jeruk',
              'option_c': 'pisang',
              'option_d': 'mangga',
              'options': [
                {'key': 'A', 'text': 'apel'},
                {'key': 'B', 'text': 'jeruk'},
                {'key': 'C', 'text': 'pisang'},
                {'key': 'D', 'text': 'mangga'},
              ],
              'correct_option': 'B',
              'explanation': 'Pembahasan awal dari CSV (perlu revisi karena 4 jeruk = 4 pisang).',
              'review_status': 'needs_revision',
              'is_active': false,
              'is_archived': false,
              'is_enrichment': false,
              'has_hard_flags': true,
              'quality_flags': [
                {
                  'code': 'tied_extremum_data',
                  'severity': 'error',
                  'message': 'Nilai maksimum seri (4 jeruk & 4 pisang).',
                },
              ],
              'review_notes': 'Ditandai otomatis oleh validator impor CSV.',
            },
          ],
          'meta': {'current_page': 1, 'last_page': 30, 'per_page': 20, 'total': 600},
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
    if (path == '/children/201/question-bank/sessions') {
      return {
        'success': true,
        'data': {
          'resumed': false,
          'session': {
            'id': 700,
            'grade_level': 2,
            'grade_band': '1-2',
            'status': 'in_progress',
            'question_count': 2,
            'answered_count': 0,
            'current_question_index': 0,
            // Strictly NO correct_option or explanation!
            'questions': [
              {
                'order': 1,
                'question_id': 1001,
                'code': 'K2-#1',
                'grade_level': 2,
                'subject': 'Matematika',
                'topic': 'Perkalian',
                'difficulty': 'Mudah',
                'is_enrichment': false,
                'question_text': 'Berapakah hasil 3 x 4?',
                'options': [
                  {'key': 'A', 'text': '7'},
                  {'key': 'B', 'text': '12'},
                  {'key': 'C', 'text': '14'},
                  {'key': 'D', 'text': '16'},
                ],
              },
              {
                'order': 2,
                'question_id': 1002,
                'code': 'K2-#2',
                'grade_level': 2,
                'subject': 'IPAS',
                'topic': 'Tumbuhan',
                'difficulty': 'Mudah',
                'is_enrichment': true,
                'question_text': 'Bagian tumbuhan yang menyerap air dari tanah adalah ....',
                'options': [
                  {'key': 'A', 'text': 'Akar'},
                  {'key': 'B', 'text': 'Daun'},
                  {'key': 'C', 'text': 'Bunga'},
                  {'key': 'D', 'text': 'Buah'},
                ],
              },
            ],
            'answers': const [],
          },
        },
      };
    }

    if (path == '/children/201/question-bank/sessions/700/submit') {
      submitted = true;
      return {
        'success': true,
        'data': {
          'id': 700,
          'grade_level': 2,
          'status': 'completed',
          'answered_count': 2,
          'correct_count': 2,
          'wrong_count': 0,
          'score_percentage': 100.0,
          'score_formula': '(2 / 2) × 100%',
          'duration_seconds': 42,
          'stars_earned': 4,
          'supportive_message': 'Hebat sekali! Kamu menyelesaikan semua soal dengan teliti.',
          'subject_breakdown': [
            {'subject': 'Matematika', 'answered': 1, 'correct': 1, 'percentage': 100.0},
            {'subject': 'IPAS', 'answered': 1, 'correct': 1, 'percentage': 100.0},
          ],
          'difficulty_breakdown': [
            {'difficulty': 'Mudah', 'answered': 2, 'correct': 2, 'percentage': 100.0},
          ],
          'review_items': [
            {
              'order': 1,
              'subject': 'Matematika',
              'topic': 'Perkalian',
              'difficulty': 'Mudah',
              'question_text': 'Berapakah hasil 3 x 4?',
              'selected_option': 'B',
              'selected_option_text': '12',
              'correct_option': 'B',
              'correct_option_text': '12',
              'is_correct': true,
              'explanation': '3 x 4 sama dengan 4 + 4 + 4 = 12.',
            },
            {
              'order': 2,
              'subject': 'IPAS',
              'topic': 'Tumbuhan',
              'difficulty': 'Mudah',
              'question_text': 'Bagian tumbuhan yang menyerap air dari tanah adalah ....',
              'selected_option': 'A',
              'selected_option_text': 'Akar',
              'correct_option': 'A',
              'correct_option_text': 'Akar',
              'is_correct': true,
              'explanation': 'Akar berfungsi menyerap air dan zat hara dari tanah.',
            },
          ],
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

  testWidgets('ChildQuestionBankPage shows pending-review draft notice cleanly on mobile 390px', (tester) async {
    final api = _QuestionBankFakeApi()..emptyActivePool = true;
    await pumpWrapped(tester, const ChildQuestionBankPage(childId: 201), api, size: const Size(390, 844));

    expect(find.text('Soal Kelas Ini Sedang Menunggu Review'), findsOneWidget);
    expect(find.textContaining('99 soal draf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChildQuestionBankPage full quiz flow hides keys mid-session and reveals pembahasan after submit', (tester) async {
    final api = _QuestionBankFakeApi();
    await pumpWrapped(tester, const ChildQuestionBankPage(childId: 201), api, size: const Size(820, 1024));

    expect(find.text('KHUSUS KELAS 2 SD'), findsOneWidget);
    expect(find.text('IPAS • Pengayaan (4)'), findsOneWidget);

    await tester.ensureVisible(find.textContaining('Mulai Latihan'));
    await tester.tap(find.textContaining('Mulai Latihan'));
    await tester.pumpAndSettle();

    // Active question 1 — NO pembahasan or kunci shown!
    expect(find.text('Berapakah hasil 3 x 4?'), findsOneWidget);
    expect(find.textContaining('Pembahasan'), findsNothing);
    expect(find.textContaining('4 + 4 + 4'), findsNothing);

    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    expect(api.savedCalls, 1);

    await tester.tap(find.text('Selanjutnya'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bagian tumbuhan'), findsOneWidget);
    await tester.tap(find.text('Akar'));
    await tester.pumpAndSettle();
    expect(api.savedCalls, 2);

    await tester.tap(find.text('Selesai & Lihat Nilai'));
    await tester.pumpAndSettle();

    expect(api.submitted, isTrue);
    expect(find.text('100%'), findsWidgets);
    expect(find.text('Pembahasan Soal'), findsOneWidget);
    expect(find.text('3 x 4 sama dengan 4 + 4 + 4 = 12.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AcademicBankProgressSection renders separated metrics, mismatch warning, and isolates siblings', (tester) async {
    final api = _QuestionBankFakeApi();
    final rafi = ChildProfileModel.fromJson({
      'id': 201,
      'nickname': 'Rafi',
      'grade_level': 2,
      'grade_band': '1-2',
      'avatar_code': 'star',
      'theme_color': 'sky',
      'total_stars': 12,
    });
    final alya = ChildProfileModel.fromJson({
      'id': 202,
      'nickname': 'Alya',
      'grade_level': 4,
      'grade_band': '3-4',
      'avatar_code': 'rocket',
      'theme_color': 'teal',
      'total_stars': 20,
    });

    await pumpWrapped(
      tester,
      SingleChildScrollView(child: AcademicBankProgressSection(child: rafi)),
      api,
      size: const Size(390, 844),
    );

    expect(find.text('A. Nilai Pengerjaan (Riwayat Sesi)'), findsOneWidget);
    expect(find.text('B. Penguasaan Kompetensi (Mata Pelajaran & Topik)'), findsOneWidget);
    expect(find.text('C. Perkembangan Belajar (Perbandingan Setara)'), findsOneWidget);
    expect(find.textContaining('Tingkat kesulitan sesi terbaru'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Filter by Matematika
    await tester.tap(find.widgetWithText(ChoiceChip, 'Matematika'));
    await tester.pumpAndSettle();
    expect(api.lastParentSubjectQuery, 'Matematika');

    // Switch child to Alya -> Rafi's scores must disappear cleanly
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: Scaffold(body: SingleChildScrollView(child: AcademicBankProgressSection(child: alya))),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alya belum menyelesaikan sesi latihan Bank Soal Asah Kemampuanku.'), findsOneWidget);
    expect(find.text('A. Nilai Pengerjaan (Riwayat Sesi)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AdminQuestionBankPage renders summary, QA flag, detail dialog with answer key & pembahasan without overflow', (tester) async {
    final api = _QuestionBankFakeApi();
    for (final size in const [Size(1440, 900), Size(820, 1024), Size(390, 844)]) {
      await pumpWrapped(tester, const AdminQuestionBankPage(), api, size: size);
      expect(find.text('Bank Soal Asah Kemampuanku'), findsOneWidget);
      expect(find.text('600'), findsOneWidget);
      expect(find.text('595'), findsOneWidget);
      expect(find.text('K1-#18'), findsOneWidget);
      expect(find.text('Perlu Revisi QA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Open Detail dialog & confirm key + explanation visible to Admin
    await pumpWrapped(tester, const AdminQuestionBankPage(), api, size: const Size(1440, 900));
    await tester.ensureVisible(find.text('Detail').first);
    await tester.tap(find.text('Detail').first);
    await tester.pumpAndSettle();

    expect(find.text('Detail Soal K1-#18'), findsOneWidget);
    expect(find.text('Kunci Jawaban'), findsOneWidget);
    expect(find.textContaining('4 jeruk = 4 pisang'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
