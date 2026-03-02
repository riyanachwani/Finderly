import 'dart:async';

import 'package:finderly/models/picked_location.dart';
import 'package:finderly/services/geocoding_service.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

/// Full-screen map with a pin fixed in the middle. The user moves the map
/// under the pin, sees the area's name and the search circle, and confirms.
class MapPinPicker extends StatefulWidget {
  const MapPinPicker({super.key});

  static Future<PickedLocation?> open(BuildContext context) =>
      Navigator.push<PickedLocation>(
        context,
        MaterialPageRoute(builder: (_) => const MapPinPicker()),
      );

  @override
  State<MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<MapPinPicker> {
  final _map = MapController();
  late GeoPoint _point;
  Timer? _debounce;
  LocationSuggestion? _name;
  bool _naming = false;
  bool _moving = false;
  int _lookup = 0;

  @override
  void initState() {
    super.initState();
    _point = context.read<ExploreController>().center ??
        PopularCities.all.first.point;
    _nameSpot();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onMoved(MapCamera camera, bool hasGesture) {
    _point = GeoPoint(camera.center.latitude, camera.center.longitude);
    if (!_moving) setState(() => _moving = true);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() => _moving = false);
      _nameSpot();
    });
  }

  Future<void> _nameSpot() async {
    final id = ++_lookup;
    setState(() => _naming = true);
    LocationSuggestion? name;
    try {
      name = await context.read<GeocodingService>().reverse(_point);
    } catch (_) {
      name = null;
    }
    if (!mounted || id != _lookup) return;
    setState(() {
      _name = name;
      _naming = false;
    });
  }

  Future<void> _goToMe() async {
    try {
      final me = await context.read<LocationService>().currentPosition();
      if (!mounted) return;
      _map.move(LatLng(me.latitude, me.longitude), 16);
    } on LocationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _confirm() {
    final name = _name;
    final parts = name?.label.split(',').map((p) => p.trim()).toList();
    Navigator.pop(
      context,
      PickedLocation(
        label: parts?.first ?? 'Pinned spot',
        detail: parts == null || parts.length < 2
            ? _point.toString()
            : parts.skip(1).join(', '),
        point: _point,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = context.watch<ExploreController>().radiusMeters;
    final ll = LatLng(_point.latitude, _point.longitude);
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: ll,
              initialZoom: 15,
              onPositionChanged: _onMoved,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.finderly.app',
              ),
              CircleLayer(circles: [
                CircleMarker(
                  point: ll,
                  radius: radius.toDouble(),
                  useRadiusInMeter: true,
                  color: AppColors.ultraviolet.withValues(alpha: 0.08),
                  borderColor: AppColors.ultraviolet.withValues(alpha: 0.5),
                  borderStrokeWidth: 2,
                ),
              ]),
              const RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors')
                ],
              ),
            ],
          ),
          // The pin stays in the middle; it lifts while the map moves.
          IgnorePointer(
            child: Center(
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 180),
                offset: Offset(0, _moving ? -0.75 : -0.6),
                child: const FinderlyPin(
                  icon: Icons.push_pin_rounded,
                  color: AppColors.ultraviolet,
                  size: 52,
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 10,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton.filled(
                    tooltip: 'Back',
                    style: IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.surface,
                        foregroundColor: theme.colorScheme.onSurface),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.ultravioletDeep.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'Move the map to place the pin',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.small(
                    heroTag: 'pin-me',
                    tooltip: 'Go to my location',
                    backgroundColor: theme.colorScheme.surface,
                    onPressed: _goToMe,
                    child: Icon(Icons.my_location_rounded,
                        color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Search around',
                              style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text(
                            _moving || _naming
                                ? 'Finding this spot...'
                                : _name?.label ?? 'Pinned spot',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Within ${Geo.formatDistance(radius.toDouble())} '
                            'of the pin',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _moving ? null : _confirm,
                            icon: const Icon(Icons.radar_rounded),
                            label: const Text('Search around here'),
                          ),
                        ],
                      ),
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
}
