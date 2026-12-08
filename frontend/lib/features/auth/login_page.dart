import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/majorfit_components.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _error = null);
    try {
      await ref.read(authProvider.notifier).login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
      if (!mounted) return;
      ref.read(childModeLockedProvider.notifier).state = false;
      context.go(ref.read(authProvider).homeRoute);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isWide = MediaQuery.of(context).size.width >= 960;

    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Row(
        children: [
          if (isWide)
            Expanded(
              flex: 5,
              child: GeometricHeroBanner(
                borderRadius: 0,
                border: Border.all(color: Colors.transparent, width: 0),
                gradientColors: const [
                  RuangTumbuhColors.primary,
                  Color(0xFF044E63),
                  RuangTumbuhColors.secondaryDark,
                ],
                glowColor: RuangTumbuhColors.accent,
                boxShadow: MajorFitElevation.none,
                padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 44),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const MajorFitLogo(darkSurface: true, showSubtitle: true, iconSize: 42),
                        TextButton.icon(
                          onPressed: () => context.go('/'),
                          style: TextButton.styleFrom(foregroundColor: Colors.white70),
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: const Text('Beranda'),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: RuangTumbuhColors.secondary.withValues(alpha: 0.34),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Text(
                        'Platform Minat, Bakat & Pendampingan Anak SD Kelas 1–6',
                        style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Kenali Potensi Buah Hati Sejak Dini dengan Cara Menyenangkan.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 33,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Satu akun orang tua untuk mengelola banyak profil anak SD kelas 1–6. Anak belajar dan bermain melalui Child Mode yang ramah usia, tanpa perlu email dan kata sandi sendiri.',
                      style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.6),
                    ),
                    const SizedBox(height: 32),
                    const _FeatureBullet(
                      icon: Icons.child_care_rounded,
                      title: 'Child Mode Adaptif Kelas 1–6 SD',
                      subtitle: 'Audio & kartu besar untuk Kelas 1–2, permainan teka-teki Kelas 3–4, hingga eksplorasi cita-cita Kelas 5–6.',
                    ),
                    const SizedBox(height: 14),
                    const _FeatureBullet(
                      icon: Icons.family_restroom_rounded,
                      title: 'Dashboard Orang Tua & Multi-Profil Anak',
                      subtitle: 'Pantau profil minat, kemampuan, laporan berkala, dan ide kegiatan belajar di rumah.',
                    ),
                    const SizedBox(height: 14),
                    const _FeatureBullet(
                      icon: Icons.shield_outlined,
                      title: 'Privasi Anak Terlindungi & PIN Orang Tua',
                      subtitle: 'Akses keluar Child Mode terkunci PIN orang tua dan data tiap keluarga terisolasi aman.',
                    ),
                    const Spacer(),
                    const Text(
                      RuangTumbuhBrand.portalCopyright,
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            flex: 4,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isWide) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded, size: 16),
                            label: const Text('Kembali ke Beranda'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Center(child: MajorFitLogo(showSubtitle: true, iconSize: 40)),
                        const SizedBox(height: 24),
                      ],
                      Text(
                        'Masuk ke RuangTumbuh',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Gunakan akun Orang Tua/Wali atau Administrator Anda. Anak masuk ke Child Mode melalui akun orang tua.',
                        style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5, height: 1.45),
                      ),
                      const SizedBox(height: 22),
                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: MajorFitColors.errorSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: MajorFitColors.error.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: MajorFitColors.error, size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: MajorFitColors.surface,
                          borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
                          border: Border.all(color: MajorFitColors.border),
                          boxShadow: MajorFitTheme.subtleShadow,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'orangtua@email.com',
                                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) return 'Email wajib diisi.';
                                  if (!v.contains('@')) return 'Format email tidak valid.';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Kata Sandi',
                                  hintText: 'Masukkan kata sandi',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) return 'Kata sandi wajib diisi.';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => context.go('/forgot-password'),
                                  child: const Text('Lupa kata sandi?'),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 46,
                                child: ElevatedButton(
                                  onPressed: auth.isLoading ? null : _submit,
                                  child: auth.isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      : const Text('Masuk'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Belum memiliki akun Orang Tua?', style: TextStyle(color: MajorFitColors.textSecondary)),
                          TextButton(
                            onPressed: () => context.go('/register'),
                            child: const Text('Daftar Sekarang', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureBullet({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: MajorFitColors.accent, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
