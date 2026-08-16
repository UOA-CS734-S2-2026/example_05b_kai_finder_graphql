import 'package:graphql_flutter/graphql_flutter.dart';

// One GraphQL client, built in one place.
//
// Note what is NOT here: no GraphQLProvider, no Query() widget, nothing that
// belongs in a widget tree. graphql_flutter offers all of that and it is not
// wrong, but it would put GraphQL into the screens, which is exactly what the
// repository seam is there to prevent. The client is a detail of how the
// service answers, and details of how the service answers do not leave this
// folder.
//
// The proof that this was the right call is in test/: not one inherited widget
// test changed when the transport underneath them did.
GraphQLClient buildKaiClient({
  // Injectable for the same reason ApiService.baseUrl was in the REST version.
  // The Android emulator reaches the host on 10.0.2.2 rather than localhost, a
  // test wants somewhere that does not exist, and a const cannot be told about
  // either.
  String url = 'http://10.0.2.2:3734/graphql',
}) {
  return GraphQLClient(
    link: HttpLink(url),

    // An in-memory normalised cache. It never touches the disk, which means
    // nothing to initialise before the first query and nothing to clean up in
    // a test. (graphql_flutter's HiveStore would persist it, and would need
    // initHiveForFlutter() in main().)
    cache: GraphQLCache(),

    // THE IMPORTANT LINE, and the one that costs people an afternoon.
    //
    // graphql_flutter defaults to FetchPolicy.cacheFirst, which answers from
    // the cache whenever it can. On a feed whose numbers decay every fifteen
    // seconds that is not a cache, it is a freeze: the first response is
    // served forever, pull to refresh appears broken, and nothing in the code
    // looks wrong because nothing in the code IS wrong.
    //
    // A cache is a claim that a previous answer is still true. For this data
    // it is not, so we say so.
    defaultPolicies: DefaultPolicies(
      query: Policies(fetch: FetchPolicy.networkOnly),
    ),
  );
}
