import 'package:finderly/dashboard/explore_tab.dart';
import 'package:finderly/dashboard/favorites_tab.dart';
import 'package:finderly/dashboard/map_tab.dart';
import 'package:finderly/dashboard/profile_tab.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Home shell with Explore, Map, Saved and Profile tabs.
class Dashboard extends StatefulWidget {
  const Dashboard({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late int _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final explore = context.read<ExploreController>();
      if (explore.status == ExploreStatus.idle) explore.useMyLocation();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const ExploreTab(),
      const MapTab(),
      FavoritesTab(onExplore: () => setState(() => _tab = 0)),
      const ProfileTab(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Explore'),
          NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map_rounded),
              label: 'Map'),
          NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Saved'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile'),
        ],
      ),
    );
  }
}
