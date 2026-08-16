import 'package:geolocator/geolocator.dart';

// Everything the app needs from the device's location hardware, behind one
// ordinary Dart class.
//
// `Geolocator`'s methods are static, and static calls are not a seam: under
// `flutter test` there is no device and no plugin, so every one of them throws
// MissingPluginException and any widget that touches location becomes
// untestable. Wrapping them in instance methods costs six lines and buys back
// the whole screen, exactly the way `GraphQLService` takes a `GraphQLClient`
// so the tests can hand it a mock one.
//
// Nothing here is abstract on purpose. mocktail can mock a concrete class, and
// a hand-written fake only has to `implements LocationService`.
class LocationService {
  const LocationService();

  /// Is location switched on for the whole device? Nothing else matters if not.
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  /// What are we already allowed to do, without asking?
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  /// The one call that puts the operating system's dialog on screen. On iOS it
  /// fires once per install, ever, which is why WHEN you call it is a design
  /// decision and not an implementation detail.
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  /// A real conversation with the OS over a method channel, hence the Future.
  Future<Position> getCurrentPosition() => Geolocator.getCurrentPosition();

  /// The road back for a user who said no forever.
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// The road back for a device with location switched off entirely.
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

// Deliberately NOT wrapped: `Geolocator.distanceBetween` is the haversine
// formula in pure Dart. It never touches the device, so it works fine in a
// test and does not need a seam.
