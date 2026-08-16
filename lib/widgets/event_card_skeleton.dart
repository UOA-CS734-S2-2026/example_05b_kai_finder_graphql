import 'package:flutter/material.dart';

// A spinner promises nothing. A skeleton promises structure: this is the shape
// of what is coming, and there is going to be a list of them. The studies we
// have are small, so "probably perceived as faster" is the honest claim, but
// the second argument stands on its own. One of these looks like an app
// working; the other looks like an app thinking.
//
// Deliberately not animated. A shimmer looks lovely and makes pumpAndSettle
// wait forever for an animation that never ends, which is a poor trade for a
// screen that is visible for a few hundred milliseconds.
class EventCardSkeleton extends StatelessWidget {
  const EventCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            const _Bone(width: 40, height: 40, radius: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _Bone(width: 140, height: 14),
                  SizedBox(height: 10),
                  _Bone(width: 200, height: 12),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const _Bone(width: 54, height: 20, radius: 12),
          ],
        ),
      ),
    );
  }
}

// One grey box. A skeleton is just a pile of these in the right places.
class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, this.radius = 4});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        // From the scheme, not a literal grey, or the dark theme you just
        // built goes straight back to glowing.
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
