import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/majorfit_components.dart';
import '../../../core/widgets/skeleton/skeleton.dart';
import '../../child/widgets/child_helpers.dart';

class ParentChildrenPage extends ConsumerStatefulWidget {
  const ParentChildrenPage({super.key});

  @override
  ConsumerState<ParentChildrenPage> createState() => _ParentChildrenPageState();
}

class _ParentChildrenPageState extends ConsumerState<ParentChildrenPage> {
  List<Map<String, dynamic>> _children = [];
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/parent/children');
      if (!mounted) return;
      setState(() {
        _children = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _openChildForm({Map<String, dynamic>? existing}) async {
    final nickCtrl = TextEditingController(text: existing?['nickname']?.toString() ?? '');
    final fullCtrl = TextEditingController(text: existing?['full_name']?.toString() ?? '');
    final schoolCtrl = TextEditingController(text: existing?['school_name']?.toString() ?? '');
    int grade = asInt(existing?['grade_level'], 3).clamp(1, 6);
    String avatar = existing?['avatar_code']?.toString() ?? 'astronaut';
    String theme = normalizeChildThemeCode(existing?['theme_color']?.toString());
    bool audioEnabled = existing == null ? grade <= 2 : existing['audio_enabled'] != false;
    bool consent = existing != null;
    String? modalError;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Profil Anak Baru (SD Kelas 1–6)' : 'Edit Profil ${existing['nickname']}'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (modalError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: MajorFitColors.errorSoft, borderRadius: BorderRadius.circular(8)),
                      child: Text(modalError!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: nickCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Panggilan Anak *', hintText: 'Contoh: Rafi, Alya, Dafa'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: fullCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap (Opsional)'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: grade,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kelas SD *'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Kelas 1 SD • Mode Audio & Kartu Besar', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 2, child: Text('Kelas 2 SD • Mode Audio & Kartu Besar', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 3, child: Text('Kelas 3 SD • Mode Permainan & Teka-Teki', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 4, child: Text('Kelas 4 SD • Mode Permainan & Teka-Teki', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 5, child: Text('Kelas 5 SD • Mode Eksplorasi Mendalam', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 6, child: Text('Kelas 6 SD • Mode Eksplorasi Mendalam', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      final next = v ?? 3;
                      setModalState(() {
                        grade = next;
                        if (existing == null) audioEnabled = next <= 2;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: schoolCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Sekolah SD (Opsional)', hintText: 'Contoh: SDN Menteng 01'),
                  ),
                  const SizedBox(height: 14),
                  const Text('Pilih Avatar Karakter (ramah privasi, tanpa foto):', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kChildAvatars.map((av) {
                      return ChoiceChip(
                        avatar: Icon(av.icon, size: 16, color: av.color),
                        label: Text(av.label),
                        selected: avatar == av.code,
                        onSelected: (_) => setModalState(() => avatar = av.code),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  ChildThemePickerPanel(
                    selectedThemeCode: theme,
                    childName: nickCtrl.text.trim().isEmpty
                        ? (existing?['nickname']?.toString() ?? 'Anak')
                        : nickCtrl.text.trim(),
                    gradeLevel: grade,
                    onSelected: (code) => setModalState(() => theme = code),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktifkan Narasi Audio (Bahasa Indonesia)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Sangat direkomendasikan untuk siswa Kelas 1–2 SD.', style: TextStyle(fontSize: 12)),
                    value: audioEnabled,
                    onChanged: (v) => setModalState(() => audioEnabled = v),
                  ),
                  if (existing == null) ...[
                    const Divider(height: 20),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: consent,
                      onChanged: (v) => setModalState(() => consent = v ?? false),
                      title: const Text('Persetujuan Orang Tua (Wajib)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: const Text(
                        'Saya menyetujui penyimpanan data aktivitas belajar anak ini secara tertutup di bawah akun keluarga saya.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nickCtrl.text.trim().length < 2) {
                        setModalState(() => modalError = 'Nama panggilan minimal 2 karakter.');
                        return;
                      }
                      if (existing == null && !consent) {
                        setModalState(() => modalError = 'Persetujuan orang tua wajib dicentang.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        modalError = null;
                      });
                      try {
                        final api = ref.read(apiClientProvider);
                        final payload = {
                          'nickname': nickCtrl.text.trim(),
                          'full_name': fullCtrl.text.trim().isEmpty ? null : fullCtrl.text.trim(),
                          'grade_level': grade,
                          'school_name': schoolCtrl.text.trim().isEmpty ? null : schoolCtrl.text.trim(),
                          'avatar_code': avatar,
                          'theme_color': theme,
                          'audio_enabled': audioEnabled,
                          if (existing == null) 'consent_accepted': true,
                        };
                        if (existing == null) {
                          await api.post('/parent/children', data: payload);
                        } else {
                          await api.put('/parent/children/${existing['id']}', data: payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          modalError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Profil Anak'),
            ),
          ],
        ),
      ),
    );

    nickCtrl.dispose();
    fullCtrl.dispose();
    schoolCtrl.dispose();

    if (saved == true) {
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showAppSnack(context, 'Profil anak berhasil disimpan.');
      _load();
    }
  }

  Future<void> _archiveChild(Map<String, dynamic> child) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan Profil ${child['nickname']}?'),
        content: const Text(
          'Profil anak akan disembunyikan dari daftar aktif dan Child Mode. Riwayat data tetap diarsipkan secara aman.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: MajorFitColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Arsipkan'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final archivedId = asInt(child['id']);
      await ref.read(apiClientProvider).delete('/parent/children/$archivedId');
      if (ref.read(selectedChildIdProvider) == archivedId) {
        ref.read(selectedChildIdProvider.notifier).state = null;
        await clearChildModeSessionStorage();
      }
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showAppSnack(context, 'Profil anak berhasil diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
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
            title: 'Manajemen Profil Anak (Multi-Anak)',
            subtitle: 'Satu akun orang tua dapat mengelola hingga 8 profil anak SD kelas 1–6 tanpa akun login terpisah bagi anak',
            action: ElevatedButton.icon(
              onPressed: () => _openChildForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Profil Anak'),
            ),
          ),
          const SizedBox(height: 18),
          if (_loading && !_hasLoaded)
            const DelayedSkeletonView(
              tone: SkeletonTone.parent,
              semanticLabel: 'Memuat daftar profil anak...',
              minPlaceholderHeight: 260,
              skeleton: ParentChildrenGridSkeleton(count: 2),
            )
          else if (_error != null && !_hasLoaded)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_children.isEmpty && !_loading)
            EmptyStateView(
              icon: Icons.child_care_rounded,
              title: 'Belum Ada Profil Anak',
              description: 'Mulai dengan menambahkan profil anak SD (Kelas 1–6) pertama Anda.',
              actionLabel: 'Tambah Profil Anak',
              onAction: () => _openChildForm(),
            )
          else ...[
            InlineRefreshBar(isRefreshing: _loading),
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 980 ? 2 : 1;
                final w = (c.maxWidth - (cols - 1) * 16) / cols;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: _children.map((ch) {
                    final spec = resolveChildThemeSpec(ch['theme_color']?.toString());
                    final id = asInt(ch['id']);
                    return SizedBox(
                      width: w,
                      child: InteractiveHoverCard(
                        borderRadius: MajorFitRadius.lg,
                        backgroundColor: ParentPalette.surface,
                        borderColor: ParentPalette.border,
                        hoverBorderColor: spec.borderStrong,
                        hoverShadowColor: spec.primary,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Distinct world color strip preview
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: spec.isDarkCanvas ? spec.heroGradient : [spec.primary, spec.secondary],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ChildAvatarBadge(avatarCode: ch['avatar_code']?.toString(), size: 58),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ch['nickname']?.toString() ?? 'Anak',
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w800,
                                                color: ParentPalette.textPrimary,
                                              ),
                                            ),
                                            if ((ch['full_name']?.toString() ?? '').isNotEmpty)
                                              Text(
                                                ch['full_name'].toString(),
                                                style: const TextStyle(fontSize: 14, color: ParentPalette.textSecondary),
                                              ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 6,
                                              children: [
                                                StatusBadge(label: 'Kelas ${ch['grade_level']} SD', color: spec.primary),
                                                StatusBadge.neutral(gradeBandLabel(ch['grade_band']?.toString())),
                                                StatusBadge(label: 'Tema: ${spec.name}', color: spec.secondary, icon: spec.icon),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Wrap(
                                    spacing: 14,
                                    runSpacing: 8,
                                    children: [
                                      if ((ch['school_name']?.toString() ?? '').isNotEmpty)
                                        Text(
                                          'Sekolah: ${ch['school_name']}',
                                          style: const TextStyle(fontSize: 14, color: ParentPalette.textSecondary),
                                        ),
                                      Text(
                                        'Audio: ${ch['audio_enabled'] != false ? 'Aktif' : 'Nonaktif'}',
                                        style: const TextStyle(fontSize: 14, color: ParentPalette.textSecondary),
                                      ),
                                      Text(
                                        'Bintang: ${asInt(ch['total_stars'])} ⭐',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: ParentPalette.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 26),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      FilledButton.icon(
                                        onPressed: () {
                                          enterChildModeSession(ref, id);
                                          context.go('/child/$id/dashboard');
                                        },
                                        style: FilledButton.styleFrom(backgroundColor: spec.primary),
                                        icon: const Icon(Icons.rocket_launch_rounded, size: 17),
                                        label: const Text('Buka Child Mode'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () async {
                                          final next = await showChildThemeStudioDialog(
                                            context: context,
                                            ref: ref,
                                            childId: id,
                                            childNickname: ch['nickname']?.toString() ?? 'Anak',
                                            gradeLevel: asInt(ch['grade_level'], 3),
                                            currentThemeCode: ch['theme_color']?.toString(),
                                          );
                                          if (next != null && mounted) _load();
                                        },
                                        icon: const Icon(Icons.palette_outlined, size: 17),
                                        label: const Text('Atur Tema'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          ref.read(selectedChildIdProvider.notifier).state = id;
                                          context.go('/parent/progress');
                                        },
                                        icon: const Icon(Icons.insights_rounded, size: 17),
                                        label: const Text('Perkembangan'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () => _openChildForm(existing: ch),
                                        icon: const Icon(Icons.edit_outlined, size: 17),
                                        label: const Text('Edit'),
                                      ),
                                      TextButton.icon(
                                        onPressed: () => _archiveChild(ch),
                                        style: TextButton.styleFrom(foregroundColor: MajorFitColors.error),
                                        icon: const Icon(Icons.archive_outlined, size: 17),
                                        label: const Text('Arsipkan'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
