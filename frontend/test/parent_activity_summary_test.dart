import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/parent/progress/models/parent_activity_summary_model.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';
import 'package:majorfit_web/features/parent/progress/widgets/parent_activity_history_card.dart';
import 'package:majorfit_web/features/parent/progress/widgets/parent_activity_summary_panel.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _SummaryFakeApiClient extends ApiClient {
  final List<Map<String, dynamic>> interestHistory;
  final List<Map<String, dynamic>> abilityHistory;
  final List<Map<String, dynamic>> activityLogs;

  _SummaryFakeApiClient({
    this.interestHistory = const [],
    this.abilityHistory = const [],
    this.activityLogs = const [],
  });

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/parent/children') {
      return {
        'data': [
          {
            'id': 401,
            'nickname': 'Bima',
            'grade_level': 5,
            'grade_band': '5-6',
            'avatar_code': 'scientist',
            'theme_color': 'ocean',
            'total_stars': 185,
          },
        ],
      };
    }
    if (path == '/parent/children/401/summary') {
      return {
        'data': {
          'child': {
            'id': 401,
            'nickname': 'Bima',
            'grade_level': 5,
            'grade_band': '5-6',
            'avatar_code': 'scientist',
            'theme_color': 'ocean',
            'total_stars': 185,
          },
          'latest_interest': interestHistory.isNotEmpty ? interestHistory.first : null,
          'latest_ability': abilityHistory.isNotEmpty ? abilityHistory.first : null,
          'interest_history': interestHistory,
          'ability_history': abilityHistory,
          'activity_logs': activityLogs,
          'achievements': const [],
          'favorite_careers': const [],
          'reports': const [],
        },
      };
    }
    return {'data': {}};
  }
}

UserModel _makeParentUser() => UserModel.fromJson({
      'id': 88,
      'name': 'Ibu Sari',
      'email': 'sari@example.com',
      'role': 'parent',
    });

/// Collects all visible plain strings from rendered [Text] and [RichText] widgets.
List<String> _collectRenderedTexts(WidgetTester tester, {Finder? within}) {
  final results = <String>[];
  final richFinder = within == null
      ? find.byType(RichText)
      : find.descendant(of: within, matching: find.byType(RichText));
  for (final element in tester.elementList(richFinder)) {
    final widget = element.widget as RichText;
    final plain = widget.text.toPlainText().trim();
    if (plain.isNotEmpty) {
      results.add(plain);
    }
  }
  return results;
}

void _expectNoRawMetadataLeaked(WidgetTester tester, {Finder? within, required String contextLabel}) {
  final forbiddenFragments = [
    '{',
    '}',
    'top_kid_labels',
    'total_questions',
    'total_correct',
    'effort_badge',
    'note:',
    'undefined',
    'Instance of',
    '[object Object]',
    '*hands-on*',
  ];
  final texts = _collectRenderedTexts(tester, within: within);
  for (final text in texts) {
    for (final bad in forbiddenFragments) {
      expect(
        text.contains(bad),
        isFalse,
        reason: '[$contextLabel] Raw metadata fragment "$bad" leaked in text: "$text"',
      );
    }
    expect(
      text.trim().toLowerCase(),
      isNot('null'),
      reason: '[$contextLabel] Literal "null" leaked in UI',
    );
    expect(
      RegExp(r'^\[.*\]$').hasMatch(text.trim()),
      isFalse,
      reason: '[$contextLabel] Raw array string leaked in UI: "$text"',
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('ActivitySummaryParser — metadata edge cases', () {
    test('parses complete Map metadata cleanly (note + multiple top_kid_labels)', () {
      final model = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'parent_summary': 'Minat utama Bima saat ini menonjol pada bidang Logika & Sains.',
        'interpretation': {
          'note': 'Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.',
          'top_kid_labels': ['Detektif Angka & Logika', 'Penjelajah Alam & Sains'],
        },
      });

      expect(model.sectionTitle, 'Gambaran Minat Anak');
      expect(model.note, 'Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.');
      expect(model.topKidLabels, ['Detektif Angka & Logika', 'Penjelajah Alam & Sains']);
    });

    test('parses stringified Dart Map.toString() and JSON strings including commas inside note', () {
      final dartMapModel = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation':
            '{note: Profil minat anak SD bersifat dinamis, terus berkembang seiring pengalaman baru., top_kid_labels: [Detektif Angka & Logika, Penjelajah Alam & Sains]}',
      });
      expect(
        dartMapModel.note,
        'Profil minat anak SD bersifat dinamis, terus berkembang seiring pengalaman baru.',
      );
      expect(dartMapModel.topKidLabels, ['Detektif Angka & Logika', 'Penjelajah Alam & Sains']);

      final reversedDartModel = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation':
            '{top_kid_labels: [Seniman & Kreator Cilik], note: Terus beri ruang berkarya.}',
      });
      expect(reversedDartModel.topKidLabels, ['Seniman & Kreator Cilik']);
      expect(reversedDartModel.note, 'Terus beri ruang berkarya.');

      final jsonStringModel = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation':
            '{"note":"Catatan JSON valid.","top_kid_labels":["Pencerita & Penulis Hebat","Sahabat Peduli"]}',
      });
      expect(jsonStringModel.note, 'Catatan JSON valid.');
      expect(jsonStringModel.topKidLabels, ['Pencerita & Penulis Hebat', 'Sahabat Peduli']);
    });

    test('handles empty note, empty top_kid_labels, single label, duplicate labels, null, missing, and corrupt shapes', () {
      // Empty note
      final emptyNote = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation': {
          'note': '   ',
          'top_kid_labels': ['Detektif Angka & Logika'],
        },
      });
      expect(emptyNote.note, isNull);
      expect(emptyNote.topKidLabels, ['Detektif Angka & Logika']);

      // Empty & placeholder top_kid_labels
      final emptyLabels = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation': {
          'note': 'Profil terus berkembang.',
          'top_kid_labels': ['', 'null', 'undefined', '  ', null, 42, true],
        },
      });
      expect(emptyLabels.note, 'Profil terus berkembang.');
      expect(emptyLabels.topKidLabels, isEmpty);
      expect(emptyLabels.hasHighlights, isFalse);

      // Deduplicated multi labels
      final multiLabels = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'interpretation': {
          'top_kid_labels': [
            'Detektif Angka & Logika',
            'detektif angka & logika',
            'Penjelajah Alam & Sains',
            {'kid_label': 'Perakit & Pembuat Karya'},
          ],
        },
      });
      expect(multiLabels.topKidLabels, [
        'Detektif Angka & Logika',
        'Penjelajah Alam & Sains',
        'Perakit & Pembuat Karya',
      ]);

      // Null & missing & corrupt inputs
      final invalidPayloads = <Map<String, dynamic>>[
        {},
        {'interpretation': null, 'parent_summary': null},
        {'interpretation': 'null', 'parent_summary': 'undefined'},
        {'interpretation': 12345, 'parent_summary': true},
        {'interpretation': ['raw_item_1', 'raw_item_2']},
        {'interpretation': {'debug_id': 99, 'nested': {'secret': true}}},
        {'interpretation': 'Instance of _JsonMap'},
        {'interpretation': '[object Object]'},
        {'interpretation': '{unknown_key: raw_value}'},
        {'parent_summary': '{note: leaked_in_summary, top_kid_labels: [X]}'},
      ];

      for (final payload in invalidPayloads) {
        final model = ParentActivitySummaryModel.fromResultMap(payload);
        expect(model.hasAnyContent, isFalse, reason: 'Unexpected content for payload: $payload');
      }
    });

    test('parses real seeded SdPlatformSeeder details into titled findings, verbatim bullets, cleaned markdown, and home guidance', () {
      final model = ParentActivitySummaryModel.fromResultMap({
        'module_type': 'interest_exploration',
        'details': [
          {
            'domain_code': 'LOGIC',
            'domain_name': 'Logika, Angka & Teknologi',
            'normalized_score': 92.0,
            'rank': 1,
            'interpretation':
                'Anak senang menemukan pola, memecahkan teka-teki berurutan, dan memahami aturan permainan. Stimulasi dengan board game strategi, puzzle logika, dan coding unplugged ramah anak.',
          },
          {
            'domain_code': 'NATURE',
            'domain_name': 'Alam, Sains & Eksplorasi',
            'normalized_score': 86.0,
            'rank': 2,
            'interpretation':
                'Anak menunjukkan rasa ingin tahu tinggi terhadap cara kerja alam, makhluk hidup, dan eksperimen sebab-akibat. Cocok distimulasi dengan kegiatan observasi taman, ensiklopedia sains, dan eksperimen aman di rumah.',
          },
          {
            'domain_code': 'MAKER',
            'domain_name': 'Prakarya, Bangunan & Gerak',
            'normalized_score': 74.0,
            'rank': 3,
            'interpretation':
                'Anak belajar paling efektif melalui praktik langsung (*hands-on*), merakit, membangun model, dan aktivitas kinestetik. Sediakan balok susun, bahan daur ulang prakarya, atau aktivitas olahraga terarah.',
          },
        ],
      });

      expect(model.findings.length, 3);
      expect(model.findings[0].title, 'Logika, Angka & Teknologi');
      expect(model.findings[0].leadIn, 'Anak senang:');
      expect(model.findings[0].bullets, [
        'Menemukan pola',
        'Memecahkan teka-teki berurutan',
        'Memahami aturan permainan',
      ]);

      expect(model.findings[1].leadIn, 'Anak menunjukkan rasa ingin tahu tinggi terhadap:');
      expect(model.findings[1].bullets, [
        'Cara kerja alam',
        'Makhluk hidup',
        'Eksperimen sebab-akibat',
      ]);

      expect(model.findings[2].bullets.first, 'Praktik langsung (hands-on)');
      expect(model.guidanceItems.length, 3);
      expect(model.guidanceItems[0].domainTitle, 'Logika, Angka & Teknologi');
      expect(
        model.guidanceItems[0].text,
        'Stimulasi dengan board game strategi, puzzle logika, dan coding unplugged ramah anak.',
      );
    });
  });

  testWidgets('UI renders structured metadata for all activity types and hides empty/corrupt sections without leaking raw syntax', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 3200);
    addTearDown(tester.view.resetPhysicalSize);

    final cardsToTest = <(String, Map<String, dynamic>)>[
      (
        'interest_complete',
        {
          'id': 1,
          'module_type': 'interest_exploration',
          'activity': {'title': 'Peta Petualangan Minatku'},
          'stars_earned': 25,
          'overall_score': 89,
          'calculated_at': '2026-12-07T10:15:00Z',
          'parent_summary':
              'Berdasarkan eksplorasi Peta Petualangan Minatku, minat utama Bima saat ini menonjol pada bidang Logika, Angka & Teknologi & Alam, Sains & Eksplorasi.',
          'dominant_categories': [
            {'code': 'LOGIC', 'name': 'Logika, Angka & Teknologi', 'score': 92},
            {'code': 'NATURE', 'name': 'Alam, Sains & Eksplorasi', 'score': 86},
          ],
          'interpretation': {
            'note': 'Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.',
            'top_kid_labels': ['Detektif Angka & Logika', 'Penjelajah Alam & Sains'],
          },
          'details': [
            {
              'domain_code': 'LOGIC',
              'domain_name': 'Logika, Angka & Teknologi',
              'normalized_score': 92,
              'rank': 1,
              'interpretation':
                  'Anak senang menemukan pola, memecahkan teka-teki berurutan, dan memahami aturan permainan. Stimulasi dengan board game strategi, puzzle logika, dan coding unplugged ramah anak.',
            },
            {
              'domain_code': 'MAKER',
              'domain_name': 'Prakarya, Bangunan & Gerak',
              'normalized_score': 70,
              'rank': 2,
              'interpretation':
                  'Anak belajar paling efektif melalui praktik langsung (*hands-on*), merakit, membangun model, dan aktivitas kinestetik. Sediakan balok susun, bahan daur ulang prakarya, atau aktivitas olahraga terarah.',
            },
          ],
        },
      ),
      (
        'interest_stringified_dart_map',
        {
          'id': 2,
          'module_type': 'interest_exploration',
          'title': 'Eksplorasi Historis',
          'stars_earned': 15,
          'interpretation':
              '{note: Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru., top_kid_labels: [Detektif Angka & Logika]}',
        },
      ),
      (
        'interest_132',
        {
          'id': 3,
          'module_type': 'interest_132',
          'title': 'Kenali Minatku Sesi 2',
          'stars_earned': 30,
          'parent_summary': 'Anak sudah menjawab 44 butir dengan antusias.',
          'emerging_domains': [
            {'code': 'STORY', 'name': 'Bahasa, Cerita & Komunikasi', 'interest_score': 84},
          ],
          'parent_guidance': 'Ajak anak menceritakan kembali buku favoritnya sebelum tidur.',
        },
      ),
      (
        'personality',
        {
          'id': 4,
          'module_type': 'personality',
          'title': 'Kenali Kepribadianku',
          'stars_earned': 20,
          'parent_summary': 'Bima nyaman belajar dalam kelompok kecil yang tenang.',
          'interpretation': {
            'note': 'Kebiasaan interaksi anak dapat berubah sesuai konteks lingkungan.',
          },
        },
      ),
      (
        'ability_challenge',
        {
          'id': 5,
          'module_type': 'ability_challenge',
          'activity': {'title': 'Tantangan Teka-Teki Cerdas'},
          'stars_earned': 20,
          'overall_score': 80,
          'parent_summary': 'Bima menyelesaikan Tantangan Teka-Teki Cerdas dengan capaian 80% (8/10 benar).',
          'interpretation': {
            'total_questions': 10,
            'total_correct': 8,
            'effort_badge': 'Bintang Emas',
          },
          'details': [
            {
              'domain_code': 'LOGIC',
              'domain_name': 'Logika & Pola',
              'normalized_score': 90,
              'rank': 1,
              'interpretation': 'Kemampuan Logika & Pola sudah berkembang sangat baik.',
            },
          ],
        },
      ),
      (
        'empty_and_corrupt',
        {
          'id': 6,
          'module_type': 'other_activity',
          'title': 'Aktivitas Singkat Tanpa Metadata',
          'stars_earned': 10,
          'parent_summary': 'null',
          'interpretation': {'debug_token': 'xyz', 'top_kid_labels': [], 'note': ''},
        },
      ),
    ];

    for (final (label, payload) in cardsToTest) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey('card_$label'),
          theme: MajorFitTheme.buildParent(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ParentActivityHistoryCard(result: payload),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoRawMetadataLeaked(tester, contextLabel: label);
      expect(tester.takeException(), isNull, reason: 'Exception in case $label');

      if (label == 'interest_complete') {
        expect(find.text('Gambaran Minat Anak'), findsOneWidget);
        expect(find.text('Bidang yang Mulai Terlihat'), findsOneWidget);
        expect(find.text('Temuan Aktivitas'), findsOneWidget);
        expect(find.text('Ide Pendampingan di Rumah'), findsOneWidget);
        expect(find.byKey(const ValueKey('kid_label_chip_Detektif Angka & Logika')), findsOneWidget);
        expect(find.byKey(const ValueKey('kid_label_chip_Penjelajah Alam & Sains')), findsOneWidget);
        expect(find.text('Menemukan pola'), findsOneWidget);
        expect(find.text('Praktik langsung (hands-on)'), findsOneWidget);
      } else if (label == 'interest_stringified_dart_map') {
        expect(find.text('Gambaran Minat Anak'), findsOneWidget);
        expect(find.text('Bidang yang Mulai Terlihat'), findsOneWidget);
        expect(find.byKey(const ValueKey('kid_label_chip_Detektif Angka & Logika')), findsOneWidget);
        expect(find.text('Ide Pendampingan di Rumah'), findsNothing);
      } else if (label == 'interest_132') {
        expect(find.text('Temuan Eksplorasi Minat'), findsOneWidget);
        expect(find.text('Ide Pendampingan di Rumah'), findsOneWidget);
      } else if (label == 'personality') {
        expect(find.text('Ringkasan Kebiasaan & Karakter'), findsOneWidget);
        expect(find.text('Bidang yang Mulai Terlihat'), findsNothing);
        expect(find.text('Ide Pendampingan di Rumah'), findsNothing);
      } else if (label == 'ability_challenge') {
        expect(find.text('Ringkasan Perkembangan Kemampuan'), findsOneWidget);
        expect(find.text('8 dari 10 soal tepat'), findsOneWidget);
        expect(find.text('Apresiasi: Bintang Emas'), findsOneWidget);
        expect(find.text('Rincian Kemampuan per Bidang'), findsOneWidget);
        expect(find.text('Ide Pendampingan di Rumah'), findsNothing);
      } else if (label == 'empty_and_corrupt') {
        expect(find.text('Aktivitas Singkat Tanpa Metadata'), findsOneWidget);
        expect(find.byType(ParentActivitySummaryPanel), findsNothing);
      }
    }
  });

  testWidgets('Responsive (1440/1024/768/390px), readability >= 14px, card symmetry, and overview compact summary', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final interestResult = {
      'id': 11,
      'module_type': 'interest_exploration',
      'activity': {'title': 'Eksplorasi Minat Lengkap Kelas 5–6 SD Semester Ganjil'},
      'stars_earned': 30,
      'overall_score': 91,
      'calculated_at': '2026-12-07T08:45:00Z',
      'parent_summary':
          'Minat utama Bima saat ini menonjol pada bidang Logika, Angka & Teknologi serta Alam, Sains & Eksplorasi.',
      'dominant_categories': [
        {'code': 'LOGIC', 'name': 'Logika, Angka & Teknologi', 'score': 94},
        {'code': 'NATURE', 'name': 'Alam, Sains & Eksplorasi', 'score': 88},
      ],
      'interpretation': {
        'note': 'Profil minat anak SD bersifat dinamis dan terus berkembang seiring pengalaman baru.',
        'top_kid_labels': [
          'Detektif Angka & Logika',
          'Penjelajah Alam & Sains',
          'Perakit & Pembuat Karya',
          'Pencerita & Penulis Hebat',
        ],
      },
      'details': [
        {
          'domain_code': 'LOGIC',
          'domain_name': 'Logika, Angka & Teknologi',
          'normalized_score': 94,
          'rank': 1,
          'interpretation':
              'Anak senang menemukan pola, memecahkan teka-teki berurutan, dan memahami aturan permainan. Stimulasi dengan board game strategi, puzzle logika, dan coding unplugged ramah anak.',
        },
        {
          'domain_code': 'NATURE',
          'domain_name': 'Alam, Sains & Eksplorasi',
          'normalized_score': 88,
          'rank': 2,
          'interpretation':
              'Anak menunjukkan rasa ingin tahu tinggi terhadap cara kerja alam, makhluk hidup, dan eksperimen sebab-akibat. Cocok distimulasi dengan kegiatan observasi taman, ensiklopedia sains, dan eksperimen aman di rumah.',
        },
      ],
    };

    final abilityResult = {
      'id': 12,
      'module_type': 'ability_challenge',
      'activity': {'title': 'Teka-Teki Logika'},
      'stars_earned': 15,
      'overall_score': 80,
      'calculated_at': '2026-12-06T16:20:00Z',
      'parent_summary': 'Bima menjawab 8 dari 10 tantangan dengan teliti.',
      'interpretation': {
        'total_questions': 10,
        'total_correct': 8,
        'effort_badge': 'Bintang Emas',
      },
      'details': [
        {
          'domain_code': 'NUMERACY',
          'domain_name': 'Numerasi & Berhitung',
          'normalized_score': 80,
          'rank': 1,
          'interpretation': 'Kemampuan Numerasi & Berhitung sudah berkembang sangat baik.',
        },
      ],
    };

    final viewports = <Size>[
      const Size(1440, 1800),
      const Size(1024, 1800),
      const Size(768, 2200),
      const Size(390, 2800),
    ];

    for (final size in viewports) {
      tester.view.physicalSize = size;
      final api = _SummaryFakeApiClient(
        interestHistory: [interestResult],
        abilityHistory: [abilityResult],
        activityLogs: [
          {
            'id': 1,
            'event_type': 'activity_completed',
            'title': 'Menyelesaikan Eksplorasi Minat',
            'subtitle': '+30 bintang',
            'occurred_at': '2026-12-07T08:45:00Z',
          },
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('resp_activities_${size.width}'),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((ref) => _StubAuthNotifier(
                  ref.read(apiClientProvider),
                  AuthState(isInitialized: true, token: 't', user: _makeParentUser()),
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
      expect(cards, findsNWidgets(2));
      final r0 = tester.getRect(cards.at(0));
      final r1 = tester.getRect(cards.at(1));
      expect(r1.width, closeTo(r0.width, 0.01), reason: 'Width mismatch at ${size.width}px');
      expect(r1.left, closeTo(r0.left, 0.01), reason: 'Left mismatch at ${size.width}px');
      expect(r1.right, closeTo(r0.right, 0.01), reason: 'Right mismatch at ${size.width}px');
      expect(r1.top - r0.bottom, closeTo(12.0, 0.5), reason: 'Gap mismatch at ${size.width}px');

      // Typography floor >= 14px inside redesigned ParentActivityHistoryCard
      final textWidgets = tester.widgetList<Text>(
        find.descendant(of: cards.at(0), matching: find.byType(Text)),
      );
      for (final tw in textWidgets) {
        final fs = tw.style?.fontSize;
        if (fs != null) {
          expect(fs, greaterThanOrEqualTo(14.0), reason: 'Text "${tw.data}" smaller than 14px ($fs)');
        }
      }

      _expectNoRawMetadataLeaked(tester, contextLabel: 'activities_${size.width}');
      expect(tester.takeException(), isNull, reason: 'Overflow at ${size.width}px');
    }

    // Also verify ParentProgressSection.overview renders compact summary panels cleanly
    tester.view.physicalSize = const Size(1280, 1800);
    final overviewApi = _SummaryFakeApiClient(
      interestHistory: [interestResult],
      abilityHistory: [abilityResult],
    );
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('resp_overview'),
        overrides: [
          apiClientProvider.overrideWithValue(overviewApi),
          authProvider.overrideWith((ref) => _StubAuthNotifier(
                ref.read(apiClientProvider),
                AuthState(isInitialized: true, token: 't', user: _makeParentUser()),
              )),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.buildParent(),
          home: const Scaffold(
            body: ParentChildProgressPage(section: ParentProgressSection.overview),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ParentActivitySummaryPanel), findsNWidgets(2));
    expect(find.text('Detektif Angka & Logika'), findsOneWidget);
    expect(find.text('8 dari 10 soal tepat'), findsOneWidget);
    _expectNoRawMetadataLeaked(tester, contextLabel: 'overview');
    expect(tester.takeException(), isNull);
  });
}
