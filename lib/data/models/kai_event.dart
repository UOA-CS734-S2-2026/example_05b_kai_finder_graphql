// A tiny data class for one free-food event.
// Note for students: named parameters, required, and a const constructor.
class KaiEvent {
  const KaiEvent({
    required this.id,
    required this.name,
    required this.location,
    required this.emoji,
    required this.portionsLeft,
    required this.lat,
    required this.lng,
    this.postedByName,
    this.postedByDept,
  });

  // A stable identity. The widget used to remember whether it was starred;
  // the view model remembers now, and it needs a name for each event.
  final String id;
  final String name;
  final String location;
  final String emoji;
  final int portionsLeft;

  // Where the food actually is, used by the map and the distance sort.
  final double lat;
  final double lng;

  // Who put this here. NULLABLE, and deliberately so. GraphQL lets a caller
  // ask for less, so a query that does not select postedBy is a perfectly
  // legal query, and the parser has to cope with getting less than the schema
  // could have given it.
  //
  // Nullable also means the canned events in the test fake, and every existing
  // call to this constructor, kept compiling when these two fields arrived.
  // Widening a type is cheap; making a field required is not.
  final String? postedByName;
  final String? postedByDept;

  bool get isActive => portionsLeft > 0;

  // The response body is still JSON: GraphQL is a query language, not a wire
  // format. So this looks almost exactly like the fromJson the REST version
  // had, and the one interesting line is postedBy.
  //
  // Over REST that field was a bare id, "u1", and turning it into a name meant
  // a second request. Here the server did the join because the query asked it
  // to, so what lands is a nested object. That is the whole 1 + N argument,
  // reduced to two lines of parsing.
  factory KaiEvent.fromGraphQL(Map<String, dynamic> json) {
    final postedBy = json['postedBy'] as Map<String, dynamic>?;
    return KaiEvent(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      emoji: json['emoji'] as String,
      portionsLeft: (json['portionsLeft'] as num).toInt(),
      // The schema says Float, but a whole number still arrives as a Dart int
      // once it has been through jsonDecode. -36.85 is a double; a flat -36 is
      // not. Read as num and convert.
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      // Null when the query did not ask for the poster, and null-safe all the
      // way down so that asking for less is not a crash.
      postedByName: postedBy?['name'] as String?,
      postedByDept: postedBy?['dept'] as String?,
    );
  }
}

// The hard-coded kaiEvents list used to live here. The server is the source
// of the data now, so it is gone.
