// The manual fallback's raw material.
//
// If the user will not tell us where they are, we can still ask them, and a
// short list of buildings is a much smaller ask than a text field. This is
// what "the no path is a designed path" costs: about twenty lines of data.
class CampusBuilding {
  const CampusBuilding(this.name, this.lat, this.lng);

  final String name;
  final double lat;
  final double lng;
}

// Alphabetical, because that is the order the fallback list promises.
const kCampusBuildings = <CampusBuilding>[
  CampusBuilding('Engineering (401)', -36.8527, 174.7666),
  CampusBuilding('General Library', -36.8523, 174.7690),
  CampusBuilding('Kate Edger Commons', -36.8523, 174.7684),
  CampusBuilding('OGGB (Business School)', -36.8531, 174.7715),
  CampusBuilding('Science Centre (303)', -36.8536, 174.7676),
];

// How close an event has to be to count as "at" a building, in metres. Campus
// buildings are close together, so this is deliberately tight.
const kBuildingRadiusMetres = 150.0;
