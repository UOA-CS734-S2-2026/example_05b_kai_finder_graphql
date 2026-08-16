// The bottom navigation, and the deep link that has to survive it.
//
// Restructuring the router is exactly the kind of change that quietly breaks
// something three screens away, so the second test here is not about the new
// feature at all. It is about the old one still working.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/features/event_detail/event_detail_screen.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:kai_finder_graphql/features/map/map_screen.dart';
import 'package:kai_finder_graphql/main.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';

// Same idea as pumpFeed, but it can start anywhere in the app.
Future<void> pumpApp(WidgetTester tester, {String initialLocation = '/'}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => EventsViewModel(repo: FakeEventRepository())..load(),
      child: KaiFinderApp(
        initialLocation: initialLocation,
        themeMode: ThemeMode.light,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('every destination is visible without tapping anything', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Kai'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
  });

  testWidgets('the Map destination shows the map', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Map'));

    // NOT pumpAndSettle. The tile layer keeps asking for tiles that never
    // arrive in a test, so there is no frame where nothing is scheduled and
    // settling would run until the test timed out. A fixed pump is enough:
    // we are asking whether the screen changed, not whether it finished.
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Kai near you'), findsOneWidget);
  });

  testWidgets('the deep link still opens the event, with a way back', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: '/event/free-samosas');
    // The detail screen fetches its own event, so give the future a frame.
    await tester.pump();

    expect(find.byType(EventDetailScreen), findsOneWidget);
    // Twice: once in the app bar, once in the body. findsWidgets rather than
    // findsOneWidget, because the assertion is "it arrived", not "how often".
    expect(find.text('Free samosas'), findsWidgets);
    // The detail screen sits on top of the feed inside its branch, so the
    // back button exists. Losing it would mean the route table had been
    // flattened, which is the mistake this test is here to catch.
    expect(find.byType(BackButton), findsOneWidget);
  });
}
