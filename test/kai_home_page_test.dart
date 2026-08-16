// Widget tests for the feed screen.
//
// A widget test is a unit test where the unit is UI. No emulator and no
// pixels on a screen: a headless test environment builds the real widget
// tree at a real size and delivers synthetic taps, at very nearly the speed
// of the unit tests above.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/data/repositories/event_repository.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:kai_finder_graphql/features/feed/kai_home_page.dart';
import 'package:kai_finder_graphql/main.dart';
import 'package:kai_finder_graphql/widgets/event_card_skeleton.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';

final fake = FakeEventRepository();
final neverCompletes = FakeEventRepository.neverCompletes();

// The real app, wired up the way main() wires it, with the repository swapped
// underneath. Every test below starts here, so the setup is written once.
Future<void> pumpFeed(
  WidgetTester tester, {
  EventRepository? repo,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => EventsViewModel(repo: repo ?? fake)..load(),
      child: KaiFinderApp(themeMode: themeMode),
    ),
  );
  // One frame. Not pumpAndSettle: two of the tests below are looking at a
  // screen that has not finished, and settling would wait for an ending that
  // never comes.
  await tester.pump();
}

void main() {
  testWidgets('shows events', (tester) async {
    await pumpFeed(tester);

    // One line, and it proves the view model, the provider wiring, the list
    // builder and the card all cooperate.
    expect(find.text('Free samosas'), findsOneWidget);
  });

  testWidgets('favourite flips', (tester) async {
    await pumpFeed(tester);

    await tester.tap(find.byIcon(Icons.star_border).first);
    // Nothing repaints until you pump. Without this line we would be
    // asserting on the frame from before the tap.
    await tester.pump();

    // Three events, one of them now starred, so two hollow stars are left.
    // Counting the filled ones instead would also count the app bar's badge,
    // which has worn one all along.
    expect(find.byIcon(Icons.star_border), findsNWidgets(2));
  });

  testWidgets('error state renders', (tester) async {
    await pumpFeed(tester, repo: FakeEventRepository(shouldThrow: true));

    expect(find.text('Could not reach the Kai server'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('loading shows a skeleton of the list that is coming', (
    tester,
  ) async {
    await pumpFeed(tester, repo: neverCompletes);

    // ONE pump, no settle. pumpAndSettle runs frames until nothing is
    // scheduled, and the screen under test is deliberately unfinished.
    //
    // This test used to look for a CircularProgressIndicator. Deleting the
    // spinner broke it, which is exactly what a test describing the old
    // screen should do.
    expect(find.byType(EventCardSkeleton), findsNWidgets(4));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  // The two tests below guard the one visible difference GraphQL made to this
  // app. Over REST the feed had an id for the poster and nothing else, so
  // there was no line to draw without a second request per card.

  testWidgets('the poster is named when the query asked for one', (
    tester,
  ) async {
    await pumpFeed(
      tester,
      repo: FakeEventRepository(events: const [sausageSizzle]),
    );

    expect(find.text('Posted by Priya, Engineering'), findsOneWidget);
    // And the screen reader hears it too. The subtitle sits inside an
    // ExcludeSemantics, so a visible line is not automatically a spoken one.
    expect(
      find.bySemanticsLabel(RegExp('posted by Priya from Engineering')),
      findsOneWidget,
    );
  });

  testWidgets('and nothing is drawn when it did not', (tester) async {
    // The default three fakes have no poster, which is what a feed looks like
    // when the query left postedBy out. Nothing should say "Posted by null".
    await pumpFeed(tester);

    expect(find.byType(PostedBy), findsNothing);
    expect(find.textContaining('Posted by'), findsNothing);
  });
}
