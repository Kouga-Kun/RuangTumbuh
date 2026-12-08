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
import 'package:majorfit_web/features/admin/career_management/admin_careers_page.dart';
import 'package:majorfit_web/features/child/careers/child_careers_page.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}

  @override
  Future<void> refreshUser() async {}
}

class _FakeCareersApi extends ApiClient {
  final bool personalized;
  bool astronomerFavorited = false;
  bool act1Tried = false;

  _FakeCareersApi({this.personalized = true});

  Map<String, dynamic> get _astronomCard => {
        'id': 116,
        'slug': 'astronom-ahli-antariksa',
        'title': 'Astronom (Peneliti Bintang & Planet)',
        'original_title': 'Astronom',
        'category': 'Sains dan Penelitian',
        'secondary_categories': ['Teknologi dan Digital'],
        'short_description': 'Astronom mengamati bulan, planet, dan bintang dengan teleskop.',
        'description': 'Astronom mempelajari benda-benda langit di alam semesta.',
        'illustration_key': 'space',
        'is_favorited': astronomerFavorited,
        'view_count': 1,
        'interest_domains': [
          {'id': 2, 'code': 'INV', 'short_name': 'Investigative', 'kid_label': 'Mengamati & Meneliti', 'color_hex': '#2563EB', 'relevance_weight': 3},
          {'id': 7, 'code': 'ALM', 'short_name': 'Alam & Lingkungan', 'kid_label': 'Mencintai Alam', 'color_hex': '#059669', 'relevance_weight': 2},
        ],
      };

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path.endsWith('/careers/recommendations')) {
      return {
        'success': true,
        'data': {
          'mode': personalized ? 'personalized' : 'initial_exploration',
          'is_personalized': personalized,
          'headline': personalized ? 'Rekomendasi Profesi Pilihan untuk Alya' : 'Rekomendasi Eksplorasi Awal untuk Rafi',
          'notice': personalized
              ? 'Disusun dari hasil eksplorasi minat dan aktivitasmu.'
              : 'Rekomendasi ini masih berupa eksplorasi awal dan belum sepenuhnya personal.',
          'disclaimer': 'Rekomendasi profesi bersifat edukatif, bukan penentu masa depan.',
          'top_interest_domains': personalized
              ? [
                  {'code': 'INV', 'short_name': 'Investigative', 'kid_label': 'Mengamati & Meneliti', 'color_hex': '#2563EB', 'score': 92},
                ]
              : [],
          'items': [
            {
              ..._astronomCard,
              'recommendation_tier': personalized ? 'high_match' : 'initial_exploration',
              'recommendation_tier_label': personalized ? 'Selaras Ketertarikanmu' : 'Eksplorasi Awal',
              'reason': 'Dari eksplorasi minatmu, kamu tampak tertarik mengamati & meneliti. Karena itu, Astronom dapat menjadi salah satu profesi menarik untuk kamu kenali.',
            },
          ],
        },
      };
    }

    if (path.endsWith('/careers/favorites')) {
      return {
        'success': true,
        'data': astronomerFavorited ? [_astronomCard] : [],
        'meta': {'total': astronomerFavorited ? 1 : 0},
      };
    }

    if (path.endsWith('/careers/116')) {
      return {
        'success': true,
        'data': {
          ..._astronomCard,
          'grade_band_label': 'Penjelasan Eksploratif Kelas 3–4 SD',
          'what_they_do': 'Astronom mengamati bulan, matahari, planet, dan bintang memakai teleskop.',
          'purpose': 'Menjawab rasa ingin tahu manusia tentang alam semesta.',
          'who_they_help': 'Dunia ilmu pengetahuan dan pelajar.',
          'age_spotlight_label': 'Yuk Kenali Lebih Dekat',
          'age_story_or_note': 'Di observatorium, astronom biasa mengamati planet pada malam cerah.',
          'age_prompt_label': 'Tantangan Seru',
          'age_prompt_text': 'Gambar 8 planet berurutan dari Merkurius hingga Neptunus!',
          'workplace': 'Observatorium dan planetarium',
          'work_environment_examples': ['Observatorium Bosscha', 'Planetarium edukasi'],
          'tools_used': ['Teleskop optik', 'Peta bintang'],
          'daily_activities': ['Mengamati bintang pada malam cerah', 'Menghitung jadwal gerhana'],
          'required_skills': ['Pengamatan langit', 'Matematika dasar'],
          'soft_skills': ['Rasa ingin tahu besar', 'Sabar'],
          'related_subjects': ['IPAS', 'Matematika', 'Teknologi'],
          'fun_facts': ['Cahaya Matahari butuh sekitar 8 menit untuk sampai ke Bumi!'],
          'exploration_activities': [
            {
              'key': 'act_1',
              'title': 'Jurnal Bentuk Bulan 7 Hari',
              'description': 'Amati bentuk bulan dari teras rumah bersama orang tua setiap malam.',
              'materials': ['Buku gambar', 'Pensil'],
              'requires_adult_supervision': true,
              'safety_note': 'Lakukan bersama orang tua; jangan menatap Matahari langsung!',
              'is_tried': act1Tried,
            },
          ],
          'tried_activities': act1Tried ? ['act_1'] : [],
        },
      };
    }

    if (path.contains('/children/') && path.endsWith('/careers')) {
      return {
        'success': true,
        'data': [_astronomCard],
        'catalog_stats': {
          'total_active_catalog': 200,
          'favorites_count': astronomerFavorited ? 1 : 0,
          'explored_count': 1,
          'grade_level': 4,
          'grade_band': '3-4',
        },
        'filters': {
          'categories': [
            {'category': 'Sains dan Penelitian', 'total': 15},
            {'category': 'Seni dan Kreativitas', 'total': 17},
          ],
          'interest_domains': [
            {'id': 2, 'code': 'INV', 'short_name': 'Investigative', 'kid_label': 'Mengamati & Meneliti', 'color_hex': '#2563EB'},
            {'id': 3, 'code': 'ART', 'short_name': 'Artistic', 'kid_label': 'Menggambar & Berkarya', 'color_hex': '#9333EA'},
          ],
        },
        'meta': {'current_page': 1, 'last_page': 17, 'per_page': 12, 'total': 200},
      };
    }

    if (path == '/admin/careers') {
      return {
        'success': true,
        'data': [
          {
            ..._astronomCard,
            'title': 'Astronom',
            'kid_friendly_title': 'Astronom (Peneliti Bintang & Planet)',
            'is_active': true,
            'is_kid_visible': true,
            'is_archived': false,
            'favorites_count': 3,
            'explorations_count': 5,
            'exploration_activities': [
              {'key': 'act_1', 'title': 'Jurnal Bentuk Bulan', 'description': 'Amati bulan.'},
            ],
            'interest_categories': [],
          },
        ],
        'stats': {
          'total': 200,
          'active': 200,
          'inactive': 0,
          'kid_visible': 200,
          'archived': 0,
          'mapped_11_domains': 200,
          'unmapped_11_domains': 0,
        },
        'filters': {
          'categories': ['Sains dan Penelitian', 'Seni dan Kreativitas', 'Olahraga'],
          'illustration_keys': ['space', 'art', 'star'],
          'interest_categories': [
            {'id': 1, 'code': 'NATURE', 'name': 'Alam & Sains'},
          ],
          'interest_domains': [
            {'id': 2, 'code': 'INV', 'short_name': 'Investigative', 'color_hex': '#2563EB'},
          ],
        },
        'meta': {'current_page': 1, 'last_page': 10, 'per_page': 20, 'total': 200},
      };
    }

    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, Options? options}) async {
    if (path.contains('/favorite-careers/')) {
      astronomerFavorited = !astronomerFavorited;
      return {
        'success': true,
        'message': astronomerFavorited ? 'Hore! Disimpan ke favorit!' : 'Dihapus dari favorit.',
        'data': {'is_favorited': astronomerFavorited, 'new_achievements': []},
      };
    }
    if (path.endsWith('/tried-activity')) {
      act1Tried = !act1Tried;
      return {
        'success': true,
        'message': 'Keren! Aktivitas ditandai sudah dicoba!',
        'data': {'activity_key': 'act_1', 'is_tried': act1Tried, 'tried_activities': act1Tried ? ['act_1'] : []},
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

  const parentUser = UserModel(
    id: 6,
    name: 'Ibu Nadia',
    email: 'ibu.nadia@parent.majorfit.id',
    role: 'parent',
    status: 'active',
    children: [
      ChildProfileModel(id: 101, nickname: 'Alya', gradeLevel: 4, gradeBand: '3-4', totalStars: 50),
    ],
  );

  testWidgets('ChildCareersPage renders 3 tabs, 200 catalog filters, explainable reason & 13-part detail dialog without overflow across desktop and mobile', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      final api = _FakeCareersApi(personalized: true);

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('careers_scope_${size.width}'),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((ref) => _StubAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(isInitialized: true, user: parentUser, token: 'tok'),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(body: ChildCareersPage(childId: 101)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 1: Rekomendasi Untukku
      expect(find.text('Rekomendasi Untukku'), findsOneWidget);
      expect(find.text('Selaras Ketertarikanmu'), findsOneWidget);
      expect(find.textContaining('Astronom dapat menjadi salah satu profesi menarik'), findsOneWidget);

      // Switch to Tab 2: Jelajahi Semua Profesi (200)
      await tester.tap(find.text('Jelajahi Semua Profesi (200)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Filter 11 Bidang Minat RuangTumbuh:'), findsOneWidget);
      expect(find.text('Halaman 1 dari 17 (Total 200 profesi)'), findsOneWidget);

      // Open 13-part Detail Dialog + check "Ayo Coba Mengenal Profesi Ini!" + supervision banner
      final detailBtn = find.text('Lihat Detail & Aktivitas').first;
      await tester.ensureVisible(detailBtn);
      await tester.tap(detailBtn);
      await tester.pumpAndSettle();

      expect(find.text('Ayo Coba Mengenal Profesi Ini!'), findsOneWidget);
      expect(find.text('Jurnal Bentuk Bulan 7 Hari'), findsOneWidget);
      expect(find.textContaining('Perlu pendampingan orang dewasa:'), findsOneWidget);
      expect(find.text('Tandai Dicoba'), findsOneWidget);

      // Mark activity as tried
      final tryBtn = find.text('Tandai Dicoba');
      await tester.ensureVisible(tryBtn);
      await tester.tap(tryBtn);
      await tester.pumpAndSettle();
      expect(find.text('Sudah Dicoba'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('ChildCareersPage shows honest initial-exploration notice when child has no interest data', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FakeCareersApi(personalized: false)),
          authProvider.overrideWith((ref) => _StubAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true, user: parentUser, token: 'tok'),
              )),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(body: ChildCareersPage(childId: 101)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode Eksplorasi Awal'), findsOneWidget);
    expect(find.textContaining('belum sepenuhnya personal'), findsOneWidget);
  });

  testWidgets('AdminCareersPage renders 200-career KPI stats, 11-domain filter & opens create form across viewports without overflow', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('careers_scope_${size.width}'),
          overrides: [
            apiClientProvider.overrideWithValue(_FakeCareersApi()),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(body: AdminCareersPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('200/200'), findsOneWidget);
      expect(find.text('Terpetakan 11 Bidang'), findsOneWidget);
      expect(find.text('Astronom (Peneliti Bintang & Planet)'), findsOneWidget);
    }

    // Open Add Career form dialog on desktop
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Profesi'));
    await tester.pumpAndSettle();
    expect(find.text('5. Pemetaan 11 Bidang Eksplorasi Minat RuangTumbuh'), findsOneWidget);
  });
}
