import 'package:finderly/models/place_filter.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Bottom sheet with the search radius, sort order and filters.
Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PlaceFilter _filter;
  late int _radius;

  @override
  void initState() {
    super.initState();
    final explore = context.read<ExploreController>();
    _filter = explore.filter;
    _radius = explore.radiusMeters;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Text(text, style: theme.textTheme.titleMedium),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text('Filters', style: theme.textTheme.titleLarge)),
                TextButton(
                  onPressed: () => setState(() => _filter = _filter.reset()),
                  child: const Text('Clear'),
                ),
              ],
            ),
            heading('Search radius'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in ExploreController.radiusOptions)
                  ChoiceChip(
                    label: Text(Geo.formatDistance(r.toDouble())),
                    selected: _radius == r,
                    onSelected: (_) => setState(() => _radius = r),
                  ),
              ],
            ),
            heading('Sort by'),
            SegmentedButton<PlaceSort>(
              segments: [
                for (final s in PlaceSort.values)
                  ButtonSegment(value: s, label: Text(s.label)),
              ],
              selected: {_filter.sort},
              onSelectionChanged: (s) =>
                  setState(() => _filter = _filter.copyWith(sort: s.first)),
            ),
            heading('Show only'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open right now'),
              subtitle: const Text('Uses the hours listed on the map'),
              value: _filter.onlyOpenNow,
              onChanged: (on) =>
                  setState(() => _filter = _filter.copyWith(onlyOpenNow: on)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Within walking distance (1 km)'),
              value: _filter.maxDistanceMeters != null,
              onChanged: (on) => setState(() => _filter = on
                  ? _filter.copyWith(maxDistanceMeters: 1000)
                  : _filter.copyWith(clearMaxDistance: true)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Places with a phone number'),
              value: _filter.onlyWithPhone,
              onChanged: (on) => setState(
                  () => _filter = _filter.copyWith(onlyWithPhone: on)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Places with opening hours listed'),
              value: _filter.onlyWithHours,
              onChanged: (on) => setState(
                  () => _filter = _filter.copyWith(onlyWithHours: on)),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final explore = context.read<ExploreController>();
                explore.setFilter(_filter);
                explore.setRadius(_radius);
                Navigator.pop(context);
              },
              child: const Text('Show results'),
            ),
          ],
        ),
      ),
    );
  }
}
