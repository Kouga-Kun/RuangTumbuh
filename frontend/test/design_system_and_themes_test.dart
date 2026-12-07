import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/core/widgets/skeleton/skeleton.dart';
import 'package:majorfit_web/features/admin/layout/admin_shell.dart';
import 'package:majorfit_web/features/child/dashboard/child_dashboard_page.dart';
import 'package:majorfit_web/features/child/layout/child_mode_shell.dart';
import 'package:majorfit_web/features/parent/children/parent_children_page.dart';

class _StubAuthNotifier extends AuthNotifier {
  int refreshCalls = 0;

  _StubAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}

  @override
  Future<void> refreshUser() async {
    refreshCalls++;
  }
}

class _ThemeFakeApiClient extends ApiClient {
  final List<(String path, dynamic data)> putCalls = [];
  String childATheme = 'violet'; // Legacy code -> resolves to Galaxy Explorer!
  String childBTheme = 'teal'; // Legacy code -> resolves to Ocean Adventure!

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/parent/children') {
      return {
        'data': [
          {
            'id': 201,
            'nickname': 'Alya',
            'grade_level': 4,
            'grade_band': '3-4',
            'school_name': 'SDN 01 Bandung',
            'avatar_code': 'painter',
            'theme_color': childATheme,
            'audio_enabled': true,
            'total_stars': 60,
          },
          {
            'id': 202,
            'nickname': 'Bima',
            'grade_level': 2,
            'grade_band': '1-2',
            'school_name': 'SDN 01 Bandung',
            'avatar_code': 'explorer',
            'theme_color': childBTheme,
            'audio_enabled': true,
            'total_stars': 35,
          },
        ],
      };
    }
    if (path == '/children/201/dashboard') {
      return {
        'data': {
          'child': {
            'id': 201,
            'nickname': 'Alya',
            'grade_level': 4,
            'grade_band': '3-4',
            'avatar_code': 'painter',
            'theme_color': childATheme,
            'audio_enabled': true,
          },
          'stats': {
            'total_stars': 60,
            'activities_completed': 4,
            'badges_unlocked': 3,
            'badges_total': 10,
            'favorite_careers': 5,
          },
          'recent_badges': [],
        },
      };
    }
    return {'data': {}};
  }

  @override
  Future<Map<String, dynamic>> put(String path, {dynamic data, Options? options}) async {
    putCalls.add((path, data));
    if (path == '/parent/children/201' && data is Map && data['theme_color'] != null) {
      childATheme = data['theme_color'].toString();
    }
    return {'success': true, 'data': {'theme_color': childATheme}};
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('Child theme resolver preserves legacy DB codes and safely falls back to Dreamy Sky', () {
    expect(resolveChildThemeSpec('sky').name, 'Dreamy Sky');
    expect(resolveChildThemeSpec('sky').isDefault, isTrue);

    expect(resolveChildThemeSpec('galaxy').name, 'Galaxy Explorer');
    expect(resolveChildThemeSpec('violet').code, 'galaxy');

    expect(resolveChildThemeSpec('ocean').name, 'Ocean Adventure');
    expect(resolveChildThemeSpec('teal').code, 'ocean');

    expect(resolveChildThemeSpec('forest').name, 'Enchanted Forest');
    expect(resolveChildThemeSpec('emerald').code, 'forest');

    expect(resolveChildThemeSpec('sunset').name, 'Sunset Adventure');
    expect(resolveChildThemeSpec('amber').code, 'sunset');

    expect(resolveChildThemeSpec('rose').name, 'Coral Aurora');

    // Safe fallback for null / empty / unknown values
    expect(resolveChildThemeSpec(null).code, kDefaultChildThemeCode);
    expect(resolveChildThemeSpec('').code, kDefaultChildThemeCode);
    expect(resolveChildThemeSpec('nonexistent_theme').code, kDefaultChildThemeCode);
  });

  testWidgets('Master Design System enforces three distinct mode identities & Parent accessible typography', (tester) async {
    final admin = MajorFitTheme.buildAdmin();
    final parent = MajorFitTheme.buildParent();
    final galaxy = MajorFitTheme.buildChild(resolveChildThemeSpec('galaxy'));
    final ocean = MajorFitTheme.buildChild(resolveChildThemeSpec('ocean'));

    expect(admin.scaffoldBackgroundColor, AdminPalette.canvas);
    expect(parent.scaffoldBackgroundColor, ParentPalette.canvas);
    expect(admin.scaffoldBackgroundColor, isNot(parent.scaffoldBackgroundColor));

    // Parent accessible typography standards (Section 5B)
    expect(parent.textTheme.headlineMedium!.fontSize!, greaterThanOrEqualTo(26));
    expect(parent.textTheme.titleLarge!.fontSize!, greaterThanOrEqualTo(20));
    expect(parent.textTheme.bodyMedium!.fontSize!, greaterThanOrEqualTo(16));
    expect(parent.textTheme.bodySmall!.fontSize!, greaterThanOrEqualTo(14));

    // Distinct child themes
    final gExt = galaxy.extension<ChildThemeExtension>()!.spec;
    final oExt = ocean.extension<ChildThemeExtension>()!.spec;
    expect(gExt.patternStyle, isNot(oExt.patternStyle));
    expect(gExt.primary, isNot(oExt.primary));
    expect(gExt.isDarkCanvas, isTrue);
    expect(oExt.isDarkCanvas, isFalse);

    await tester.pump();
  });

  testWidgets('SkeletonPalette automatically adapts to Admin, warm Parent, and active Child themes', (tester) async {
    late SkeletonPalette adminPal;
    late SkeletonPalette parentPal;
    late SkeletonPalette galaxyPal;
    late SkeletonPalette oceanPal;

    await tester.pumpWidget(
      Column(
        children: [
          Theme(
            data: MajorFitTheme.buildAdmin(),
            child: Builder(builder: (c) {
              adminPal = SkeletonPalette.resolve(c, SkeletonTone.neutral);
              return const SizedBox();
            }),
          ),
          Theme(
            data: MajorFitTheme.buildParent(),
            child: Builder(builder: (c) {
              parentPal = SkeletonPalette.resolve(c, SkeletonTone.parent);
              return const SizedBox();
            }),
          ),
          Theme(
            data: MajorFitTheme.buildChild(resolveChildThemeSpec('galaxy')),
            child: Builder(builder: (c) {
              galaxyPal = SkeletonPalette.resolve(c, SkeletonTone.child);
              return const SizedBox();
            }),
          ),
          Theme(
            data: MajorFitTheme.buildChild(resolveChildThemeSpec('ocean')),
            child: Builder(builder: (c) {
              oceanPal = SkeletonPalette.resolve(c, SkeletonTone.child);
              return const SizedBox();
            }),
          ),
        ],
      ),
    );

    expect(adminPal.base, isNot(parentPal.base)); // Cool slate vs warm linen stone
    expect(galaxyPal.base, isNot(oceanPal.base)); // Twilight galaxy vs coastal ocean
    expect(galaxyPal.cardBackground, resolveChildThemeSpec('galaxy').skeletonCardBg);
    expect(oceanPal.base, resolveChildThemeSpec('ocean').skeletonBase);
  });

  testWidgets('ParentChildrenPage Theme Studio previews all 6 worlds, resets to default, saves only target child', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _ThemeFakeApiClient();
    late _StubAuthNotifier authNotifier;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((ref) {
            authNotifier = _StubAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(
                isInitialized: true,
                token: 'tok',
                user: UserModel(id: 1, name: 'Ibu Nadia', email: 'nadia@test.id', role: 'parent', status: 'active'),
              ),
            );
            return authNotifier;
          }),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.buildParent(),
          home: const Scaffold(body: ParentChildrenPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Legacy DB codes display mapped rich world names for each child independently
    expect(find.text('Tema: Galaxy Explorer'), findsOneWidget);
    expect(find.text('Tema: Ocean Adventure'), findsOneWidget);

    // Open Theme Studio for Alya (first child)
    await tester.tap(find.text('Atur Tema').first);
    await tester.pumpAndSettle();

    expect(find.text('Atur Tema — Alya'), findsOneWidget);
    expect(find.text('Pratinjau: Galaxy Explorer'), findsOneWidget);

    // Select Enchanted Forest -> live preview updates
    await tester.tap(find.text('Enchanted Forest'));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau: Enchanted Forest'), findsOneWidget);

    // Reset to Default -> updates preview back to Dreamy Sky
    await tester.tap(find.text('Kembalikan Default'));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau: Dreamy Sky'), findsOneWidget);

    // Pick Sunset Adventure & save
    await tester.tap(find.text('Sunset Adventure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan Tema'));
    await tester.pumpAndSettle();

    expect(api.putCalls.length, 1);
    expect(api.putCalls.first.$1, '/parent/children/201');
    expect(api.putCalls.first.$2, {'theme_color': 'sunset'});
    expect(authNotifier.refreshCalls, 1);

    // Alya updated, Bima remains strictly isolated on Ocean Adventure!
    expect(find.text('Tema: Sunset Adventure'), findsOneWidget);
    expect(find.text('Tema: Ocean Adventure'), findsOneWidget);
  });

  testWidgets('ChildModeShell + ChildDashboardPage render all 6 geometric themes cleanly across 1440, 1280, 1024, 768, and 390px', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _ThemeFakeApiClient();

    // Verify every single theme across responsive viewports
    final matrix = [
      ('sky', const Size(1440, 900)),
      ('galaxy', const Size(1280, 800)),
      ('ocean', const Size(1024, 768)),
      ('forest', const Size(768, 1024)),
      ('sunset', const Size(390, 844)),
      ('rose', const Size(390, 844)),
    ];

    for (final (code, size) in matrix) {
      tester.view.physicalSize = size;
      api.childATheme = code;
      final spec = resolveChildThemeSpec(code);

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('child_world_${code}_${size.width}'),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((ref) => _StubAuthNotifier(
                  ref.read(apiClientProvider),
                  AuthState(
                    isInitialized: true,
                    token: 'tok',
                    user: UserModel(
                      id: 1,
                      name: 'Ibu Nadia',
                      email: 'nadia@test.id',
                      role: 'parent',
                      status: 'active',
                      children: [
                        ChildProfileModel(
                          id: 201,
                          nickname: 'Alya',
                          gradeLevel: 4,
                          gradeBand: '3-4',
                          themeColor: code,
                          totalStars: 60,
                        ),
                      ],
                    ),
                  ),
                )),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const ChildModeShell(
              childId: 201,
              currentLocation: '/child/201/dashboard',
              child: ChildDashboardPage(childId: 201),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ChildThemeBackground), findsOneWidget);
      expect(find.text('Dunia ${spec.name}'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Overflow on theme=$code size=$size');
    }
  });

  testWidgets('AdminShell applies crisp neutral Admin theme across 1440, 1280, 1024, 768, and 390px without overflow', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _ThemeFakeApiClient();
    for (final size in [
      const Size(1440, 900),
      const Size(1280, 800),
      const Size(1024, 768),
      const Size(768, 1024),
      const Size(390, 844),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('admin_shell_${size.width}'),
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((ref) => _StubAuthNotifier(
                  ref.read(apiClientProvider),
                  const AuthState(
                    isInitialized: true,
                    token: 'tok',
                    user: UserModel(id: 9, name: 'Admin', email: 'admin@major.fit', role: 'admin', status: 'active'),
                  ),
                )),
          ],
          child: MaterialApp(
            home: AdminShell(
              currentLocation: '/admin/dashboard',
              child: Builder(
                builder: (ctx) {
                  final ext = MajorFitModeExtension.of(ctx);
                  return Center(child: Text('Mode: ${ext.mode.name}'));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mode: admin'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'AdminShell overflow at $size');
    }
  });
}
