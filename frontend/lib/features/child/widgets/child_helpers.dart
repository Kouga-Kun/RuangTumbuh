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

final List<ChildThemePalette> kChildThemes = kChildThemeSpecs
    .map(
      (s) => ChildThemePalette(
        code: s.code,
        label: s.name,
        primary: s.primary,
        deep: s.deep,
        soft: s.soft,
        border: s.cardBorder,
        canvas: s.canvasBase,
      ),
    )
    .toList(growable: false);

ChildAvatarMeta childAvatarMeta(String? code) {
  return kChildAvatars.firstWhere(
    (e) => e.code == code,
    orElse: () => kChildAvatars.first,
  );
}

ChildThemePalette childThemePalette(String? code) {
  final spec = resolveChildThemeSpec(code);
  return ChildThemePalette(
    code: spec.code,
    label: spec.name,
    primary: spec.primary,
    deep: spec.deep,
    soft: spec.soft,
    border: spec.cardBorder,
    canvas: spec.canvasBase,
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
    'ocean' || 'sea' || 'water' => Icons.waves_rounded,
    'pet' || 'animal' || 'vet' => Icons.pets_rounded,
    'farm' || 'plant' => Icons.agriculture_rounded,
    'art' || 'palette' || 'painter' => Icons.palette_rounded,
    'camera' || 'photo' => Icons.photo_camera_rounded,
    'film' || 'video' || 'movie' => Icons.movie_creation_rounded,
    'logic' || 'puzzle' || 'brain' => Icons.extension_rounded,
    'story' || 'book' || 'reader' => Icons.menu_book_rounded,
    'language' || 'translate' => Icons.translate_rounded,
    'museum' || 'history' || 'culture' => Icons.museum_rounded,
    'social' || 'people' || 'heart' => Icons.favorite_rounded,
    'maker' || 'build' || 'builder' => Icons.construction_rounded,
    'science' || 'scientist' => Icons.science_rounded,
    'doctor' || 'health' || 'medical' => Icons.medical_services_rounded,
    'tech' || 'computer' => Icons.devices_rounded,
    'code' || 'program' => Icons.code_rounded,
    'robot' => Icons.smart_toy_rounded,
    'space' || 'astronaut' || 'rocket' => Icons.rocket_launch_rounded,
    'plane' || 'flight' || 'drone' => Icons.flight_rounded,
    'train' => Icons.train_rounded,
    'ship' || 'boat' => Icons.directions_boat_rounded,
    'cooking' || 'food' || 'chef' => Icons.restaurant_rounded,
    'safety' || 'shield' || 'police' => Icons.shield_rounded,
    'fire' => Icons.local_fire_department_rounded,
    'business' || 'store' => Icons.storefront_rounded,
    'music' => Icons.music_note_rounded,
    'sport' => Icons.sports_soccer_rounded,
    'trophy' || 'medal' || 'badge' => Icons.emoji_events_rounded,
    'star' => Icons.star_rounded,
    'compass' || 'explorer' => Icons.explore_rounded,
    'teacher' || 'school' => Icons.school_rounded,
    _ => Icons.auto_awesome_rounded,
  };
}

(Color bg, Color fg) careerCategoryColors(String? category) {
  return switch (category) {
    'Kesehatan dan Kedokteran' => (const Color(0xFFFFE4E6), const Color(0xFFE11D48)),
    'Sains dan Penelitian' => (const Color(0xFFE0F2FE), const Color(0xFF0284C7)),
    'Teknologi dan Digital' => (const Color(0xFFE0E7FF), const Color(0xFF4338CA)),
    'Seni dan Kreativitas' => (const Color(0xFFF3E8FF), const Color(0xFF9333EA)),
    'Pendidikan dan Pengetahuan' => (const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
    'Alam dan Lingkungan' => (const Color(0xFFD1FAE5), const Color(0xFF059669)),
    'Olahraga' => (const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
    'Transportasi dan Rekayasa' => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
    'Kuliner dan Makanan' => (const Color(0xFFFFEDD5), const Color(0xFFEA580C)),
    'Pertanian dan Peternakan' => (const Color(0xFFECFCCB), const Color(0xFF4D7C0F)),
    'Sosial dan Kemanusiaan' => (const Color(0xFFFCE7F3), const Color(0xFFBE185D)),
    'Keamanan dan Pelayanan Publik' => (const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
    'Bisnis dan Kewirausahaan' => (const Color(0xFFF1F5F9), const Color(0xFF334155)),
    'Budaya dan Bahasa' => (const Color(0xFFCCFBF1), const Color(0xFF0F766E)),
    _ => (const Color(0xFFFFEDD5), const Color(0xFFEA580C)),
  };
}

class CareerIllustrationBadge extends StatelessWidget {
  final String? illustrationKey;
  final String? category;
  final String? imageUrl;
  final double size;

  const CareerIllustrationBadge({
    super.key,
    required this.illustrationKey,
    this.category,
    this.imageUrl,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = careerCategoryColors(category);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Icon(illustrationIcon(illustrationKey), color: fg, size: size * 0.56),
    );

    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.network(
          imageUrl!.trim(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }
    return fallback;
  }
}

Color parseHexColor(String? hex, {Color fallback = const Color(0xFF2563EB)}) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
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
