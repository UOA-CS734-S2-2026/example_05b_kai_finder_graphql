import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/kai_event.dart';
import 'events_view_model.dart';

// This one really is a StatefulWidget, and for the right reason: it has
// a fact of its own to remember. Is MY request still in flight? Nothing else in
// the app cares, nothing else can answer it, and it dies with the widget. That
// is the test for setState versus the view model.
class EatButton extends StatefulWidget {
  const EatButton({super.key, required this.event, this.onEaten});

  final KaiEvent event;

  // The feed reads the view model and redraws itself, so it needs
  // nothing back. A screen keeping its own copy of one event does, and this is
  // the whole cost of making the button reusable.
  final ValueChanged<KaiEvent>? onEaten;

  @override
  State<EatButton> createState() => _EatButtonState();
}

class _EatButtonState extends State<EatButton> {
  bool _isEating = false;

  Future<void> _eat() async {
    // Taken before the first await: after one, this widget may be gone and
    // reaching through context for the messenger is a lint and a crash.
    final messenger = ScaffoldMessenger.of(context);
    final viewModel = context.read<EventsViewModel>();

    setState(() => _isEating = true);
    try {
      final updated = await viewModel.eat(widget.event.id);
      widget.onEaten?.call(updated);
    } catch (_) {
      // The count on screen is still the server's last word, which is the
      // honest thing to show when we could not reach it.
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not reach the Kai server')),
      );
    } finally {
      // The widget can be disposed while the request is in the air.
      if (mounted) setState(() => _isEating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEating) {
      // Disabled, and visibly busy. A button that looks tappable but is not is
      // worse than one that says so.
      return const FilledButton.tonal(
        onPressed: null,
        child: SizedBox(
          height: 16,
          width: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return FilledButton.tonal(
      // Null means disabled: nothing left to eat.
      onPressed: widget.event.isActive ? _eat : null,
      child: const Text('Eat'),
    );
  }
}
