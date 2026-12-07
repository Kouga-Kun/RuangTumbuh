import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';

class AdminAuditLogsPage extends ConsumerStatefulWidget {
  const AdminAuditLogsPage({super.key});

  @override
  ConsumerState<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends ConsumerState<AdminAuditLogsPage> {
  List<Map<String, dynamic>> _logs = [];
  List<String> _actions = [];
  String _search = '';
  String? _selectedAction;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  int _loadSeq = 0;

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
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/audit-logs', queryParameters: {
        'page': _page,
        'per_page': 20,
        if (_search.isNotEmpty) 'search': _search,
        if (_selectedAction != null) 'action': _selectedAction,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _logs = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _actions = (filters['actions'] as List?)?.map((e) => e.toString()).toList() ?? [];
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _logs.length);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _inspectDiff(Map<String, dynamic> log) {
    const encoder = JsonEncoder.withIndent('  ');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Detail Audit Log #${log['id']} — ${log['action']}'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Pelaku: ${log['actor_name']}'),
                Text('Entitas: ${log['entity_type'] ?? '-'} #${log['entity_id'] ?? '-'}'),
                Text('Waktu: ${formatIsoDate(log['created_at']?.toString(), withTime: true)}'),
                Text('IP: ${log['ip_address'] ?? '-'}'),
                const Divider(height: 20),
                Text(log['description']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                if (log['old_values'] != null) ...[
                  const SizedBox(height: 14),
                  const Text('Nilai Sebelumnya:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: MajorFitColors.errorSoft, borderRadius: BorderRadius.circular(8)),
                    child: SelectableText(encoder.convert(log['old_values']), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  ),
                ],
                if (log['new_values'] != null) ...[
                  const SizedBox(height: 14),
                  const Text('Nilai Baru:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: MajorFitColors.successSoft, borderRadius: BorderRadius.circular(8)),
                    child: SelectableText(encoder.convert(log['new_values']), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Audit Log Administrasi',
            subtitle: 'Total $_total rekaman aktivitas penting admin untuk akuntabilitas dan keamanan sistem',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari pelaku, aksi, atau deskripsi...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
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
                width: 250,
                child: DropdownButtonFormField<String?>(
                  initialValue: _selectedAction,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jenis Aksi'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Aksi', overflow: TextOverflow.ellipsis)),
                    ..._actions.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _selectedAction = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _logs.isNotEmpty, label: 'Memperbarui audit log...'),
          if (_loading && _logs.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat audit log...',
              minPlaceholderHeight: 340,
              skeleton: SkeletonTable(columns: 5, rows: 7, columnFlexes: [2, 2, 2, 3, 1]),
            )
          else if (_error != null && _logs.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_logs.isEmpty)
            const EmptyStateView(icon: Icons.receipt_long_outlined, title: 'Belum Ada Audit Log', description: 'Aktivitas administrasi akan otomatis tercatat di sini.')
          else
            Container(
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Waktu')),
                        DataColumn(label: Text('Pelaku')),
                        DataColumn(label: Text('Aksi')),
                        DataColumn(label: Text('Deskripsi')),
                        DataColumn(label: Text('Detail')),
                      ],
                      rows: _logs.map((l) {
                        return DataRow(cells: [
                          DataCell(Text(formatIsoDate(l['created_at']?.toString(), withTime: true), style: const TextStyle(fontSize: 12))),
                          DataCell(Text(l['actor_name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(StatusBadge.info(l['action']?.toString() ?? '-')),
                          DataCell(SizedBox(
                            width: 400,
                            child: Text(l['description']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                          )),
                          DataCell(TextButton(onPressed: () => _inspectDiff(l), child: const Text('Inspeksi'))),
                        ]);
                      }).toList(),
                    ),
                  ),
                  if (_lastPage > 1)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('Halaman $_page dari $_lastPage', style: const TextStyle(fontSize: 12.5)),
                          IconButton(
                            onPressed: _page > 1
                                ? () {
                                    setState(() => _page--);
                                    _load();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            onPressed: _page < _lastPage
                                ? () {
                                    setState(() => _page++);
                                    _load();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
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
