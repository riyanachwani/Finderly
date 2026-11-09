import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/location_history.dart';
import 'package:finderly/state/recently_viewed.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/routes.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Account, appearance and search preferences.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();
    final settings = context.watch<SettingsController>();
    final saved = context.watch<FavoritesController>().count;
    final user = auth.user;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(title,
              style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.6)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PassHeader(
          name: user?.displayName ??
              (user == null ? 'Guest explorer' : user.firstName),
          initial: (user?.firstName ?? 'G').characters.first.toUpperCase(),
          detail: user?.email ?? 'Saved places stay on this phone',
          saved: saved,
          viewed: context.watch<RecentlyViewed>().places.length,
          areas: context.watch<LocationHistory>().recent.length,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            children: [
              section('APPEARANCE'),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded),
                      label: Text('Light')),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded),
                      label: Text('Dark')),
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded),
                      label: Text('Auto')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
              section('DEFAULT SEARCH RADIUS'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in ExploreController.radiusOptions)
                    ChoiceChip(
                      label: Text(Geo.formatDistance(r.toDouble())),
                      selected: settings.defaultRadius == r,
                      onSelected: (_) {
                        settings.setDefaultRadius(r);
                        context.read<ExploreController>().setRadius(r);
                      },
                    ),
                ],
              ),
              section('ACCOUNT'),
              Card(
                child: Column(
                  children: [
                    if (user == null && auth.available) ...[
                      ListTile(
                        leading: Icon(Icons.login_rounded,
                            color: theme.colorScheme.primary),
                        title: const Text('Log in'),
                        subtitle: const Text(
                            'Keep your saved places on every device'),
                        onTap: () =>
                            Navigator.pushNamed(context, MyRoutes.loginPage),
                      ),
                      ListTile(
                        leading: Icon(Icons.person_add_alt_rounded,
                            color: theme.colorScheme.primary),
                        title: const Text('Create an account'),
                        onTap: () =>
                            Navigator.pushNamed(context, MyRoutes.signupPage),
                      ),
                    ],
                    if (user != null)
                      ListTile(
                        leading: Icon(Icons.logout_rounded,
                            color: theme.colorScheme.error),
                        title: const Text('Log out'),
                        onTap: () async {
                          await auth.signOut();
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                                context, MyRoutes.landingPage, (_) => false);
                          }
                        },
                      ),
                    const ListTile(
                      leading: Icon(Icons.map_outlined),
                      title: Text('Map data'),
                      subtitle: Text(
                          'Places and maps come from OpenStreetMap contributors'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The explorer pass: who you are and how much of the area you've covered.
class _PassHeader extends StatelessWidget {
  const _PassHeader({
    required this.name,
    required this.initial,
    required this.detail,
    required this.saved,
    required this.viewed,
    required this.areas,
  });

  final String name;
  final String initial;
  final String detail;
  final int saved;
  final int viewed;
  final int areas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget stat(int value, String label, IconData icon) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Icon(icon, size: 18, color: AppColors.marigold),
                const SizedBox(height: 4),
                Text('$value',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(color: Colors.white)),
                Text(label,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: AppColors.lilac)),
              ],
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        gradient: heroGradient(theme.brightness),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -40,
            width: 220,
            height: 220,
            child: CustomPaint(painter: RadarPainter(rings: 4, sweep: false)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EXPLORER PASS',
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.marigold, letterSpacing: 2)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.marigold,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                              width: 3),
                        ),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w700,
                            fontSize: 28,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall
                                    ?.copyWith(color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                    color:
                                        Colors.white.withValues(alpha: 0.7))),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      stat(saved, 'saved', Icons.favorite_rounded),
                      const SizedBox(width: 10),
                      stat(viewed, 'viewed', Icons.history_rounded),
                      const SizedBox(width: 10),
                      stat(areas, 'areas', Icons.travel_explore_rounded),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
