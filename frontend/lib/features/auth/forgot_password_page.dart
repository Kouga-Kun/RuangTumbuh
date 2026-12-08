import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/common_widgets.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  String? _message;
  String? _devToken;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
      _devToken = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.post('/auth/forgot-password', data: {
        'email': _emailCtrl.text.trim(),
      });
      setState(() {
        _message = res['message']?.toString() ?? 'Permintaan reset kata sandi diproses.';
        final data = res['data'];
        if (data is Map<String, dynamic> && data['dev_reset_token'] != null) {
          _devToken = data['dev_reset_token'].toString();
        }
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: MajorFitLogo(showSubtitle: true)),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: MajorFitColors.surface,
                    borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Lupa Kata Sandi', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 6),
                        const Text(
                          'Masukkan email akun RuangTumbuh Anda untuk membuat token pemulihan kata sandi.',
                          style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5),
                        ),
                        const SizedBox(height: 18),
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: MajorFitColors.errorSoft, borderRadius: BorderRadius.circular(8)),
                            child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_message != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: MajorFitColors.successSoft, borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_message!, style: const TextStyle(color: Color(0xFF065F46), fontSize: 13)),
                                if (_devToken != null) ...[
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    'Token Reset (Local Dev): $_devToken',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 8),
                                  FilledButton(
                                    onPressed: () => context.go(
                                      '/reset-password?email=${Uri.encodeComponent(_emailCtrl.text.trim())}&token=${Uri.encodeComponent(_devToken!)}',
                                    ),
                                    child: const Text('Lanjutkan ke Reset Kata Sandi'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                          ),
                          validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid.' : null,
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Kirim Permintaan Reset'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => context.go('/reset-password'),
                          child: const Text('Sudah punya token? Reset kata sandi di sini'),
                        ),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Kembali ke Halaman Login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
