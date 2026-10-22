import 'package:finderly/dashboard/explore_tab.dart';
import 'package:finderly/dashboard/favorites_tab.dart';
import 'package:finderly/dashboard/map_tab.dart';
import 'package:finderly/dashboard/profile_tab.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Home shell with Explore, Map, Saved and Profile tabs under a floating
/// dock.
class Dashboard extends StatefulWidget {
  const Dashboard({super.key, this.initialTab = 0, this.now});

  final int initialTab;

  /// Fixed time for screenshots.
  final DateTime? now;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late int _tab = widget.initialTab;

  /// Tabs are built the first time they are opened, so the map and its
  /// tiles only load when someone looks at them.
  late final Set<int> _opened = {widget.initialTab};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final explore = context.read<ExploreController>();
      if (explore.status == ExploreStatus.idle) explore.useMyLocation();
    });
  }

  void _go(int tab) => setState(() {
        _tab = tab;
        _opened.add(tab);
      });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ExploreTab(onShowMap: () => _go(1), now: widget.now),
      const MapTab(),
      FavoritesTab(onExplore: () => _go(0)),
      const ProfileTab(),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        children: [
          for (var i = 0; i < tabs.length; i++)
            _opened.contains(i) ? tabs[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: _Dock(selected: _tab, onSelect: _go),
    );
  }
}

class _DockItem {
  const _DockItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _items = [
  _DockItem('Explore', Icons.radar_rounded, Icons.radar_rounded),
  _DockItem('Map', Icons.map_outlined, Icons.map_rounded),
  _DockItem('Saved', Icons.favorite_border_rounded, Icons.favorite_rounded),
  _DockItem('Profile', Icons.person_outline_rounded, Icons.person_rounded),
];

/// A dark floating bar; the open tab grows into a marigold pill with its
/// name.
class _Dock extends StatelessWidget {
  const _Dock({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
        child: Container(
          height: 68,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: dark ? AppColors.nightRaised : AppColors.ultravioletDeep,
            borderRadius: BorderRadius.circular(34),
            border: dark ? Border.all(color: AppColors.nightLine) : null,
            boxShadow: [
              BoxShadow(
                color: AppColors.ultravioletDeep.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  flex: i == selected ? 5 : 3,
                  child: _DockButton(
                    item: _items[i],
                    selected: i == selected,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton(
      {required this.item, required this.selected, required this.onTap});

  final _DockItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected ? AppColors.marigold : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  color: selected
                      ? AppColors.ink
                      : Colors.white.withValues(alpha: 0.75),
                  size: 22,
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
