// Empty, error, offline: the three states nobody demos, and now the three
// states nobody can break without the build noticing.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/data/repositories/event_repository.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:kai_finder_graphql/features/feed/kai_home_page.dart';
import 'package:kai_finder_graphql/widgets/empty_state.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'fakes/fake_event_repository.dart';
import 'kai_home_page_test.dart' show pumpFeed;

class MockEventRepository extends Mock implements EventRepository {}

void main() {
  testWidgets('an empty feed explains itself instead of going blank', (
    tester,
  ) async {
    await pumpFeed(tester, repo: FakeEventRepository(events: const []));

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('No free kai right now'), findsOneWidget);
    // One useful action, not a shrug.
    expect(find.text('Turn on alerts'), findsOneWidget);

    // The two states it must not be mistaken for.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(ErrorView), findsNothing);
  });

  testWidgets('the error state says what to do, and Try again really does', (
    tester,
  ) async {
    final repo = MockEventRepository();
    when(() => repo.fetchEvents()).thenThrow(Exception('boom'));

    await pumpFeed(tester, repo: repo);

    expect(find.text('Could not reach the Kai server'), findsOneWidget);
    expect(find.textContaining('connection may have dropped'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();

    // Once on load, once on the retry. A button that looks like it retried is
    // not the same as a button that did, and only verify can tell them apart.
    verify(() => repo.fetchEvents()).called(2);
  });

  // The offline rule, without a single widget. Load, lose the server, load
  // again: the listings survive and the view model says they are old.
  test('a failed refresh keeps the listings and flags them stale', () async {
    final repo = MockEventRepository();
    when(() => repo.fetchEvents()).thenAnswer((_) async => [samosas, pizza]);

    final vm = EventsViewModel(repo: repo);
    await vm.load();

    expect(vm.events, hasLength(2));
    expect(vm.isStale, isFalse);

    when(() => repo.fetchEvents()).thenThrow(Exception('offline'));
    await vm.load();

    expect(vm.events, hasLength(2), reason: 'cached listings are still useful');
    expect(vm.isStale, isTrue);
    expect(vm.error, isNull, reason: 'an error screen would hide real data');
  });

  testWidgets('the stale banner appears over the cached listings', (
    tester,
  ) async {
    final repo = MockEventRepository();
    when(() => repo.fetchEvents()).thenAnswer((_) async => [samosas, pizza]);
    final vm = EventsViewModel(repo: repo);
    await vm.load();

    when(() => repo.fetchEvents()).thenThrow(Exception('offline'));
    await vm.load();

    await pumpFeedWith(tester, vm);

    expect(find.byType(StaleBanner), findsOneWidget);
    expect(find.textContaining('last listings we got'), findsOneWidget);
    expect(find.text('Free samosas'), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
  });
}

// Most tests hand pumpFeed a repository and let it build the view model.
// This one needs a view model with a history behind it, so it pumps one that
// is already in the state under test.
Future<void> pumpFeedWith(WidgetTester tester, EventsViewModel vm) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider<EventsViewModel>.value(
        value: vm,
        child: const Scaffold(body: EventsFeed()),
      ),
    ),
  );
  await tester.pump();
}
