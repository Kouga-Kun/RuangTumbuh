import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/home_activities/admin_home_activities_page.dart';
import 'package:majorfit_web/features/parent/progress/parent_child_progress_page.dart';

List<Map<String, dynamic>> _buildSevenActivities({
  required int childId,
  required String childName,
  required int gradeLevel,
  required String gradeBand,
  required bool isInitial,
}) {
  final defs = [
    ('ART_STUDIO', 'Studio Seni dan Kreativitas', 'Melukis Kanvas Mini $childName'),
    ('BUILD_DESIGN', 'Membangun dan Merancang', 'Merakit Jembatan Mini $childName'),
    ('SCIENCE_NATURE', 'Eksperimen Sains dan Alam', 'Menanam Kacang Hijau $childName'),
    ('DAILY_MATH', 'Matematika dalam Kehidupan Sehari-hari', 'Menghitung Bahan Dapur $childName'),
    ('STORY_ROLEPLAY', 'Bercerita dan Bermain Peran', 'Membaca Cerita Bersama $childName'),
    ('COOP_GAMES', 'Permainan Kerja Sama', 'Menyusun Puzzle Keluarga $childName'),
    ('INDEPENDENCE', 'Proyek Kemandirian Anak', 'Menyiapkan Tas Sekolah $childName'),
  ];

  return [
    for (int i = 0; i < defs.length; i++)
      {
        'id': childId * 10 + i + 1,
        'template_id': i + 1,
        'child_profile_id': childId,
        'rank_order': i + 1,
        'recommendation_mode': isInitial ? 'initial_exploration' : 'personalized',
        'is_initial_exploration': isInitial,
        'priority_label': isInitial
            ? 'Eksplorasi Awal'
            : (i == 0 ? 'Prioritas Minat Utama' : 'Eksplorasi Variatif'),
        'category_code': defs[i].$1,
        'category_name': defs[i].$2,
        'title': defs[i].$3,
        'activity': '${defs[i].$3}: Ringkasan kegiatan.',
        'reason': isInitial
            ? 'Data aktivitas $childName belum tersedia, sehingga ditampilkan sebagai eksplorasi awal umum kelas $gradeBand SD.'
            : '$childName menunjukkan ketertarikan pada ${defs[i].$2} berdasarkan 8 jawaban Kenali Diriku.',
        'potentials_explored': ['Kreativitas', 'Imajinasi', 'Motorik halus', 'Fokus'],
        'benefit_explanation': 'Kegiatan ini dapat membantu melatih keterampilan dasar serta memberikan pengalaman eksplorasi menyenangkan untuk $childName.',
        'materials': ['Kertas gambar tebal', 'Cat air non-toksik', 'Kuas lembut', 'Alas koran'],
        'steps': [
          'Siapkan meja dan alas kerja yang aman bersama anak.',
          'Diskusikan tema pilihan anak tanpa membatasi ide.',
          'Lakukan kegiatan secara santai sambil berdialog.',
          'Apresiasi usaha anak dan rapikan perlengkapan bersama.',
        ],
        'duration_label': gradeBand == '1-2' ? '15–25 menit (fleksibel)' : '25–40 menit (fleksibel)',
        'parent_role': [
          'Memberikan kesempatan bereksplorasi tanpa terlalu mengatur hasil.',
          'Menghargai usaha anak dengan pertanyaan terbuka.',
        ],
        'observation_points': [
          'Apakah anak tampak menikmati proses kegiatan?',
          'Bagian kegiatan mana yang paling disukai anak?',
        ],
        'observation_disclaimer': 'Indikator pengamatan ini adalah bahan refleksi sederhana, bukan alat diagnosis atau penilaian psikologis.',
        'safety_notes': 'Gunakan bahan non-toksik ramah anak dan cuci tangan setelah kegiatan selesai.',
        'grade_level_snapshot': gradeLevel,
        'grade_band_snapshot': gradeBand,
        'data_sources': {
          'labels': isInitial
              ? ['Jenjang: Kelas $gradeLevel SD (Kelompok $gradeBand)', 'Status: Eksplorasi Awal']
              : ['Jenjang: Kelas $gradeLevel SD (Kelompok $gradeBand)', 'Kenali Diriku (#12, 8 jawaban)'],
        },
        'generated_at': '2026-12-06T12:00:00Z',
      },
  ];
}

class _HomeActivityFakeApi extends ApiClient {
  int refreshCalls = 0;
  int? lastRefreshedChildId;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (path == '/parent/children') {
      return {
        'success': true,
        'data': [
          {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'avatar_code': 'astronaut', 'theme_color': 'sky', 'total_stars': 40},
          {'id': 102, 'nickname': 'Kira', 'grade_level': 3, 'grade_band': '3-4', 'avatar_code': 'painter', 'theme_color': 'violet', 'total_stars': 0},
        ],
      };
    }

    if (path == '/parent/children/101/summary') {
      final items = _buildSevenActivities(childId: 101, childName: 'Rafi', gradeLevel: 2, gradeBand: '1-2', isInitial: false);
      return {
        'success': true,
        'data': {
          'child': {'id': 101, 'nickname': 'Rafi', 'grade_level': 2, 'grade_band': '1-2', 'total_stars': 40},
          'recommendation': {
            'id': 1,
            'summary': 'Ringkasan personal berdasarkan 8 jawaban Kenali Diriku milik Rafi.',
            'home_activities': items,
            'learning_tips': ['Apresiasi ketekunan Rafi saat mencoba hal baru.'],
            'suggested_careers': [],
          },
          'home_activity_recommendations': {
            'child_id': 101,
            'child_nickname': 'Rafi',
            'grade_level': 2,
            'grade_band': '1-2',
            'count': 7,
            'mode': 'personalized',
            'is_initial_exploration': false,
            'badge_label': 'Personal Berdasarkan Aktivitas Anak',
            'notice': 'Tujuh ide kegiatan berikut disusun berdasarkan hasil aktivitas Rafi di Kelas 2 SD.',
            'disclaimer': 'Rekomendasi ini bukan diagnosis bakat atau label permanen.',
            'data_sources': {
              'labels': ['Jenjang: Kelas 2 SD (Kelompok 1-2)', 'Kenali Diriku (#12, 8 jawaban)'],
            },
            'items': items,
          },
          'reports': [],
          'activity_logs': [],
          'achievements': [],
          'favorite_careers': [],
        },
      };
    }

    if (path == '/parent/children/102/summary') {
      final items = _buildSevenActivities(childId: 102, childName: 'Kira', gradeLevel: 3, gradeBand: '3-4', isInitial: true);
      return {
        'success': true,
        'data': {
          'child': {'id': 102, 'nickname': 'Kira', 'grade_level': 3, 'grade_band': '3-4', 'total_stars': 0},
          'recommendation': null,
          'home_activity_recommendations': {
            'child_id': 102,
            'child_nickname': 'Kira',
            'grade_level': 3,
            'grade_band': '3-4',
            'count': 7,
            'mode': 'initial_exploration',
            'is_initial_exploration': true,
            'badge_label': 'Eksplorasi Awal (Umum Jenjang Kelas)',
            'notice': 'Belum terdapat data aktivitas yang mencukupi untuk Kira. Tujuh kegiatan berikut merupakan eksplorasi awal umum Kelas 3-4 SD.',
            'disclaimer': 'Rekomendasi ini bukan diagnosis bakat atau label permanen.',
            'data_sources': {
              'labels': ['Jenjang: Kelas 3 SD (Kelompok 3-4)', 'Status: Eksplorasi Awal'],
            },
            'items': items,
          },
          'reports': [],
          'activity_logs': [],
          'achievements': [],
          'favorite_careers': [],
        },
      };
    }

    if (path == '/admin/home-activities') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'code': 'HOME_ART_12_PAINT',
            'category_code': 'ART_STUDIO',
            'category_name': 'Studio Seni dan Kreativitas',
            'grade_band': '1-2',
            'title': 'Melukis Bebas di Kanvas Mini',
            'short_description': 'Mengeksplorasi warna dasar secara bebas.',
            'duration_label': '15–25 menit (fleksibel)',
            'benefit_explanation': 'Memberikan kesempatan menuangkan ide visual.',
            'default_reason': 'Eksplorasi awal seni kelas 1-2 SD.',
            'potentials_explored': ['Kreativitas', 'Motorik halus'],
            'materials': ['Kanvas mini', 'Cat air'],
            'steps': ['Langkah 1', 'Langkah 2', 'Langkah 3'],
            'parent_role': ['Mendampingi anak'],
            'observation_points': ['Apakah anak menikmati?'],
            'safety_notes': 'Gunakan cat non-toksik.',
            'is_active': true,
          },
        ],
        'meta': {
          'active_count_by_band': {'1-2': 14, '3-4': 14, '5-6': 14},
          'total_items': 1,
        },
      };
    }

    return {'success': true, 'data': {}};
  }

  @override
  Future<Map<String, dynamic>> post(String path, {dynamic data, Options? options}) async {
    if (path.contains('/home-activities/refresh')) {
      refreshCalls++;
      final m = RegExp(r'/children/(\d+)/').firstMatch(path);
      lastRefreshedChildId = m != null ? int.tryParse(m.group(1)!) : null;
      return {
        'success': true,
        'message': 'Tujuh rekomendasi kegiatan berhasil diperbarui.',
        'data': {'count': 7},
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

  testWidgets('Recommendations section displays 7 personalized cards, opens full 10-field detail dialog, switches to initial exploration child, and refreshes cleanly', (tester) async {
    final api = _HomeActivityFakeApi();

    for (final size in const [Size(1440, 900), Size(820, 1024), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(
              body: ParentChildProgressPage(section: ParentProgressSection.recommendations),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exactly 7 recommendation cards for Rafi (personalized)
      expect(find.text('Ide Kegiatan Menyenangkan di Rumah'), findsOneWidget);
      expect(find.text('7 Ide Kegiatan'), findsOneWidget);
      expect(find.text('Personal Berdasarkan Aktivitas Anak'), findsOneWidget);
      expect(find.text('Lihat Panduan Lengkap'), findsNWidgets(7));
      expect(find.text('Melukis Kanvas Mini Rafi'), findsOneWidget);
      expect(find.text('Menyiapkan Tas Sekolah Rafi'), findsOneWidget);
    }

    // Open detail dialog for first activity on desktop viewport
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    final firstTitle = find.text('Melukis Kanvas Mini Rafi');
    await tester.ensureVisible(firstTitle);
    await tester.tap(firstTitle);
    await tester.pumpAndSettle();

    // Verify all 10 mandatory detail fields are present in dialog
    expect(find.text('Alasan Direkomendasikan untuk Rafi'), findsOneWidget);
    expect(find.text('Potensi yang Dapat Dieksplorasi'), findsOneWidget);
    expect(find.text('Manfaat Kegiatan'), findsOneWidget);
    expect(find.text('Alat dan Bahan yang Diperlukan'), findsOneWidget);
    expect(find.text('Langkah Pelaksanaan (4 Langkah)'), findsOneWidget);
    expect(find.textContaining('Perkiraan durasi: 15–25 menit'), findsOneWidget);
    expect(find.text('Peran Orang Tua Saat Mendampingi'), findsOneWidget);
    expect(find.text('Hal yang Dapat Diamati'), findsOneWidget);
    expect(find.textContaining('bukan alat diagnosis'), findsOneWidget);
    expect(find.text('Catatan Keselamatan'), findsOneWidget);
    expect(find.text('Sumber Data Rekomendasi:'), findsOneWidget);

    await tester.tap(find.text('Tutup Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan Keselamatan'), findsNothing);

    // Switch child chip to Kira (0 activities -> Eksplorasi Awal)
    final kiraChip = find.text('Kira (Kls 3)');
    await tester.ensureVisible(kiraChip);
    await tester.tap(kiraChip);
    await tester.pumpAndSettle();

    expect(find.text('Eksplorasi Awal (Umum Jenjang Kelas)'), findsOneWidget);
    expect(find.text('Melukis Kanvas Mini Kira'), findsOneWidget);
    expect(find.text('Melukis Kanvas Mini Rafi'), findsNothing);
    expect(find.text('Lihat Panduan Lengkap'), findsNWidgets(7));

    // Refresh button triggers dedicated /home-activities/refresh for Kira
    final refreshBtn = find.text('Perbarui Rekomendasi');
    await tester.ensureVisible(refreshBtn);
    await tester.tap(refreshBtn);
    await tester.pumpAndSettle();
    expect(api.refreshCalls, 1);
    expect(api.lastRefreshedChildId, 102);

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('AdminHomeActivitiesPage renders seeded bank table, band counts, and opens create form', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_HomeActivityFakeApi())],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const Scaffold(body: AdminHomeActivitiesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bank Rekomendasi Kegiatan Rumah'), findsOneWidget);
    expect(find.text('Aktif Kelas 1–2: 14 kegiatan'), findsOneWidget);
    expect(find.text('Melukis Bebas di Kanvas Mini'), findsOneWidget);

    await tester.tap(find.text('Tambah Kegiatan'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Ide Kegiatan Rumah'), findsOneWidget);
    expect(find.text('Simpan Kegiatan'), findsOneWidget);
  });
}
