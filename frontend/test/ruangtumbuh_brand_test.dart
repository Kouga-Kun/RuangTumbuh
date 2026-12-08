import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/widgets/common_widgets.dart';
import 'package:majorfit_web/features/auth/login_page.dart';
import 'package:majorfit_web/features/auth/register_page.dart';
import 'package:majorfit_web/features/landing/landing_page.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('RuangTumbuhBrand metadata & sampled logo palette tokens match official specification', () {
    expect(RuangTumbuhBrand.name, 'RuangTumbuh');
    expect(RuangTumbuhBrand.tagline, 'Setiap Anak Punya Ruang untuk Bertumbuh.');
    expect(RuangTumbuhBrand.values.length, 5);

    // Core colors sampled from official transparent PNG logo
    expect(RuangTumbuhColors.primary, const Color(0xFF023054));
    expect(RuangTumbuhColors.secondary, const Color(0xFF058672));
    expect(RuangTumbuhColors.growth, const Color(0xFF77B648));
    expect(RuangTumbuhColors.accent, const Color(0xFFF1B332));

    // All 6 Child Mode worlds stay distinct and preserve legacy codes
    final primaries = kChildThemeSpecs.map((s) => s.primary).toSet();
    expect(primaries.length, kChildThemeSpecs.length);
    expect(resolveChildThemeSpec('violet').code, 'galaxy');
    expect(resolveChildThemeSpec('teal').code, 'ocean');
    expect(resolveChildThemeSpec('emerald').code, 'forest');
    expect(resolveChildThemeSpec('amber').code, 'sunset');
  });

  testWidgets('All 9 RuangTumbuh PNG logo assets load from bundle with transparency & exact proportions', (tester) async {
    final expectedSizes = <String, (int w, int h)>{
      RuangTumbuhAssets.logoMaster: (1024, 341),
      RuangTumbuhAssets.logoPrimary: (844, 192),
      RuangTumbuhAssets.logoDark: (844, 192),
      RuangTumbuhAssets.logoHorizontal: (840, 173),
      RuangTumbuhAssets.logoLight: (844, 192),
      RuangTumbuhAssets.logoHorizontalLight: (840, 173),
      RuangTumbuhAssets.logoMonochrome: (844, 192),
      RuangTumbuhAssets.logoSymbol: (512, 512),
      RuangTumbuhAssets.favicon: (64, 64),
    };

    await tester.runAsync(() async {
      for (final path in RuangTumbuhAssets.allVariants) {
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(500), reason: 'Empty asset: $path');

        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        final img = frame.image;
        final expected = expectedSizes[path]!;
        expect(img.width, expected.$1, reason: 'Width mismatch for $path');
        expect(img.height, expected.$2, reason: 'Height mismatch for $path');

        // Verify corner pixel (0,0) preserves full alpha transparency (A == 0)
        final rgba = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        expect(rgba, isNotNull);
        expect(rgba!.getUint8(3), 0, reason: 'Top-left corner of $path must remain transparent');
        img.dispose();
      }
    });
  });

  testWidgets('RuangTumbuhLogo renders all variants on light/dark backgrounds with BoxFit.contain and zero overflow', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final width in const [1440.0, 1024.0, 768.0, 390.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          theme: MajorFitTheme.buildParent(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RuangTumbuhLogo(variant: RuangTumbuhLogoVariant.primary, height: 48, maxWidth: 260),
                  const RuangTumbuhLogo(variant: RuangTumbuhLogoVariant.horizontal, height: 34, maxWidth: 180, badgeText: 'ORANG TUA'),
                  Container(
                    color: AdminPalette.sidebarBg,
                    padding: const EdgeInsets.all(12),
                    child: const RuangTumbuhLogo(
                      variant: RuangTumbuhLogoVariant.horizontal,
                      darkSurface: true,
                      height: 32,
                      maxWidth: 165,
                      badgeText: 'ADMIN',
                    ),
                  ),
                  Container(
                    color: RuangTumbuhColors.primary,
                    padding: const EdgeInsets.all(12),
                    child: const RuangTumbuhLogo(
                      variant: RuangTumbuhLogoVariant.primary,
                      darkSurface: true,
                      height: 46,
                      maxWidth: 240,
                    ),
                  ),
                  const RuangTumbuhLogo(variant: RuangTumbuhLogoVariant.symbol, height: 36),
                  const RuangTumbuhLogo(variant: RuangTumbuhLogoVariant.monochrome, height: 40, maxWidth: 220),
                  // Backward-compatible wrapper drops tagline when badgeText is attached
                  const MajorFitLogo(showSubtitle: true, badgeText: 'ORANG TUA'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images.length, 7);
      for (final img in images) {
        expect(img.fit, BoxFit.contain, reason: 'Logo must never stretch or distort');
      }
      expect(tester.takeException(), isNull, reason: 'Overflow at ${width}px');
    }
  });

  testWidgets('LandingPage and LoginPage display RuangTumbuh identity with zero leftover MajorFit strings', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 960);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: MajorFitTheme.build(), home: const LandingPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RuangTumbuhLogo), findsNWidgets(2)); // header + footer
    expect(find.textContaining('RuangTumbuh'), findsAtLeastNWidgets(2));
    expect(find.textContaining('Setiap Anak Punya Ruang untuk Bertumbuh.'), findsAtLeastNWidgets(2));
    expect(find.textContaining('MajorFit'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: MajorFitTheme.build(), home: const LoginPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RuangTumbuhLogo), findsAtLeastNWidgets(1));
    expect(find.text('Masuk ke RuangTumbuh'), findsOneWidget);
    expect(find.textContaining('MajorFit'), findsNothing);
    expect(tester.takeException(), isNull);

    // RegisterPage must render full primary logo (with tagline) cleanly on desktop & mobile
    for (final width in const [1280.0, 390.0]) {
      tester.view.physicalSize = Size(width, 960);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('reg_brand_${width.toInt()}'),
          child: MaterialApp(theme: MajorFitTheme.build(), home: const RegisterPage()),
        ),
      );
      await tester.pumpAndSettle();
      final regLogo = tester.widget<RuangTumbuhLogo>(find.byType(RuangTumbuhLogo));
      expect(regLogo.variant, RuangTumbuhLogoVariant.primary);
      expect(find.textContaining('MajorFit'), findsNothing);
      expect(tester.takeException(), isNull, reason: 'RegisterPage overflow at ${width}px');
    }
  });

  test('Web index.html, manifest.json, browser title, favicon.ico, and all PWA icon files are valid and versioned', () {
    expect(
      RuangTumbuhBrand.browserTitle,
      'RuangTumbuh — Setiap Anak Punya Ruang untuk Bertumbuh',
    );

    final indexHtml = File('web/index.html').readAsStringSync();
    expect(
      indexHtml.contains('<title>RuangTumbuh — Setiap Anak Punya Ruang untuk Bertumbuh</title>'),
      isTrue,
    );
    expect(indexHtml.contains('MajorFit'), isFalse);
    expect(indexHtml.contains('Flutter Demo'), isFalse);
    expect(indexHtml.contains('favicon.ico?v=20261208'), isTrue);
    expect(indexHtml.contains('favicon-16x16.png?v=20261208'), isTrue);
    expect(indexHtml.contains('favicon-32x32.png?v=20261208'), isTrue);
    expect(indexHtml.contains('favicon-48x48.png?v=20261208'), isTrue);
    expect(indexHtml.contains('favicon.png?v=20261208'), isTrue);
    expect(indexHtml.contains('apple-touch-icon.png?v=20261208'), isTrue);
    expect(indexHtml.contains('icons/ruangtumbuh-logo-primary.png?v=20261208'), isTrue);

    final manifestRaw = File('web/manifest.json').readAsStringSync();
    expect(manifestRaw.contains('MajorFit'), isFalse);
    expect(manifestRaw.contains('majorfit_web'), isFalse);
    final manifest = jsonDecode(manifestRaw) as Map<String, dynamic>;
    expect(manifest['name'], 'RuangTumbuh — Setiap Anak Punya Ruang untuk Bertumbuh');
    expect(manifest['short_name'], 'RuangTumbuh');
    expect(manifest['theme_color'], '#023054');

    // Verify ICO binary header (00 00 01 00 03 00 = valid 3-resolution ICO: 16/32/48)
    final icoBytes = File('web/favicon.ico').readAsBytesSync();
    expect(icoBytes.length, greaterThan(2000));
    expect(icoBytes.sublist(0, 6), [0, 0, 1, 0, 3, 0]);

    // Verify all referenced PNGs exist & start with valid PNG magic signature
    const pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    const requiredPngs = [
      'web/favicon-16x16.png',
      'web/favicon-32x32.png',
      'web/favicon-48x48.png',
      'web/favicon.png',
      'web/apple-touch-icon.png',
      'web/icons/Icon-192.png',
      'web/icons/Icon-512.png',
      'web/icons/Icon-maskable-192.png',
      'web/icons/Icon-maskable-512.png',
      'web/icons/ruangtumbuh-logo-primary.png',
    ];
    for (final rel in requiredPngs) {
      final f = File(rel);
      expect(f.existsSync(), isTrue, reason: 'Missing web icon: $rel');
      final bytes = f.readAsBytesSync();
      expect(bytes.length, greaterThan(400), reason: 'Too small web icon: $rel');
      expect(bytes.sublist(0, 8), pngSignature, reason: 'Invalid PNG header: $rel');
    }

    // Verify every manifest icon `src` resolves to a real file
    final icons = (manifest['icons'] as List).cast<Map<String, dynamic>>();
    expect(icons.length, 5);
    for (final icon in icons) {
      final cleanSrc = icon['src'].toString().split('?').first;
      expect(File('web/$cleanSrc').existsSync(), isTrue, reason: 'Broken manifest icon: $cleanSrc');
    }
  });
}
