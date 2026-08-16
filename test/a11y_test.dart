// The accessibility guidelines, as tests.
//
// Lecture 06 was a design checklist: 48x48 tap targets, readable contrast,
// labels a screen reader can announce. flutter_test ships those as matchers,
// so they stop being things somebody has to remember during review and
// become things the build will not go green without.
//
// Two things make this file worth more than the three tests it started as.
// All FOUR guidelines, in BOTH themes: a palette that clears the contrast
// ratio in light mode routinely fails in dark, because the theme moved every
// colour and nobody re-checked. And the guidelines run against the screens
// this lab BUILT, not only the one it inherited. Guarding somebody else's
// finished work is easy; the empty state and the Alerts tab are ours.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kai_finder_graphql/features/alerts/alerts_screen.dart';
import 'package:kai_finder_graphql/features/location/location_priming_sheet.dart';
import 'package:kai_finder_graphql/main.dart' show kaiTheme;

import 'fakes/fake_event_repository.dart';
import 'kai_home_page_test.dart' show pumpFeed;

typedef PumpScreen = Future<void> Function(WidgetTester tester, ThemeMode mode);

void main() {
  // The inherited feed, in both themes.
  guidelinesFor(
    'the feed',
    (tester, mode) => pumpFeed(tester, themeMode: mode),
    themes: const [ThemeMode.light, ThemeMode.dark],
  );

  // The empty state, which is ours, and is what most users see first.
  guidelinesFor(
    'the empty feed',
    (tester, mode) => pumpFeed(
      tester,
      repo: FakeEventRepository(events: const []),
      themeMode: mode,
    ),
  );

  // The priming sheet. New UI, so its tap targets and its labels are ours,
  // and it is the screen a user meets at the most consequential moment in
  // the app.
  guidelinesFor(
    'the priming sheet',
    (tester, mode) => tester.pumpWidget(
      MaterialApp(
        theme: kaiTheme(
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        ),
        home: const Scaffold(body: LocationPrimingSheet()),
      ),
    ),
  );

  // The Alerts tab, also ours, with the only button on it.
  guidelinesFor(
    'the alerts tab',
    (tester, mode) => tester.pumpWidget(
      MaterialApp(
        theme: kaiTheme(
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        ),
        home: const AlertsScreen(),
      ),
    ),
  );
}

// One set of four guidelines, per theme. A failure names the guideline AND
// the screen AND the theme, which is most of the debugging done before you
// have opened the message.
void guidelinesFor(
  String screen,
  PumpScreen pump, {
  List<ThemeMode> themes = const [ThemeMode.light],
}) {
  for (final mode in themes) {
    final themeName = mode == ThemeMode.dark ? 'dark' : 'light';
    final where = themes.length > 1 ? '$screen, $themeName' : screen;

    // Semantics are not built during an ordinary widget test, because nothing
    // has asked for them. ensureSemantics turns the tree on, and the handle
    // has to be disposed afterwards or the test leaks it.
    Future<void> check(
      WidgetTester tester,
      AccessibilityGuideline guideline,
    ) async {
      final handle = tester.ensureSemantics();

      await pump(tester, mode);
      await tester.pump();
      await expectLater(tester, meetsGuideline(guideline));

      handle.dispose();
    }

    // Android's number, and the one Lecture 06 put on a slide.
    testWidgets('$where: every tap target is big enough to hit', (
      tester,
    ) async {
      await check(tester, androidTapTargetGuideline);
    });

    // Apple's, the same idea at 44 by 44. Cross-platform app, so both.
    testWidgets('$where: every tap target clears the iOS minimum', (
      tester,
    ) async {
      await check(tester, iOSTapTargetGuideline);
    });

    testWidgets('$where: every label has enough contrast to read', (
      tester,
    ) async {
      await check(tester, textContrastGuideline);
    });

    testWidgets('$where: every tap target says what it is', (tester) async {
      await check(tester, labeledTapTargetGuideline);
    });
  }
}
