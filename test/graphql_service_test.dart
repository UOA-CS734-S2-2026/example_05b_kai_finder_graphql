// The only test in this repo that knows GraphQL exists.
//
// Everything else talks to a fake installed at the repository seam, one layer
// above the transport, which is why none of it changed when the transport did.
// This file sits below that seam on purpose: something has to prove the
// documents parse, the responses are read correctly, and a failure is noticed.

import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:kai_finder_graphql/data/services/graphql_service.dart';
import 'package:mocktail/mocktail.dart';

class MockGraphQLClient extends Mock implements GraphQLClient {}

// query() and mutate() are generic, so mocktail needs something to hand back
// when it is matching an `any()` it has not been told about yet. A Fake of the
// options type is the cheapest thing that satisfies that.
class FakeQueryOptions extends Fake implements QueryOptions<Object?> {}

class FakeMutationOptions extends Fake implements MutationOptions<Object?> {}

// What the server actually sends back for kFeedQuery. Two events is enough to
// prove the parsing and keeps the literal readable.
final feedResponse = <String, dynamic>{
  'events': [
    {
      'id': 'free-samosas',
      'name': 'Free samosas',
      'location': 'City Campus quad',
      'emoji': '🥟',
      'portionsLeft': 25,
      'isActive': true,
      'lat': -36.8517,
      'lng': 174.7687,
      'postedBy': {'name': 'Priya', 'dept': 'Engineering'},
    },
    {
      'id': 'bake-sale',
      'name': 'Bake sale seconds',
      'location': 'Kate Edger foyer',
      'emoji': '🧁',
      'portionsLeft': 12,
      'isActive': true,
      'lat': -36.8521,
      'lng': 174.7694,
      'postedBy': {'name': 'Tama', 'dept': 'Computer Science'},
    },
  ],
};

QueryResult<Object?> okResult(Map<String, dynamic> data) => QueryResult(
  options: QueryOptions(document: gql(kFeedQuery)),
  source: QueryResultSource.network,
  data: data,
);

void main() {
  setUpAll(() {
    registerFallbackValue(FakeQueryOptions());
    registerFallbackValue(FakeMutationOptions());
  });

  late MockGraphQLClient client;
  late GraphQLService api;

  setUp(() {
    client = MockGraphQLClient();
    api = GraphQLService(client: client);
  });

  test('parses a feed response, poster and all', () async {
    when(
      () => client.query<Object?>(any()),
    ).thenAnswer((_) async => okResult(feedResponse));

    final events = await api.fetchEvents();

    expect(events, hasLength(2));
    expect(events.first.name, 'Free samosas');
    expect(events.first.portionsLeft, 25);
    // The bit that matters: the poster came back attached to the event,
    // rather than as an id we would have to go and resolve.
    expect(events.first.postedByName, 'Priya');
    expect(events.first.postedByDept, 'Engineering');
  });

  // The whole argument of the lecture, asserted rather than asserted in prose.
  // Two events with two different posters, and the client is asked ONCE. Over
  // REST this was one call for the list plus one per event.
  test('asks once, not once per poster', () async {
    when(
      () => client.query<Object?>(any()),
    ).thenAnswer((_) async => okResult(feedResponse));

    await api.fetchEvents();

    verify(() => client.query<Object?>(any())).called(1);
  });

  test('survives a query that did not ask for the poster', () async {
    when(() => client.query<Object?>(any())).thenAnswer(
      (_) async => okResult({
        'events': [
          {
            'id': 'club-barbecue',
            'name': 'Club barbecue',
            'location': 'OGGB lawn',
            'emoji': '🍖',
            'portionsLeft': 60,
            'isActive': true,
            'lat': -36.8536,
            'lng': 174.77,
          },
        ],
      }),
    );

    final events = await api.fetchEvents();

    // Asking for less is something GraphQL lets a caller do, so the parser
    // has to cope with getting less. Null, not a crash.
    expect(events.single.postedByName, isNull);
  });

  test('a GraphQL error is an error, even though the HTTP status was 200', () {
    when(() => client.query<Object?>(any())).thenAnswer(
      (_) async => QueryResult(
        options: QueryOptions(document: gql(kFeedQuery)),
        source: QueryResultSource.network,
        exception: OperationException(
          graphqlErrors: [
            const GraphQLError(message: 'Cannot query field "vegetarian"'),
          ],
        ),
      ),
    );

    // There is no status code to check here. A GraphQL server reports failure
    // in the body, with a perfectly cheerful 200 on the envelope.
    expect(api.fetchEvents(), throwsA(isA<Exception>()));
  });

  test('an id nobody has is an absence, and the service says so', () {
    // event(id:) is nullable in the schema, so the server answers with
    // data.event == null and no error at all. Left alone that would be a null
    // dereference three layers up.
    when(() => client.query<Object?>(any())).thenAnswer(
      (_) async => QueryResult(
        options: QueryOptions(document: gql(kEventQuery)),
        source: QueryResultSource.network,
        data: const {'event': null},
      ),
    );

    expect(api.fetchEvent('no-such-kai'), throwsA(isA<Exception>()));
  });

  test('the mutation returns the freshly counted event', () async {
    when(() => client.mutate<Object?>(any())).thenAnswer(
      (_) async => QueryResult(
        options: MutationOptions(document: gql(kEatMutation)),
        source: QueryResultSource.network,
        data: const {
          'eatPortion': {
            'id': 'free-samosas',
            'name': 'Free samosas',
            'location': 'City Campus quad',
            'emoji': '🥟',
            'portionsLeft': 24,
            'isActive': true,
            'lat': -36.8517,
            'lng': 174.7687,
            'postedBy': {'name': 'Priya', 'dept': 'Engineering'},
          },
        },
      ),
    );

    final event = await api.eat('free-samosas');

    // A write and the read that confirms it, in one round trip. Nothing had to
    // refetch the feed to learn the new number.
    expect(event.portionsLeft, 24);
    verify(() => client.mutate<Object?>(any())).called(1);
  });

  // A fully stubbed client never parses the documents, so nothing above would
  // notice a syntax error in one. This is the one test that would.
  test('the documents parse', () {
    expect(() => gql(kFeedQuery), returnsNormally);
    expect(() => gql(kEventQuery), returnsNormally);
    expect(() => gql(kEatMutation), returnsNormally);
  });
}
