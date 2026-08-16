import 'package:flutter/material.dart';

// Everything on this page is a pure function of its inputs, which is
// deliberate: the plugin calls live in the screen, at the edge, and what the
// user sees can be reasoned about, and tested, without a device.

// Every answer the permission dance can give us. The screen works out which
// one it is; this file only knows how to say it.
enum LocationOutcome {
  /// Asking the device where it is.
  checking,

  /// Location services are switched off for the whole phone.
  serviceOff,

  /// Said no. We may ask again.
  denied,

  /// Said no for good. The OS will not show our dialog again, ever.
  deniedForever,

  /// Allowed, and we have a fix.
  granted,

  /// Allowed, but the fix never arrived.
  failed,
}

// A GPS fix is not accurate to the metre, so do not print one. Round to the
// nearest 10 m, and switch to kilometres once metres stop being readable.
//
// The feed has its own formatDistance for the card subtitles. This one is
// deliberately separate: it is coarser, because the number under it came from
// a real fix rather than from two known coordinates.
String formatDistanceFromYou(double metres) {
  final rounded = (metres / 10).round() * 10;
  if (rounded < 1000) return '$rounded m';
  return '${(metres / 1000).toStringAsFixed(1)} km';
}

// One widget, six states, no plugin. Give it an outcome and it says the right
// thing, including the two states everybody forgets.
class DistanceView extends StatelessWidget {
  const DistanceView({
    super.key,
    required this.outcome,
    this.metres,
    this.onAsk,
    this.onOpenSettings,
  });

  final LocationOutcome outcome;
  final double? metres;

  /// Run the permission flow again. There is no point offering this once the
  /// answer is deniedForever.
  final VoidCallback? onAsk;

  /// Send the user to the only place that can undo a deniedForever.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    switch (outcome) {
      case LocationOutcome.checking:
        // Deliberately not a spinner. Waiting on a permission dialog can last
        // as long as the user takes to read it, and a spinner that might turn
        // for a minute reads as broken.
        // Expanded, not a bare Text. A Row hands its children unbounded width,
        // so a sentence that fits at normal size runs off the right edge the
        // moment the system font scale goes up. Both of these overflowed by
        // 184 pixels at 2x before the Expanded went in.
        return const Row(
          children: [
            Icon(Icons.my_location_outlined),
            SizedBox(width: 8),
            Expanded(child: Text('Working out how far away this is')),
          ],
        );

      case LocationOutcome.granted:
        final distance = metres;
        if (distance == null) return const SizedBox.shrink();
        return Row(
          children: [
            const Icon(Icons.near_me_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: Text('About ${formatDistanceFromYou(distance)} from you'),
            ),
          ],
        );

      case LocationOutcome.denied:
        return _Prompt(
          icon: Icons.location_off_outlined,
          message: 'Kai Finder does not know where you are.',
          actionLabel: 'Show distance',
          onPressed: onAsk,
        );

      case LocationOutcome.deniedForever:
        // The important one. The OS will not show the dialog again no matter
        // how nicely we ask, so a "try again" button here would be a lie.
        return _Prompt(
          icon: Icons.location_disabled_outlined,
          message:
              'Location is turned off for Kai Finder, and the system will not '
              'ask again. You can turn it back on in Settings.',
          actionLabel: 'Open settings',
          onPressed: onOpenSettings,
        );

      case LocationOutcome.serviceOff:
        return _Prompt(
          icon: Icons.location_disabled_outlined,
          message: 'Location is switched off on this device.',
          actionLabel: 'Open settings',
          onPressed: onOpenSettings,
        );

      case LocationOutcome.failed:
        return _Prompt(
          icon: Icons.location_searching,
          message: 'Could not work out where you are.',
          actionLabel: 'Try again',
          onPressed: onAsk,
        );
    }
  }
}

// The shape every unhappy answer takes: say what happened, offer the way out.
class _Prompt extends StatelessWidget {
  const _Prompt({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: onPressed, child: Text(actionLabel)),
      ],
    );
  }
}
