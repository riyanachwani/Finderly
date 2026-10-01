import 'dart:math' as math;

import 'package:finderly/location/location_picker.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/routes.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// First screen. A radar of places popping up around the illustration shows
/// what the app does, and the first choice is simply where to look.
class Landing extends StatefulWidget {
  const Landing({super.key});

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> with TickerProviderStateMixin {
  late final _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  late final _float = AnimationController(
      vsync: this, duration: const Duration(seconds: 3))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _intro.dispose();
    _float.dispose();
    super.dispose();
  }

  void _enter() {
    context.read<AuthController>().continueAsGuest();
    context.read<SettingsController>().markOnboarded();
    Navigator.pushNamedAndRemoveUntil(
        context, MyRoutes.dashboardPage, (_) => false);
  }

  void _useMyLocation() {
    context.read<ExploreController>().useMyLocation();
    _enter();
  }

  Future<void> _chooseArea() async {
    if (await LocationPicker.open(context) && mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();
    return Scaffold(
      backgroundColor: AppColors.ultravioletDeep,
      body: Container(
        decoration: BoxDecoration(gradient: heroGradient(Brightness.light)),
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/images/completelogo.jpg',
                                height: 34),
                          ),
                          const Spacer(),
                          if (auth.available)
                            TextButton(
                              style: TextButton.styleFrom(
                                  foregroundColor: Colors.white),
                              onPressed: () => Navigator.pushNamed(
                                  context, MyRoutes.loginPage),
                              child: const Text('Log in'),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _RadarStage(intro: _intro, float: _float),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: _Headline(theme: theme),
                    ),
                  ],
                ),
              ),
            ),
            _ActionPanel(
              onUseLocation: _useMyLocation,
              onChooseArea: _chooseArea,
              onSignUp: auth.available
                  ? () => Navigator.pushNamed(context, MyRoutes.signupPage)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final big = theme.textTheme.displaySmall?.copyWith(
      color: Colors.white,
      fontSize: 38,
      height: 1.05,
      letterSpacing: -1,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Good spots,\nright around', style: big),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('the ', style: big),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Text('corner',
                    style: big?.copyWith(color: AppColors.marigold)),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: -6,
                  height: 9,
                  child: CustomPaint(painter: SquigglePainter()),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Cafes, turfs, biryani joints and late-night chai, '
          'sorted by how close they are to you.',
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: AppColors.lilac, height: 1.4),
        ),
      ],
    );
  }
}

/// Places that appear around the illustration, with where they sit on the
/// radar as an angle and a share of the radius.
class _Blip {
  const _Blip(this.category, this.label, this.angle, this.reach);

  final PlaceCategory category;
  final String label;
  final double angle;
  final double reach;
}

class _RadarStage extends StatelessWidget {
  const _RadarStage({required this.intro, required this.float});

  final AnimationController intro;
  final AnimationController float;

  static const _blips = [
    _Blip(PlaceCategory.cafe, 'Chai · 120 m', -2.55, 0.92),
    _Blip(PlaceCategory.bakery, 'Bakery · 800 m', -1.57, 0.86),
    _Blip(PlaceCategory.turf, 'Turf · 450 m', -0.6, 0.92),
    _Blip(PlaceCategory.restaurant, 'Biryani · 300 m', 0.62, 0.95),
    _Blip(PlaceCategory.park, 'Park · 650 m', 1.57, 0.9),
    _Blip(PlaceCategory.gym, 'Gym · 1.2 km', 2.52, 0.95),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = math.min(box.maxWidth, box.maxHeight);
      final center = Offset(box.maxWidth / 2, box.maxHeight / 2);
      final ring = size * 0.47;
      final photo = size * 0.42;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: RadarPainter(rings: 3)),
          ),
          Positioned(
            left: center.dx - photo / 2,
            top: center.dy - photo / 2,
            width: photo,
            height: photo,
            child: ScaleTransition(
              scale: CurvedAnimation(parent: intro, curve: Curves.easeOutBack),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.marigold, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/landing.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.2),
                    cacheWidth: 700,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.lavender,
                      child: const Icon(Icons.travel_explore_rounded,
                          size: 64, color: AppColors.ultraviolet),
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final (i, b) in _blips.indexed)
            _BlipPin(
              blip: b,
              at: center +
                  Offset(math.cos(b.angle), math.sin(b.angle)) * ring * b.reach,
              intro: CurvedAnimation(
                parent: intro,
                curve: Interval(0.25 + i * 0.1, math.min(1, 0.65 + i * 0.1),
                    curve: Curves.easeOutBack),
              ),
              float: float,
              phase: i * 0.7,
            ),
        ],
      );
    });
  }
}

class _BlipPin extends StatelessWidget {
  const _BlipPin({
    required this.blip,
    required this.at,
    required this.intro,
    required this.float,
    required this.phase,
  });

  final _Blip blip;
  final Offset at;
  final Animation<double> intro;
  final Animation<double> float;
  final double phase;

  static const _pin = 36.0;
  static const _width = 120.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([intro, float]),
      builder: (context, child) {
        final bob = math.sin(float.value * math.pi + phase) * 4;
        return Positioned(
          left: at.dx - _width / 2,
          top: at.dy - _pin * 1.3 + bob,
          width: _width,
          child: Transform.scale(
            scale: intro.value.clamp(0.0, 1.2),
            alignment: const Alignment(0, 0.2),
            child: Opacity(opacity: intro.value.clamp(0.0, 1.0), child: child),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FinderlyPin(
              icon: blip.category.icon, color: blip.category.color, size: _pin),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              blip.label,
              maxLines: 1,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({
    required this.onUseLocation,
    required this.onChooseArea,
    this.onSignUp,
  });

  final VoidCallback onUseLocation;
  final VoidCallback onChooseArea;
  final VoidCallback? onSignUp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Where should we look first?',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.marigold,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: onUseLocation,
                icon: const Icon(Icons.near_me_rounded),
                label: const Text('Use my location'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onChooseArea,
                icon: const Icon(Icons.location_city_rounded),
                label: const Text('Choose a city or area'),
              ),
              const SizedBox(height: 8),
              if (onSignUp != null)
                TextButton(
                  onPressed: onSignUp,
                  child: const Text('New here? Create an account to sync saves'),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 14, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text('Location is only used while you search',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
