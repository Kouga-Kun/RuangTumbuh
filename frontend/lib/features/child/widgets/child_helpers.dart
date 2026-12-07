import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/speech_helper.dart';

class ChildAvatarMeta {
  final String code;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;

  const ChildAvatarMeta({
    required this.code,
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
  });
}

class ChildThemePalette {
  final String code;
  final String label;
  final Color primary;
  final Color deep;
  final Color soft;
  final Color border;
  final Color canvas;

  const ChildThemePalette({
    required this.code,
    required this.label,
    required this.primary,
    required this.deep,
    required this.soft,
    required this.border,
    required this.canvas,
  });
}

const List<ChildAvatarMeta> kChildAvatars = [
  ChildAvatarMeta(
    code: 'astronaut',
    label: 'Astronot',
    icon: Icons.rocket_launch_rounded,
    color: Color(0xFF2563EB),
    bg: Color(0xFFDBEAFE),
  ),
  ChildAvatarMeta(
    code: 'painter',
    label: 'Pelukis',
    icon: Icons.palette_rounded,
    color: Color(0xFF9333EA),
    bg: Color(0xFFF3E8FF),
  ),
  ChildAvatarMeta(
    code: 'explorer',
    label: 'Penjelajah',
    icon: Icons.explore_rounded,
    color: Color(0xFF0D9488),
    bg: Color(0xFFCCFBF1),
  ),
  ChildAvatarMeta(
    code: 'scientist',
    label: 'Ilmuwan',
    icon: Icons.science_rounded,
    color: Color(0xFF0284C7),
    bg: Color(0xFFE0F2FE),
  ),
  ChildAvatarMeta(
    code: 'doctor',
    label: 'Dokter Cilik',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFE11D48),
    bg: Color(0xFFFFE4E6),
  ),
  ChildAvatarMeta(
    code: 'builder',
    label: 'Perakit',
    icon: Icons.handyman_rounded,
    color: Color(0xFFD97706),
    bg: Color(0xFFFEF3C7),
  ),
  ChildAvatarMeta(
    code: 'reader',
    label: 'Pembaca',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF059669),
    bg: Color(0xFFD1FAE5),
  ),
  ChildAvatarMeta(
    code: 'star',
    label: 'Bintang',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFFEA580C),
    bg: Color(0xFFFFEDD5),
  ),
];

const List<ChildThemePalette> kChildThemes = [
  ChildThemePalette(
    code: 'sky',
    label: 'Biru Langit',
    primary: Color(0xFF0284C7),
    deep: Color(0xFF0C4A6E),
    soft: Color(0xFFE0F2FE),
    border: Color(0xFF7DD3FC),
    canvas: Color(0xFFF0F9FF),
  ),
  ChildThemePalette(
    code: 'violet',
    label: 'Ungu Ceria',
    primary: Color(0xFF7C3AED),
    deep: Color(0xFF4C1D95),
    soft: Color(0xFFEDE9FE),
    border: Color(0xFFC4B5FD),
    canvas: Color(0xFFFAF5FF),
  ),
  ChildThemePalette(
    code: 'teal',
    label: 'Tosca Alam',
    primary: Color(0xFF0D9488),
    deep: Color(0xFF134E4A),
    soft: Color(0xFFCCFBF1),
    border: Color(0xFF5EEAD4),
    canvas: Color(0xFFF0FDFA),
  ),
  ChildThemePalette(
    code: 'amber',
    label: 'Kuning Mentari',
    primary: Color(0xFFD97706),
    deep: Color(0xFF78350F),
    soft: Color(0xFFFEF3C7),
    border: Color(0xFFFCD34D),
    canvas: Color(0xFFFFFBEB),
  ),
  ChildThemePalette(
    code: 'rose',
    label: 'Merah Muda',
    primary: Color(0xFFE11D48),
    deep: Color(0xFF881337),
    soft: Color(0xFFFFE4E6),
    border: Color(0xFFFDA4AF),
    canvas: Color(0xFFFFF1F2),
  ),
  ChildThemePalette(
    code: 'emerald',
    label: 'Hijau Segar',
    primary: Color(0xFF059669),
    deep: Color(0xFF064E3B),
    soft: Color(0xFFD1FAE5),
    border: Color(0xFF6EE7B7),
    canvas: Color(0xFFECFDF5),
  ),
];

ChildAvatarMeta childAvatarMeta(String? code) {
  return kChildAvatars.firstWhere(
    (e) => e.code == code,
    orElse: () => kChildAvatars.first,
  );
}

ChildThemePalette childThemePalette(String? code) {
  return kChildThemes.firstWhere(
    (e) => e.code == code,
    orElse: () => kChildThemes.first,
  );
}

String gradeBandLabel(String? band) {
  return switch (band) {
    '1-2' => 'Kelas 1–2 SD (Eksplorasi Awal)',
    '3-4' => 'Kelas 3–4 SD (Teka-Teki & Minat)',
    '5-6' => 'Kelas 5–6 SD (Eksplorasi Mendalam)',
    _ => 'SD Kelas 1–6',
  };
}

String shortGradeBandLabel(String? band) {
  return switch (band) {
    '1-2' => 'Kelas 1–2',
    '3-4' => 'Kelas 3–4',
    '5-6' => 'Kelas 5–6',
    _ => 'Semua Kelas',
  };
}

Color interestCategoryColor(String? code) {
  return switch (code?.toUpperCase()) {
    'NATURE' => const Color(0xFF059669),
    'ART' => const Color(0xFF9333EA),
    'LOGIC' => const Color(0xFF2563EB),
    'STORY' => const Color(0xFFD97706),
    'SOCIAL' => const Color(0xFFE11D48),
    'MAKER' => const Color(0xFF0D9488),
    'LITERACY' => const Color(0xFF0F766E),
    'NUMERACY' => const Color(0xFF2563EB),
    'SPATIAL' => const Color(0xFFD97706),
    'CREATIVITY' => const Color(0xFF9333EA),
    _ => MajorFitColors.blue,
  };
}

IconData illustrationIcon(String? key) {
  return switch (key?.toLowerCase()) {
    'nature' || 'leaf' || 'eco' => Icons.eco_rounded,
    'art' || 'palette' || 'painter' => Icons.palette_rounded,
    'logic' || 'puzzle' || 'brain' => Icons.extension_rounded,
    'story' || 'book' || 'reader' => Icons.menu_book_rounded,
    'social' || 'people' || 'heart' => Icons.favorite_rounded,
    'maker' || 'build' || 'builder' => Icons.construction_rounded,
    'science' || 'scientist' => Icons.science_rounded,
    'doctor' || 'health' || 'medical' => Icons.medical_services_rounded,
    'tech' || 'computer' || 'robot' => Icons.smart_toy_rounded,
    'space' || 'astronaut' || 'rocket' => Icons.rocket_launch_rounded,
    'music' => Icons.music_note_rounded,
    'sport' => Icons.sports_soccer_rounded,
    'trophy' || 'medal' || 'badge' => Icons.emoji_events_rounded,
    'star' => Icons.star_rounded,
    'compass' || 'explorer' => Icons.explore_rounded,
    'teacher' || 'school' => Icons.school_rounded,
    _ => Icons.auto_awesome_rounded,
  };
}

class ChildAvatarBadge extends StatelessWidget {
  final String? avatarCode;
  final double size;

  const ChildAvatarBadge({
    super.key,
    required this.avatarCode,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final meta = childAvatarMeta(avatarCode);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: meta.bg,
        shape: BoxShape.circle,
        border: Border.all(color: meta.color.withValues(alpha: 0.35), width: 2),
      ),
      child: Icon(meta.icon, color: meta.color, size: size * 0.54),
    );
  }
}

class AudioNarrationButton extends StatefulWidget {
  final String text;
  final String label;
  final bool large;
  final Color? color;

  const AudioNarrationButton({
    super.key,
    required this.text,
    this.label = 'Dengarkan',
    this.large = false,
    this.color,
  });

  @override
  State<AudioNarrationButton> createState() => _AudioNarrationButtonState();
}

class _AudioNarrationButtonState extends State<AudioNarrationButton> {
  bool _speaking = false;

  @override
  void dispose() {
    if (_speaking) {
      SpeechHelper.stop();
    }
    super.dispose();
  }

  void _toggle() {
    if (_speaking) {
      SpeechHelper.stop();
      setState(() => _speaking = false);
    } else {
      SpeechHelper.speak(widget.text);
      setState(() => _speaking = true);
      Future<void>.delayed(const Duration(seconds: 7), () {
        if (mounted && _speaking) {
          setState(() => _speaking = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.color ?? const Color(0xFF0284C7);
    return FilledButton.tonalIcon(
      onPressed: _toggle,
      style: FilledButton.styleFrom(
        backgroundColor: _speaking ? activeColor : activeColor.withValues(alpha: 0.14),
        foregroundColor: _speaking ? Colors.white : activeColor,
        padding: EdgeInsets.symmetric(
          horizontal: widget.large ? 18 : 12,
          vertical: widget.large ? 12 : 8,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      icon: Icon(
        _speaking ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
        size: widget.large ? 24 : 18,
      ),
      label: Text(
        _speaking ? 'Berhenti' : widget.label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: widget.large ? 15 : 13,
        ),
      ),
    );
  }
}

Future<bool> showParentPinExitDialog(BuildContext context, WidgetRef ref) async {
  final hasPin = ref.read(authProvider).user?.parentProfile?.hasPin ?? false;
  final pinCtrl = TextEditingController();
  String? errorText;
  bool submitting = false;

  final unlocked = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> verify() async {
          if (pinCtrl.text.trim().length < 4) {
            setModalState(() => errorText = hasPin ? 'Masukkan 4–6 digit PIN Orang Tua.' : 'Masukkan kata sandi akun orang tua.');
            return;
          }
          setModalState(() {
            submitting = true;
            errorText = null;
          });
          try {
            await ref.read(apiClientProvider).post('/parent/verify-pin', data: {
              'pin': pinCtrl.text.trim(),
            });
            await exitChildModeSession(ref);
            if (ctx.mounted) Navigator.of(ctx).pop(true);
          } catch (e) {
            setModalState(() {
              submitting = false;
              errorText = e.toString();
            });
          }
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MajorFitColors.blueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.lock_person_rounded, color: MajorFitColors.navy),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Kembali ke Mode Orang Tua',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  hasPin
                      ? 'Masukkan PIN Orang Tua (4–6 digit) untuk keluar dari Child Mode dan membuka Dashboard Orang Tua.'
                      : 'Anda belum mengatur PIN Orang Tua. Masukkan kata sandi akun orang tua Anda untuk keluar dari Child Mode.',
                  style: const TextStyle(fontSize: 13.5, color: MajorFitColors.textSecondary, height: 1.45),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pinCtrl,
                  obscureText: true,
                  autofocus: true,
                  keyboardType: hasPin ? TextInputType.number : TextInputType.text,
                  onSubmitted: (_) => verify(),
                  decoration: InputDecoration(
                    labelText: hasPin ? 'PIN Orang Tua' : 'Kata Sandi Akun Orang Tua',
                    prefixIcon: const Icon(Icons.key_rounded, size: 20),
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: const TextStyle(color: MajorFitColors.error, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              onPressed: submitting ? null : verify,
              icon: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.lock_open_rounded, size: 18),
              label: const Text('Buka Mode Orang Tua'),
            ),
          ],
        );
      },
    ),
  );

  pinCtrl.dispose();
  return unlocked == true;
}
