import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class AdminCareersPage extends ConsumerStatefulWidget {
  const AdminCareersPage({super.key});

  @override
  ConsumerState<AdminCareersPage> createState() => _AdminCareersPageState();
}

class _AdminCareersPageState extends ConsumerState<AdminCareersPage> {
  static const List<String> _fallbackCategories = [
    'Kesehatan dan Kedokteran',
    'Sains dan Penelitian',
    'Teknologi dan Digital',
    'Seni dan Kreativitas',
    'Pendidikan dan Pengetahuan',
    'Alam dan Lingkungan',
    'Olahraga',
    'Transportasi dan Rekayasa',
    'Kuliner dan Makanan',
    'Pertanian dan Peternakan',
    'Sosial dan Kemanusiaan',
    'Keamanan dan Pelayanan Publik',
    'Bisnis dan Kewirausahaan',
    'Budaya dan Bahasa',
  ];

  static const List<String> _fallbackIcons = [
    'doctor', 'science', 'space', 'tech', 'code', 'robot', 'art', 'music',
    'camera', 'film', 'teacher', 'book', 'nature', 'ocean', 'pet', 'sport',
    'plane', 'train', 'ship', 'build', 'cooking', 'farm', 'social', 'safety',
    'fire', 'business', 'museum', 'language', 'star', 'compass', 'logic',
  ];

  List<Map<String, dynamic>> _careers = [];
  Map<String, dynamic> _stats = {};
  List<String> _categories = _fallbackCategories;
  List<String> _iconKeys = _fallbackIcons;
  List<Map<String, dynamic>> _interestCats = [];
  List<Map<String, dynamic>> _domains = [];

  String _search = '';
  String? _categoryFilter;
  int? _domainFilter;
  String _statusFilter = 'all'; // all | active | inactive | archived
  String _sort = 'alphabetical';
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/admin/careers', queryParameters: {
        'page': _page,
        'per_page': 20,
        'status': _statusFilter,
        'sort': _sort,
        if (_search.isNotEmpty) 'search': _search,
        'category': ?_categoryFilter,
        'domain_id': ?_domainFilter,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      final stats = res['stats'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _stats = stats;
        final cats = (filters['categories'] as List?)?.map((e) => e.toString()).toList();
        if (cats != null && cats.isNotEmpty) _categories = cats;
        final icons = (filters['illustration_keys'] as List?)?.map((e) => e.toString()).toList();
        if (icons != null && icons.isNotEmpty) _iconKeys = icons;
        final ic = (filters['interest_categories'] as List?)?.whereType<Map<String, dynamic>>().toList();
        if (ic != null) _interestCats = ic;
        final dm = (filters['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList();
        if (dm != null) _domains = dm;
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _careers.length);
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

  void _openDetailDialog(Map<String, dynamic> c) {
    final title = c['kid_friendly_title']?.toString().isNotEmpty == true
        ? c['kid_friendly_title'].toString()
        : (c['title']?.toString() ?? '-');
    final category = c['category']?.toString() ?? '';
    final domains = (c['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final tools = (c['tools_used'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final subjects = (c['related_subjects'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final acts = (c['exploration_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final daily = (c['kid_daily_activities'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final facts = (c['kid_fun_facts'] as List?)?.map((e) => e.toString()).toList() ?? [];

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            CareerIllustrationBadge(
              illustrationKey: c['illustration_key']?.toString(),
              category: category,
              imageUrl: c['image_url']?.toString(),
              size: 46,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${c['title']} • slug: ${c['slug']}', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge.info(category),
                    c['is_active'] == true ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif'),
                    c['is_kid_visible'] == true ? StatusBadge.success('Tampil Anak') : StatusBadge.warning('Tersembunyi'),
                    StatusBadge.neutral('${asInt(c['favorites_count'])} favorit'),
                    StatusBadge.neutral('${asInt(c['explorations_count'])} anak melihat'),
                  ],
                ),
                const SizedBox(height: 12),
                if (c['short_description'] != null) ...[
                  const Text('Deskripsi Singkat:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  Text(c['short_description'].toString()),
                  const SizedBox(height: 8),
                ],
                const Text('Deskripsi Lengkap:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                Text(c['description']?.toString() ?? '-'),
                if (c['purpose'] != null) ...[
                  const SizedBox(height: 8),
                  Text('Tujuan: ${c['purpose']}'),
                ],
                if (c['who_they_help'] != null) Text('Membantu: ${c['who_they_help']}'),
                if (c['workplace'] != null) Text('Tempat Kerja: ${c['workplace']}'),
                if (tools.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Alat & Perlengkapan:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: tools.map((t) => StatusBadge.neutral(t)).toList()),
                ],
                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Pelajaran Terkait:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: subjects.map((s) => StatusBadge.info(s)).toList()),
                ],
                if (domains.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Pemetaan 11 Bidang Minat:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: domains.map((d) {
                      final col = parseHexColor(d['color_hex']?.toString());
                      return StatusBadge(label: '${d['code']} • ${d['short_name']} (w=${d['relevance_weight']})', color: col);
                    }).toList(),
                  ),
                ],
                if (daily.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Kegiatan Sehari-hari:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ...daily.map((d) => Text('• $d', style: const TextStyle(fontSize: 12.5))),
                ],
                if (acts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Aktivitas Eksplorasi Anak ("Ayo Coba"):', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ...acts.map((a) => Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MajorFitColors.amberSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: MajorFitColors.amberBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                            Text(a['description']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                            if (a['requires_adult_supervision'] == true)
                              Text('⚠️ Pengawasan dewasa: ${a['safety_note'] ?? 'Ya'}', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.error)),
                          ],
                        ),
                      )),
                ],
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Fakta Seru:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ...facts.map((f) => Text('✨ $f', style: const TextStyle(fontSize: 12.5))),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openForm(existing: c);
            },
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profesi'),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final slugCtrl = TextEditingController(text: existing?['slug']?.toString() ?? '');
    final kidTitleCtrl = TextEditingController(text: existing?['kid_friendly_title']?.toString() ?? '');
    final shortDescCtrl = TextEditingController(text: existing?['short_description']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final kidDescCtrl = TextEditingController(text: existing?['kid_friendly_description']?.toString() ?? '');
    final purposeCtrl = TextEditingController(text: existing?['purpose']?.toString() ?? '');
    final helpCtrl = TextEditingController(text: existing?['who_they_help']?.toString() ?? '');
    final workplaceCtrl = TextEditingController(text: existing?['workplace']?.toString() ?? '');
    final envsCtrl = TextEditingController(text: ((existing?['work_environment_examples'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final toolsCtrl = TextEditingController(text: ((existing?['tools_used'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final kidDailyCtrl = TextEditingController(text: ((existing?['kid_daily_activities'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final kidFactsCtrl = TextEditingController(text: ((existing?['kid_fun_facts'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final skillsCtrl = TextEditingController(text: ((existing?['required_skills'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final softCtrl = TextEditingController(text: ((existing?['soft_skills'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final subjCtrl = TextEditingController(text: ((existing?['related_subjects'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final imageUrlCtrl = TextEditingController(text: existing?['image_url']?.toString() ?? '');

    final existingActs = ((existing?['exploration_activities'] as List?) ?? []).whereType<Map<String, dynamic>>().toList();
    final act1 = existingActs.isNotEmpty ? existingActs.first : null;
    final actTitleCtrl = TextEditingController(text: act1?['title']?.toString() ?? '');
    final actDescCtrl = TextEditingController(text: act1?['description']?.toString() ?? '');
    final actMatCtrl = TextEditingController(text: ((act1?['materials'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final actSafetyCtrl = TextEditingController(text: act1?['safety_note']?.toString() ?? '');
    bool actNeedsAdult = act1?['requires_adult_supervision'] == true;

    String selectedCategory = _categories.contains(existing?['category']?.toString())
        ? existing!['category'].toString()
        : _categories.first;
    final selectedSecCats = <String>{
      ...((existing?['secondary_categories'] as List?) ?? []).map((e) => e.toString()),
    };
    String selectedIcon = _iconKeys.contains(existing?['illustration_key']?.toString())
        ? existing!['illustration_key'].toString()
        : 'star';
    bool isActive = existing == null ? true : existing['is_active'] != false;
    bool isKidVisible = existing == null ? true : existing['is_kid_visible'] != false;

    final selectedInterestIds = <int>{
      ...((existing?['interest_categories'] as List?) ?? []).whereType<Map<String, dynamic>>().map((c) => asInt(c['id'])),
    };
    final selectedDomainWeights = <int, int>{
      for (final d in ((existing?['interest_domains'] as List?) ?? []).whereType<Map<String, dynamic>>())
        asInt(d['id']): asInt(d['relevance_weight'], 2).clamp(1, 3),
    };

    String? formError;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Profesi Baru' : 'Edit Profesi: ${existing['title']}'),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (formError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: MajorFitColors.errorSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: MajorFitColors.error),
                      ),
                      child: Text(formError!, style: const TextStyle(color: MajorFitColors.error, fontSize: 12.5)),
                    ),
                  ],
                  const Text('1. Informasi Dasar & Identitas', style: TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.navy)),
                  const SizedBox(height: 8),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nama Profesi Resmi *')),
                  const SizedBox(height: 10),
                  TextField(controller: kidTitleCtrl, decoration: const InputDecoration(labelText: 'Nama Ramah Anak SD')),
                  const SizedBox(height: 10),
                  TextField(controller: slugCtrl, decoration: const InputDecoration(labelText: 'Slug Unik (opsional, otomatis dari nama)')),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori Utama *'),
                    items: _categories.map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat, maxLines: 1, overflow: TextOverflow.ellipsis),
                        )).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() {
                          selectedCategory = v;
                          selectedSecCats.remove(v);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text('Kategori Tambahan (opsional):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: _categories.where((c) => c != selectedCategory).map((c) => FilterChip(
                          label: Text(c, style: const TextStyle(fontSize: 11)),
                          selected: selectedSecCats.contains(c),
                          onSelected: (v) => setModalState(() {
                            if (v && selectedSecCats.length < 4) {
                              selectedSecCats.add(c);
                            } else {
                              selectedSecCats.remove(c);
                            }
                          }),
                        )).toList(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      SizedBox(
                        width: 220,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Status Aktif', style: TextStyle(fontSize: 13)),
                          value: isActive,
                          onChanged: (v) => setModalState(() => isActive = v),
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Tampil di Child Mode', style: TextStyle(fontSize: 13)),
                          value: isKidVisible,
                          onChanged: (v) => setModalState(() => isKidVisible = v),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  const Text('2. Visual / Ilustrasi & Gambar', style: TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.navy)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CareerIllustrationBadge(
                        illustrationKey: selectedIcon,
                        category: selectedCategory,
                        imageUrl: imageUrlCtrl.text.trim(),
                        size: 48,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedIcon,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Ikon Ilustrasi (Fallback)'),
                          items: _iconKeys.map((k) => DropdownMenuItem(
                                value: k,
                                child: Row(
                                  children: [
                                    Icon(illustrationIcon(k), size: 18),
                                    const SizedBox(width: 8),
                                    Flexible(child: Text(k, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                              )).toList(),
                          onChanged: (v) => setModalState(() => selectedIcon = v ?? 'star'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrlCtrl,
                    decoration: const InputDecoration(labelText: 'URL Gambar Legal (opsional — fallback ke ilustrasi)'),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const Divider(height: 22),
                  const Text('3. Konten Edukatif & Lingkungan Kerja', style: TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.navy)),
                  const SizedBox(height: 8),
                  TextField(controller: shortDescCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Singkat Ramah Anak (1 kalimat)')),
                  const SizedBox(height: 10),
                  TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Lengkap *')),
                  const SizedBox(height: 10),
                  TextField(controller: kidDescCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Penjelasan Ceria Anak SD')),
                  const SizedBox(height: 10),
                  TextField(controller: purposeCtrl, decoration: const InputDecoration(labelText: 'Tujuan Pekerjaan')),
                  const SizedBox(height: 10),
                  TextField(controller: helpCtrl, decoration: const InputDecoration(labelText: 'Siapa yang Terbantu?')),
                  const SizedBox(height: 10),
                  TextField(controller: workplaceCtrl, decoration: const InputDecoration(labelText: 'Tempat Kerja Utama')),
                  const SizedBox(height: 10),
                  TextField(controller: envsCtrl, decoration: const InputDecoration(labelText: 'Contoh Lingkungan Kerja (pisahkan titik koma ;)')),
                  const SizedBox(height: 10),
                  TextField(controller: toolsCtrl, decoration: const InputDecoration(labelText: 'Alat & Perlengkapan (pisahkan koma ,)')),
                  const SizedBox(height: 10),
                  TextField(controller: kidDailyCtrl, decoration: const InputDecoration(labelText: 'Kegiatan Sehari-hari (pisahkan titik koma ;)')),
                  const SizedBox(height: 10),
                  TextField(controller: skillsCtrl, decoration: const InputDecoration(labelText: 'Keterampilan Teknis (pisahkan koma ,)')),
                  const SizedBox(height: 10),
                  TextField(controller: softCtrl, decoration: const InputDecoration(labelText: 'Sikap / Soft Skills (pisahkan koma ,)')),
                  const SizedBox(height: 10),
                  TextField(controller: subjCtrl, decoration: const InputDecoration(labelText: 'Pelajaran SD Terkait (pisahkan koma ,)')),
                  const SizedBox(height: 10),
                  TextField(controller: kidFactsCtrl, decoration: const InputDecoration(labelText: 'Fakta Seru Anak (pisahkan titik koma ;)')),
                  const Divider(height: 22),
                  const Text('4. Aktivitas Eksplorasi Anak ("Ayo Coba Mengenal Profesi Ini!")', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFB45309))),
                  const SizedBox(height: 8),
                  TextField(controller: actTitleCtrl, decoration: const InputDecoration(labelText: 'Judul Aktivitas Eksplorasi Utama')),
                  const SizedBox(height: 8),
                  TextField(controller: actDescCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Langkah / Deskripsi Aktivitas')),
                  const SizedBox(height: 8),
                  TextField(controller: actMatCtrl, decoration: const InputDecoration(labelText: 'Alat & Bahan (pisahkan koma ,)')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Memerlukan pengawasan orang dewasa', style: TextStyle(fontSize: 13)),
                    value: actNeedsAdult,
                    onChanged: (v) => setModalState(() => actNeedsAdult = v),
                  ),
                  if (actNeedsAdult)
                    TextField(controller: actSafetyCtrl, decoration: const InputDecoration(labelText: 'Catatan Keselamatan / Peringatan')),
                  const Divider(height: 22),
                  const Text('5. Pemetaan 11 Bidang Eksplorasi Minat RuangTumbuh', style: TextStyle(fontWeight: FontWeight.w800, color: MajorFitColors.blue)),
                  const SizedBox(height: 4),
                  const Text('Pilih hanya 2–3 bidang yang benar-benar relevan (klik ulang untuk melepas):', style: TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _domains.map((d) {
                      final id = asInt(d['id']);
                      final selected = selectedDomainWeights.containsKey(id);
                      final weight = selectedDomainWeights[id] ?? 2;
                      return FilterChip(
                        label: Text(
                          selected ? '${d['code']} • ${d['short_name']} (w=$weight)' : '${d['code']} • ${d['short_name']}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: selected,
                        onSelected: (v) => setModalState(() {
                          if (v) {
                            selectedDomainWeights[id] = 2;
                          } else {
                            selectedDomainWeights.remove(id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  if (selectedDomainWeights.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...selectedDomainWeights.entries.map((entry) {
                      final dom = _domains.where((d) => asInt(d['id']) == entry.key).firstOrNull;
                      return Row(
                        children: [
                          Expanded(child: Text('${dom?['code'] ?? entry.key} — ${dom?['short_name'] ?? ''}', style: const TextStyle(fontSize: 12))),
                          SegmentedButton<int>(
                            segments: const [
                              ButtonSegment(value: 1, label: Text('1', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: 2, label: Text('2', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: 3, label: Text('3', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {entry.value},
                            onSelectionChanged: (s) => setModalState(() => selectedDomainWeights[entry.key] = s.first),
                          ),
                        ],
                      );
                    }),
                  ],
                  if (_interestCats.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('Kategori Minat SD (6 Grup):', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: _interestCats.map((c) {
                        final id = asInt(c['id']);
                        return FilterChip(
                          label: Text(c['name']?.toString() ?? '', style: const TextStyle(fontSize: 11.5)),
                          selected: selectedInterestIds.contains(id),
                          onSelected: (v) => setModalState(() => v ? selectedInterestIds.add(id) : selectedInterestIds.remove(id)),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().length < 2 || descCtrl.text.trim().length < 10) {
                  setModalState(() => formError = 'Nama profesi (min. 2 huruf) dan deskripsi lengkap (min. 10 huruf) wajib diisi.');
                  return;
                }
                try {
                  final api = ref.read(apiClientProvider);
                  List<String> splitSemi(String s) =>
                      s.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                  List<String> splitComma(String s) =>
                      s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

                  final List<Map<String, dynamic>> actsPayload = [
                    if (actTitleCtrl.text.trim().isNotEmpty && actDescCtrl.text.trim().isNotEmpty)
                      {
                        'key': act1?['key']?.toString() ?? 'act_1',
                        'title': actTitleCtrl.text.trim(),
                        'description': actDescCtrl.text.trim(),
                        'materials': splitComma(actMatCtrl.text),
                        'requires_adult_supervision': actNeedsAdult,
                        'safety_note': actNeedsAdult && actSafetyCtrl.text.trim().isNotEmpty ? actSafetyCtrl.text.trim() : null,
                        'grade_bands': ['1-2', '3-4', '5-6'],
                      },
                    ...existingActs.skip(1),
                  ];

                  final payload = <String, dynamic>{
                    'title': titleCtrl.text.trim(),
                    if (slugCtrl.text.trim().isNotEmpty) 'slug': slugCtrl.text.trim(),
                    'kid_friendly_title': kidTitleCtrl.text.trim().isEmpty ? null : kidTitleCtrl.text.trim(),
                    'category': selectedCategory,
                    'secondary_categories': selectedSecCats.toList(),
                    'short_description': shortDescCtrl.text.trim().isEmpty ? null : shortDescCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'kid_friendly_description': kidDescCtrl.text.trim().isEmpty ? null : kidDescCtrl.text.trim(),
                    'purpose': purposeCtrl.text.trim().isEmpty ? null : purposeCtrl.text.trim(),
                    'who_they_help': helpCtrl.text.trim().isEmpty ? null : helpCtrl.text.trim(),
                    'workplace': workplaceCtrl.text.trim().isEmpty ? null : workplaceCtrl.text.trim(),
                    'work_environment_examples': splitSemi(envsCtrl.text),
                    'tools_used': splitComma(toolsCtrl.text),
                    'kid_daily_activities': splitSemi(kidDailyCtrl.text),
                    'kid_fun_facts': splitSemi(kidFactsCtrl.text),
                    'required_skills': splitComma(skillsCtrl.text),
                    'soft_skills': splitComma(softCtrl.text),
                    'related_subjects': splitComma(subjCtrl.text),
                    'illustration_key': selectedIcon,
                    'image_url': imageUrlCtrl.text.trim().isEmpty ? null : imageUrlCtrl.text.trim(),
                    'is_active': isActive,
                    'is_kid_visible': isKidVisible,
                    'exploration_activities': actsPayload,
                    'interest_category_ids': selectedInterestIds.toList(),
                    'domain_mappings': selectedDomainWeights.entries
                        .map((e) => {'domain_id': e.key, 'relevance_weight': e.value})
                        .toList(),
                  };
                  if (existing == null) {
                    await api.post('/admin/careers', data: payload);
                  } else {
                    await api.put('/admin/careers/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  setModalState(() => formError = e.toString());
                }
              },
              child: const Text('Simpan Profesi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Data profesi berhasil disimpan & dicatat di Audit Log.');
      _load();
    }
  }

  Future<void> _toggleStatus(Map<String, dynamic> c, {bool? isActive, bool? isKidVisible, bool restore = false}) async {
    try {
      await ref.read(apiClientProvider).patch('/admin/careers/${c['id']}/status', data: {
        'is_active': ?isActive,
        'is_kid_visible': ?isKidVisible,
        if (restore) 'restore': true,
      });
      if (mounted) showAppSnack(context, 'Status profesi diperbarui (favorit anak tetap aman).');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(Map<String, dynamic> c) async {
    final favs = asInt(c['favorites_count']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Arsipkan Profesi?'),
        content: Text(
          favs > 0
              ? 'Profesi "${c['title']}" disimpan sebagai favorit oleh $favs anak. Mengarsipkan akan menyembunyikannya dari katalog tanpa menghapus riwayat favorit anak.'
              : 'Profesi "${c['title']}" akan dinonaktifkan dan dipindahkan ke arsip (dapat dipulihkan kapan saja).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MajorFitColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final res = await ref.read(apiClientProvider).delete('/admin/careers/${c['id']}');
      if (mounted) showAppSnack(context, res['message']?.toString() ?? 'Profesi diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statTotal = asInt(_stats['total'], _total);
    final statActive = asInt(_stats['active']);
    final statInactive = asInt(_stats['inactive']);
    final statVisible = asInt(_stats['kid_visible']);
    final statMapped = asInt(_stats['mapped_11_domains']);
    final statArchived = asInt(_stats['archived']);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Katalog Profesi & Cita-Cita SD',
            subtitle: 'Kelola 200+ profesi ramah anak kelas 1–6, pemetaan 11 bidang minat, aktivitas eksplorasi, dan visibilitas tanpa ubah kode',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Profesi'),
            ),
          ),
          const SizedBox(height: 16),

          // Summary KPI cards
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 1000 ? 5 : (c.maxWidth >= 640 ? 3 : 2);
              final w = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Total Katalog',
                      value: '$statTotal',
                      helper: '$statArchived diarsipkan',
                      icon: Icons.work_history_outlined,
                      iconColor: MajorFitColors.navy,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Profesi Aktif',
                      value: '$statActive',
                      helper: 'Siap digunakan',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: MajorFitColors.success,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Tidak Aktif',
                      value: '$statInactive',
                      helper: 'Nonaktif sementara',
                      icon: Icons.pause_circle_outline_rounded,
                      iconColor: MajorFitColors.warning,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Tampil untuk Anak',
                      value: '$statVisible',
                      helper: 'Child Mode kelas 1–6',
                      icon: Icons.child_care_outlined,
                      iconColor: MajorFitColors.blue,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: MetricCard(
                      label: 'Terpetakan 11 Bidang',
                      value: '$statMapped/$statTotal',
                      helper: '${asInt(_stats['unmapped_11_domains'])} belum dipetakan',
                      icon: Icons.explore_outlined,
                      iconColor: MajorFitColors.violet,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Filters
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama profesi / slug...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 280), () {
                      if (mounted) {
                        _page = 1;
                        _load();
                      }
                    });
                  },
                ),
              ),
              SizedBox(
                width: 230,
                child: DropdownButtonFormField<String?>(
                  initialValue: _categoryFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Profesi',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Kategori', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ..._categories.map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat, maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _categoryFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<int?>(
                  initialValue: _domainFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: '11 Bidang Minat',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Bidang', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ..._domains.map((d) => DropdownMenuItem(
                          value: asInt(d['id']),
                          child: Text('${d['code']} • ${d['short_name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _domainFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 155,
                child: DropdownButtonFormField<String>(
                  initialValue: _statusFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('Semua Aktif/Non', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'active', child: Text('Aktif', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'inactive', child: Text('Tidak Aktif', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'archived', child: Text('Arsip', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _statusFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 165,
                child: DropdownButtonFormField<String>(
                  initialValue: _sort,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Urutkan',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'alphabetical', child: Text('Nama A–Z', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'category', child: Text('Kategori', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'favorites', child: Text('Terfavorit', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'newest', child: Text('Terbaru', maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _sort = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InlineRefreshBar(isRefreshing: _loading && _careers.isNotEmpty, label: 'Memperbarui katalog profesi...'),
          if (_loading && _careers.isEmpty)
            const DelayedSkeletonView(
              tone: SkeletonTone.neutral,
              semanticLabel: 'Memuat katalog profesi...',
              minPlaceholderHeight: 380,
              skeleton: SkeletonTable(columns: 7, rows: 7, columnFlexes: [3, 2, 2, 1, 1, 2, 1]),
            )
          else if (_error != null && _careers.isEmpty)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_careers.isEmpty)
            const EmptyStateView(
              icon: Icons.work_off_outlined,
              title: 'Tidak Ada Profesi Cocok',
              description: 'Ubah kata kunci pencarian atau reset filter untuk melihat katalog profesi.',
            )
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
                    DataColumn(label: Text('Profesi / Nama SD')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Bidang Minat (11)')),
                    DataColumn(label: Text('Aktivitas')),
                    DataColumn(label: Text('Favorit')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _careers.map((c) {
                    final kidTitle = c['kid_friendly_title']?.toString();
                    final active = c['is_active'] == true;
                    final kidVisible = c['is_kid_visible'] == true;
                    final archived = c['is_archived'] == true;
                    final domains = (c['interest_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                    final actCount = ((c['exploration_activities'] as List?) ?? []).length;

                    return DataRow(cells: [
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CareerIllustrationBadge(
                            illustrationKey: c['illustration_key']?.toString(),
                            category: c['category']?.toString(),
                            imageUrl: c['image_url']?.toString(),
                            size: 34,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                kidTitle?.isNotEmpty == true ? kidTitle! : (c['title']?.toString() ?? '-'),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              if (kidTitle?.isNotEmpty == true && kidTitle != c['title'])
                                Text(c['title']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                            ],
                          ),
                        ],
                      )),
                      DataCell(StatusBadge.info(c['category']?.toString() ?? '')),
                      DataCell(
                        domains.isEmpty
                            ? StatusBadge.warning('Belum dipetakan')
                            : Wrap(
                                spacing: 4,
                                children: domains.map((d) => StatusBadge(
                                      label: d['code']?.toString() ?? '',
                                      color: parseHexColor(d['color_hex']?.toString()),
                                    )).toList(),
                              ),
                      ),
                      DataCell(Text('$actCount ide', style: const TextStyle(fontSize: 12.5))),
                      DataCell(Text('${asInt(c['favorites_count'])}', style: const TextStyle(fontWeight: FontWeight.w600))),
                      DataCell(archived
                          ? StatusBadge.error('Arsip')
                          : (active && kidVisible
                              ? StatusBadge.success('Aktif • Anak')
                              : (active
                                  ? StatusBadge.warning('Aktif • Sembunyi')
                                  : StatusBadge.neutral('Nonaktif')))),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Lihat Detail',
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            onPressed: () => _openDetailDialog(c),
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _openForm(existing: c),
                          ),
                          if (archived)
                            IconButton(
                              tooltip: 'Pulihkan & Aktifkan',
                              icon: const Icon(Icons.restore_rounded, size: 18, color: MajorFitColors.success),
                              onPressed: () => _toggleStatus(c, isActive: true, isKidVisible: true, restore: true),
                            )
                          else ...[
                            IconButton(
                              tooltip: active ? 'Nonaktifkan' : 'Aktifkan',
                              icon: Icon(
                                active ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                                size: 18,
                                color: active ? MajorFitColors.warning : MajorFitColors.success,
                              ),
                              onPressed: () => _toggleStatus(c, isActive: !active),
                            ),
                            IconButton(
                              tooltip: 'Arsipkan',
                              icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error),
                              onPressed: () => _archive(c),
                            ),
                          ],
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Halaman $_page dari $_lastPage (Total $_total Profesi)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
              ),
            ],
          ],
        ],
      ),
    );
  }
}
