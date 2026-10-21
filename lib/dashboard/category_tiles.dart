import 'package:finderly/models/place_category.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Big round category buttons with labels underneath, like shelves in a
/// shop: "All" first, then every kind of place. The chosen one fills with
/// its colour.
class CategoryTiles extends StatelessWidget {
  const CategoryTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final theme = Theme.of(context);
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        children: [
          _Tile(
            label: 'All',
            icon: Icons.blur_on_rounded,
            color: theme.colorScheme.primary,
            selected: explore.showingAll,
            onTap: () => explore.selectCategory(null),
          ),
          for (final c in PlaceCategory.values)
            _Tile(
              label: c.label,
              icon: c.icon,
              color: c.color,
              selected: explore.selectedCategories.contains(c),
              onTap: () => explore.selectCategory(c),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 74,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: selected
                      ? color
                      : color.withValues(alpha: dark ? 0.22 : 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.45),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                child: Icon(icon,
                    color: selected ? Colors.white : color, size: 26),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
