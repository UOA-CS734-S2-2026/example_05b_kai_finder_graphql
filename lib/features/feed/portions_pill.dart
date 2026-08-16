import 'package:flutter/material.dart';

import '../../data/models/kai_event.dart';

// A StatelessWidget is a pure function of its inputs: everything this
// pill draws is decided by the KaiEvent it was handed. No State class, no
// setState, nothing remembered between builds. When the event changes, the
// framework throws this widget away and calls the function again.
class PortionsPill extends StatelessWidget {
  const PortionsPill({super.key, required this.event});

  final KaiEvent event;

  // Plenty, going fast, nearly gone, gone. One decision, in one place, so
  // build() below stays a description of the shape rather than a pile of ifs.
  //
  // This one stays off the ColorScheme on purpose. Red-amber-green is not
  // decoration here, it is the information: it is how you tell at a glance
  // whether it is worth walking over there. Swapping it for primaryContainer
  // and tertiaryContainer would look tidier and say less. What it DOES have to
  // do is know which theme it is in, which is what it was getting wrong: it
  // picked the pale shade100 background either way, so on a dark card it glowed.
  MaterialColor get _hue {
    if (!event.isActive) return Colors.grey;
    if (event.portionsLeft < 3) return Colors.red;
    if (event.portionsLeft <= 10) return Colors.amber;
    return Colors.green;
  }

  String get _label => event.isActive ? '${event.portionsLeft} left' : 'Gone';

  @override
  Widget build(BuildContext context) {
    // Light theme: dark text on a pale chip. Dark theme: pale text on a deep
    // chip. Same hue, same meaning, and the two shades stay far enough apart
    // to read either way round.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? _hue.shade900 : _hue.shade100;
    final foreground = isDark ? _hue.shade100 : _hue.shade900;

    // A pill is a box with padding and a big border radius. That is all.
    //
    // The Semantics wrapper is the bit that is easy to forget: "12 left" is
    // clear next to a plate of samosas and meaningless read aloud on its own.
    // On the feed card this label is excluded, because the card already speaks
    // one sentence; on the detail screen, where the pill stands alone, it is
    // the only thing that says how much food is left.
    return Semantics(
      label: event.isActive
          ? '${event.portionsLeft} portions left'
          : 'All gone',
      child: ExcludeSemantics(child: _pill(background, foreground, isDark)),
    );
  }

  Widget _pill(Color background, Color foreground, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? _hue.shade700 : _hue.shade300),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
