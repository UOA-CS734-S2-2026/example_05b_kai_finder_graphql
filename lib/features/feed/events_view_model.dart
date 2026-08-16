import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models/kai_event.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/services/location_service.dart';
import '../location/campus.dart';

// State, plus the rules for changing it. No widgets, no context.
class EventsViewModel extends ChangeNotifier {
  EventsViewModel({EventRepository? repo, LocationService? location})
    : repo = repo ?? EventRepository(),
      location = location ?? const LocationService();

  // The view model asks the repository. It has never heard of HTTP.
  final EventRepository repo;

  // Both seams are public so the screens below can reach the same instances
  // the app was built with, and so a test can swap either one.
  final LocationService location;

  // The three states every screen that fetches has to answer for.
  bool isLoading = false;
  String? error;
  List<KaiEvent> events = [];

  final Set<String> _favouriteIds = {};

  bool isFavourite(String id) => _favouriteIds.contains(id);
  int get favouriteCount => _favouriteIds.length;

  // The detail screen is handed an id out of the URL, not an event object, so
  // something has to be able to turn one into the other.
  KaiEvent byId(String id) => events.firstWhere((event) => event.id == id);

  void toggleFavourite(String id) {
    if (!_favouriteIds.remove(id)) {
      _favouriteIds.add(id);
    }
    notifyListeners(); // the entire trick
  }

  // True when the listings on screen came from a fetch that has since stopped
  // working. On mobile, offline is weather rather than failure: the honest
  // answer is to keep showing what we have and say how old it is.
  bool isStale = false;

  Future<void> load() async {
    // Only blank the screen if there is nothing to blank. A refresh that
    // already has listings keeps them up while it works, and RefreshIndicator
    // draws its own spinner over the top.
    isLoading = events.isEmpty;
    error = null;
    notifyListeners();
    try {
      events = await repo.fetchEvents();
      isStale = false;
    } catch (e) {
      if (events.isEmpty) {
        // Nothing cached, so there is genuinely nothing to show. This is the
        // one case that earns a whole error screen.
        error = 'Could not reach the Kai server';
      } else {
        // We had listings a moment ago. Throwing them away and showing a
        // cloud-off icon would be strictly less useful than keeping them and
        // admitting they might be out of date.
        isStale = true;
      }
    }
    isLoading = false;
    notifyListeners();
  }

  // The POST comes back with that one event, freshly counted, so swap
  // it in and tell the listeners. Calling load() again would work too, and
  // would also throw the whole feed away and put a spinner over the screen for
  // a third of a second, to learn one number we were just handed.
  //
  // The throw is deliberate: the widget that started this is the one that knows
  // how to apologise to the user.
  Future<KaiEvent> eat(String id) async {
    final updated = await repo.eat(id);
    events = [for (final event in events) event.id == id ? updated : event];
    notifyListeners();
    return updated;
  }

  // How far away each event is, in metres, once we have been told where the
  // phone is. Null until then, which is also what "the user said no" looks
  // like: no distances, feed in whatever order the server sent it.
  Map<String, double>? distances;

  // The user said no, for now. Not an error, and not the end of the feature.
  bool locationDenied = false;

  // The user said no and the OS will not ask again. Only Settings can undo it,
  // so this is the one case where "try again" would be a lie.
  bool locationDeniedForever = false;

  // Where the distances are measured FROM. Null means the phone told us;
  // a building name means the user did, because the phone was not allowed to.
  String? distanceOrigin;

  // Called only AFTER the user has opted in on our own priming screen. That
  // ordering is the whole point: by the time the OS dialog appears, the user
  // already knows what it is for and has said yes once.
  Future<void> useMyLocation() async {
    var permission = await location.checkPermission();
    if (permission == LocationPermission.denied) {
      // The one call that puts the system dialog on screen, and it only does
      // anything because the manifest declares the permission. On iOS it
      // fires once per install, ever.
      permission = await location.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      locationDenied = true;
      locationDeniedForever = true;
      notifyListeners();
      return;
    }
    if (permission == LocationPermission.denied) {
      locationDenied = true;
      notifyListeners();
      return;
    }

    // A real conversation with the operating system, over a method channel,
    // which is why it is a Future.
    final position = await location.getCurrentPosition();
    _sortFrom(position.latitude, position.longitude, origin: null);
    locationDenied = false;
    locationDeniedForever = false;
    notifyListeners();
  }

  // The manual fallback. The user picked a building off a list, so we know
  // roughly where they are without the OS ever being involved.
  void sortFromBuilding(CampusBuilding building) {
    _sortFrom(building.lat, building.lng, origin: building.name);
    notifyListeners();
  }

  // The other manual fallback, for the user who will not pick a building
  // either. A to Z is not as useful as distance, and it is a great deal more
  // useful than the order the server happened to send.
  void sortAlphabetically() {
    distances = null;
    distanceOrigin = null;
    // A COPY, then sort. The list came from the repository, and sorting it in
    // place assumes it is ours and that it is growable. Neither is promised,
    // and an unmodifiable list throws on .sort().
    events = [...events]..sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  // How many listings are at each building, so the picker can say so rather
  // than sending the user to an empty courtyard.
  int listingsNear(CampusBuilding building) => events
      .where(
        (event) =>
            event.isActive &&
            Geolocator.distanceBetween(
                  building.lat,
                  building.lng,
                  event.lat,
                  event.lng,
                ) <=
                kBuildingRadiusMetres,
      )
      .length;

  void _sortFrom(double lat, double lng, {required String? origin}) {
    distances = {
      for (final event in events)
        event.id: Geolocator.distanceBetween(lat, lng, event.lat, event.lng),
    };
    distanceOrigin = origin;
    events = [...events]
      ..sort((a, b) => distances![a.id]!.compareTo(distances![b.id]!));
  }
}
