import 'package:finderly/dashboard/closest_carousel.dart';
import 'package:finderly/models/place.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/recently_viewed.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/links.dart';
import 'package:finderly/utils/opening_hours.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Turns OpenStreetMap hours like "Mo-Fr 08:00-23:00; Sa off" into lines
/// people read easily.
List<String> prettyHours(String raw) {
  const days = {
    'Mo': 'Mon',
    'Tu': 'Tue',
    'We': 'Wed',
    'Th': 'Thu',
    'Fr': 'Fri',
    'Sa': 'Sat',
    'Su': 'Sun',
    'PH': 'Public holidays',
  };
  return [
    for (final part in raw.split(';'))
      if (part.trim().isNotEmpty)
        part
            .trim()
            .replaceAllMapped(
                RegExp(r'\b(Mo|Tu|We|Th|Fr|Sa|Su|PH)\b'), (m) => days[m[1]]!)
            .replaceAll('24/7', 'Open 24 hours, every day')
            .replaceAll(RegExp(r'\boff\b'), 'closed')
            .replaceAll('-', '–')
            .replaceAll(RegExp(r',(?! )'), ', '),
  ];
}

/// One place: a hero in its category's colour (or a map), the distance and
/// whether it's open, quick actions, hours, details and similar spots
/// nearby.
class PlaceDetails extends StatelessWidget {
  const PlaceDetails(
      {super.key, required this.place, this.showMap = true, this.now});

  final Place place;

  /// Off in tests and screenshots, where map tiles cannot load.
  final bool showMap;

  /// Fixed time for screenshots.
  final DateTime? now;

  static Future<void> open(BuildContext context, Place place) => Navigator.push(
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

  Future<void> _share(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: Links.shareText(place)));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Place details copied, ready to paste')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favorites = context.watch<FavoritesController>();
    final saved = favorites.contains(place);
    final status = place.openStatus(now);
    final explore = context.watch<ExploreController>();
    final similar = explore.status == ExploreStatus.ready
        ? explore.allResults
            .where((p) => p.category == place.category && p.id != place.id)
            .take(5)
            .toList()
        : const <Place>[];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Hero(
              place: place,
              showMap: showMap,
              saved: saved,
              onSave: () => favorites.toggle(place),
              onShare: () => _share(context),
              stats: _Stats(place: place, status: status),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            sliver: SliverList.list(children: [
              _Actions(
                place: place,
                onLaunch: (uri) => _launch(context, uri),
                onShare: () => _share(context),
              ),
              if (place.openingHours != null) ...[
                const SizedBox(height: 22),
                _Section(
                  title: 'Hours',
                  trailing: status == null
                      ? null
                      : Text(
                          status.isOpen ? 'Open now' : 'Closed now',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: status.isOpen
                                ? AppColors.success
                                : AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in prettyHours(place.openingHours!))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.schedule_rounded,
                                  size: 18, color: theme.colorScheme.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Text(line,
                                      style: theme.textTheme.bodyLarge)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              _Section(
                title: 'Good to know',
                child: Column(children: [
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Address',
                    value: place.address ?? 'Not listed on the map yet',
                  ),
                  if (place.cuisine != null)
                    _InfoRow(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Cuisine',
                      value: place.cuisine!,
                    ),
                  if (place.sport != null)
                    _InfoRow(
                      icon: Icons.sports_soccer_rounded,
                      label: 'Sports',
                      value: place.sport!,
                    ),
                  if (place.phone != null)
                    _InfoRow(
                      icon: Icons.call_outlined,
                      label: 'Phone',
                      value: place.phone!,
                      onTap: () => _launch(context, Links.phone(place.phone!)),
                    ),
                  if (place.website != null)
                    _InfoRow(
                      icon: Icons.language_rounded,
                      label: 'Website',
                      value:
                          Uri.tryParse(place.website!)?.host ?? place.website!,
                      onTap: () => _launch(context, Uri.parse(place.website!)),
                    ),
                ]),
              ),
            ]),
          ),
          if (similar.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Text('More ${place.category.label.toLowerCase()} nearby',
                    style: theme.textTheme.titleLarge),
              ),
            ),
            SliverToBoxAdapter(
              child: ClosestCarousel(
                places: similar,
                now: now,
                onOpen: (p) {
                  context.read<RecentlyViewed>().add(p);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => PlaceDetails(place: p)),
                  );
                },
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: SafeArea(
                top: false,
                child: TextButton.icon(
                  onPressed: () => _launch(context, Links.openStreetMap(place)),
                  icon: const Icon(Icons.edit_location_alt_outlined),
                  label: const Text('Details wrong? Fix them on OpenStreetMap'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.place,
    required this.showMap,
    required this.saved,
    required this.onSave,
    required this.onShare,
    required this.stats,
  });

  final Place place;
  final bool showMap;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onShare;

  /// Card that overlaps the bottom edge of the hero.
  final Widget stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = place.category.color;
    final deep = Color.lerp(color, AppColors.ultravioletDeep, 0.55)!;
    final point = LatLng(place.location.latitude, place.location.longitude);

    return SizedBox(
      height: 380,
      child: Stack(
        children: [
          Positioned.fill(
              bottom: 44,
              child: Stack(fit: StackFit.expand, children: [
                if (showMap)
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: 16,
                      interactionOptions:
                          const InteractionOptions(flags: InteractiveFlag.none),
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
                          width: 52,
                          height: 64,
                          alignment: Alignment.topCenter,
                          child: FinderlyPin(
                              icon: place.category.icon,
                              color: color,
                              size: 48),
                        ),
                      ]),
                    ],
                  )
                else ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [color, deep],
                      ),
                    ),
                  ),
                  CustomPaint(
                    painter: RadarPainter(
                      color: Colors.white,
                      rings: 4,
                      center: const Alignment(0.75, -0.2),
                      sweep: false,
                    ),
                  ),
                  Positioned(
                    right: -24,
                    bottom: 40,
                    child: Icon(place.category.icon,
                        size: 170, color: Colors.white.withValues(alpha: 0.1)),
                  ),
                ],
                // Darken the bottom so the name reads over a map too.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1],
                      colors: [Colors.transparent, Color(0xCC1C1530)],
                    ),
                  ),
                ),
              ])),
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      _RoundButton(
                        tooltip: 'Back',
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      _RoundButton(
                        tooltip: 'Share place',
                        icon: Icons.ios_share_rounded,
                        onTap: onShare,
                      ),
                      const SizedBox(width: 8),
                      _RoundButton(
                        tooltip: saved ? 'Remove from saved' : 'Save place',
                        icon: saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        iconColor: saved ? AppColors.marigold : null,
                        onTap: onSave,
                      ),
                    ],
                  ),
                ),
              )),
          Positioned(
            left: 20,
            right: 20,
            bottom: 44 + 46,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.marigold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(place.category.icon, size: 14, color: AppColors.ink),
                      const SizedBox(width: 5),
                      Text(
                        place.category.label.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 1.2,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  place.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(color: Colors.white, height: 1.05),
                ),
                if (place.cuisine != null || place.sport != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    place.cuisine ?? place.sport!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.8)),
                  ),
                ],
              ],
            ),
          ),
          Positioned(left: 16, right: 16, bottom: 0, child: stats),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.iconColor,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.28),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: iconColor ?? Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Distance, walk and open status, on a card that overlaps the hero.
class _Stats extends StatelessWidget {
  const _Stats({required this.place, required this.status});

  final Place place;
  final OpenStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = place.distanceMeters;
    final open = status?.isOpen;
    Widget stat(String value, String label, {Color? color}) => Expanded(
          child: Column(
            children: [
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(color: color)),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        );
    Widget divider() => Container(
        width: 1, height: 36, color: theme.colorScheme.outlineVariant);
    return Material(
      elevation: 8,
      shadowColor: AppColors.ultravioletDeep.withValues(alpha: 0.25),
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(
          children: [
            stat(distance == null ? '—' : Geo.formatDistance(distance), 'away'),
            divider(),
            stat(
              distance == null
                  ? '—'
                  : Geo.walkingTime(distance).replaceAll(' walk', ''),
              'on foot',
            ),
            divider(),
            stat(
              open == null ? 'Unknown' : (open ? 'Open' : 'Closed'),
              open == null
                  ? 'no hours listed'
                  : status!.label.split(' · ').last,
              color: open == null
                  ? null
                  : (open ? AppColors.success : AppColors.danger),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.place,
    required this.onLaunch,
    required this.onShare,
  });

  final Place place;
  final ValueChanged<Uri> onLaunch;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _Action(
          label: 'Go',
          icon: Icons.directions_car_rounded,
          primary: true,
          onTap: () => onLaunch(Links.directions(place.location)),
        ),
        _Action(
          label: 'Walk',
          icon: Icons.directions_walk_rounded,
          onTap: () =>
              onLaunch(Links.directions(place.location, mode: 'walking')),
        ),
        if (place.phone != null)
          _Action(
            label: 'Call',
            icon: Icons.call_rounded,
            onTap: () => onLaunch(Links.phone(place.phone!)),
          ),
        if (place.website != null)
          _Action(
            label: 'Website',
            icon: Icons.language_rounded,
            onTap: () => onLaunch(Uri.parse(place.website!)),
          ),
        _Action(label: 'Share', icon: Icons.ios_share_rounded, onTap: onShare),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = primary
        ? AppColors.marigold
        : theme.colorScheme.primary.withValues(alpha: 0.1);
    final fg = primary ? AppColors.ink : theme.colorScheme.primary;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: fg),
              ),
              const SizedBox(height: 6),
              Text(label,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 8),
          child,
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  Text(value,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: onTap != null ? theme.colorScheme.primary : null,
                      )),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
