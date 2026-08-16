import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// The bar along the bottom, and the only navigation this app has.
//
// The map used to live behind a small icon in the app bar. NN/g measured that
// pattern in 2016: hiding navigation cut content discoverability almost in
// half and made people measurably slower. Material's guidance since then has
// been a visible bar with three to five destinations, and the test of whether
// you have it right is simple. Can a stranger see everything the app does
// without tapping anything?
//
// StatefulShellRoute.indexedStack does the work. Each destination is a branch
// with its own Navigator, so switching tabs keeps each tab's scroll position
// and history, and the detail screen still stacks on top of the feed the way
// it always did.
class KaiShell extends StatelessWidget {
  const KaiShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        // initialLocation: true on a re-tap of the current destination pops
        // that branch back to its root, which is what every phone does and
        // what everyone expects.
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: 'Kai',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
        ],
      ),
    );
  }
}
