import 'package:finderly/models/place_category.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Horizontally scrolling chips: "All" plus one per category.
class CategoryBar extends StatelessWidget {
  const CategoryBar({super.key});

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final theme = Theme.of(context);
    Widget chip({
      required String label,
      required IconData icon,
      required Color color,
      required bool selected,
      required VoidCallback onTap,
    }) =>
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: FilterChip(
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => onTap(),
            avatar: Icon(icon,
                size: 18,
                color: selected ? theme.colorScheme.onPrimary : color),
            label: Text(label),
            labelStyle: TextStyle(
              fontFamily: 'WorkSans',
              fontWeight: FontWeight.w700,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
            selectedColor: theme.colorScheme.primary,
          ),
        );

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          chip(
            label: 'All',
            icon: Icons.apps_rounded,
            color: theme.colorScheme.primary,
            selected: explore.showingAll,
            onTap: () => explore.selectCategory(null),
          ),
          for (final c in PlaceCategory.values)
            chip(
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
