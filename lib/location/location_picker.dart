import 'dart:async';

import 'package:finderly/location/map_pin_picker.dart';
import 'package:finderly/models/picked_location.dart';
import 'package:finderly/services/geocoding_service.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/location_history.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Full screen for choosing where to look: the phone's location, a pin on
/// the map, a recent area, a popular city or any area found by name, plus
/// how far around it to search.
class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key});

  /// Opens the picker. Completes with true once a location was chosen.
  static Future<bool> open(BuildContext context) async {
    final picked = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LocationPicker()),
    );
    return picked ?? false;
  }

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<LocationSuggestion> _results = const [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(text));
  }

  Future<void> _search(String text) async {
    if (text.trim().length < 2) {
      setState(() {
        _results = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await context.read<GeocodingService>().search(text);
      if (!mounted || text != _query.text) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not search areas right now. Check your connection.';
      });
    }
  }

  void _useDevice() {
    context.read<ExploreController>().useMyLocation();
    Navigator.pop(context, true);
  }

  void _apply(PickedLocation location) {
    context.read<ExploreController>().useManualLocation(
        location.point, location.label,
        detail: location.detail);
    context.read<LocationHistory>().add(location);
    Navigator.pop(context, true);
  }

  Future<void> _pickOnMap() async {
    final picked = await MapPinPicker.open(context);
    if (picked != null && mounted) _apply(picked);
  }

  static PickedLocation _fromSuggestion(LocationSuggestion s) {
    final rest = s.label.split(',').skip(1).map((p) => p.trim()).take(2);
    return PickedLocation(
      label: s.shortLabel,
      detail: rest.isEmpty ? null : rest.join(', '),
      point: s.point,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searching = _query.text.trim().isNotEmpty;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(theme)),
          if (searching)
            ..._searchResults(theme)
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverList.list(children: [
                _BigOption(
                  icon: Icons.my_location_rounded,
                  accent: AppColors.marigold,
                  title: 'Use my current location',
                  subtitle: 'Most accurate. Only used while you search.',
                  onTap: _useDevice,
                ),
                const SizedBox(height: 12),
                _BigOption(
                  icon: Icons.push_pin_rounded,
                  accent: theme.colorScheme.primary,
                  title: 'Drop a pin on the map',
                  subtitle: 'Move the map to the exact spot you mean.',
                  onTap: _pickOnMap,
                ),
                const SizedBox(height: 26),
                const _SectionTitle('How far should we look?'),
                const SizedBox(height: 12),
                const _RadiusPicker(),
              ]),
            ),
            ..._recent(theme),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 26, 20, 12),
              sliver: SliverToBoxAdapter(child: _SectionTitle('Popular cities')),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverGrid.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
                children: [
                  for (final (i, city) in PopularCities.all.indexed)
                    _CityTile(city: city, index: i, onTap: () => _apply(city)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final explore = context.watch<ExploreController>();
    return Container(
      decoration: BoxDecoration(
        gradient: heroGradient(theme.brightness),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RadarPainter(center: const Alignment(1.1, -0.6)),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    tooltip: 'Back',
                    color: Colors.white,
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Where should we look?',
                            style: theme.textTheme.headlineMedium
                                ?.copyWith(color: Colors.white)),
                        const SizedBox(height: 6),
                        Text(
                          'Now searching around ${explore.centerLabel}',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: AppColors.lilac),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _query,
                          onChanged: _onChanged,
                          onSubmitted: _search,
                          textInputAction: TextInputAction.search,
                          style: const TextStyle(color: AppColors.ink),
                          decoration: InputDecoration(
                            fillColor: Colors.white,
                            hintText: 'Search an area, landmark or city',
                            hintStyle:
                                const TextStyle(color: AppColors.inkMuted),
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppColors.ultraviolet),
                            suffixIcon: _query.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear',
                                    color: AppColors.inkMuted,
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _query.clear();
                                      _search('');
                                    },
                                  ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                  color: AppColors.marigold, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _searchResults(ThemeData theme) {
    if (_loading) {
      return const [
        SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
      ];
    }
    if (_error != null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverToBoxAdapter(
            child: Text(_error!,
                style: TextStyle(color: theme.colorScheme.error)),
          ),
        ),
      ];
    }
    if (_results.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverToBoxAdapter(
            child: Text(
              _query.text.trim().length < 2
                  ? 'Keep typing to search.'
                  : 'No areas match "${_query.text.trim()}". Try a nearby '
                      'landmark or the city name.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        sliver: SliverList.list(children: [
          for (final r in _results)
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              leading: const _RoundIcon(icon: Icons.place_rounded),
              title: Text(r.shortLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(r.label,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () => _apply(_fromSuggestion(r)),
            ),
        ]),
      ),
    ];
  }

  List<Widget> _recent(ThemeData theme) {
    final history = context.watch<LocationHistory>();
    if (history.recent.isEmpty) return const [];
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 26, 8, 4),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              const Expanded(child: _SectionTitle('Recent')),
              TextButton(
                onPressed: history.clear,
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        sliver: SliverList.list(children: [
          for (final l in history.recent)
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              leading: const _RoundIcon(icon: Icons.history_rounded),
              title: Text(l.label,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: l.detail == null ? null : Text(l.detail!),
              trailing: IconButton(
                tooltip: 'Remove ${l.label}',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => history.remove(l),
              ),
              onTap: () => _apply(l),
            ),
        ]),
      ),
    ];
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleLarge);
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: Icon(icon, size: 20),
    );
  }
}

class _BigOption extends StatelessWidget {
  const _BigOption({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon,
                    color: accent == AppColors.marigold
                        ? AppColors.ink
                        : theme.colorScheme.onPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Row of distance stops; the chosen one fills in violet.
class _RadiusPicker extends StatelessWidget {
  const _RadiusPicker();

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final r in ExploreController.radiusOptions)
            Expanded(
              child: GestureDetector(
                onTap: () => explore.setRadius(r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: explore.radiusMeters == r
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    Geo.formatDistance(r.toDouble()),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: explore.radiusMeters == r
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A city as a tile with a big initial, tinted in turn from the brand and
/// category colours.
class _CityTile extends StatelessWidget {
  const _CityTile({required this.city, required this.index, required this.onTap});

  final PickedLocation city;
  final int index;
  final VoidCallback onTap;

  static const _tints = [
    AppColors.ultraviolet,
    Color(0xFFE4572E),
    Color(0xFF2E9E5B),
    Color(0xFFF08A24),
    Color(0xFF2B7A8C),
    Color(0xFF8A5A44),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = _tints[index % _tints.length];
    return Material(
      color: tint.withValues(alpha: theme.brightness == Brightness.dark ? 0.28 : 0.1),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: -18,
              child: Text(
                city.label.substring(0, 1),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 64,
                  color: tint.withValues(alpha: 0.22),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(city.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium),
                  Text(city.detail ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
