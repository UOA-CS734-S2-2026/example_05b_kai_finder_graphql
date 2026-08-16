// The text twin, as a test.
//
// You cannot assert on what TalkBack says out loud, but you can assert on the
// semantics tree it reads from, and that is close enough to catch the thing
// that actually goes wrong: somebody adds a field to the card and forgets it
// exists for anyone who cannot see it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/features/feed/kai_home_page.dart';

import 'fakes/fake_event_repository.dart';
import 'kai_home_page_test.dart' show pumpFeed;

void main() {
  testWidgets('each card is one sentence, not six fragments', (tester) async {
    final handle = tester.ensureSemantics();

    await pumpFeed(tester);

    // Everything the eye gets from the card, in the order a person would say
    // it. No distance yet: nobody has asked for location.
    expect(
      find.bySemanticsLabel('Free samosas, City Campus quad, 12 portions left'),
      findsOneWidget,
    );
    // Every event, not just the first.
    expect(find.bySemanticsLabel(RegExp('portions left')), findsNWidgets(3));

    handle.dispose();
  });

  testWidgets('the star says which card it belongs to, and its state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpFeed(tester);

    // Three cards, three stars, and each one names its own event. The old
    // tooltip said "Favourite" on all three, which is technically a label and
    // practically useless in a list.
    expect(
      find.bySemanticsLabel('Add Free samosas to favourites'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('to favourites')),
      findsNWidgets(3),
    );

    // Star it, and the label reports the new state rather than the action
    // that got you here.
    await tester.tap(find.byIcon(Icons.star_border).first);
    await tester.pump();
    expect(
      find.bySemanticsLabel('Remove Free samosas from favourites'),
      findsOneWidget,
    );

    handle.dispose();
  });

  // The label is a pure function, so the wording can be pinned down without a
  // widget tree at all.
  test('the spoken label spells out its units', () {
    expect(
      spokenLabel(samosas, 240),
      'Free samosas, City Campus quad, about 240 metres away, 12 portions left',
    );
    expect(
      spokenLabel(pizza, 2400),
      'Leftover pizza, Engineering courtyard, about 2.4 kilometres away, '
      '5 portions left',
    );
  });
}
