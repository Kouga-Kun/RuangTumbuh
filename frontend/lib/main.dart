import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router/app_router.dart';
import 'app/theme/majorfit_theme.dart';
import 'core/providers/auth_provider.dart';
import 'core/widgets/skeleton/skeleton.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MajorFitApp()));
}

class MajorFitApp extends ConsumerWidget {
  const MajorFitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final router = ref.watch(appRouterProvider);

    if (!auth.isInitialized) {
      return MaterialApp(
        title: 'MajorFit',
        debugShowCheckedModeBanner: false,
        theme: MajorFitTheme.build(),
        home: const AppSessionBootstrapSkeleton(),
      );
    }

    return MaterialApp.router(
      title: 'MajorFit — Pengenalan Minat, Bakat & Potensi Anak SD',
      debugShowCheckedModeBanner: false,
      theme: MajorFitTheme.build(),
      routerConfig: router,
    );
  }
}
