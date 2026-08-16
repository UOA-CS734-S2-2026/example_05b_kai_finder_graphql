// The permission choreography, both branches.
//
// This is the file that could not have been written against the app as the
// testing lecture left it. Every call in here used to be a static
// `Geolocator.something()`, which under `flutter test` throws
// MissingPluginException, so the entire flow was untestable. One injectable
// LocationService later, both branches are ordinary widget tests.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kai_finder_graphql/data/services/location_service.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:kai_finder_graphql/features/feed/kai_home_page.dart';
import 'package:kai_finder_graphql/features/location/location_fallback_sheet.dart';
import 'package:kai_finder_graphql/features/location/location_priming_sheet.dart';
import 'package:kai_finder_graphql/main.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';

class MockLocationService extends Mock implements LocationService {}

// A position is a big constructor and every test needs one, so it lives here
// rather than four times over.
Position atCampus({double lat = -36.8523, double lng = 174.7691}) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: DateTime.utc(2026, 8, 2),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

Future<void> pumpFeedWithLocation(
  WidgetTester tester,
  LocationService location,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) =>
          EventsViewModel(repo: FakeEventRepository(), location: location)
            ..load(),
      child: const KaiFinderApp(themeMode: ThemeMode.light),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('the OS is never asked before the user has been', (tester) async {
    final location = MockLocationService();

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();

    // Our screen, in our words, with the honest scope on it.
    expect(find.byType(LocationPrimingSheet), findsOneWidget);
    expect(find.text('Find kai near you'), findsOneWidget);
    expect(find.text('We never store your movements'), findsOneWidget);

    // And the part that matters: the system dialog has NOT been fired. On iOS
    // that call is a one-shot, so firing it here would have spent it before
    // the user knew what it was for.
    verifyNever(() => location.requestPermission());
    verifyNever(() => location.getCurrentPosition());
  });

  testWidgets('"Not now" costs nothing at all', (tester) async {
    final location = MockLocationService();

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now - browse without it'));
    await tester.pumpAndSettle();

    verifyNever(() => location.requestPermission());
    // No banner, no fallback, no scolding. The feed is exactly as it was.
    expect(find.byType(LocationOffBanner), findsNothing);
    expect(find.byType(LocationFallbackSheet), findsNothing);
  });

  testWidgets('opting in asks the OS, and yes gives you distances', (
    tester,
  ) async {
    final location = MockLocationService();
    when(() => location.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    when(() => location.requestPermission())
        .thenAnswer((_) async => LocationPermission.whileInUse);
    when(() => location.getCurrentPosition())
        .thenAnswer((_) async => atCampus());

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable location'));
    await tester.pumpAndSettle();

    verify(() => location.requestPermission()).called(1);
    expect(find.textContaining('m away'), findsWidgets);
    expect(find.byType(LocationOffBanner), findsNothing);
  });

  testWidgets('no still works: a building picker, and distances from it', (
    tester,
  ) async {
    final location = MockLocationService();
    when(() => location.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    when(() => location.requestPermission())
        .thenAnswer((_) async => LocationPermission.denied);

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable location'));
    await tester.pumpAndSettle();

    // Not a dead end and not a nag: a list of buildings, with the listing
    // counts so nobody walks to an empty courtyard.
    expect(find.byType(LocationFallbackSheet), findsOneWidget);
    expect(find.text('Choose your building'), findsOneWidget);
    expect(find.text('Engineering (401)'), findsOneWidget);
    expect(find.text('no listings'), findsWidgets);
    expect(find.text('Just sort them A to Z'), findsOneWidget);

    await tester.tap(find.text('Engineering (401)'));
    await tester.pumpAndSettle();

    // The feature works. The app just had to ask a person instead of a GPS.
    expect(find.textContaining('m away'), findsWidgets);
    expect(
      find.text('Location is off - distances are from Engineering (401)'),
      findsOneWidget,
    );
  });

  testWidgets('denied forever offers Settings, and only then', (tester) async {
    final location = MockLocationService();
    when(() => location.checkPermission())
        .thenAnswer((_) async => LocationPermission.deniedForever);

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable location'));
    await tester.pumpAndSettle();

    // The OS will not show its dialog again, so "try again" would be a lie
    // and Settings is the only honest route back.
    verifyNever(() => location.requestPermission());
    expect(
      find.text('Changed your mind? Enable location in Settings'),
      findsOneWidget,
    );
  });

  testWidgets('A to Z is there for the user who will not pick a building', (
    tester,
  ) async {
    final location = MockLocationService();
    when(() => location.checkPermission())
        .thenAnswer((_) async => LocationPermission.denied);
    when(() => location.requestPermission())
        .thenAnswer((_) async => LocationPermission.denied);

    await pumpFeedWithLocation(tester, location);
    await tester.tap(find.byKey(const Key('sortByDistance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Just sort them A to Z'));
    await tester.pumpAndSettle();

    expect(
      find.text('Location is off - showing buildings A-Z instead'),
      findsOneWidget,
    );
    // Free samosas, Kai bowls, Leftover pizza. Not as good as distance, and a
    // great deal better than whatever order the server happened to send.
    final names = tester
        .widgetList<Text>(find.descendant(
          of: find.byType(ListTile),
          matching: find.byType(Text),
        ))
        .map((t) => t.data)
        .whereType<String>()
        .where((s) => s.startsWith(RegExp('[A-Z]')))
        .toList();
    expect(names.first, 'Free samosas');
  });
}
