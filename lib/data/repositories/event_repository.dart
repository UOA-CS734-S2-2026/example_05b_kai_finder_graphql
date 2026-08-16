import '../models/kai_event.dart';
import '../services/graphql_service.dart';

// The single source of truth for event data. View models ask it for events,
// and where events actually come from is its own private business.
//
// This class is the point of this whole repo, and it is the class that
// changed least. Put it beside the REST version in cs734-lab-02-solution and
// the diff is one import, one field type, one constructor parameter. The three
// methods below are character for character identical, and so is every caller
// of them.
//
// That is what a seam buys you. The transport underneath moved from
// package:http to graphql_flutter, from four REST routes to one endpoint, and
// nothing above this line noticed. You can check the claim: the tests in test/
// talk to a fake that implements this class, and not one of them changed.
class EventRepository {
  EventRepository({GraphQLService? api}) : _api = api ?? GraphQLService();

  final GraphQLService _api;

  Future<List<KaiEvent>> fetchEvents() => _api.fetchEvents();

  // One event, by id.
  Future<KaiEvent> fetchEvent(String id) => _api.fetchEvent(id);

  // Another one-liner, and the same point: the view model asks
  // the repository, and where the answer comes from stays down here.
  Future<KaiEvent> eat(String id) => _api.eat(id);
}
