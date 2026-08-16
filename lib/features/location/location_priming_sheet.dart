import 'package:flutter/material.dart';

// Our screen, before the operating system's.
//
// The rule from Lecture 06: never let the OS dialog be the first thing the
// user hears about location. It appears once per install on iOS, it is written
// by Apple in Apple's words, and it offers no way to explain yourself. So we
// go first, in our own words, at the moment the user has just asked for
// something that needs it.
//
// The other half of the rule is that "Not now" has to cost nothing. If the
// user hesitates here we have burned nothing: the OS prompt was never fired,
// so we can ask again later. That is only true because this sheet exists.
class LocationPrimingSheet extends StatelessWidget {
  const LocationPrimingSheet({super.key});

  // Returns true if the user opted in. Only then may the caller go near the
  // real permission request.
  static Future<bool> show(BuildContext context) async {
    final optedIn = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      // Without this the sheet is capped at half the screen and the content
      // is simply cut off, which for a screen whose entire job is explaining
      // yourself is a poor look.
      isScrollControlled: true,
      builder: (_) => const LocationPrimingSheet(),
    );
    return optedIn ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      // Scrollable as well as scroll-controlled, so a doubled font size makes
      // this sheet scroll rather than overflow.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on,
                  size: 36,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Find kai near you',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // Honest scope, in three lines. Every one of these is a promise the
            // app has to keep, which is why there are only three.
            const _Point('See distances and get alerts when food appears '
                'near you'),
            const _Point('Only used while the app is open'),
            const _Point('We never store your movements'),
            const SizedBox(height: 20),
            FilledButton(
              // The ONLY route to the system dialog.
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Enable location'),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now - browse without it'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 8, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          // Expanded, so this survives a doubled font size the way everything
          // else in the app now has to.
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
