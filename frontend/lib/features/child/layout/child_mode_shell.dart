import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';
import '../widgets/child_helpers.dart';

class _ChildBackTarget {
  final String route;
  final String label;
  final String pageTitle;
  final IconData icon;

  const _ChildBackTarget({
    required this.route,
    required this.label,
    required this.pageTitle,
    required this.icon,
  });
}

class ChildModeShell extends ConsumerWidget {
  final int childId;
  final String currentLocation;
  final Widget child;

  const ChildModeShell({
    super.key,
    required this.childId,
    required this.currentLocation,
    required this.child,
  });

  ChildProfileModel? _resolveChild(UserModel? user) {
    if (user == null) return null;
    for (final c in user.children) {
      if (c.id == childId) return c;
    }
    return null;
  }

  _ChildBackTarget? _resolveBackTarget() {
    final base = '/child/$childId';
    final loc = currentLocation.endsWith('/') && currentLocation.length > 1
        ? currentLocation.substring(0, currentLocation.length - 1)
        : currentLocation;

    if (loc == '$base/dashboard' || loc == base) {
      return null;
    }
    if (loc == '$base/kenali-diriku/minatku' || loc.startsWith('$base/kenali-diriku/minatku/')) {
      return _ChildBackTarget(
        route: '$base/kenali-diriku',
        label: 'Kembali ke Kenali Diriku',
        pageTitle: 'Kenali Minatku',
        icon: Icons.explore_rounded,
      );
    }
    if (loc == '$base/kenali-diriku/kepribadian' || loc.startsWith('$base/kenali-diriku/kepribadian/')) {
      return _ChildBackTarget(
        route: '$base/kenali-diriku',
        label: 'Kembali ke Kenali Diriku',
        pageTitle: 'Kenali Kepribadianku',
        icon: Icons.psychology_rounded,
      );
    }
    if (loc == '$base/asah-kemampuanku/bank-soal' || loc.startsWith('$base/asah-kemampuanku/bank-soal/')) {
      return _ChildBackTarget(
        route: '$base/asah-kemampuanku',
        label: 'Kembali ke Asah Kemampuanku',
        pageTitle: 'Bank Soal Latihan',
        icon: Icons.library_books_rounded,
      );
    }
    if (loc == '$base/kenali-diriku') {
      return _ChildBackTarget(
        route: '$base/dashboard',
        label: 'Kembali ke Beranda',
        pageTitle: 'Kenali Diriku',
        icon: Icons.favorite_rounded,
      );
    }
    if (loc == '$base/asah-kemampuanku') {
      return _ChildBackTarget(
        route: '$base/dashboard',
        label: 'Kembali ke Beranda',
        pageTitle: 'Asah Kemampuanku',
        icon: Icons.extension_rounded,
      );
    }
    if (loc == '$base/cita-citaku' || loc.startsWith('$base/cita-citaku/')) {
      return _ChildBackTarget(
        route: '$base/dashboard',
        label: 'Kembali ke Beranda',
        pageTitle: 'Jelajahi Cita-citaku',
        icon: Icons.rocket_launch_rounded,
      );
    }
    if (loc == '$base/pencapaian' || loc.startsWith('$base/pencapaian/')) {
      return _ChildBackTarget(
        route: '$base/dashboard',
        label: 'Kembali ke Beranda',
        pageTitle: 'Pencapaian & Lencana',
        icon: Icons.emoji_events_rounded,
      );
    }
    if (loc == '$base/riwayat' || loc.startsWith('$base/riwayat/')) {
      return _ChildBackTarget(
        route: '$base/dashboard',
        label: 'Kembali ke Beranda',
        pageTitle: 'Riwayat Petualanganku',
        icon: Icons.auto_stories_rounded,
      );
    }
    return _ChildBackTarget(
      route: '$base/dashboard',
      label: 'Kembali ke Beranda',
      pageTitle: 'Petualangan Anak',
      icon: Icons.home_rounded,
    );
  }

  void _handleBack(BuildContext context, _ChildBackTarget target) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(target.route);
  }

  Future<void> _requestParentExit(BuildContext context, WidgetRef ref) async {
    final unlocked = await showParentPinExitDialog(context, ref);
    if (unlocked && context.mounted) {
      context.go('/parent/dashboard');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final childProfile = _resolveChild(user);
    final spec = resolveChildThemeSpec(childProfile?.themeColor);
    final isLower = childProfile?.isLowerGrade ?? false;
    final width = MediaQuery.of(context).size.width;
    final duration = MajorFitMotion.resolve(context, MajorFitMotion.themeSwitch);
    final backTarget = _resolveBackTarget();

    return Theme(
      data: MajorFitTheme.buildChild(spec),
      child: Scaffold(
        backgroundColor: spec.canvasBase,
        body: ChildThemeBackground(
          spec: spec,
          child: Column(
            children: [
              // Expressive Theme-Driven Top Bar
              AnimatedContainer(
                duration: duration,
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: width >= 840 ? 28 : 14,
                  vertical: isLower ? 15 : 12,
                ),
                decoration: BoxDecoration(
                  color: spec.topBarBackground,
                  border: Border(bottom: BorderSide(color: spec.topBarBorder, width: 1.3)),
                  boxShadow: [
                    BoxShadow(
                      color: (spec.isDarkCanvas ? Colors.black : spec.primary).withValues(alpha: spec.isDarkCanvas ? 0.25 : 0.07),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: MajorFitSpacing.maxContentChild),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: backTarget == null
                              ? null
                              : () => context.go('/child/$childId/dashboard'),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [spec.primary, spec.secondary]),
                                ),
                                child: ChildAvatarBadge(
                                  avatarCode: childProfile?.avatarCode,
                                  size: isLower ? 46 : 42,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          childProfile?.nickname ?? 'Child Mode',
                                          style: TextStyle(
                                            fontSize: isLower ? 20 : 18.5,
                                            fontWeight: FontWeight.w800,
                                            color: spec.topBarText,
                                            letterSpacing: -0.25,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                          decoration: BoxDecoration(
                                            color: spec.isDarkCanvas
                                                ? spec.primary.withValues(alpha: 0.35)
                                                : spec.soft,
                                            borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                            border: Border.all(
                                              color: spec.isDarkCanvas
                                                  ? spec.patternColor.withValues(alpha: 0.45)
                                                  : spec.cardBorder,
                                            ),
                                          ),
                                          child: Text(
                                            'Kelas ${childProfile?.gradeLevel ?? '-'} SD',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: spec.isDarkCanvas ? Colors.white : spec.primary,
                                            ),
                                          ),
                                        ),
                                        if (width >= 720)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                            decoration: BoxDecoration(
                                              color: spec.isDarkCanvas
                                                  ? Colors.white.withValues(alpha: 0.1)
                                                  : Colors.white,
                                              borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                              border: Border.all(
                                                color: spec.isDarkCanvas
                                                    ? Colors.white.withValues(alpha: 0.2)
                                                    : spec.cardBorder,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  spec.icon,
                                                  size: 13.5,
                                                  color: spec.isDarkCanvas ? spec.accent : spec.secondary,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  spec.name,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: spec.topBarSubtext,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const RuangTumbuhLogo(
                                          variant: RuangTumbuhLogoVariant.symbol,
                                          height: 16,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            'Mode Petualangan Anak • RuangTumbuh',
                                            style: TextStyle(fontSize: 12.5, color: spec.topBarSubtext, fontWeight: FontWeight.w600),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                                ),
                                borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.55)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded, color: Color(0xFFD97706), size: 20),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${childProfile?.totalStars ?? 0} Bintang',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF78350F),
                                      fontSize: 14,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _requestParentExit(context, ref),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: spec.isDarkCanvas ? Colors.white : ParentPalette.primary,
                                side: BorderSide(
                                  color: spec.isDarkCanvas
                                      ? Colors.white.withValues(alpha: 0.28)
                                      : spec.borderStrong,
                                ),
                                backgroundColor: spec.isDarkCanvas
                                    ? Colors.white.withValues(alpha: 0.10)
                                    : Colors.white,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.lock_outline_rounded, size: 16),
                              label: Text(
                                width >= 520 ? 'Mode Orang Tua' : 'Orang Tua',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Spacious Child Workspace (horizontal navbar removed; contextual Back button on feature pages)
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: MajorFitSpacing.maxContentChild),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (backTarget != null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              width >= 600 ? 22 : 16,
                              14,
                              width >= 600 ? 22 : 16,
                              2,
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Material(
                                  color: spec.isDarkCanvas
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : Colors.white.withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                  child: InkWell(
                                    key: const ValueKey('child_mode_back_button'),
                                    borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                    onTap: () => _handleBack(context, backTarget),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isLower ? 18 : 15,
                                        vertical: isLower ? 11 : 9,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(MajorFitRadius.pill),
                                        border: Border.all(
                                          color: spec.isDarkCanvas
                                              ? Colors.white.withValues(alpha: 0.30)
                                              : spec.borderStrong,
                                          width: 1.3,
                                        ),
                                        boxShadow: spec.isDarkCanvas ? null : MajorFitElevation.hairline,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.arrow_back_rounded,
                                            size: isLower ? 20 : 18,
                                            color: spec.isDarkCanvas ? Colors.white : spec.deep,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              width >= 420 ? backTarget.label : 'Kembali',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: isLower ? 15 : 13.8,
                                                fontWeight: FontWeight.w800,
                                                color: spec.isDarkCanvas ? Colors.white : spec.deep,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (width >= 540)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        backTarget.icon,
                                        size: 16,
                                        color: spec.isDarkCanvas ? spec.accent : spec.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        backTarget.pageTitle,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: spec.canvasSubtextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
