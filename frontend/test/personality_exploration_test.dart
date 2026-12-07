import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/personality/admin_personality_education_page.dart';
import 'package:majorfit_web/features/admin/personality/admin_personality_questions_page.dart';
import 'package:majorfit_web/features/child/personality/child_personality_page.dart';
import 'package:majorfit_web/features/parent/personality/parent_personality_page.dart';

class _PersonalityFakeApi extends ApiClient {
  int savedAnswerCalls = 0;
  bool submitted = false;
  bool resumeMode = false;

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/children/101/personality/overview') {
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'audio_enabled': true},
          'questions_per_session': 12,
          'completed_sessions_count': 0,
          'in_progress_session': resumeMode
              ? {'id': 501, 'answered_count': 1, 'total_questions': 2, 'current_question_index': 1}
              : null,
          'latest_result': null,
        },
      };
    }
    if (path == '/children/102/personality/overview') {
      return {
        'success': true,
        'data': {
          'child': {'id': 102, 'nickname': 'Alya', 'grade_level': 4, 'grade_band': '3-4', 'audio_enabled': true},
          'questions_per_session': 12,
          'completed_sessions_count': 0,
          'in_progress_session': null,
          'latest_result': null,
        },
      };
    }
    if (path == '/children/103/personality/overview') {
      return {
        'success': true,
        'data': {
          'child': {'id': 103, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'audio_enabled': false},
          'questions_per_session': 12,
          'completed_sessions_count': 0,
          'in_progress_session': null,
          'latest_result': null,
        },
      };
    }

    if (path == '/parent/children') {
      return {
        'success': true,
        'data': [
          {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'avatar_code': 'astronaut', 'theme_color': 'sky', 'total_stars': 20},
          {'id': 103, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6', 'avatar_code': 'explorer', 'theme_color': 'teal', 'total_stars': 40},
        ],
      };
    }

    if (path == '/parent/children/101/personality') {
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2'},
          'has_incomplete_session': false,
          'incomplete_session': null,
          'latest_result': {
            'id': 11,
            'session_id': 501,
            'child_profile_id': 101,
            'grade_level_snapshot': 2,
            'grade_band_snapshot': '1-2',
            'answered_count': 12,
            'general_summary': 'Ringkasan khusus Rafi: cenderung nyaman dengan kelompok kecil dan mengamati situasi baru terlebih dahulu.',
            'social_interaction_overview': {
              'pattern_code': 'ambivert_mixed',
              'headline': 'Cenderung menunjukkan kombinasi kenyamanan sosial dan aktivitas mandiri',
              'explanation': 'Rafi menikmati kegiatan bersama beberapa teman sekaligus nyaman berkarya sendiri.',
              'educational_note': 'Preferensi ini sering diasosiasikan dengan konsep ambivert. Namun, hasil ini bukan penetapan tipe kepribadian.',
              'is_permanent_label': false,
              'related_education_slug': 'ambivert',
            },
            'dimensions': [
              {
                'code': 'SOCIAL_INTERACTION',
                'name': 'Preferensi Interaksi Sosial',
                'icon_key': 'diversity_3',
                'color_hex': '#2563EB',
                'tendency_summary': 'Nyaman di kelompok kecil bersama teman akrab.',
                'observed_behaviors': ['Bermain bersama 1-2 teman dekat.'],
                'comfort_conditions': ['Suasana tidak terlalu ramai.'],
                'parent_support_tips': ['Beri kesempatan bermain kelompok kecil.'],
                'non_diagnostic_note': 'Bukan diagnosis tipe kepribadian.',
              },
            ],
            'parent_support_recommendations': ['Berikan waktu adaptasi sebelum bergabung ke kegiatan baru.'],
            'supportive_context_notes': [],
            'disclaimer': 'Hasil ini merupakan gambaran eksploratif berdasarkan jawaban anak. Bukan diagnosis maupun tes psikologi profesional.',
            'calculated_at': '2026-12-06T12:00:00Z',
          },
          'history': [],
          'parent_observations': {
            'source_notice': 'Catatan bersumber dari pengamatan orang tua dan disimpan terpisah dari jawaban anak.',
            'suggested_tags': ['Biasanya mengamati dahulu sebelum mencoba'],
            'items': [
              {
                'id': 901,
                'child_profile_id': 101,
                'source_type': 'parent_observation',
                'context_setting': 'rumah',
                'observed_tags': ['Biasanya mengamati dahulu sebelum mencoba'],
                'notes': 'Pengamatan terpisah milik Rafi.',
                'observed_on': '2026-12-06',
              },
            ],
          },
          'disclaimer': 'Bukan diagnosis maupun tes psikologi profesional.',
        },
      };
    }

    if (path == '/parent/children/103/personality') {
      return {
        'success': true,
        'data': {
          'child': {'id': 103, 'nickname': 'Dafa', 'grade_level': 6, 'grade_band': '5-6'},
          'has_incomplete_session': false,
          'incomplete_session': null,
          'latest_result': {
            'id': 13,
            'session_id': 503,
            'child_profile_id': 103,
            'grade_level_snapshot': 6,
            'grade_band_snapshot': '5-6',
            'answered_count': 12,
            'general_summary': 'Ringkasan khusus Dafa: preferensi berubah sesuai situasi dan suasana kelas.',
            'social_interaction_overview': {
              'pattern_code': 'situational_flexible',
              'headline': 'Preferensi yang berubah sesuai situasi dan suasana',
              'explanation': 'Kenyamanan Dafa menyesuaikan konteks teman dan topik kegiatan.',
              'educational_note': 'Tidak perlu memaksakan satu istilah khusus.',
              'is_permanent_label': false,
              'related_education_slug': 'pola-fleksibel-situasional',
            },
            'dimensions': [],
            'parent_support_recommendations': ['Perhatikan konteks kenyamanan Dafa.'],
            'supportive_context_notes': [],
            'disclaimer': 'Hasil ini merupakan gambaran eksploratif. Bukan diagnosis.',
            'calculated_at': '2026-12-06T13:00:00Z',
          },
          'history': [],
          'parent_observations': {'source_notice': 'Terpisah dari jawaban anak.', 'suggested_tags': [], 'items': []},
          'disclaimer': 'Bukan diagnosis.',
        },
      };
    }

    if (path == '/parent/personality-education') {
      return {
        'success': true,
        'data': {
          'section_title': 'Memahami Kepribadian dan Karakter Anak',
          'section_subtitle': 'Panduan edukatif non-diagnostik untuk orang tua.',
          'spectrum_diagram': {
            'left_label': 'Introvert',
            'left_caption': 'Suasana tenang & kelompok kecil',
            'center_label': 'Campuran / Ambivert',
            'center_caption': 'Kombinasi sosial & mandiri',
            'right_label': 'Ekstrovert',
            'right_caption': 'Interaksi & aktivitas bersama',
            'footnote': 'Istilah populer omnivert tidak ditampilkan pada spektrum ini.',
          },
          'comparison_table': [
            {'slug': 'introvert', 'term_key': 'introvert', 'term_label': 'Introvert', 'overview': 'Nyaman suasana tenang', 'key_note': 'Tetap dapat bersosialisasi', 'is_popular_term_only': false},
            {'slug': 'ekstrovert', 'term_key': 'ekstrovert', 'term_label': 'Ekstrovert', 'overview': 'Menikmati interaksi sosial', 'key_note': 'Tetap butuh istirahat', 'is_popular_term_only': false},
            {'slug': 'ambivert', 'term_key': 'ambivert', 'term_label': 'Ambivert', 'overview': 'Kombinasi keduanya', 'key_note': 'Dapat berubah sesuai situasi', 'is_popular_term_only': false},
            {'slug': 'omnivert', 'term_key': 'omnivert', 'term_label': 'Omnivert', 'overview': 'Istilah populer perubahan kontras', 'key_note': 'Bukan kategori psikologi baku', 'is_popular_term_only': true},
          ],
          'materials': [
            {'slug': 'apa-itu-kepribadian', 'section_type': 'intro', 'term_key': null, 'title': 'Apa Itu Kepribadian Anak?', 'summary': 'Pola yang terus berkembang.', 'body_paragraphs': ['Kepribadian anak SD masih berkembang.']},
            {'slug': 'introvert', 'section_type': 'spectrum_term', 'term_key': 'introvert', 'title': 'Introvert', 'summary': 'Cenderung nyaman suasana tenang.', 'is_popular_term_only': false, 'parent_guidance': ['Beri waktu adaptasi.']},
            {'slug': 'ekstrovert', 'section_type': 'spectrum_term', 'term_key': 'ekstrovert', 'title': 'Ekstrovert', 'summary': 'Menikmati interaksi sosial.', 'is_popular_term_only': false, 'parent_guidance': ['Latih giliran mendengar.']},
            {'slug': 'ambivert', 'section_type': 'spectrum_term', 'term_key': 'ambivert', 'title': 'Ambivert', 'summary': 'Kombinasi kecenderungan sosial dan mandiri.', 'is_popular_term_only': false, 'parent_guidance': ['Seimbangkan aktivitas.']},
            {
              'slug': 'omnivert',
              'section_type': 'spectrum_term',
              'term_key': 'omnivert',
              'title': 'Omnivert (Istilah Populer)',
              'summary': 'Istilah populer di masyarakat, bukan kategori psikologi baku.',
              'is_popular_term_only': true,
              'popular_term_notice': 'Bukan kategori psikologi baku dan bukan hasil asesmen MajorFit.',
              'parent_guidance': ['Perhatikan konteks kenyamanan anak.'],
            },
          ],
        },
      };
    }

    if (path == '/admin/personality/dimensions') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'code': 'SOCIAL_INTERACTION',
            'name': 'Preferensi Interaksi Sosial',
            'tendencies': [
              {'code': 'quiet_solo', 'label': 'Nyaman Sendiri'},
              {'code': 'small_group', 'label': 'Kelompok Kecil'},
              {'code': 'social_group', 'label': 'Kelompok Besar'},
              {'code': 'situational_social', 'label': 'Situasional'},
            ],
          },
        ],
      };
    }

    if (path == '/admin/personality/questions') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'code': 'PERS_12_SOC_1',
            'dimension_id': 1,
            'dimension': {'id': 1, 'code': 'SOCIAL_INTERACTION', 'name': 'Preferensi Interaksi Sosial'},
            'grade_band': '1-2',
            'prompt_text': 'Saat jam istirahat di sekolah, kamu biasanya bermain dengan siapa?',
            'is_active': true,
            'answers_count': 2,
            'options': [
              {'id': 1, 'option_label': 'A', 'option_text': 'Sendiri', 'tendency_code': 'quiet_solo', 'behavior_summary': 'Main tenang'},
              {'id': 2, 'option_label': 'B', 'option_text': 'Berdua', 'tendency_code': 'small_group', 'behavior_summary': 'Main berdua'},
              {'id': 3, 'option_label': 'C', 'option_text': 'Ramai-ramai', 'tendency_code': 'social_group', 'behavior_summary': 'Main ramai'},
            ],
          },
        ],
        'meta': {
          'active_count_by_band': {'1-2': 12, '3-4': 12, '5-6': 12},
        },
      };
    }

    if (path == '/admin/personality/education') {
      return {
        'success': true,
        'data': [
          {'id': 1, 'slug': 'omnivert', 'section_type': 'spectrum_term', 'term_key': 'omnivert', 'title': 'Omnivert (Istilah Populer)', 'summary': 'Istilah populer non-baku.', 'is_popular_term_only': true, 'is_active': true},
        ],
      };
    }

    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, Options? options}) async {
    if (path.endsWith('/personality/sessions')) {
      return {
        'success': true,
        'data': {
          'id': 501,
          'grade_band_snapshot': '1-2',
          'current_question_index': resumeMode ? 1 : 0,
          'answers': resumeMode
              ? [
                  {'question_id': 1, 'option_id': 11},
                ]
              : [],
          'questions': [
            {
              'id': 1,
              'dimension_kid_label': 'Cara Bermain & Berteman',
              'dimension_color': '#2563EB',
              'prompt_text': 'Ketika bermain di tempat baru, apa yang biasanya kamu lakukan?',
              'options': [
                {'id': 11, 'option_label': 'A', 'option_text': 'Melihat-lihat tempatnya dulu.'},
                {'id': 12, 'option_label': 'B', 'option_text': 'Langsung mencoba permainan.'},
                {'id': 13, 'option_label': 'C', 'option_text': 'Meminta ditemani dulu.'},
              ],
            },
            {
              'id': 2,
              'dimension_kid_label': 'Saat Bertemu Hal Baru',
              'dimension_color': '#0D9488',
              'prompt_text': 'Saat bertemu teman baru di taman, apa pilihanmu?',
              'options': [
                {'id': 21, 'option_label': 'A', 'option_text': 'Tersenyum dan mengamati dulu.'},
                {'id': 22, 'option_label': 'B', 'option_text': 'Langsung menyapa.'},
                {'id': 23, 'option_label': 'C', 'option_text': 'Menanyakan nama mainannya.'},
              ],
            },
          ],
        },
      };
    }

    if (path.endsWith('/submit')) {
      submitted = true;
      return {
        'success': true,
        'data': {
          'result': {
            'id': 11,
            'title': 'Yuk, Kenali Kebiasaan dan Dirimu!',
            'summary': 'Hore, terima kasih sudah bercerita tentang dirimu, Rafi!',
            'comfort_highlights': ['Kamu teliti mengenal tempat baru sebelum bermain.'],
            'new_situation_note': 'Kamu suka mengamati dulu supaya makin nyaman!',
            'activity_suggestions': ['Ceritakan hal paling seru hari ini kepada orang tua.'],
            'kid_note': 'Setiap anak itu unik dan hebat!',
          },
        },
      };
    }
    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(String path, {dynamic data}) async {
    if (path.contains('/answers')) savedAnswerCalls++;
    return {'success': true, 'data': {'answered_count': savedAnswerCalls}};
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ChildPersonalityPage adapts cleanly for grades 1-2, 3-4, 5-6 and handles save, navigation, resume, and kid-safe result without overflow', (tester) async {
    final api = _PersonalityFakeApi();
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Adaptive intro across 3 grade bands & viewports
    for (final cfg in [
      (101, 'Hai Rafi! Yuk Kenali Kebiasaanmu! 🌈', const Size(390, 844)),
      (102, 'Kenali Kepribadianku 🌟', const Size(820, 1024)),
      (103, 'Kenali Kepribadianku & Kebiasaanmu ✨', const Size(1440, 900)),
    ]) {
      tester.view.physicalSize = cfg.$3;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(theme: MajorFitTheme.build(), home: Scaffold(body: ChildPersonalityPage(childId: cfg.$1))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(cfg.$2), findsOneWidget);
    }

    // Complete 2-question flow on desktop for Rafi (101)
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(theme: MajorFitTheme.build(), home: const Scaffold(body: ChildPersonalityPage(childId: 101))),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mulai Kenali Kepribadianku'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan 1 dari 2'), findsOneWidget);
    expect(find.text('0/2 terjawab'), findsOneWidget);

    await tester.tap(find.text('Melihat-lihat tempatnya dulu.'));
    await tester.pumpAndSettle();
    expect(api.savedAnswerCalls, 1);
    expect(find.text('1/2 terjawab'), findsOneWidget);

    await tester.tap(find.text('Selanjutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan 2 dari 2'), findsOneWidget);

    await tester.tap(find.text('Tersenyum dan mengamati dulu.'));
    await tester.pumpAndSettle();
    expect(api.savedAnswerCalls, 2);
    expect(find.text('2/2 terjawab'), findsOneWidget);

    await tester.tap(find.text('Selesai & Lihat Ceritaku!'));
    await tester.pumpAndSettle();
    expect(api.submitted, isTrue);
    expect(find.text('Yuk, Kenali Kebiasaan dan Dirimu!'), findsOneWidget);
    // Kid view MUST NOT show clinical labels
    expect(find.textContaining('introvert'), findsNothing);
    expect(find.textContaining('omnivert'), findsNothing);

    // Resume flow check (fresh widget mount simulating returning later)
    api.resumeMode = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(body: ChildPersonalityPage(key: ValueKey('resume-mount'), childId: 101)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan Eksplorasi'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan Eksplorasi'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan 2 dari 2'), findsOneWidget);
    expect(find.text('1/2 terjawab'), findsOneWidget);
  });

  testWidgets('ParentPersonalityPage shows results, switches child without mixing data, shows separate observations, and renders 4-term education across viewports', (tester) async {
    final api = _PersonalityFakeApi();
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in const [Size(1440, 900), Size(820, 1024), Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(theme: MajorFitTheme.build(), home: const Scaffold(body: ParentPersonalityPage())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Ringkasan khusus Rafi'), findsOneWidget);
      expect(find.text('Bukan Label Permanen'), findsOneWidget);
    }

    // Switch child chip to Dafa -> no Rafi data leaked
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dafa (Kls 6)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ringkasan khusus Dafa'), findsOneWidget);
    expect(find.textContaining('Ringkasan khusus Rafi'), findsNothing);

    // Switch back to Rafi & open separate Parent Observations tab
    await tester.tap(find.text('Rafi (Kls 2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengamatan Orang Tua'));
    await tester.pumpAndSettle();
    expect(find.text('Sumber: Pengamatan Orang Tua'), findsOneWidget);
    expect(find.text('Pengamatan terpisah milik Rafi.'), findsOneWidget);

    // Open Education tab ("Memahami Kepribadian & Karakter Anak")
    await tester.tap(find.text('Memahami Kepribadian & Karakter Anak'));
    await tester.pumpAndSettle();
    expect(find.text('Memahami Kepribadian dan Karakter Anak'), findsOneWidget);
    expect(find.text('Spektrum Preferensi Interaksi Sosial'), findsOneWidget);
    expect(find.text('Introvert'), findsAtLeastNWidgets(1));
    expect(find.text('Ekstrovert'), findsAtLeastNWidgets(1));
    expect(find.text('Ambivert'), findsAtLeastNWidgets(1));
    expect(find.text('Omnivert (Istilah Populer)'), findsOneWidget);
    expect(find.text('Istilah Populer • Bukan Hasil Asesmen'), findsOneWidget);
  });

  testWidgets('Admin personality question and education pages render seeded stats and open create dialogs', (tester) async {
    final api = _PersonalityFakeApi();
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(theme: MajorFitTheme.build(), home: const Scaffold(body: AdminPersonalityQuestionsPage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bank Pertanyaan Kepribadian'), findsOneWidget);
    expect(find.text('Aktif Kelas 1–2: 12 soal'), findsOneWidget);
    await tester.tap(find.text('Tambah Pertanyaan'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Pertanyaan Kepribadian'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(theme: MajorFitTheme.build(), home: const Scaffold(body: AdminPersonalityEducationPage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Materi Edukasi Kepribadian'), findsOneWidget);
    expect(find.text('Omnivert (Istilah Populer)'), findsOneWidget);
    await tester.tap(find.text('Tambah Materi'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Materi Edukasi Kepribadian'), findsOneWidget);
  });
}
