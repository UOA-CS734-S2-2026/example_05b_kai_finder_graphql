// The same two tests as events_view_model_test.dart, written with mocktail.
//
// Compare the two files. There is no fake class here to write, or to keep in
// step with the interface: one line declares the mock, and each test says
// what it wants back. In exchange, the stubbing is repeated per test.

import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/data/repositories/event_repository.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';
import 'package:mocktail/mocktail.dart';

import 'fakes/fake_event_repository.dart';

// The whole class. Mock brings the machinery, EventRepository brings the
// shape, and the body stays empty.
class MockEventRepository extends Mock implements EventRepository {}

void main() {
  late MockEventRepository repo;

  setUp(() => repo = MockEventRepository());

  test('load() fills events', () async {
    // Note the closures: `when` takes a function, not a call, because Dart
    // cannot intercept a call that has already happened.
    when(() => repo.fetchEvents()).thenAnswer((_) async => [samosas, pizza]);

    final vm = EventsViewModel(repo: repo);
    await vm.load();

    expect(vm.events.length, 2);
    // The assertion the hand-rolled fake could not make without bookkeeping
    // of its own: a refactor that fetches twice, and hammers the server,
    // fails here.
    verify(() => repo.fetchEvents()).called(1);
  });

  test('load() reports failure', () async {
    when(() => repo.fetchEvents()).thenThrow(Exception('down'));

    final vm = EventsViewModel(repo: repo);
    await vm.load();

    expect(vm.error, 'Could not reach the Kai server');
  });
}
