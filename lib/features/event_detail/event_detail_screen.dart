import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../data/models/kai_event.dart';
import '../../data/services/location_service.dart';
import '../feed/eat_button.dart';
import '../feed/events_view_model.dart';
import '../feed/kai_home_page.dart';
import '../feed/portions_pill.dart';
import 'distance.dart';

// A screen with an address of its own, which means it has to be able to
// load itself knowing nothing but that address. It used to dig the event out of
// the feed's list, and that worked right up until someone arrived here from a
// notification, with no feed loaded and nothing to dig through.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.id});

  final String id;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  // The same three states the feed has, owned by this screen. Not everything
  // belongs in the view model: this fetch is nobody else's business.
  bool _isLoading = true;
  String? _error;
  KaiEvent? _event;

  // Where the permission dance got to, and the answer if it finished.
  LocationOutcome _outcome = LocationOutcome.checking;
  double? _metres;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    // The repository the app was built with, so the tests' fake client reaches
    // this screen too, and there is still exactly one of it.
    final repo = context.read<EventsViewModel>().repo;
    try {
      final event = await repo.fetchEvent(widget.id);
      if (!mounted) return;
      setState(() {
        _event = event;
        _isLoading = false;
      });
      // We know where the food is now, so we can ask where the user is.
      // WHETHER this is the moment to ask is a design question, not a technical
      // one, and this screen currently answers it badly.
      _locate(event);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this event';
        _isLoading = false;
      });
    }
  }

  // The location seam the app was built with, so a test can hand this screen a
  // fake device. Without it, every one of the calls below throws
  // MissingPluginException under `flutter test` and this screen is untestable.
  LocationService get _location => context.read<EventsViewModel>().location;

  // The whole decision tree, in the order the OS forces on you. Every
  // branch ends somewhere the user can act, which is the actual exercise: the
  // happy path is four lines, the other three are the feature.
  Future<void> _locate(KaiEvent event) async {
    final location = _location;
    setState(() => _outcome = LocationOutcome.checking);

    try {
      // 1. Is location switched on at all? Nothing below matters if it is not.
      if (!await location.isServiceEnabled()) {
        if (!mounted) return;
        setState(() => _outcome = LocationOutcome.serviceOff);
        return;
      }

      // 2. What are we already allowed to do?
      var permission = await location.checkPermission();

      // 3. Never asked. This is the one call that puts a dialog on screen, and
      //    it only does anything if the manifest declares the permission.
      if (permission == LocationPermission.denied) {
        permission = await location.requestPermission();
      }
      if (!mounted) return;

      // 4. No, and stop asking. Only Settings can undo this.
      if (permission == LocationPermission.deniedForever) {
        setState(() => _outcome = LocationOutcome.deniedForever);
        return;
      }

      // 5. No, for now. We can offer to ask again later.
      if (permission == LocationPermission.denied) {
        setState(() => _outcome = LocationOutcome.denied);
        return;
      }

      // 6. Yes. Two calls and the feature exists. distanceBetween stays a
      //    direct call: it is the haversine formula in pure Dart, so it never
      //    touches the device and needs no seam.
      final position = await location.getCurrentPosition();
      final metres = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        event.lat,
        event.lng,
      );
      if (!mounted) return;
      setState(() {
        _metres = metres;
        _outcome = LocationOutcome.granted;
      });
    } catch (_) {
      // Permission is not a fix, and a plugin can fail for its own reasons.
      // Indoors, an emulator with no location set, or a slow first lock all
      // land here, and so does a widget test with no device under it.
      if (!mounted) return;
      setState(() => _outcome = LocationOutcome.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_event?.name ?? 'Kai Finder'),
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final event = _event;
    if (event == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(_error ?? 'Something went wrong'),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    // Scrollable, because this column is a fixed list of things whose heights
    // all move with the system font size. A 96pt emoji becomes 192pt at 2x
    // and the Eat button leaves the screen entirely.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(event.emoji, style: const TextStyle(fontSize: 96)),
          const SizedBox(height: 24),
          Text(event.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(event.location),
          const SizedBox(height: 16),
          // What the user sees is a pure function of the outcome, so
          // all four unhappy answers can be looked at without a device.
          DistanceView(
            outcome: _outcome,
            metres: _metres,
            onAsk: () => _locate(event),
            onOpenSettings: _outcome == LocationOutcome.serviceOff
                ? _location.openLocationSettings
                : _location.openAppSettings,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PortionsPill(event: event),
              const SizedBox(width: 12),
              // The same widget as the feed, in its third home in the app.
              // Star it here, go back, and the card and the badge already
              // know: all three watch one source of truth.
              FavouriteButton(event: event),
            ],
          ),
          const SizedBox(height: 24),
          // The same button as the feed, and it took one optional callback to
          // make it work here: this screen keeps its own copy of the event, so
          // it wants the freshly counted one back.
          EatButton(
            event: event,
            onEaten: (updated) => setState(() => _event = updated),
          ),
        ],
      ),
    );
  }
}
