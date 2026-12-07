import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/parent/guides/parent_guides_page.dart';
import 'package:majorfit_web/features/parent/guides/widgets/parent_guide_card.dart';

class _GuidesFakeApiClient extends ApiClient {
  final List<Map<String, dynamic>> sampleGuides;
  bool shouldFail;
  Completer<void>? pendingGate;
  final List<Map<String, dynamic>> recordedQueries = [];

  _GuidesFakeApiClient({
    required this.sampleGuides,
    this.shouldFail = false,
    this.pendingGate,
  });

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (pendingGate != null) {
      await pendingGate!.future;
    }
    if (shouldFail) {
      throw ApiException('Koneksi server panduan terputus.');
    }

    if (path == '/parent/guides') {
      recordedQueries.add(Map<String, dynamic>.from(queryParameters ?? {}));
      final band = queryParameters?['grade_band']?.toString();
      final catId = queryParameters?['interest_category_id'];
      final search = (queryParameters?['search']?.toString() ?? '').toLowerCase();

      final filtered = sampleGuides.where((g) {
        if (band != null && band != 'all') {
          final target = g['target_grade_band']?.toString();
          if (target != band && target != 'all') return false;
        }
        if (catId != null) {
          final cat = g['interest_category'] as Map<String, dynamic>?;
          if (cat?['id'] != catId) return false;
        }
        if (search.isNotEmpty) {
          final title = (g['title']?.toString() ?? '').toLowerCase();
          final summary = (g['summary']?.toString() ?? '').toLowerCase();
          if (!title.contains(search) && !summary.contains(search)) return false;
        }
        return true;
      }).toList();

      return {'success': true, 'data': filtered};
    }

    if (path.startsWith('/parent/guides/')) {
      final id = int.tryParse(path.split('/').last);
      final found = sampleGuides.firstWhere((g) => g['id'] == id, orElse: () => sampleGuides.first);
      return {'success': true, 'data': found};
    }

    return {'success': true, 'data': []};
  }
}

final List<Map<String, dynamic>> _sampleGuides = [
  {
    'id': 1,
    'slug': 'mengenali-minat-anak-kelas-1-2-tanpa-tekanan',
    'title': 'Mengenali Minat Anak Kelas 1–2 SD Melalui Bermain Tanpa Tekanan',
    'summary': 'Panduan praktis mengamati rasa ingin tahu alami anak usia 6–8 tahun tanpa melabeli bakat terlalu dini.',
    'target_grade_band': '1-2',
    'read_time_minutes': 4,
    'published_at': '2026-12-06T08:00:00Z',
    'interest_category': {'id': 2, 'code': 'ART', 'name': 'Seni, Desain & Kreativitas'},
    'content_markdown':
        '## Mengapa Usia Kelas 1–2 Fokus pada Eksplorasi?\n\n'
            'Pada usia 6–8 tahun, minat anak masih berkembang melalui permainan.\n\n'
            '### 3 Langkah Pendampingan di Rumah\n'
            '1. **Amati kegiatan favorit** — lihat aktivitas yang membuat anak lupa waktu.\n'
            '2. **Puji proses dan usaha** — katakan *"Mama suka melihat kamu tekun mencoba"*.\n'
            '3. **Obrolan santai 10 menit** — tanyakan momen paling seru hari ini.\n\n'
            '> Anak belajar terbaik saat merasa aman dan dihargai.',
  },
  {
    'id': 2,
    'slug': 'melatih-logika-kelas-3-4',
    'title': 'Melatih Logika Anak Kelas 3–4',
    'summary': 'Strategi membangun pola pikir sistematis melalui teka-teki dan permainan papan bersama keluarga.',
    'target_grade_band': '3-4',
    'read_time_minutes': 5,
    'published_at': '2026-12-06T08:00:00Z',
    'interest_category': {'id': 3, 'code': 'LOGIC', 'name': 'Logika, Angka & Teknologi'},
    'content_markdown': '## Masa Emas Penalaran Konkret\n\n- Mainkan **board game** strategi bersama.\n- Hubungkan hitungan dengan keseharian.',
  },
  {
    'id': 3,
    'slug': 'menumbuhkan-minat-sains-anak',
    'title': 'Menjawab Pertanyaan "Kenapa?" dan Menumbuhkan Minat Sains Sejak Dini untuk Anak SD',
    'summary': 'Tips menghadapi puluhan pertanyaan anak dengan pendekatan eksperimen sains dapur yang aman dan menyenangkan di akhir pekan bersama keluarga.',
    'target_grade_band': '5-6',
    'read_time_minutes': 6,
    'published_at': '2026-12-06T08:00:00Z',
    'interest_category': {'id': 1, 'code': 'NATURE', 'name': 'Alam, Sains & Eksplorasi'},
    'content_markdown': '## Otak Ilmuwan Bekerja\n\n- Amati benda terapung dan tenggelam.\n- Tanam kacang hijau bersama.',
  },
];

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Redesigned ParentGuidesPage renders editorial cards with uniform row height across 1440, 820, and 390px', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      final api = _GuidesFakeApiClient(sampleGuides: _sampleGuides);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(
              backgroundColor: MajorFitColors.dashboardCanvas,
              body: ParentGuidesPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Panduan untuk Mendampingi Tumbuh Kembang Anak'), findsOneWidget);
      expect(find.text('3 panduan tersedia'), findsOneWidget);
      expect(find.byType(ParentGuideCard), findsNWidgets(3));
      expect(find.text('Baca Panduan'), findsNWidgets(3));

      // Verify equal height across all 3 cards in the same desktop row
      if (size.width >= 1000) {
        final cards = tester.widgetList<ParentGuideCard>(find.byType(ParentGuideCard)).toList();
        expect(cards.length, 3);
        final rect0 = tester.getRect(find.byType(ParentGuideCard).at(0));
        final rect1 = tester.getRect(find.byType(ParentGuideCard).at(1));
        final rect2 = tester.getRect(find.byType(ParentGuideCard).at(2));
        expect(rect0.height, closeTo(rect1.height, 0.5));
        expect(rect1.height, closeTo(rect2.height, 0.5));
      }
    }
  });

  testWidgets('ParentGuidesPage search, grade filter, empty state, and reset filter work properly', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _GuidesFakeApiClient(sampleGuides: _sampleGuides);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(body: ParentGuidesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Filter by Category dropdown (Alam, Sains & Eksplorasi)
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alam, Sains & Eksplorasi').last);
    await tester.pumpAndSettle();
    expect(find.byType(ParentGuideCard), findsOneWidget);
    expect(find.text('Menampilkan 1 dari 3 panduan'), findsOneWidget);

    // Reset filter restores all 3 guides
    await tester.tap(find.text('Reset Filter').first);
    await tester.pumpAndSettle();
    expect(find.byType(ParentGuideCard), findsNWidgets(3));

    // Filter by Kelas 1–2 SD
    await tester.tap(find.text('Kelas 1–2 SD').first);
    await tester.pumpAndSettle();
    expect(find.byType(ParentGuideCard), findsOneWidget);
    expect(find.text('Menampilkan 1 dari 3 panduan'), findsOneWidget);

    // Search with no match -> shows exact empty state
    await tester.enterText(find.byType(TextField), 'topik-tidak-ada');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Panduan belum ditemukan'), findsOneWidget);
    expect(find.text('Silakan coba kata kunci atau kategori yang berbeda.'), findsOneWidget);

    // Reset filter restores all 3 guides
    await tester.tap(find.text('Reset Filter').last);
    await tester.pumpAndSettle();
    expect(find.byType(ParentGuideCard), findsNWidgets(3));
  });

  testWidgets('ParentGuideArticleDialog renders formatted Markdown cleanly without raw syntax across desktop and mobile', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      final api = _GuidesFakeApiClient(sampleGuides: _sampleGuides);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(body: ParentGuidesPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstCard = find.byType(ParentGuideCard).first;
      await tester.ensureVisible(firstCard);
      await tester.pumpAndSettle();
      await tester.tap(firstCard);
      await tester.pumpAndSettle();

      expect(find.text('RINGKASAN PANDUAN'), findsOneWidget);
      expect(find.text('Mengapa Usia Kelas 1–2 Fokus pada Eksplorasi?'), findsOneWidget);
      expect(find.text('3 Langkah Pendampingan di Rumah'), findsOneWidget);
      expect(find.text('Catatan Pendampingan di Rumah'), findsOneWidget);

      // Ensure ZERO raw Markdown syntax characters leak into rendered text
      expect(find.textContaining('##'), findsNothing);
      expect(find.textContaining('###'), findsNothing);
      expect(find.textContaining('**'), findsNothing);
      expect(find.textContaining('*"'), findsNothing);

      // Close modal cleanly
      await tester.tap(find.text('Tutup Panduan'));
      await tester.pumpAndSettle();
      expect(find.text('RINGKASAN PANDUAN'), findsNothing);
    }
  });

  testWidgets('ParentGuidesPage renders skeleton cards while loading and error retry state on API failure', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final gate = Completer<void>();
    final api = _GuidesFakeApiClient(
      sampleGuides: _sampleGuides,
      shouldFail: true,
      pendingGate: gate,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(body: ParentGuidesPage()),
        ),
      ),
    );
    await tester.pump();

    // Anti-flicker: skeleton does not flash immediately before 180ms delay
    expect(find.byType(ParentGuideSkeletonCard), findsNothing);

    // After delay elapses while still fetching, skeleton cards appear cleanly
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byType(ParentGuideSkeletonCard), findsWidgets);

    // Complete with error -> ErrorStateView with retry button appears
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    // Retry succeeds when backend recovers
    api.shouldFail = false;
    api.pendingGate = null;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(ParentGuideCard), findsNWidgets(3));
  });
}
