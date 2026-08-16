import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'features/alerts/alerts_screen.dart';
import 'features/event_detail/event_detail_screen.dart';
import 'features/feed/events_view_model.dart';
import 'features/feed/kai_home_page.dart';
import 'features/map/map_screen.dart';
import 'features/shell/kai_shell.dart';

void main() {
  // Hang the view model above every screen, so any widget in the app can
  // reach it without a single value being passed down by hand. Above the
  // router too, which is what makes both screens see the same stars.
  runApp(
    ChangeNotifierProvider(
      create: (_) => EventsViewModel()..load(),
      child: const KaiFinderApp(),
    ),
  );
}

// The route table: URLs mapped to screens, with the parameter in the path.
// Navigation stops being Navigator.push calls scattered through the widgets
// and becomes data, in one place you can read.
// initialLocation is what makes the deep link testable: point it at
// '/event/free-samosas', hot restart, and the app opens on the samosas with a
// working back button, having fetched them itself.
GoRouter createRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    // Three destinations, three branches, each with a Navigator of its own.
    // The shell draws the bar; the branches draw the screens.
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          KaiShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const KaiHomePage(),
              // A CHILD of '/', so going to /event/free-samosas puts the
              // detail screen ON TOP of the feed. That is where the back
              // button comes from: nobody asked for one, the shape of the
              // table produced it. Still true inside a branch.
              routes: [
                GoRoute(
                  path: 'event/:id',
                  builder: (context, state) =>
                      EventDetailScreen(id: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            // The map has an address of its own, so it can still be linked to,
            // and now it also has a tab, so it can be found.
            GoRoute(
              path: '/map',
              builder: (context, state) => const MapScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/alerts',
              builder: (context, state) => const AlertsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

// Our seed. Every colour in the app, in both themes, comes out of this one
// value, which is why picking it is a branding decision rather than a styling
// one. This is the course green.
const kSeedColour = Color(0xFF01913A);

// One theme builder, called twice. The app bars used to hard-code
// colorScheme.inversePrimary in three separate files, which is a colour picked
// for the light theme and then inherited by the dark one out of habit.
// primaryContainer and onPrimaryContainer are a guaranteed tone pair: tone 90
// on tone 10 in light, tone 30 on tone 90 in dark, both clearing the contrast
// ratio because Material chose them together.
ThemeData kaiTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColour,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
    ),
  );
}

// The favourite star stays gold, because a gold star means something to
// everyone and throwing that away would be a worse design than a slightly
// off-palette yellow. It just has to be a DIFFERENT gold in each theme:
// amber.shade700 is legible on a light surface, amber.shade300 on a dark one.
// Semantic colour is one of the few honest reasons to leave the scheme, and
// "I liked it" is not one of the others.
Color kStarColour(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.amber.shade300
    : Colors.amber.shade700;

class KaiFinderApp extends StatefulWidget {
  const KaiFinderApp({
    super.key,
    this.initialLocation = '/',
    this.themeMode = ThemeMode.system,
  });

  // Point this at '/event/free-samosas', hot restart, and something else has
  // sent the user straight to a screen. That is all a notification tap is.
  final String initialLocation;

  // A seam, like initialLocation and like GraphQLService's endpoint. The app
  // always follows the operating system; a test needs to be able to say which
  // theme it is looking at, because a palette that passes in one routinely
  // fails in the other.
  final ThemeMode themeMode;

  @override
  State<KaiFinderApp> createState() => _KaiFinderAppState();
}

class _KaiFinderAppState extends State<KaiFinderApp> {
  // Built once and kept. A router rebuilt on every frame would forget where
  // the user is standing.
  late final GoRouter _router = createRouter(
    initialLocation: widget.initialLocation,
  );

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Kai Finder',
      // One seed colour, and Material derives a whole palette from it.
      theme: kaiTheme(Brightness.light),
      // Dark mode does not invent new colours. It picks DIFFERENT TONES from
      // the SAME palettes: primary moves from tone 40 to tone 80, containers
      // flip from 90 to 30. One seed, two themes, contrast guaranteed by the
      // tone pairs in both.
      darkTheme: kaiTheme(Brightness.dark),
      // Respect the operating system. Users who chose dark mode chose it for a
      // reason, and it is not our business to argue.
      themeMode: widget.themeMode,
      routerConfig: _router,
    );
  }
}
