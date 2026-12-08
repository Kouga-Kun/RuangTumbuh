import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class ParentSettingsPage extends ConsumerStatefulWidget {
  const ParentSettingsPage({super.key});

  @override
  ConsumerState<ParentSettingsPage> createState() => _ParentSettingsPageState();
}

class _ParentSettingsPageState extends ConsumerState<ParentSettingsPage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController();

  final _pinCtrl = TextEditingController();
  final _pinConfirmCtrl = TextEditingController();
  final _pinPasswordCtrl = TextEditingController();

  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  String _relationship = 'orang_tua';
  bool _hasPin = false;
  bool _requirePinExit = true;
  bool _weeklySummary = true;
  bool _activityCompleted = true;
  bool _newParentGuides = true;
  List<Map<String, dynamic>> _consents = [];

  bool _loading = true;
  bool _savingProfile = false;
  bool _savingPin = false;
  bool _savingPass = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _pinCtrl.dispose();
    _pinConfirmCtrl.dispose();
    _pinPasswordCtrl.dispose();
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/parent/settings');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final user = data['user'] as Map<String, dynamic>? ?? {};
      final prof = data['parent_profile'] as Map<String, dynamic>? ?? {};
      final notif = prof['notification_preferences'] as Map<String, dynamic>? ?? {};
      final priv = prof['privacy_preferences'] as Map<String, dynamic>? ?? {};

      _nameCtrl.text = user['name']?.toString() ?? '';
      _phoneCtrl.text = prof['phone']?.toString() ?? '';
      _cityCtrl.text = prof['city']?.toString() ?? '';
      _provinceCtrl.text = prof['province']?.toString() ?? '';
      _relationship = prof['relationship_type']?.toString() ?? 'orang_tua';
      _hasPin = prof['has_pin'] == true;
      _requirePinExit = priv['require_pin_to_exit_child_mode'] != false;
      _weeklySummary = notif['weekly_summary'] != false;
      _activityCompleted = notif['activity_completed'] != false;
      _newParentGuides = notif['new_parent_guides'] != false;

      if (!mounted) return;
      setState(() {
        _consents = (data['consents'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().length < 2) {
      showAppSnack(context, 'Nama lengkap minimal 2 karakter.', isError: true);
      return;
    }
    setState(() => _savingProfile = true);
    try {
      await ref.read(apiClientProvider).put('/parent/settings', data: {
        'name': _nameCtrl.text.trim(),
        'relationship_type': _relationship,
        'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'city': _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
        'province': _provinceCtrl.text.trim().isEmpty ? null : _provinceCtrl.text.trim(),
        'notification_preferences': {
          'weekly_summary': _weeklySummary,
          'activity_completed': _activityCompleted,
          'new_parent_guides': _newParentGuides,
        },
        'privacy_preferences': {
          'require_pin_to_exit_child_mode': _requirePinExit,
        },
      });
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showAppSnack(context, 'Pengaturan akun & privasi orang tua disimpan.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _savePin() async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(_pinCtrl.text.trim())) {
      showAppSnack(context, 'PIN Orang Tua harus terdiri dari 4–6 digit angka.', isError: true);
      return;
    }
    if (_pinCtrl.text.trim() != _pinConfirmCtrl.text.trim()) {
      showAppSnack(context, 'Konfirmasi PIN tidak cocok.', isError: true);
      return;
    }
    if (_pinPasswordCtrl.text.isEmpty) {
      showAppSnack(context, 'Masukkan kata sandi akun untuk verifikasi.', isError: true);
      return;
    }
    setState(() => _savingPin = true);
    try {
      await ref.read(apiClientProvider).put('/parent/pin', data: {
        'pin': _pinCtrl.text.trim(),
        'pin_confirmation': _pinConfirmCtrl.text.trim(),
        'current_password': _pinPasswordCtrl.text,
      });
      _pinCtrl.clear();
      _pinConfirmCtrl.clear();
      _pinPasswordCtrl.clear();
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) {
        setState(() => _hasPin = true);
        showAppSnack(context, 'PIN Orang Tua berhasil diperbarui!');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingPin = false);
    }
  }

  Future<void> _changePassword() async {
    if (_newPassCtrl.text.length < 8) {
      showAppSnack(context, 'Kata sandi baru minimal 8 karakter.', isError: true);
      return;
    }
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      showAppSnack(context, 'Konfirmasi kata sandi baru tidak cocok.', isError: true);
      return;
    }
    setState(() => _savingPass = true);
    try {
      await ref.read(apiClientProvider).put('/profile/password', data: {
        'current_password': _oldPassCtrl.text,
        'password': _newPassCtrl.text,
        'password_confirmation': _confirmPassCtrl.text,
      });
      _oldPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      if (mounted) showAppSnack(context, 'Kata sandi akun berhasil diubah. Sesi perangkat lain telah dicabut.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingPass = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const DelayedSkeletonView(
        tone: SkeletonTone.parent,
        semanticLabel: 'Memuat pengaturan akun dan privasi...',
        padding: EdgeInsets.all(24),
        skeleton: SettingsFormSkeleton(cardCount: 3, tone: SkeletonTone.parent),
      );
    }
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Pengaturan Akun, Keamanan & Privasi Anak',
            subtitle: 'Kelola profil orang tua, PIN pengaman Child Mode, kata sandi, dan catatan persetujuan orang tua',
          ),
          const SizedBox(height: 18),

          // Profile & Privacy Card
          _card(
            title: 'Profil Orang Tua & Preferensi Privasi',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(width: 280, child: TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap *'))),
                    SizedBox(
                      width: 240,
                      child: DropdownButtonFormField<String>(
                        initialValue: _relationship,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Hubungan'),
                        items: const [
                          DropdownMenuItem(value: 'orang_tua', child: Text('Orang Tua', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'ibu', child: Text('Ibu', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'ayah', child: Text('Ayah', maxLines: 1, overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'wali', child: Text('Wali', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) => setState(() => _relationship = v ?? 'orang_tua'),
                      ),
                    ),
                    SizedBox(width: 240, child: TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'No. HP / WhatsApp'))),
                    SizedBox(width: 240, child: TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'Kota / Kabupaten'))),
                    SizedBox(width: 240, child: TextField(controller: _provinceCtrl, decoration: const InputDecoration(labelText: 'Provinsi'))),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Wajibkan PIN Orang Tua saat keluar dari Child Mode'),
                  subtitle: const Text('Mencegah anak berpindah ke Dashboard Orang Tua atau mengubah pengaturan secara tidak sengaja.'),
                  value: _requirePinExit,
                  onChanged: (v) => setState(() => _requirePinExit = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ringkasan Perkembangan Mingguan'),
                  subtitle: const Text('Tampilkan ringkasan capaian anak secara berkala di Dashboard Orang Tua.'),
                  value: _weeklySummary,
                  onChanged: (v) => setState(() => _weeklySummary = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notifikasi Aktivitas Anak Selesai'),
                  subtitle: const Text('Catat pemberitahuan setiap kali anak menyelesaikan sesi Kenali Diriku atau Asah Kemampuanku.'),
                  value: _activityCompleted,
                  onChanged: (v) => setState(() => _activityCompleted = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rekomendasi Panduan Orang Tua Baru'),
                  subtitle: const Text('Tampilkan artikel pendampingan terbaru yang relevan dengan kelas anak.'),
                  value: _newParentGuides,
                  onChanged: (v) => setState(() => _newParentGuides = v),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _savingProfile ? null : _saveProfile,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(_savingProfile ? 'Menyimpan...' : 'Simpan Pengaturan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Parent PIN Card
          _card(
            title: 'PIN Pengaman Orang Tua (Keluar Child Mode)',
            trailing: _hasPin ? StatusBadge.success('PIN Aktif') : StatusBadge.warning('Belum Diatur'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PIN 4–6 digit digunakan untuk membuka kunci keluar dari Child Mode kembali ke Dashboard Orang Tua.',
                  style: TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _pinCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'PIN Baru (4–6 digit)'),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _pinConfirmCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Konfirmasi PIN Baru'),
                      ),
                    ),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _pinPasswordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Kata Sandi Akun (Verifikasi)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _savingPin ? null : _savePin,
                  icon: const Icon(Icons.lock_reset_rounded, size: 18),
                  label: Text(_savingPin ? 'Menyimpan...' : (_hasPin ? 'Ubah PIN Orang Tua' : 'Aktifkan PIN Orang Tua')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Change Account Password Card
          _card(
            title: 'Ubah Kata Sandi Akun',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(width: 240, child: TextField(controller: _oldPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Kata Sandi Saat Ini'))),
                    SizedBox(width: 240, child: TextField(controller: _newPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Kata Sandi Baru (min. 8)'))),
                    SizedBox(width: 240, child: TextField(controller: _confirmPassCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Konfirmasi Kata Sandi Baru'))),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _savingPass ? null : _changePassword,
                  icon: const Icon(Icons.password_rounded, size: 18),
                  label: Text(_savingPass ? 'Memproses...' : 'Perbarui Kata Sandi'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Parental Consents Audit Card
          _card(
            title: 'Riwayat Persetujuan Orang Tua (Perlindungan Data Anak)',
            child: _consents.isEmpty
                ? const Text('Belum ada catatan persetujuan.', style: TextStyle(color: MajorFitColors.textMuted))
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Jenis Persetujuan')),
                        DataColumn(label: Text('Profil Anak')),
                        DataColumn(label: Text('Versi Kebijakan')),
                        DataColumn(label: Text('Waktu Disetujui')),
                      ],
                      rows: _consents.map((c) {
                        final ch = c['child'] as Map<String, dynamic>?;
                        return DataRow(cells: [
                          DataCell(Text(c['consent_type']?.toString() ?? '-')),
                          DataCell(Text(ch != null ? '${ch['nickname']} (Kelas ${ch['grade_level']})' : 'Akun Keluarga')),
                          DataCell(StatusBadge.neutral('v${c['policy_version'] ?? '1.0'}')),
                          DataCell(Text(formatIsoDate(c['accepted_at']?.toString(), withTime: true))),
                        ]);
                      }).toList(),
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          _card(
            title: 'Tentang Aplikasi',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const RuangTumbuhLogo(
                  variant: RuangTumbuhLogoVariant.primary,
                  height: 46,
                  maxWidth: 260,
                ),
                const SizedBox(height: 12),
                const Text(
                  RuangTumbuhBrand.description,
                  style: TextStyle(fontSize: 14.5, color: ParentPalette.textSecondary, height: 1.56),
                ),
                const SizedBox(height: 10),
                Text(
                  '${RuangTumbuhBrand.versionLabel} • ${RuangTumbuhBrand.supportEmail}',
                  style: const TextStyle(fontSize: 13.5, color: ParentPalette.textMuted, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required String title, Widget? trailing, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
