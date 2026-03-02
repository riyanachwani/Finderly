import 'dart:async';

import 'package:finderly/services/geocoding_service.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Bottom sheet for choosing where to search: the device location or an
/// area found by name.
Future<void> showLocationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _LocationSheet(),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet();

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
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
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _search(text));
  }

  Future<void> _search(String text) async {
    if (text.trim().length < 2) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await context.read<GeocodingService>().search(text);
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final explore = context.read<ExploreController>();
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Search near', style: theme.textTheme.titleLarge),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: Icon(Icons.my_location_rounded,
                  color: theme.colorScheme.primary),
              title: const Text('Use my current location'),
              onTap: () {
                Navigator.pop(context);
                explore.useMyLocation();
              },
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _query,
            autofocus: true,
            onChanged: _onChanged,
            onSubmitted: _search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Area, landmark or city',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 8),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(_error!,
                  style: TextStyle(color: theme.colorScheme.error)),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final r in _results)
                  ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(r.shortLabel),
                    subtitle: Text(r.label,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      Navigator.pop(context);
                      explore.useManualLocation(r.point, r.shortLabel);
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
