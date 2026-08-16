import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../feed/events_view_model.dart';

// Roughly the middle of the City Campus.
const _campus = LatLng(-36.8523, 174.7691);

// The map from the Kai Finder vision, finally built. No API key, no
// billing account, no card: flutter_map draws OpenStreetMap tiles, and the
// friction you just did not pay is the whole build-versus-buy argument.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The same view model the feed watches, so the pins are the same data the
    // list is showing, decaying live along with it.
    final events = context
        .watch<EventsViewModel>()
        .events
        .where((event) => event.isActive)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kai near you'),
      ),
      body: FlutterMap(
        options: const MapOptions(initialCenter: _campus, initialZoom: 15.5),
        // Layers, bottom to top: the map itself, then things drawn on it.
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            // The OpenStreetMap tile servers are run on donations and ask you
            // to say who you are. Do not ship an app without this.
            userAgentPackageName: 'nz.ac.auckland.kai_finder_graphql',
          ),
          MarkerLayer(
            markers: [
              for (final event in events)
                Marker(
                  point: LatLng(event.lat, event.lng),
                  width: 48,
                  height: 48,
                  // A pin is a coloured dot on a picture: it says nothing at
                  // all to a screen reader. Labelling it is the least we can
                  // do, and the Kai tab remains the real text twin, because
                  // no label makes a map sweepable with a thumb.
                  child: Semantics(
                    label: '${event.name}, ${event.location}',
                    button: true,
                    child: GestureDetector(
                      // The detail screen's route, reached a completely
                      // different way. That is what giving a screen an address
                      // buys you.
                      onTap: () => context.go('/event/${event.id}'),
                      child: _Pin(emoji: event.emoji),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    // A white disc with a green ring was two literals that only ever suited
    // the light theme. The scheme has both of these, and moves them for us.
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.primary, width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 20)),
    );
  }
}
