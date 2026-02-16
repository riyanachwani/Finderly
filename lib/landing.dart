import 'package:finderly/models/place_category.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/routes.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// First screen: what Finderly does and how to get started.
class Landing extends StatelessWidget {
  const Landing({super.key});

  static const _highlights = [
    PlaceCategory.restaurant,
    PlaceCategory.cafe,
    PlaceCategory.turf,
    PlaceCategory.gym,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset('assets/images/completelogo.jpg',
                          height: 40),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AspectRatio(
                    aspectRatio: 1.15,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lavender,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/images/landing.jpg',
                        fit: BoxFit.cover,
                        cacheWidth: 900,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.travel_explore_rounded,
                            size: 96,
                            color: AppColors.ultraviolet),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Good places,\nright around the corner',
                      style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 10),
                  Text(
                    'Find restaurants, cafes, turfs and more near you, see them '
                    'on a map, and get directions in a tap.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _highlights)
                        Chip(
                          avatar: Icon(c.icon, size: 18, color: c.color),
                          label: Text(c.label),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (auth.available) ...[
                    FilledButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, MyRoutes.signupPage),
                      child: const Text('Create an account'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, MyRoutes.loginPage),
                      child: const Text('I already have an account'),
                    ),
                  ],
                  TextButton(
                    onPressed: () => _continueAsGuest(context),
                    child: Text(auth.available
                        ? 'Explore without an account'
                        : 'Start exploring'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _continueAsGuest(BuildContext context) {
    context.read<AuthController>().continueAsGuest();
    context.read<SettingsController>().markOnboarded();
    Navigator.pushNamedAndRemoveUntil(
        context, MyRoutes.dashboardPage, (_) => false);
  }
}
