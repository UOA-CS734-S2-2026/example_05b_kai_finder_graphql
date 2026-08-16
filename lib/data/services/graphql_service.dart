import 'package:graphql_flutter/graphql_flutter.dart';

import '../models/kai_event.dart';
import 'graphql_client.dart';

// Everything that talks to the network lives here, and nothing else does.
// The UI asks for a List<KaiEvent> and never learns what GraphQL is.
//
// This file replaces api_service.dart one method for one method, on purpose:
// same three calls, same names, same return types, same injectable seams. Put
// the two side by side and the only thing that changed is how the question was
// asked.

// The three documents, written out as strings rather than assembled from
// pieces, because a query you can paste straight into Apollo Sandbox is a
// query you can debug. Sandbox is served at http://localhost:3734/graphql.
//
// Every one of them asks for exactly the fields the app draws, and no others.
// That is the deal GraphQL offers: one endpoint, and the caller says what it
// wants back.

// The feed.
//
// One request. The REST feed needed one call for the list and then one more
// per event to learn who posted it, because /events only ever sent a
// postedById: six requests to draw six cards, or a bespoke /events-with-users
// endpoint shaped like exactly one screen of exactly one client. The nested
// postedBy selection below is the whole 1 + N argument, in five lines.
const String kFeedQuery = r'''
query Feed {
  events {
    id
    name
    location
    emoji
    portionsLeft
    isActive
    lat
    lng
    postedBy {
      name
      dept
    }
  }
}
''';

// One event, by id, so a screen with an address can build itself from that
// address alone: no feed, no list to dig through.
const String kEventQuery = r'''
query OneEvent($id: ID!) {
  event(id: $id) {
    id
    name
    location
    emoji
    portionsLeft
    isActive
    lat
    lng
    postedBy {
      name
      dept
    }
  }
}
''';

// Someone took one. A mutation is a query with intent: the only real
// difference is that it is allowed to change something, and that it returns
// the new state. The event comes back freshly counted in the same round trip,
// so the caller never has to guess the new number and never has to refetch the
// whole feed to learn it.
const String kEatMutation = r'''
mutation Eat($id: ID!) {
  eatPortion(id: $id) {
    id
    name
    location
    emoji
    portionsLeft
    isActive
    lat
    lng
    postedBy {
      name
      dept
    }
  }
}
''';

class GraphQLService {
  // The client is injectable so tests can hand in a mock one and never touch
  // the network. So is the address, for the same reason the REST version's
  // baseUrl was: 10.0.2.2 on the Android emulator, localhost on Chrome and
  // desktop, and something else again from a phone on the same wifi.
  // Testable code is injectable code, all the way down.
  GraphQLService({
    GraphQLClient? client,
    String endpoint = 'http://10.0.2.2:3734/graphql',
  }) : _client = client ?? buildKaiClient(url: endpoint);

  final GraphQLClient _client;

  Future<List<KaiEvent>> fetchEvents() async {
    final result = await _client.query<Object?>(
      QueryOptions(document: gql(kFeedQuery)),
    );

    // There is no status code to check here. A GraphQL server reports failure
    // in the body, with a perfectly cheerful HTTP 200 on the envelope and an
    // "errors" array inside. Ask the result, not the response.
    _throwIfFailed(result);

    final events = result.data?['events'] as List<dynamic>? ?? const [];
    return events
        .map((e) => KaiEvent.fromGraphQL(e as Map<String, dynamic>))
        .toList();
  }

  Future<KaiEvent> fetchEvent(String id) async {
    final result = await _client.query<Object?>(
      QueryOptions(document: gql(kEventQuery), variables: {'id': id}),
    );
    _throwIfFailed(result);

    final event = result.data?['event'] as Map<String, dynamic>?;
    // `event(id:)` is nullable in the schema, deliberately: kai that does not
    // exist is an absence rather than a failure, and the schema says so
    // honestly. REST said 404 and we turned that into an exception; here we
    // have to notice the null ourselves.
    if (event == null) throw Exception('No event with id $id');
    return KaiEvent.fromGraphQL(event);
  }

  Future<KaiEvent> eat(String id) async {
    final result = await _client.mutate<Object?>(
      MutationOptions(document: gql(kEatMutation), variables: {'id': id}),
    );
    _throwIfFailed(result);

    final event = result.data?['eatPortion'] as Map<String, dynamic>?;
    // eatPortion is nullable for the same reason event(id:) is: eating kai
    // that does not exist is an absence, not a server fault.
    if (event == null) throw Exception('No event with id $id');
    return KaiEvent.fromGraphQL(event);
  }

  // One place to turn a failed result into an exception, so all three calls
  // fail the same way and the view model above keeps its single catch.
  void _throwIfFailed(QueryResult<Object?> result) {
    if (result.hasException) {
      throw Exception('GraphQL said no: ${result.exception}');
    }
  }
}
