import 'package:finderly/models/place.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/links.dart';
import 'package:finderly/widgets/place_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Everything known about one place, with directions, call and save.
class PlaceDetails extends StatelessWidget {
  const PlaceDetails({super.key, required this.place, this.showMap = true});

  final Place place;

  /// Off in tests and screenshots, where map tiles cannot load.
  final bool showMap;

  static Future<void> open(BuildContext context, Place place) =>
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PlaceDetails(place: place)),
      );

  Future<void> _launch(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No app on this phone can open that.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesController>();
    final saved = favorites.contains(place);
    final distance = place.distanceMeters;
    final point = LatLng(place.location.latitude, place.location.longitude);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: showMap ? 240 : 0,
            actions: [
              IconButton(
                tooltip: 'Copy details',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: Links.shareText(place)));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Place details copied to share')));
                  }
                },
              ),
              IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save place',
                icon: Icon(saved
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded),
                color: saved ? theme.colorScheme.secondary : null,
                onPressed: () => favorites.toggle(place),
              ),
            ],
            flexibleSpace: showMap
                ? FlexibleSpaceBar(
                    background: FlutterMap(
                      options: MapOptions(
                        initialCenter: point,
                        initialZoom: 16,
                        interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.none),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.finderly.app',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                            point: point,
                            width: 48,
                            height: 48,
                            child: Icon(Icons.location_on_rounded,
                                size: 48, color: place.category.color),
                          ),
                        ]),
                      ],
                    ),
                  )
                : null,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.list(children: [
              Row(
                children: [
                  CategoryBadge(category: place.category, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.name, style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        Text(place.subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
              if (distance != null) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(
                    avatar: const Icon(Icons.near_me_rounded, size: 18),
                    label: Text('${Geo.formatDistance(distance)} away'),
                  ),
                  Chip(
                    avatar: const Icon(Icons.directions_walk_rounded, size: 18),
                    label: Text(Geo.walkingTime(distance)),
                  ),
                ]),
              ],
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _launch(context, Links.directions(place.location)),
                    icon: const Icon(Icons.directions_rounded),
                    label: const Text('Directions'),
                  ),
                ),
                if (place.phone != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _launch(context, Links.phone(place.phone!)),
                      icon: const Icon(Icons.call_rounded),
                      label: const Text('Call'),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 20),
              Card(
                child: Column(children: [
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Address',
                    value: place.address ?? 'Not listed on the map yet',
                  ),
                  if (place.openingHours != null)
                    _InfoRow(
                      icon: Icons.schedule_rounded,
                      label: 'Opening hours',
                      value: place.openingHours!.replaceAll('; ', '\n'),
                    ),
                  if (place.cuisine != null)
                    _InfoRow(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Cuisine',
                      value: place.cuisine!,
                    ),
                  if (place.sport != null)
                    _InfoRow(
                      icon: Icons.sports_rounded,
                      label: 'Sports',
                      value: place.sport!,
                    ),
                  if (place.phone != null)
                    _InfoRow(
                      icon: Icons.call_outlined,
                      label: 'Phone',
                      value: place.phone!,
                    ),
                  if (place.website != null)
                    _InfoRow(
                      icon: Icons.language_rounded,
                      label: 'Website',
                      value: Uri.tryParse(place.website!)?.host ??
                          place.website!,
                      onTap: () =>
                          _launch(context, Uri.parse(place.website!)),
                    ),
                ]),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () =>
                    _launch(context, Links.openStreetMap(place)),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Details wrong? Fix them on OpenStreetMap'),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label,
          style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      subtitle: Text(value,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: onTap != null ? theme.colorScheme.primary : null,
          )),
      trailing: onTap != null ? const Icon(Icons.open_in_new_rounded) : null,
    );
  }
}
