import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/common_widgets.dart';
import '../child/widgets/child_helpers.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  // Optional first child profile
  bool _includeFirstChild = true;
  final _childNickCtrl = TextEditingController();
  final _childSchoolCtrl = TextEditingController();
  int _childGrade = 3;
  String _childAvatar = 'astronaut';

  String _relationship = 'orang_tua';
  bool _consentAccepted = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _pinCtrl.dispose();
    _childNickCtrl.dispose();
    _childSchoolCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consentAccepted) {
      setState(() => _error = 'Persetujuan orang tua/wali wajib dicentang sebelum membuat akun.');
      return;
    }
    setState(() => _error = null);

    Map<String, dynamic>? firstChild;
    if (_includeFirstChild && _childNickCtrl.text.trim().isNotEmpty) {
      firstChild = {
        'nickname': _childNickCtrl.text.trim(),
        'grade_level': _childGrade,
        if (_childSchoolCtrl.text.trim().isNotEmpty) 'school_name': _childSchoolCtrl.text.trim(),
        'avatar_code': _childAvatar,
      };
    }

    try {
      await ref.read(authProvider.notifier).registerParent(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passCtrl.text,
            passwordConfirmation: _confirmCtrl.text,
            relationshipType: _relationship,
            phone: _phoneCtrl.text,
            city: _cityCtrl.text,
            parentPin: _pinCtrl.text.trim().isEmpty ? null : _pinCtrl.text.trim(),
            consentAccepted: _consentAccepted,
            firstChild: firstChild,
          );
      if (!mounted) return;
      context.go('/parent/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    TextButton.icon(
                      onPressed: () => context.go('/'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('Beranda'),
                    ),
                    const RuangTumbuhLogo(
                      variant: RuangTumbuhLogoVariant.primary,
                      height: 46,
                      maxWidth: 236,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(28),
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
                        Text('Daftar Akun Orang Tua / Wali', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        const Text(
                          'Satu akun orang tua dapat mengelola beberapa profil anak SD kelas 1–6. Anak tidak perlu email dan kata sandi terpisah.',
                          style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5, height: 1.45),
                        ),
                        const SizedBox(height: 20),
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: MajorFitColors.errorSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                        ],
                        const Text('1. Data Orang Tua / Wali', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: MajorFitColors.navy)),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap Orang Tua / Wali *',
                            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2) ? 'Nama lengkap minimal 2 karakter.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Aktif *',
                            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Email wajib diisi.';
                            if (!v.contains('@')) return 'Format email tidak valid.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 260,
                              child: DropdownButtonFormField<String>(
                                initialValue: _relationship,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Hubungan dengan Anak'),
                                items: const [
                                  DropdownMenuItem(value: 'orang_tua', child: Text('Orang Tua', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: 'ibu', child: Text('Ibu', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: 'ayah', child: Text('Ayah', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  DropdownMenuItem(value: 'wali', child: Text('Wali Murid', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ],
                                onChanged: (v) => setState(() => _relationship = v ?? 'orang_tua'),
                              ),
                            ),
                            SizedBox(
                              width: 260,
                              child: TextFormField(
                                controller: _cityCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Kota / Kabupaten (Opsional)',
                                  prefixIcon: Icon(Icons.location_city_outlined, size: 20),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: 260,
                              child: TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'No. HP / WhatsApp (Opsional)',
                                  prefixIcon: Icon(Icons.phone_outlined, size: 20),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 260,
                              child: TextFormField(
                                controller: _pinCtrl,
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'PIN Orang Tua 4–6 Digit (Opsional)',
                                  hintText: 'Untuk kunci keluar Child Mode',
                                  prefixIcon: Icon(Icons.pin_outlined, size: 20),
                                ),
                                validator: (v) {
                                  final t = v?.trim() ?? '';
                                  if (t.isEmpty) return null;
                                  if (!RegExp(r'^\d{4,6}$').hasMatch(t)) return 'PIN harus 4–6 angka.';
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'Kata Sandi (min. 8 karakter) *',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 8) ? 'Kata sandi minimal 8 karakter.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmCtrl,
                          obscureText: _obscure,
                          decoration: const InputDecoration(
                            labelText: 'Konfirmasi Kata Sandi *',
                            prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
                          ),
                          validator: (v) => v != _passCtrl.text ? 'Konfirmasi kata sandi tidak cocok.' : null,
                        ),
                        const Divider(height: 28),
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              '2. Buat Profil Anak Pertama Sekarang (SD Kelas 1–6)',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: MajorFitColors.navy),
                            ),
                            subtitle: const Text(
                              'Anda dapat menambahkan hingga 8 profil anak di Dashboard Orang Tua kapan saja.',
                              style: TextStyle(fontSize: 12.5),
                            ),
                            value: _includeFirstChild,
                            onChanged: (v) => setState(() => _includeFirstChild = v),
                          ),
                        ),
                        if (_includeFirstChild) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: MajorFitColors.blueSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: MajorFitColors.blueSoft),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    SizedBox(
                                      width: 245,
                                      child: TextFormField(
                                        controller: _childNickCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Nama Panggilan Anak *',
                                          hintText: 'Contoh: Rafi, Alya',
                                        ),
                                        validator: (v) {
                                          if (!_includeFirstChild) return null;
                                          if (v == null || v.trim().length < 2) return 'Nama panggilan minimal 2 karakter.';
                                          return null;
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: 245,
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _childGrade,
                                        isExpanded: true,
                                        decoration: const InputDecoration(labelText: 'Kelas SD'),
                                        items: const [
                                          DropdownMenuItem(value: 1, child: Text('Kelas 1 SD (Mode Audio & Gambar)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          DropdownMenuItem(value: 2, child: Text('Kelas 2 SD (Mode Audio & Gambar)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          DropdownMenuItem(value: 3, child: Text('Kelas 3 SD (Mode Permainan & Teka-Teki)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          DropdownMenuItem(value: 4, child: Text('Kelas 4 SD (Mode Permainan & Teka-Teki)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          DropdownMenuItem(value: 5, child: Text('Kelas 5 SD (Mode Eksplorasi & Profesi)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          DropdownMenuItem(value: 6, child: Text('Kelas 6 SD (Mode Eksplorasi & Profesi)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                        ],
                                        onChanged: (v) => setState(() => _childGrade = v ?? 3),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _childSchoolCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Nama Sekolah SD (Opsional)',
                                    hintText: 'Contoh: SDN Menteng 01',
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text('Pilih Avatar Karakter Anak (tanpa foto wajah):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: kChildAvatars.map((av) {
                                    final selected = _childAvatar == av.code;
                                    return ChoiceChip(
                                      avatar: Icon(av.icon, size: 16, color: av.color),
                                      label: Text(av.label),
                                      selected: selected,
                                      onSelected: (_) => setState(() => _childAvatar = av.code),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: MajorFitColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: _consentAccepted,
                              onChanged: (v) => setState(() => _consentAccepted = v ?? false),
                              title: const Text(
                                'Persetujuan Orang Tua / Wali (Wajib)',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              subtitle: const Text(
                                'Saya adalah orang tua/wali sah dan menyetujui penggunaan RuangTumbuh untuk aktivitas pengenalan minat & potensi anak SD secara aman dan tertutup hanya untuk akun keluarga saya.',
                                style: TextStyle(fontSize: 12, height: 1.4),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: auth.isLoading ? null : _submit,
                            child: auth.isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Buat Akun Orang Tua RuangTumbuh'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Sudah memiliki akun?', style: TextStyle(color: MajorFitColors.textSecondary)),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: const Text('Masuk di sini', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
