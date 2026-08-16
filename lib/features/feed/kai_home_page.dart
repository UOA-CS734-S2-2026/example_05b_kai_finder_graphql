import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/kai_event.dart';
import '../../main.dart' show kStarColour;
import '../../widgets/empty_state.dart';
import '../../widgets/event_card_skeleton.dart';
import '../location/location_fallback_sheet.dart';
import '../location/location_priming_sheet.dart';
import 'eat_button.dart';
import 'events_view_model.dart';
import 'portions_pill.dart';

// No memory of its own, so it is a StatelessWidget. Stateful is a choice.
class KaiHomePage extends StatelessWidget {
  const KaiHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kai Finder'),
        // A second widget watching the same source of truth, on the far side
        // of the widget tree from the stars.
        actions: [
          // The map used to be an icon here. It is a tab now, because a
          // destination nobody can see is a destination nobody visits.
          IconButton(
            // A name the end-to-end test can ask for. Text finders break the
            // day somebody rewords a tooltip; a key is a promise.
            key: const Key('sortByDistance'),
            icon: const Icon(Icons.near_me),
            tooltip: 'Sort by distance',
            onPressed: () => sortByDistance(context),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Chip(
                avatar: Icon(
                  Icons.star,
                  size: 16,
                  color: kStarColour(context),
                ),
                label: Text(
                  context.watch<EventsViewModel>().favouriteCount.toString(),
                ),
              ),
            ),
          ),
        ],
      ),
      // Loading, error, data. Every screen that fetches owes you all three.
      body: const EventsFeed(),
    );
  }
}

// The whole choreography, in the order Lecture 06 put it on the slide.
//
// 1. Value first. The feed is already on screen and already useful; nothing
//    below happens until the user asks for something that needs location.
// 2. Our screen, in our words, with an opt-out that costs nothing.
// 3. The OS dialog, ONLY on an opt-in.
// 4. On yes, the feature. On no, a fallback that still works.
//
// It is four lines of orchestration. The reason it is worth a task is that
// almost every app gets the ORDER wrong, and the order is the whole design.
Future<void> sortByDistance(BuildContext context) async {
  final vm = context.read<EventsViewModel>();

  final optedIn = await LocationPrimingSheet.show(context);
  if (!optedIn) return; // no prompt fired, so we can ask again another day
  if (!context.mounted) return;

  await vm.useMyLocation();
  if (!context.mounted) return;

  if (vm.locationDenied) {
    await LocationFallbackSheet.show(context);
  }
}

class EventsFeed extends StatelessWidget {
  const EventsFeed({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    if (vm.isLoading) {
      // Four of them, because the list this is standing in for has more than
      // one row and a single placeholder would be a lie about the shape.
      return ListView(
        children: const [
          EventCardSkeleton(),
          EventCardSkeleton(),
          EventCardSkeleton(),
          EventCardSkeleton(),
        ],
      );
    }
    // Only when there is nothing cached to fall back on.
    if (vm.error != null) {
      return ErrorView(
        message: vm.error!,
        onRetry: () => context.read<EventsViewModel>().load(),
      );
    }
    // Data in, widgets out: one card per event, in a scrolling list.
    // Pull down to fetch again and watch the portions fall between fetches.
    return RefreshIndicator(
      onRefresh: () => context.read<EventsViewModel>().load(),
      child: ListView(
        // Without this a short list refuses to scroll, and a list that
        // cannot scroll cannot be pulled. It also has to hold for the empty
        // state below, or an empty feed becomes one you cannot refresh.
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (vm.isStale) const StaleBanner(),
          if (vm.locationDenied) const LocationOffBanner(),
          if (vm.events.isEmpty)
            // minHeight, not height. It centres the empty state on a normal
            // screen, and lets it grow past that and scroll when the user has
            // doubled their font size. A fixed height overflows by 156 pixels
            // at 2x, which is how this line got written.
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height * 0.7,
              ),
              child: EmptyState(
                icon: Icons.ramen_dining_outlined,
                headline: 'No free kai right now',
                body:
                    'When someone posts food on campus, it will appear here. '
                    'Turn on alerts and we will tell you the moment kai '
                    'appears near you.',
                actionLabel: 'Turn on alerts',
                onAction: () => context.go('/alerts'),
              ),
            )
          else
            ...vm.events.map((e) => KaiEventCard(event: e)),
        ],
      ),
    );
  }
}

// Offline, said out loud. The listings are real, they are just old, and the
// user is the one who gets to decide whether that matters.
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Showing the last listings we got. Pull down to try again.',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

// Location is off, said once, quietly, with the way out attached. Not a
// dialog, not a nag, and not repeated on every rebuild.
class LocationOffBanner extends StatelessWidget {
  const LocationOffBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final origin = vm.distanceOrigin;
    return Container(
      width: double.infinity,
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          Icon(
            Icons.location_off,
            size: 18,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              origin == null
                  ? 'Location is off - showing buildings A-Z instead'
                  : 'Location is off - distances are from $origin',
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
          TextButton(
            onPressed: () => LocationFallbackSheet.show(context),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

// The state everyone forgets. A dead end with no way out is a bug report.
//
// Two lines, not one: what happened, then what to do about it. A raw exception
// tells the user they have done something wrong, which they have not, and
// gives them nothing to do about it either.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'It may be switched off, or your connection may have dropped. '
              'Nothing has been lost.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

// Metres up to a kilometre, then kilometres. "1400 m away" is technically
// true and nobody thinks in it.
String formatDistance(double metres) => metres < 1000
    ? '~${metres.round()} m away'
    : '~${(metres / 1000).toStringAsFixed(1)} km away';

// The same card, as one spoken sentence.
//
// A screen reader cannot sweep a thumb across a map, so this list is the map's
// text twin, and a twin that mumbles is no use. Left alone, Flutter would read
// this card out as six separate fragments: an emoji, a title, a location, a
// number, a pill, a star. One sentence, in the order a person would say it,
// costs one function.
//
// "~240 m away" is fine to read and terrible to hear, so the spoken version
// spells out its units and drops the tilde.
//
// The poster clause is on the end because the card's subtitle sits inside an
// ExcludeSemantics: whatever is not in this sentence is not said at all. The
// visible "Posted by" line arrived with GraphQL, and a screen reader would
// never have heard about it otherwise.
String spokenLabel(KaiEvent event, double? metres) {
  final parts = <String>[
    event.name,
    event.location,
    if (metres != null) 'about ${_spokenDistance(metres)} away',
    event.isActive ? '${event.portionsLeft} portions left' : 'all gone',
    if (event.postedByName != null) 'posted by ${_spokenPoster(event)}',
  ];
  return parts.join(', ');
}

// "Priya" on its own, or "Priya from Engineering" when the query asked for the
// department too. Spoken "from" rather than the visible comma, because a comma
// inside a comma-joined sentence is one pause too many.
String _spokenPoster(KaiEvent event) => event.postedByDept == null
    ? '${event.postedByName}'
    : '${event.postedByName} from ${event.postedByDept}';

String _spokenDistance(double metres) => metres < 1000
    ? '${metres.round()} metres'
    : '${(metres / 1000).toStringAsFixed(1)} kilometres';

// Our first hand-written widget. Stateless: it is a pure function of its inputs.
class KaiEventCard extends StatelessWidget {
  const KaiEventCard({super.key, required this.event});

  final KaiEvent event;

  @override
  Widget build(BuildContext context) {
    // Null until the near_me button has been pressed and allowed.
    final metres = context.watch<EventsViewModel>().distances?[event.id];
    final howFar = metres == null ? '' : '  -  ${formatDistance(metres)}';

    return Card(
      clipBehavior: Clip.antiAlias, // so the ripple stops at the rounded corner
      // The whole card is the tap target. The tap goes on the card rather than
      // the ListTile because later on a sold-out tile gets disabled, and a
      // disabled ListTile swallows taps. "Where was that pizza" is still a
      // fair question after the food has gone.
      child: InkWell(
        // The card does not build the next screen, or know what it is. It says
        // where to go, and the router does the rest.
        onTap: () => context.go('/event/${event.id}'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              // Greyed out once the food is gone, without leaving the list.
              enabled: event.isActive,
              // Decoration. It is already in the title's spoken sentence, and
              // hearing "dumpling" announced on its own helps nobody.
              leading: ExcludeSemantics(
                child: CircleAvatar(child: Text(event.emoji)),
              ),
              // One node carrying the whole card, so a screen reader says a
              // sentence rather than walking through five fragments. The
              // visible Text is still the visible Text; only what is SPOKEN
              // changes.
              title: Semantics(
                label: spokenLabel(event, metres),
                button: true,
                child: ExcludeSemantics(
                  child: Text(
                    event.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              // The count used to be part of this string. It is a
              // widget now, so it can carry a colour as well as a number.
              // Excluded from semantics because the sentence above already
              // said all of it.
              subtitle: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('${event.location}$howFar')),
                        const SizedBox(width: 8),
                        PortionsPill(event: event),
                      ],
                    ),
                    // Only when we actually know. The GraphQL feed asks for
                    // the poster and gets one; the REST feed only ever had an
                    // id, and rendering "Posted by null" is worse than
                    // rendering nothing.
                    if (event.postedByName != null) PostedBy(event: event),
                  ],
                ),
              ),
              // NOT excluded. It is a control, and a screen reader user has to
              // be able to find it and press it.
              trailing: FavouriteButton(event: event),
            ),
            // Actions go under the content, the usual Material card
            // shape. Squeezed in beside the star there was no room left for
            // the location, and a button with a word on it beats one without.
            Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: EatButton(event: event),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Who put the kai there.
//
// This is the only widget in the app that exists because of GraphQL. Over REST
// the feed knew a postedById and nothing else, so drawing this line meant one
// extra request per card, or a second endpoint built for this one screen. The
// query asks for postedBy { name dept } and the server does the join, so the
// line costs five extra lines in a document and nothing at runtime.
//
// Colours come off ColorScheme rather than being picked by hand, so this stays
// legible in both themes. The inherited accessibility tests check exactly
// that, in both brightnesses, which is why this is onSurfaceVariant and not a
// literal grey that happens to look right on a white background.
class PostedBy extends StatelessWidget {
  const PostedBy({super.key, required this.event});

  final KaiEvent event;

  @override
  Widget build(BuildContext context) {
    final dept = event.postedByDept;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        dept == null
            ? 'Posted by ${event.postedByName}'
            : 'Posted by ${event.postedByName}, $dept',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

// This used to be our first StatefulWidget. It kept a bool of its own, and
// that bool was the problem: nothing else in the app could see it. Now the
// answer lives in the view model and this widget is stateless again.
//   watch = rebuild me when it changes
//   read  = just call the method
class FavouriteButton extends StatelessWidget {
  const FavouriteButton({super.key, required this.event});

  final KaiEvent event;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsViewModel>();
    final isFav = vm.isFavourite(event.id);
    // MergeSemantics, not ExcludeSemantics. Excluding the button would take
    // its TAP ACTION out of the tree along with its label, leaving a node a
    // screen reader can read and cannot press, and labeledTapTargetGuideline
    // catches exactly that. Merging keeps the action and puts our words on it.
    return MergeSemantics(
      child: Semantics(
        // A tooltip does reach a screen reader, so this button was never
        // silent and the guideline was happy with it. It was still saying the
        // wrong thing: "Favourite" is the same word on every card in the list,
        // and it never says WHICH card or whether it is already starred, which
        // are the only two things the user wanted to know.
        label: isFav
            ? 'Remove ${event.name} from favourites'
            : 'Add ${event.name} to favourites',
        child: IconButton(
          // Back to the defaults, which were 48x48 all along. Material widgets
          // meet the guidelines until somebody overrides them.
          icon: Icon(isFav ? Icons.star : Icons.star_border),
          color: isFav ? kStarColour(context) : null,
          tooltip: 'Favourite',
          onPressed: () =>
              context.read<EventsViewModel>().toggleFavourite(event.id),
        ),
      ),
    );
  }
}
