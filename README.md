# Kai Finder, over GraphQL

The client-side companion to **COMPSCI 734, Lecture 08 (Week 05): Intro to REST & GraphQL**.

Lecture 08 builds the server. This is the phone.

The app is Kai Finder exactly as the Lab 02 model solution left it: a feed of campus free-food
events, a portions pill on every card, an eat button, a detail screen that loads itself by id, a
distance sort with its permission choreography, a map, three tabs, a light and a dark theme, and
designed empty, error and offline states. One thing is different, and it is underneath all of that.
**Nothing in this app speaks REST.** `package:http` is not a dependency any more. Every question it
asks goes to a single GraphQL endpoint, through `graphql_flutter`.

Two things are worth watching for, and they are the reason this repo is a copy of a repo you have
already seen rather than something new.

**The change is three files deep, and the screens never found out.** The transport moved from four
REST routes over `package:http` to one endpoint over `graphql_flutter`. Everything above
`EventRepository` is untouched: the view model, every widget, and all fifty-six tests that came with
Lab 02. Not one of those tests was edited, and they still pass. That is a seam earning its keep,
and it is checkable rather than claimed.

**The feed cards say who posted the kai.** In the REST version they could not have. `GET /events`
sent a `postedById` and nothing else, so drawing "Posted by Priya, Engineering" on six cards meant
six more requests, or a second endpoint built for exactly this one screen of exactly this one
client. Here the feed query selects `postedBy { name dept }` and the server does the join, because
the query asked it to. Same round trip, more answer.

## Built and tested with

```
Flutter 3.44.6 • channel stable
Framework • revision ee80f08bbf • 2026-07-08
Tools • Dart 3.12.2 • DevTools 2.57.0
```

Pinned exactly so the demo does not drift:

```
graphql_flutter 5.3.0   (brings graphql 5.2.4)
mocktail 1.0.5
```

Plus the inherited pins: `provider 6.1.5+1`, `go_router 17.3.0`, `geolocator 14.0.3`,
`flutter_map 8.3.1`, `latlong2 0.10.1`, and
`dependency_overrides: path_provider_android: 2.2.23`, which is still needed:
`flutter_map` reaches `path_provider_android 2.3.0` reaches `jni 1.0.1`, whose Gradle script dies
under Android Gradle Plugin 9.

## Running it

Start the server first. It is `Code-Examples/example_05_kai_server_graphql`, the Lecture 08 demo,
and this app needs it at its final state (`main`, which is also `step-06-mutation`, the tag where
`eatPortion` arrives):

```sh
npm install && npm run dev
```

It listens on port **3734** and serves GraphQL at `/graphql`. Then:

```sh
flutter pub get
flutter run
```

The Android emulator reaches your machine on `10.0.2.2`, not `localhost`, so the app points at
`http://10.0.2.2:3734/graphql`. On Chrome or desktop change the default in
`lib/data/services/graphql_client.dart` to `http://localhost:3734/graphql`.

**Portions decay.** The server drops 0 to 2 portions from every event every fifteen seconds, so a
feed left open goes quiet and then empty. Put the six events back whenever you like:

```sh
curl -X POST localhost:3734/reset
```

**Sandbox is the other half of the demo.** Open `http://localhost:3734/graphql` in a browser and
Apollo Sandbox loads, with the schema in the sidebar. The three documents in
`lib/data/services/graphql_service.dart` are written as plain strings for exactly this reason: paste
one in, run it, and you are looking at the same request the phone makes.

## Running the tests

```sh
flutter test                              # 65 tests
flutter test test/graphql_service_test.dart
```

No emulator, no server, no network. Every fake is installed at the `EventRepository` seam, one layer
above the transport, so the suite runs headless in about two seconds.

## Where GraphQL actually is

Five files, and only two of them are new.

| File | What it does |
|:--|:--|
| `lib/data/services/graphql_client.dart` | Builds the one `GraphQLClient`. An `HttpLink` at an injectable URL, an in-memory `GraphQLCache`, and `FetchPolicy.networkOnly`. **New.** |
| `lib/data/services/graphql_service.dart` | The three documents and the three calls that send them. Replaces `api_service.dart` method for method. **New.** |
| `lib/data/models/kai_event.dart` | `KaiEvent.fromGraphQL`, and the two nullable fields the nested `postedBy` selection fills. |
| `lib/data/repositories/event_repository.dart` | The seam. Changed by one import, one field type and one constructor parameter. The three methods are character for character what they were. |
| `lib/features/feed/kai_home_page.dart` | `PostedBy`, the only widget in the app that exists because of GraphQL, plus its clause in `spokenLabel`. |

### The three documents

All in `graphql_service.dart`, as top-level constants:

- **`kFeedQuery`** drives the feed. `events { ... postedBy { name dept } }`, in one request.
- **`kEventQuery`** drives the detail screen. `event(id: ID!)`, which the schema declares
  **nullable**: kai that does not exist is an absence, not an error, so there is no 404 to catch and
  the service checks for `null` itself.
- **`kEatMutation`** is the eat button. `eatPortion(id: ID!)` returns the event freshly counted, so a
  write and the read that confirms it are one round trip. Nothing refetches the feed to learn the
  new number.

### Two things that bite people, both commented in the source

**A GraphQL failure arrives with HTTP 200.** There is no status code to check: the errors are in the
body, in an `errors` array beside the data. `GraphQLService` asks `result.hasException` instead, and
`graphql_service_test.dart` asserts it with a cheerful 200 carrying a schema error.

**`FetchPolicy.networkOnly` is load bearing.** `graphql_flutter` defaults to `cacheFirst`, which
answers from the cache whenever it can. On a feed whose numbers decay every fifteen seconds that is
not a cache, it is a freeze: the first response is served forever, pull to refresh looks broken, and
nothing in the code looks wrong because nothing in the code is wrong.

### What the server offers, and what this app uses

The whole schema is four things:

| Operation | Used here |
|:--|:--|
| `events(activeOnly: Boolean = false): [Event!]!` | Yes, without the argument. Try adding it in Sandbox. |
| `event(id: ID!): Event` | Yes, by the detail screen. |
| `eatPortion(id: ID!): Event` | Yes, by the eat button. |
| `Event.postedBy: User!` | Yes, nested inside all three. |

## What is deliberately NOT in here

- **No `GraphQLProvider`, and no `Query()` or `Mutation()` widget.** `graphql_flutter` offers all of
  them and they are not wrong, but they put GraphQL into the screens, which is exactly what the
  repository seam prevents. Keeping the client below the seam is why the inherited tests never had
  to change. The plain `graphql` package would do this job too, and is pure Dart.
- **No code generation.** No `graphql_codegen`, no build_runner step, no generated response classes.
  Introspection is on, so pointing a codegen tool at `http://localhost:3734/graphql` would work; the
  hand-written `fromGraphQL` is here because it is readable, not because it is the only way.
- **No subscriptions.** The server does not implement them, so the decaying portions only move when
  something refetches. Live updates are the Lecture 09 story, where Firestore snapshots carry the
  reads and Firebase Cloud Messaging carries the push.
- **No Patrol, and no demo steps.** This repo is one branch with no tags: the point is the finished
  comparison, not a build order. The Lecture 08 server repo is the one with the steps in it.

## References

- Lecture 08 server: <https://github.com/UOA-CS734-S2-2026/example_05_kai_server_graphql>
- The app this is a copy of: <https://github.com/UOA-CS734-S2-2026/cs734-lab-02-solution>, branch
  `solution`
- `graphql_flutter`: <https://pub.dev/packages/graphql_flutter>
- GraphQL, learning the language: <https://graphql.org/learn/>
