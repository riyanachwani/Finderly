import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/routes.dart';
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

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.ultraviolet, AppColors.ultravioletDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.marigold,
                  child: Text(
                    (user?.firstName ?? 'G').characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 26,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? (user == null ? 'Guest explorer' : user.firstName),
                        style: theme.textTheme.titleLarge
                            ?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'Saved places stay on this phone',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text('$saved',
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(color: AppColors.marigold)),
                    const Text('saved',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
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
                    subtitle:
                        const Text('Keep your saved places on every device'),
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
                    leading:
                        Icon(Icons.logout_rounded, color: theme.colorScheme.error),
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
    );
  }
}
