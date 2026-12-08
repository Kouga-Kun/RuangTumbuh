import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';

class ForbiddenPage extends ConsumerWidget {
  const ForbiddenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    final description = auth.isParent
        ? 'Halaman yang Anda tuju bukan bagian dari portal Orang Tua & Child Mode. Silakan kembali ke Dashboard Orang Tua.'
        : auth.isAdmin
            ? 'Halaman yang Anda tuju merupakan portal keluarga & Child Mode. Silakan kembali ke Console Administrator RuangTumbuh.'
            : 'Anda tidak memiliki hak akses untuk membuka halaman ini.';

    final buttonLabel = auth.isAdmin
        ? 'Kembali ke Admin Dashboard'
        : auth.isParent
            ? 'Kembali ke Dashboard Orang Tua'
            : 'Kembali ke Login';

    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
            border: Border.all(color: MajorFitColors.border),
            boxShadow: MajorFitTheme.subtleShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: MajorFitColors.errorSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.shield_outlined, color: MajorFitColors.error, size: 42),
              ),
              const SizedBox(height: 18),
              const Text(
                '403 — Akses Ditolak',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: MajorFitColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: MajorFitColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => context.go(auth.isAuthenticated ? auth.homeRoute : '/login'),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(buttonLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
