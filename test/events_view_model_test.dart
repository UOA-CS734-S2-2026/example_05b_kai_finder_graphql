// Unit tests for EventsViewModel.
//
// No widgets, no device, no server. `flutter test` runs these headless on
// your own machine, and the whole file finishes in well under a second.

import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/features/feed/events_view_model.dart';

import 'fakes/fake_event_repository.dart';

void main() {
  test('load() fills events', () async {
    final vm = EventsViewModel(repo: FakeEventRepository());

    await vm.load();

    expect(vm.events.length, 3);
    expect(vm.isLoading, isFalse);
    expect(vm.error, isNull);
  });

  // The state everybody forgets, and the one Lecture 06 said nobody demos.
  // A robot checks it now, so the error screen cannot quietly stop working.
  test('load() reports failure', () async {
    final vm = EventsViewModel(repo: FakeEventRepository(shouldThrow: true));

    await vm.load();

    expect(vm.error, 'Could not reach the Kai server');
    expect(vm.events, isEmpty);
  });

  test('favouriting is a toggle, and the count follows it', () async {
    final vm = EventsViewModel(repo: FakeEventRepository());
    await vm.load();

    expect(vm.favouriteCount, 0);
    expect(vm.isFavourite(samosas.id), isFalse);

    vm.toggleFavourite(samosas.id);
    expect(vm.isFavourite(samosas.id), isTrue);
    expect(vm.favouriteCount, 1);

    // The same tap again takes it back off, and leaves the others alone.
    vm.toggleFavourite(pizza.id);
    vm.toggleFavourite(samosas.id);
    expect(vm.isFavourite(samosas.id), isFalse);
    expect(vm.isFavourite(pizza.id), isTrue);
    expect(vm.favouriteCount, 1);
  });
}
