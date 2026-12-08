import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class AdminSettingsPage extends ConsumerStatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  ConsumerState<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends ConsumerState<AdminSettingsPage> {
  List<Map<String, dynamic>> _admins = [];
  final _platformNameCtrl = TextEditingController();
  final _supportEmailCtrl = TextEditingController();
  final _consentVersionCtrl = TextEditingController();
  final _disclaimerCtrl = TextEditingController();
  bool _allowParentRegistration = true;
  bool _requirePinForExit = true;
  bool _loading = true;
  bool _hasLoaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _platformNameCtrl.dispose();
    _supportEmailCtrl.dispose();
    _consentVersionCtrl.dispose();
    _disclaimerCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/settings');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final settingsList = (data['settings'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final settingsMap = {for (final s in settingsList) s['key']?.toString() ?? '': s['value']};

      _platformNameCtrl.text = (settingsMap['platform_name'] as Map?)?['text']?.toString() ?? RuangTumbuhBrand.name;
      _supportEmailCtrl.text = (settingsMap['support_email'] as Map?)?['text']?.toString() ?? RuangTumbuhBrand.supportEmail;
      _consentVersionCtrl.text = (settingsMap['parent_consent_policy_version'] as Map?)?['version']?.toString() ?? '1.0';
      _allowParentRegistration = (settingsMap['allow_parent_registration'] as Map?)?['enabled'] != false;
      _requirePinForExit = (settingsMap['require_parent_pin_for_exit'] as Map?)?['enabled'] != false;
      _disclaimerCtrl.text = (settingsMap['recommendation_disclaimer'] as Map?)?['text']?.toString() ?? '';

      if (!mounted) return;
      setState(() {
        _admins = (data['admins'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _hasLoaded = true;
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

  Future<void> _saveSettings() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put('/admin/settings', data: {
        'settings': [
          {'key': 'platform_name', 'value': {'text': _platformNameCtrl.text.trim()}},
          {'key': 'support_email', 'value': {'text': _supportEmailCtrl.text.trim()}},
          {'key': 'allow_parent_registration', 'value': {'enabled': _allowParentRegistration}},
          {'key': 'require_parent_pin_for_exit', 'value': {'enabled': _requirePinForExit}},
          {'key': 'parent_consent_policy_version', 'value': {'version': _consentVersionCtrl.text.trim().isEmpty ? '1.0' : _consentVersionCtrl.text.trim()}},
          {'key': 'recommendation_disclaimer', 'value': {'text': _disclaimerCtrl.text.trim()}},
        ],
      });
      if (mounted) showAppSnack(context, 'Pengaturan platform RuangTumbuh SD disimpan & dicatat ke Audit Log.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openCreateAdminDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Akun Administrator'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap *')),
              const SizedBox(height: 12),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Administrator *')),
              const SizedBox(height: 12),
              TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Kata Sandi Awal (min. 8 karakter) *')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(apiClientProvider).post('/admin/admins', data: {
                  'name': nameCtrl.text.trim(),
                  'email': emailCtrl.text.trim(),
                  'password': passCtrl.text,
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (mounted) showAppSnack(context, e.toString(), isError: true);
              }
            },
            child: const Text('Buat Akun Admin'),
          ),
        ],
      ),
    );

    if (created == true) {
      if (mounted) showAppSnack(context, 'Akun administrator baru berhasil ditambahkan.');
      _load();
    }
  }

  Future<void> _toggleAdminStatus(Map<String, dynamic> admin) async {
    final next = admin['status'] == 'active' ? 'suspended' : 'active';
    try {
      await ref.read(apiClientProvider).patch('/admin/admins/${admin['id']}/status', data: {'status': next});
      if (mounted) showAppSnack(context, 'Status administrator diperbarui.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && !_hasLoaded) {
      return const DelayedSkeletonView(
        tone: SkeletonTone.neutral,
        semanticLabel: 'Memuat pengaturan sistem...',
        padding: EdgeInsets.all(24),
        skeleton: SettingsFormSkeleton(cardCount: 2, tone: SkeletonTone.neutral),
      );
    }
    if (_error != null && !_hasLoaded) return ErrorStateView(message: _error!, onRetry: _load);
    final currentUserId = ref.watch(authProvider).user?.id;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineRefreshBar(isRefreshing: _loading, label: 'Memperbarui pengaturan sistem...'),
          const SectionHeader(
            title: 'Pengaturan Platform RuangTumbuh SD & Akun Administrator',
            subtitle: 'Konfigurasi kebijakan privasi anak, pendaftaran orang tua, disclaimer edukatif, serta manajemen akun admin',
          ),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Konfigurasi Platform SD & Privasi Anak', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    children: [
                      SizedBox(width: 260, child: TextField(controller: _platformNameCtrl, decoration: const InputDecoration(labelText: 'Nama Platform'))),
                      SizedBox(width: 260, child: TextField(controller: _supportEmailCtrl, decoration: const InputDecoration(labelText: 'Email Dukungan'))),
                      SizedBox(width: 200, child: TextField(controller: _consentVersionCtrl, decoration: const InputDecoration(labelText: 'Versi Kebijakan Consent'))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Izinkan Pendaftaran Akun Orang Tua Baru'),
                    subtitle: const Text('Mengaktifkan halaman registrasi orang tua & multi-profil anak SD.'),
                    value: _allowParentRegistration,
                    onChanged: (v) => setState(() => _allowParentRegistration = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Wajibkan Verifikasi Orang Tua untuk Keluar Child Mode'),
                    subtitle: const Text('Memastikan anak tetap aman berada di dalam Child Mode hingga orang tua memasukkan PIN/sandi.'),
                    value: _requirePinForExit,
                    onChanged: (v) => setState(() => _requirePinForExit = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _disclaimerCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Catatan Disclaimer Rekomendasi'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _saveSettings,
                    icon: _saving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Simpan Pengaturan Platform'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Daftar Akun Administrator (${_admins.length})',
                  action: ElevatedButton.icon(
                    onPressed: _openCreateAdminDialog,
                    icon: const Icon(Icons.person_add_outlined, size: 18),
                    label: const Text('Tambah Admin'),
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Nama')),
                      DataColumn(label: Text('Email')),
                      DataColumn(label: Text('Login Terakhir')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Aksi')),
                    ],
                    rows: _admins.map((a) {
                      final isSelf = asInt(a['id']) == currentUserId;
                      final active = a['status'] == 'active';
                      return DataRow(cells: [
                        DataCell(Text('${a['name']}${isSelf ? ' (Anda)' : ''}', style: const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(Text(a['email']?.toString() ?? '')),
                        DataCell(Text(formatIsoDate(a['last_login_at']?.toString(), withTime: true), style: const TextStyle(fontSize: 12))),
                        DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.error('Nonaktif')),
                        DataCell(
                          isSelf
                              ? const Text('—', style: TextStyle(color: MajorFitColors.textMuted))
                              : TextButton(
                                  onPressed: () => _toggleAdminStatus(a),
                                  style: TextButton.styleFrom(foregroundColor: active ? MajorFitColors.error : MajorFitColors.success),
                                  child: Text(active ? 'Nonaktifkan' : 'Aktifkan'),
                                ),
                        ),
                      ]);
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
