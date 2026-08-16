// Dynamic type, as a test.
//
// Users can double their system font size, and plenty do. A layout that
// truncates, overlaps or overflows at 2x is a failure, and it is the kind of
// failure nobody finds by looking at their own phone.
//
// A RenderFlex overflow is an exception like any other, so the assertion is
// one line and the yellow-and-black striped box becomes a red build.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/features/alerts/alerts_screen.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:kai_finder_graphql/main.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';
import 'kai_home_page_test.dart' show pumpFeed;

void main() {
  // MediaQuery inside MaterialApp is built from the view, not from anything
  // you wrap around the app, so the scale has to be set on the view itself.
  void doubleTheText(WidgetTester tester) {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('the feed survives double text', (tester) async {
    doubleTheText(tester);

    await pumpFeed(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Free samosas'), findsOneWidget);
  });

  testWidgets('the empty state survives double text', (tester) async {
    doubleTheText(tester);

    await pumpFeed(tester, repo: FakeEventRepository(events: const []));

    expect(tester.takeException(), isNull);
    expect(find.text('No free kai right now'), findsOneWidget);
  });

  testWidgets('the Alerts screen survives double text', (tester) async {
    doubleTheText(tester);

    await tester.pumpWidget(const MaterialApp(home: AlertsScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('Turn on alerts'), findsOneWidget);
  });

  testWidgets('the detail screen survives double text', (tester) async {
    doubleTheText(tester);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => EventsViewModel(repo: FakeEventRepository())..load(),
        child: const KaiFinderApp(
          initialLocation: '/event/free-samosas',
          themeMode: ThemeMode.light,
        ),
      ),
    );
    // Two frames: one for the router, one for the screen's own fetch.
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('City Campus quad'), findsOneWidget);
  });
}
