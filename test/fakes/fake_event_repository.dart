import 'dart:async';

import 'package:kai_finder_graphql/data/models/kai_event.dart';
import 'package:kai_finder_graphql/data/repositories/event_repository.dart';

// Three events, shaped exactly like the ones the Kai server returns, and
// hard-coded so every run of every test sees the same numbers. A test that
// depends on what is actually on campus today is not a test.
const samosas = KaiEvent(
  id: 'free-samosas',
  name: 'Free samosas',
  location: 'City Campus quad',
  emoji: '🥟',
  portionsLeft: 12,
  lat: -36.8517,
  lng: 174.7687,
);

const pizza = KaiEvent(
  id: 'leftover-pizza',
  name: 'Leftover pizza',
  location: 'Engineering courtyard',
  emoji: '🍕',
  portionsLeft: 5,
  lat: -36.8527,
  lng: 174.7666,
);

const kaiBowl = KaiEvent(
  id: 'kai-bowls',
  name: 'Kai bowls',
  location: 'Kate Edger Commons',
  emoji: '🍲',
  portionsLeft: 20,
  lat: -36.8523,
  lng: 174.7684,
);

// A fourth event, and the only one that knows who posted it.
//
// The three above deliberately do not, because postedByName is nullable and a
// feed can legally arrive without it: a query that did not select postedBy is
// a valid query. Keeping the default three poster-less means every inherited
// test still describes the screen it was written against, and the poster line
// gets tested on purpose rather than by accident.
const sausageSizzle = KaiEvent(
  id: 'sausage-sizzle',
  name: 'Sausage sizzle',
  location: 'Engineering courtyard',
  emoji: '🌭',
  portionsLeft: 40,
  lat: -36.8527,
  lng: 174.7666,
  postedByName: 'Priya',
  postedByDept: 'Engineering',
);

// A stand-in for the real repository. It implements the same three methods,
// so the view model cannot tell the difference, and it answers instantly from
// a list instead of slowly from a server that has to be running.
//
// This is the whole payoff of Lecture 05's repository seam: the view model
// only ever knew how to ask, so anything that can answer will do.
class FakeEventRepository implements EventRepository {
  // `events` defaults to the three canned ones. Pass an empty list and you
  // have the state the app spends most of its mornings in, which turns out to
  // be the one nobody had a screen for.
  FakeEventRepository({this.shouldThrow = false, List<KaiEvent>? events})
    : _neverAnswers = false,
      events = events ?? const [samosas, pizza, kaiBowl];

  // Answers nothing, ever. A screen waiting on this one stays in its loading
  // state for as long as the test cares to look at it, which is the only way
  // to hold a spinner still and take a proper look at it.
  FakeEventRepository.neverCompletes()
    : shouldThrow = false,
      _neverAnswers = true,
      events = const [samosas, pizza, kaiBowl];

  // The error path needs the fetch to fail on purpose, and this is the
  // cheapest way to ask for that.
  final bool shouldThrow;

  // Whatever this fake should answer with. Usually three events, sometimes
  // none.
  final List<KaiEvent> events;

  final bool _neverAnswers;

  @override
  Future<List<KaiEvent>> fetchEvents() async {
    if (_neverAnswers) return Completer<List<KaiEvent>>().future;
    if (shouldThrow) throw Exception('boom');
    // A fresh, growable copy every call, exactly like the real one, which
    // builds its list out of freshly decoded JSON. Handing back the same
    // const list twice would let one test's sort leak into the next.
    return List.of(events);
  }

  // Nothing in this lecture calls these two, but `implements` is a promise
  // about the whole interface, so they have to exist.
  @override
  Future<KaiEvent> fetchEvent(String id) async =>
      [samosas, pizza, kaiBowl].firstWhere((event) => event.id == id);

  @override
  Future<KaiEvent> eat(String id) => fetchEvent(id);
}
