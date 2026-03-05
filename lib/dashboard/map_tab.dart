import 'package:finderly/dashboard/category_bar.dart';
import 'package:finderly/models/place.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

/// The same results as Explore, as pins on an OpenStreetMap map.
class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final _map = MapController();
  Place? _selected;
  GeoPoint? _lastCenter;

  LatLng _ll(GeoPoint p) => LatLng(p.latitude, p.longitude);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final explore = context.watch<ExploreController>();
    final center = explore.center;
    final results = explore.results;

    if (center != null && center != _lastCenter) {
      final first = _lastCenter == null;
      _lastCenter = center;
      if (!first) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _map.move(_ll(center), 15));
      }
    }
    if (_selected != null && !results.contains(_selected)) _selected = null;

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _ll(center ?? const GeoPoint(22.7196, 75.8577)),
            initialZoom: 15,
            onTap: (_, __) => setState(() => _selected = null),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.finderly.app',
            ),
            if (center != null)
              CircleLayer(circles: [
                CircleMarker(
                  point: _ll(center),
                  radius: explore.radiusMeters.toDouble(),
                  useRadiusInMeter: true,
                  color: AppColors.ultraviolet.withValues(alpha: 0.06),
                  borderColor: AppColors.ultraviolet.withValues(alpha: 0.4),
                  borderStrokeWidth: 1.5,
                ),
              ]),
            MarkerLayer(markers: [
              for (final p in results)
                Marker(
                  point: _ll(p.location),
                  width: p == _selected ? 52 : 40,
                  height: p == _selected ? 52 : 40,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = p),
                    child: _Pin(place: p, selected: p == _selected),
                  ),
                ),
              if (center != null)
                Marker(
                  point: _ll(center),
                  width: 26,
                  height: 26,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.marigold,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: const [
                        BoxShadow(blurRadius: 8, color: Colors.black26)
                      ],
                    ),
                  ),
                ),
            ]),
            const RichAttributionWidget(
              alignment: AttributionAlignment.bottomLeft,
              attributions: [TextSourceAttribution('OpenStreetMap contributors')],
            ),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              children: [
                const CategoryBar(),
                if (explore.status == ExploreStatus.loading ||
                    explore.status == ExploreStatus.locating)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: _selected == null ? 20 : 150,
          child: FloatingActionButton.small(
            heroTag: 'recenter',
            tooltip: 'Back to search centre',
            backgroundColor: theme.colorScheme.surface,
            onPressed: center == null ? null : () => _map.move(_ll(center), 15),
            child: Icon(Icons.my_location_rounded,
                color: theme.colorScheme.primary),
          ),
        ),
        if (_selected case final place?)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(20),
              color: Colors.transparent,
              child: Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  leading: CategoryBadge(category: place.category, size: 48),
                  title: Text(place.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    place.distanceMeters == null
                        ? place.subtitle
                        : '${place.subtitle}\n'
                            '${Geo.formatDistance(place.distanceMeters!)} away',
                  ),
                  isThreeLine: place.distanceMeters != null,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => PlaceDetails.open(context, place),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.place, required this.selected});

  final Place place;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = place.category.color;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Icon(Icons.location_on_rounded,
            size: selected ? 52 : 40,
            color: selected ? AppColors.ultraviolet : color,
            shadows: const [Shadow(blurRadius: 6, color: Colors.black26)]),
        Padding(
          padding: EdgeInsets.only(top: selected ? 10 : 8),
          child: Icon(place.category.icon,
              size: selected ? 18 : 14, color: Colors.white),
        ),
      ],
    );
  }
}
