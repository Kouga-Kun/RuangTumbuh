import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminParentsPage extends ConsumerStatefulWidget {
  const AdminParentsPage({super.key});

  @override
  ConsumerState<AdminParentsPage> createState() => _AdminParentsPageState();
}

class _AdminParentsPageState extends ConsumerState<AdminParentsPage> {
  List<Map<String, dynamic>> _parents = [];
  String _search = '';
  String? _statusFilter;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  bool _openingDetail = false;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/parents', queryParameters: {
        'page': _page,
        'per_page': 15,
        if (_search.isNotEmpty) 'search': _search,
        if (_statusFilter != null) 'status': _statusFilter,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _parents = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _parents.length);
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

  Future<void> _toggleStatus(Map<String, dynamic> parent) async {
    final next = parent['status'] == 'active' ? 'suspended' : 'active';
    try {
      await ref.read(apiClientProvider).patch('/admin/parents/${parent['id']}/status', data: {'status': next});
      if (mounted) showAppSnack(context, 'Status akun orang tua diubah menjadi $next.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openDetail(int id) async {
    if (_openingDetail) return;
    _openingDetail = true;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var loaderOpen = true;
    void closeLoader() {
      if (!loaderOpen) return;
      loaderOpen = false;
      if (rootNavigator.mounted && rootNavigator.canPop()) {
        rootNavigator.pop();
      }
    }

    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        title: SkeletonShimmerScope(
          semanticLabel: 'Memuat detail akun orang tua...',
          child: SkeletonBox(width: 220, height: 18, borderRadius: 6),
        ),
        content: SizedBox(
          width: 560,
          child: DelayedSkeletonView(
            semanticLabel: 'Memuat detail akun orang tua...',
            minPlaceholderHeight: 240,
            skeleton: AdminDetailDialogSkeleton(sections: 3),
          ),
        ),
      ),
    ).whenComplete(() => loaderOpen = false);
    try {
      final res = await ref.read(apiClientProvider).get('/admin/parents/$id');
      closeLoader();
      if (!mounted) return;
      final p = res['data'] as Map<String, dynamic>?;
      if (p == null) return;
      final children = (p['child_profiles'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final consents = (p['parental_consents'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final prof = p['parent_profile'] as Map<String, dynamic>?;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Detail Akun Orang Tua: ${p['name']}'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Email: ${p['email']}'),
                  Text('Hubungan: ${prof?['relationship_type'] ?? 'orang_tua'} • Kota: ${prof?['city'] ?? '-'} • HP: ${prof?['phone'] ?? '-'}'),
                  Text('PIN Orang Tua: ${prof?['has_pin'] == true ? 'Aktif' : 'Belum diatur'}'),
                  const Divider(height: 22),
                  Text('Profil Anak Terhubung (${children.length}):', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (children.isEmpty)
                    const Text('Belum ada profil anak.', style: TextStyle(color: MajorFitColors.textMuted))
                  else
                    ...children.map((ch) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: ChildAvatarBadge(avatarCode: ch['avatar_code']?.toString(), size: 34),
                          title: Text('${ch['nickname']} (Kelas ${ch['grade_level']} SD)'),
                          subtitle: Text('${ch['school_name'] ?? '-'} • ${asInt(ch['activity_results_count'])} aktivitas • ${asInt(ch['achievements_count'])} lencana'),
                          trailing: StatusBadge.warning('${asInt(ch['total_stars'])} ⭐'),
                        )),
                  const Divider(height: 22),
                  Text('Catatan Persetujuan Orang Tua (${consents.length}):', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...consents.take(5).map((c) => Text(
                        '• ${c['consent_type']} (v${c['policy_version']}) — ${formatIsoDate(c['accepted_at']?.toString(), withTime: true)}',
                        style: const TextStyle(fontSize: 12.5),
                      )),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ],
        ),
      );
    } catch (e) {
      closeLoader();
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      _openingDetail = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Akun Orang Tua / Wali',
            subtitle: 'Total $_total akun orang tua terdaftar • Pantau profil keluarga, persetujuan orang tua, dan status akses',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari nama atau email orang tua...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () {
                      if (mounted) {
                        _page = 1;
                        _load();
                      }
                    });
                  },
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: _statusFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status Akun'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua Status', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'active', child: Text('Aktif', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'suspended', child: Text('Ditangguhkan', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _statusFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _parents.isNotEmpty, label: 'Memperbarui daftar orang tua...'),
          if (_loading && _parents.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat daftar akun orang tua...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 6, rows: 6, columnFlexes: [3, 3, 2, 2, 2, 1]),
            )
          else if (_error != null && _parents.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_parents.isEmpty)
            const EmptyStateView(icon: Icons.family_restroom_outlined, title: 'Belum Ada Akun Orang Tua', description: 'Tidak ada data yang cocok dengan filter.')
          else ...[
            Container(
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Nama Orang Tua')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Jumlah Anak')),
                    DataColumn(label: Text('Consent')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _parents.map((p) {
                    final active = p['status'] == 'active';
                    return DataRow(cells: [
                      DataCell(Text(p['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(p['email']?.toString() ?? '-')),
                      DataCell(StatusBadge.info('${asInt(p['child_profiles_count'])} anak')),
                      DataCell(StatusBadge.neutral('${asInt(p['parental_consents_count'])} tercatat')),
                      DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.error('Ditangguhkan')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(onPressed: () => _openDetail(asInt(p['id'])), child: const Text('Detail')),
                          TextButton(
                            onPressed: () => _toggleStatus(p),
                            style: TextButton.styleFrom(foregroundColor: active ? MajorFitColors.error : MajorFitColors.success),
                            child: Text(active ? 'Tangguhkan' : 'Aktifkan'),
                          ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text('Halaman $_page dari $_lastPage (Total $_total akun)'),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () {
                                setState(() => _page--);
                                _load();
                              }
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      FilledButton(
                        onPressed: _page < _lastPage
                            ? () {
                                setState(() => _page++);
                                _load();
                              }
                            : null,
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
