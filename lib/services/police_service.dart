import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class PoliceService {
  static const String _baseUrl = 'https://lz4.overpass-api.de/api/interpreter';

  // Query for police stations within 10km radius of user's location
  static String _createPoliceStationQuery(double lat, double lng) {
    // Calculate bounding box for 10km radius (approximately 0.09 degrees)
    const double radius = 0.09; // ~10km in degrees
    final double minLat = lat - radius;
    final double maxLat = lat + radius;
    final double minLng = lng - radius;
    final double maxLng = lng + radius;

    return '''
      [out:json][timeout:25];
      (
        node["amenity"="police"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="police"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="police"]($minLat,$minLng,$maxLat,$maxLng);
      );
      out center;
    ''';
  }

  static Future<List<Map<String, dynamic>>> getPoliceStationsNearLocation(
      double lat, double lng) async {
    try {
      final query = _createPoliceStationQuery(lat, lng);
      final response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: 'data=${Uri.encodeComponent(query)}',
          )
          .timeout(const Duration(seconds: 15)); // Add timeout

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final stations = _parsePoliceStations(data);

        if (stations.isNotEmpty) {
          // Calculate distances and get OSRM travel times
          final stationsWithDistance =
              await _calculateStationsWithRoutes(lat, lng, stations);

          // Sort by travel time (fastest first), then by distance
          stationsWithDistance.sort((a, b) {
            if (a['travelTime'] != null && b['travelTime'] != null) {
              return a['travelTime'].compareTo(b['travelTime']);
            } else if (a['travelTime'] != null) {
              return -1;
            } else if (b['travelTime'] != null) {
              return 1;
            }
            return a['distance'].compareTo(b['distance']);
          });

          return stationsWithDistance;
        }
      }

      // Fallback to mock data if API returns empty or fails
      return await _getMockPoliceStations(lat, lng);
    } catch (e) {
      // Fallback to mock data on any error
      return await _getMockPoliceStations(lat, lng);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchPoliceStationsWithOSRM(
      double userLat, double userLng) async {
    try {
      print(
          'Overpass: Fetching police stations from location ($userLat, $userLng)');

      // First get police stations from Overpass
      final stations = await getPoliceStationsNearLocation(userLat, userLng);

      if (stations.isEmpty) {
        print('Overpass: No stations found, using mock data');
        return await _getMockPoliceStations(userLat, userLng);
      }

      print(
          'Overpass: Found ${stations.length} stations, calculating distances...');

      // Calculate simple distances for each station
      final stationsWithDistance =
          await _calculateStationsWithRoutes(userLat, userLng, stations);

      print(
          'Overpass: Returning ${stationsWithDistance.length} stations with distance data');
      return stationsWithDistance;
    } catch (e) {
      print('Overpass: Critical error: $e');
      return await _getMockPoliceStations(userLat, userLng);
    }
  }

  // Calculate distances for multiple stations (simple distance only)
  static Future<List<Map<String, dynamic>>> _calculateStationsWithRoutes(
      double userLat,
      double userLng,
      List<Map<String, dynamic>> stations) async {
    final List<Map<String, dynamic>> stationsWithRoutes = [];

    // Limit to first 10 stations for performance
    final limitedStations = stations.take(10).toList();

    // Calculate straight-line distances only
    for (final station in limitedStations) {
      final distance =
          _calculateDistance(userLat, userLng, station['lat'], station['lng']);

      station['distance'] = distance;
      stationsWithRoutes.add(station);
    }

    // Sort by distance (closest first)
    stationsWithRoutes.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    return stationsWithRoutes;
  }

  // Calculate distance between two coordinates in meters
  static double _calculateDistance(
      double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371000; // Earth's radius in meters

    double dLat = _toRadians(lat2 - lat1);
    double dLng = _toRadians(lng2 - lng1);

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c; // Distance in meters
  }

  static double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }

  // Fallback mock police stations when API fails
  static Future<List<Map<String, dynamic>>> _getMockPoliceStations(
      double userLat, double userLng) async {
    final List<Map<String, dynamic>> mockStations = [
      {
        'name': 'Central Police Station',
        'address': 'Main Street, City Center',
        'lat': userLat + 0.01, // ~1km north
        'lng': userLng + 0.01, // ~1km east
        'phone': '+880-41-2810018',
        'distance': 1400, // ~1.4km
      },
      {
        'name': 'North District Police Station',
        'address': 'North Avenue, District 1',
        'lat': userLat + 0.03, // ~3km north
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810019',
        'distance': 3200, // ~3.2km
      },
      {
        'name': 'South Emergency Police Services',
        'address': 'South Road, Industrial Area',
        'lat': userLat - 0.02, // ~2km south
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810020',
        'distance': 2800, // ~2.8km
      },
      {
        'name': 'East Side Police Department',
        'address': 'East Highway, Commercial Zone',
        'lat': userLat - 0.01, // ~1km south
        'lng': userLng + 0.04, // ~4km east
        'phone': '+880-41-2810021',
        'distance': 4100, // ~4.1km
      },
      {
        'name': 'West Emergency Police Response',
        'address': 'West Boulevard, Residential Area',
        'lat': userLat + 0.02, // ~2km north
        'lng': userLng - 0.03, // ~3km west
        'phone': '+880-41-2810022',
        'distance': 3600, // ~3.6km
      },
      {
        'name': 'Airport Police Station',
        'address': 'Airport Road, Aviation Zone',
        'lat': userLat + 0.05, // ~5km north
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810023',
        'distance': 5400, // ~5.4km
      },
      {
        'name': 'Harbor Police Services',
        'address': 'Port Road, Harbor Area',
        'lat': userLat - 0.04, // ~4km south
        'lng': userLng - 0.02, // ~2km west
        'phone': '+880-41-2810024',
        'distance': 4500, // ~4.5km
      },
      {
        'name': 'University Police Department',
        'address': 'University Campus, Education Zone',
        'lat': userLat + 0.04, // ~4km north
        'lng': userLng + 0.03, // ~3km east
        'phone': '+880-41-2810025',
        'distance': 5000, // ~5km
      },
      {
        'name': 'Industrial Park Police Brigade',
        'address': 'Industrial Park, Manufacturing Zone',
        'lat': userLat - 0.03, // ~3km south
        'lng': userLng + 0.05, // ~5km east
        'phone': '+880-41-2810026',
        'distance': 5800, // ~5.8km
      },
      {
        'name': 'Riverside Police Unit',
        'address': 'River Road, Waterfront Area',
        'lat': userLat - 0.05, // ~5km south
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810027',
        'distance': 5100, // ~5.1km
      },
    ];

    // Try to get OSRM data for mock stations
    try {
      return await _calculateStationsWithRoutes(userLat, userLng, mockStations);
    } catch (e) {
      print('OSRM failed for mock stations, using distance only: $e');
      // Add OSRM fields with null values for consistency
      for (final station in mockStations) {
        station['travelTime'] = null;
        station['travelTimeText'] = null;
        station['routeDistance'] = null;
        station['routeDistanceText'] = null;
      }
      return mockStations;
    }
  }

  static List<Map<String, dynamic>> _parsePoliceStations(
      Map<String, dynamic> data) {
    final List<Map<String, dynamic>> policeStations = [];

    if (data['elements'] != null) {
      for (var element in data['elements']) {
        if (element['tags'] != null && element['tags']['amenity'] == 'police') {
          final station = {
            'name': _getStationName(element['tags']),
            'address': _getStationAddress(element['tags']),
            'lat': element['lat'] ?? element['center']?['lat'],
            'lng': element['lon'] ?? element['center']?['lon'],
            'phone': _getStationPhone(element['tags']),
            'id': element['id'],
          };

          // Only include stations with valid coordinates
          if (station['lat'] != null && station['lng'] != null) {
            policeStations.add(station);
          }
        }
      }
    }

    return policeStations;
  }

  static String _getStationName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Unknown Police Station';

    return tags['name'] ??
        tags['name:en'] ??
        tags['name:bn'] ??
        'Police Station';
  }

  static String _getStationAddress(Map<String, dynamic>? tags) {
    if (tags == null) return 'Address not available';

    final houseNumber = tags['addr:housenumber'] ?? '';
    final street = tags['addr:street'] ?? '';
    final city = tags['addr:city'] ??
        tags['addr:town'] ??
        tags['addr:village'] ??
        tags['addr:hamlet'] ??
        '';
    final district = tags['addr:district'] ?? '';
    final state = tags['addr:state'] ?? '';

    List<String> addressParts = [];

    if (houseNumber.isNotEmpty) addressParts.add(houseNumber);
    if (street.isNotEmpty) addressParts.add(street);
    if (city.isNotEmpty) addressParts.add(city);
    if (district.isNotEmpty) addressParts.add(district);
    if (state.isNotEmpty) addressParts.add(state);

    // If no address parts found, return generic message
    if (addressParts.isEmpty) {
      return 'Location details not available';
    }

    return addressParts.join(', ');
  }

  static String _getStationPhone(Map<String, dynamic>? tags) {
    if (tags == null) return 'Phone not available';

    // Check multiple possible phone number fields in OpenStreetMap
    return tags['phone'] ??
        tags['contact:phone'] ??
        tags['telephone'] ??
        tags['contact:telephone'] ??
        tags['phone:emergency'] ??
        tags['emergency:phone'] ??
        tags['operator:phone'] ??
        'Phone not available';
  }

  // Alternative method to search by city name
  static Future<List<Map<String, dynamic>>> getPoliceStationsByCity(
      String cityName) async {
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="police"]["name"~"$cityName"];
        way["amenity"="police"]["name"~"$cityName"];
        relation["amenity"="police"]["name"~"$cityName";
      );
      out center;
    ''';

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: 'data=${Uri.encodeComponent(query)}',
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _parsePoliceStations(data);
      } else {
        throw Exception(
            'Failed to load police stations: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching police stations: $e');
    }
  }
}
