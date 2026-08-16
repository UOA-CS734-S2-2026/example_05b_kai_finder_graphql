import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../feed/events_view_model.dart';
import 'campus.dart';

// "No" is a designed path.
//
// The user declined, which they are allowed to do, and the app still has to
// work. It knows where the food is; all it is missing is where the USER is,
// and that is a question a person can answer from a list in two seconds.
//
// Three ways out, and no nagging: pick a building, sort A to Z, or, if the OS
// has stopped asking, one quiet route into Settings. Notice what is not here:
// no second permission prompt, no "are you sure", no dead end.
class LocationFallbackSheet extends StatelessWidget {
  const LocationFallbackSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const LocationFallbackSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Choose your building',
              style: theme.textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final building in kCampusBuildings)
                  _BuildingRow(building: building, count: vm.listingsNear(building)),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: const Text('Just sort them A to Z'),
            onTap: () {
              context.read<EventsViewModel>().sortAlphabetically();
              Navigator.of(context).pop();
            },
          ),
          // Only when the OS has stopped asking. Offering "try again" to a
          // user the system will never prompt again is a lie, and offering
          // Settings to someone who could just be asked again is a chore.
          if (vm.locationDeniedForever)
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Changed your mind? Enable location in '
                  'Settings'),
              onTap: () {
                context.read<EventsViewModel>().location.openAppSettings();
                Navigator.of(context).pop();
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _BuildingRow extends StatelessWidget {
  const _BuildingRow({required this.building, required this.count});

  final CampusBuilding building;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // "no listings" is worth saying out loud. Sending someone across campus to
    // an empty courtyard is a worse outcome than telling them not to bother.
    final label = switch (count) {
      0 => 'no listings',
      1 => '1 listing',
      _ => '$count listings',
    };
    return ListTile(
      title: Text(building.name),
      trailing: Text(
        label,
        style: TextStyle(
          color: count == 0 ? scheme.onSurfaceVariant : scheme.primary,
        ),
      ),
      onTap: () {
        context.read<EventsViewModel>().sortFromBuilding(building);
        Navigator.of(context).pop();
      },
    );
  }
}
