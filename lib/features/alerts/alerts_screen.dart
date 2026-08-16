import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';

// The third destination, and it has nothing in it. That is not a reason to
// ship a blank rectangle: this is the screen most users will see first and
// most often, so it is the one that has to explain itself.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      // Centred when there is room, scrollable when there is not. At double
      // font size there is not, and a screen whose only content is off the
      // bottom edge is worse than no screen at all.
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: EmptyState(
              icon: Icons.notifications_active_outlined,
              headline: 'No free kai right now',
              body:
                  'When someone posts food on campus, it will appear here. '
                  'Turn on alerts and we will tell you the moment kai appears '
                  'near you.',
              actionLabel: 'Turn on alerts',
              onAction: () => ScaffoldMessenger.of(context).showSnackBar(
                // Not built yet, and saying so beats a button that does
                // nothing at all.
                const SnackBar(
                  content: Text('Alerts are coming in a later week'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
