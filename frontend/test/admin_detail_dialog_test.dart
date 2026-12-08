import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/children/admin_children_page.dart';
import 'package:majorfit_web/features/admin/parents/admin_parents_page.dart';

class _FakeAdminApiClient extends ApiClient {
  final Future<Map<String, dynamic>> Function(String path, Map<String, dynamic>? query) handler;

  _FakeAdminApiClient(this.handler);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    return handler(path, queryParameters);
  }
}

Widget _wrapInShellRouter({
  required ApiClient apiClient,
  required String initialLocation,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      ShellRoute(
        builder: (context, state, child) => Scaffold(
          body: Row(
            children: [
              const SizedBox(
                width: 180,
                child: ColoredBox(
                  color: Color(0xFF023054),
                  child: Center(child: Text('ADMIN_SHELL_SIDEBAR')),
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
        routes: [
          GoRoute(
            path: '/admin/parents',
            builder: (_, _) => const AdminParentsPage(),
          ),
          GoRoute(
            path: '/admin/children',
            builder: (_, _) => const AdminChildrenPage(),
          ),
        ],
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(apiClient),
    ],
    child: MaterialApp.router(
      theme: MajorFitTheme.build(),
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets('AdminParentsPage Detail dialog closes root loader without popping ShellRoute', (tester) async {
    tester.view.physicalSize = const Size(1920, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final detailCompleter = Completer<Map<String, dynamic>>();
    final api = _FakeAdminApiClient((path, query) async {
      if (path == '/admin/parents') {
        return {
          'data': [
            {
              'id': 9,
              'name': 'Budi Santoso',
              'email': 'budi@example.test',
              'status': 'active',
              'child_profiles_count': 2,
              'parental_consents_count': 3,
            },
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        };
      }
      if (path == '/admin/parents/9') {
        return detailCompleter.future;
      }
      throw UnimplementedError('Unexpected GET $path');
    });

    await tester.pumpWidget(_wrapInShellRouter(
      apiClient: api,
      initialLocation: '/admin/parents',
    ));
    await tester.pumpAndSettle();

    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);

    await tester.ensureVisible(find.text('Detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail'));
    await tester.pump();
    // Advance past 180ms DelayedSkeletonView threshold to verify loader skeleton lays out cleanly.
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(AlertDialog), findsOneWidget);

    detailCompleter.complete({
      'data': {
        'id': 9,
        'name': 'Budi Santoso',
        'email': 'budi@example.test',
        'parent_profile': {
          'relationship_type': 'wali',
          'city': 'Bandung',
          'phone': '081200000001',
          'has_pin': true,
        },
        'child_profiles': [
          {
            'id': 6,
            'nickname': 'Rafi',
            'grade_level': 1,
            'school_name': 'SDN 1 Nusantara',
            'avatar_code': 'astronaut',
            'total_stars': 91,
            'activity_results_count': 2,
            'achievements_count': 6,
          },
          {
            'id': 7,
            'nickname': 'Alya',
            'grade_level': 6,
            'school_name': 'SDN 2 Merdeka',
            'avatar_code': 'doctor',
            'total_stars': 170,
            'activity_results_count': 4,
            'achievements_count': 7,
          },
        ],
        'parental_consents': [
          {
            'consent_type': 'account_terms',
            'policy_version': '1.0',
            'accepted_at': '2026-12-06T12:22:43Z',
          },
        ],
      },
    });
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.text('Detail Akun Orang Tua: Budi Santoso'), findsOneWidget);
    expect(find.text('Rafi (Kelas 1 SD)'), findsOneWidget);
    expect(find.text('Alya (Kelas 6 SD)'), findsOneWidget);
    expect(find.text('91 ⭐'), findsOneWidget);
    expect(find.text('170 ⭐'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.text('Manajemen Akun Orang Tua / Wali'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('AdminParentsPage Detail dialog handles API error without popping ShellRoute', (tester) async {
    tester.view.physicalSize = const Size(1920, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeAdminApiClient((path, query) async {
      if (path == '/admin/parents') {
        return {
          'data': [
            {
              'id': 9,
              'name': 'Budi Santoso',
              'email': 'budi@example.test',
              'status': 'active',
              'child_profiles_count': 2,
              'parental_consents_count': 3,
            },
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        };
      }
      throw ApiException('Server sibuk', statusCode: 500);
    });

    await tester.pumpWidget(_wrapInShellRouter(
      apiClient: api,
      initialLocation: '/admin/parents',
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.text('Manajemen Akun Orang Tua / Wali'), findsOneWidget);
    expect(find.text('Server sibuk'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('AdminChildrenPage Lihat Progress dialog closes root loader without popping ShellRoute', (tester) async {
    tester.view.physicalSize = const Size(1920, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeAdminApiClient((path, query) async {
      if (path == '/admin/children') {
        return {
          'data': [
            {
              'id': 6,
              'nickname': 'Rafi',
              'grade_level': 1,
              'grade_band': '1-2',
              'school_name': 'SDN 1 Nusantara',
              'avatar_code': 'astronaut',
              'total_stars': 91,
              'activity_results_count': 2,
              'parent': {'name': 'Budi Santoso', 'email': 'budi@example.test'},
            },
          ],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
        };
      }
      if (path == '/admin/children/6') {
        return {
          'data': {
            'child': {
              'id': 6,
              'nickname': 'Rafi',
              'grade_level': 1,
              'grade_band': '1-2',
              'school_name': 'SDN 1 Nusantara',
              'avatar_code': 'astronaut',
              'total_stars': 91,
              'achievements_count': 6,
              'favorite_careers_count': 1,
              'parent': {'name': 'Budi Santoso', 'email': 'budi@example.test'},
            },
            'results': [
              {
                'module_type': 'ability_challenge',
                'stars_earned': 15,
                'parent_summary': 'Capaian 100%',
                'activity': {'title': 'Asah Kemampuanku'},
              },
            ],
          },
        };
      }
      throw UnimplementedError('Unexpected GET $path');
    });

    await tester.pumpWidget(_wrapInShellRouter(
      apiClient: api,
      initialLocation: '/admin/children',
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Lihat Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat Progress'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.text('Rafi (Kelas 1 SD)'), findsOneWidget);
    expect(find.text('Capaian 100%'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('ADMIN_SHELL_SIDEBAR'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
