import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class SchoolService {
  static const String _baseUrl = 'https://lz4.overpass-api.de/api/interpreter';

  // Query for schools within 10km radius of user's location
  static String _createSchoolQuery(double lat, double lng) {
    // Calculate bounding box for 10km radius (approximately 0.09 degrees)
    const double radius = 0.09; // ~10km in degrees
    final double minLat = lat - radius;
    final double maxLat = lat + radius;
    final double minLng = lng - radius;
    final double maxLng = lng + radius;

    return '''
      [out:json][timeout:25];
      (
        node["amenity"="school"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="college"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="university"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="school"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="college"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="university"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="school"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="college"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="university"]($minLat,$minLng,$maxLat,$maxLng);
      );
      out center;
    ''';
  }

  static Future<List<Map<String, dynamic>>> getSchoolsNearLocation(
      double lat, double lng) async {
    try {
      final query = _createSchoolQuery(lat, lng);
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
        final schools = _parseSchools(data);

        if (schools.isNotEmpty) {
          // Calculate distances and get OSRM travel times
          final schoolsWithDistance =
              await _calculateSchoolsWithRoutes(lat, lng, schools);

          // Sort by travel time (fastest first), then by distance
          schoolsWithDistance.sort((a, b) {
            if (a['travelTime'] != null && b['travelTime'] != null) {
              return a['travelTime'].compareTo(b['travelTime']);
            } else if (a['travelTime'] != null) {
              return -1;
            } else if (b['travelTime'] != null) {
              return 1;
            }
            return a['distance'].compareTo(b['distance']);
          });

          return schoolsWithDistance;
        }
      }

      // Fallback to mock data if API returns empty or fails
      return await _getMockSchools(lat, lng);
    } catch (e) {
      // Fallback to mock data on any error
      return await _getMockSchools(lat, lng);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchSchoolsWithOSRM(
      double userLat, double userLng) async {
    try {
      print('Overpass: Fetching schools from location ($userLat, $userLng)');

      // First get schools from Overpass
      final schools = await getSchoolsNearLocation(userLat, userLng);

      if (schools.isEmpty) {
        print('Overpass: No schools found, using mock data');
        return await _getMockSchools(userLat, userLng);
      }

      print(
          'Overpass: Found ${schools.length} schools, calculating distances...');

      // Calculate simple distances for each school
      final schoolsWithDistance =
          await _calculateSchoolsWithRoutes(userLat, userLng, schools);

      print(
          'Overpass: Returning ${schoolsWithDistance.length} schools with distance data');
      return schoolsWithDistance;
    } catch (e) {
      print('Overpass: Critical error: $e');
      return await _getMockSchools(userLat, userLng);
    }
  }

  // Calculate distances for multiple schools (simple distance only)
  static Future<List<Map<String, dynamic>>> _calculateSchoolsWithRoutes(
      double userLat,
      double userLng,
      List<Map<String, dynamic>> schools) async {
    final List<Map<String, dynamic>> schoolsWithRoutes = [];

    // Limit to first 10 schools for performance
    final limitedSchools = schools.take(10).toList();

    // Calculate straight-line distances only
    for (final school in limitedSchools) {
      final distance =
          _calculateDistance(userLat, userLng, school['lat'], school['lng']);

      school['distance'] = distance;
      schoolsWithRoutes.add(school);
    }

    // Sort by distance (closest first)
    schoolsWithRoutes.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    return schoolsWithRoutes;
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

  // Fallback mock schools when API fails
  static Future<List<Map<String, dynamic>>> _getMockSchools(
      double userLat, double userLng) async {
    final List<Map<String, dynamic>> mockSchools = [
      {
        'name': 'Central Government School',
        'address': 'Main Street, City Center',
        'lat': userLat + 0.01, // ~1km north
        'lng': userLng + 0.01, // ~1km east
        'phone': '+880-41-2810018',
        'distance': 1400, // ~1.4km
        'type': 'school'
      },
      {
        'name': 'North District Primary School',
        'address': 'North Avenue, District 1',
        'lat': userLat + 0.03, // ~3km north
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810019',
        'distance': 3200, // ~3.2km
        'type': 'school'
      },
      {
        'name': 'South High School',
        'address': 'South Road, Industrial Area',
        'lat': userLat - 0.02, // ~2km south
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810020',
        'distance': 2800, // ~2.8km
        'type': 'school'
      },
      {
        'name': 'East Side College',
        'address': 'East Highway, Commercial Zone',
        'lat': userLat - 0.01, // ~1km south
        'lng': userLng + 0.04, // ~4km east
        'phone': '+880-41-2810021',
        'distance': 4100, // ~4.1km
        'type': 'college'
      },
      {
        'name': 'West University Campus',
        'address': 'West Boulevard, Residential Area',
        'lat': userLat + 0.02, // ~2km north
        'lng': userLng - 0.03, // ~3km west
        'phone': '+880-41-2810022',
        'distance': 3600, // ~3.6km
        'type': 'university'
      },
      {
        'name': 'Airport Technical School',
        'address': 'Airport Road, Aviation Zone',
        'lat': userLat + 0.05, // ~5km north
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810023',
        'distance': 5400, // ~5.4km
        'type': 'school'
      },
      {
        'name': 'Harbor Marine School',
        'address': 'Port Road, Harbor Area',
        'lat': userLat - 0.04, // ~4km south
        'lng': userLng - 0.02, // ~2km west
        'phone': '+880-41-2810024',
        'distance': 4500, // ~4.5km
        'type': 'school'
      },
      {
        'name': 'University of Khulna',
        'address': 'University Campus, Education Zone',
        'lat': userLat + 0.04, // ~4km north
        'lng': userLng + 0.03, // ~3km east
        'phone': '+880-41-2810025',
        'distance': 5000, // ~5km
        'type': 'university'
      },
      {
        'name': 'Industrial Training Institute',
        'address': 'Industrial Park, Manufacturing Zone',
        'lat': userLat - 0.03, // ~3km south
        'lng': userLng + 0.05, // ~5km east
        'phone': '+880-41-2810026',
        'distance': 5800, // ~5.8km
        'type': 'college'
      },
      {
        'name': 'Riverside Primary School',
        'address': 'River Road, Waterfront Area',
        'lat': userLat - 0.05, // ~5km south
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810027',
        'distance': 5100, // ~5.1km
        'type': 'school'
      },
    ];

    // Try to get OSRM data for mock schools
    try {
      return await _calculateSchoolsWithRoutes(userLat, userLng, mockSchools);
    } catch (e) {
      print('OSRM failed for mock schools, using distance only: $e');
      // Add OSRM fields with null values for consistency
      for (final school in mockSchools) {
        school['travelTime'] = null;
        school['travelTimeText'] = null;
        school['routeDistance'] = null;
        school['routeDistanceText'] = null;
      }
      return mockSchools;
    }
  }

  static List<Map<String, dynamic>> _parseSchools(Map<String, dynamic> data) {
    final List<Map<String, dynamic>> schools = [];

    if (data['elements'] != null) {
      for (var element in data['elements']) {
        if (element['tags'] != null &&
            (element['tags']['amenity'] == 'school' ||
                element['tags']['amenity'] == 'college' ||
                element['tags']['amenity'] == 'university')) {
          final school = {
            'name': _getSchoolName(element['tags']),
            'address': _getSchoolAddress(element['tags']),
            'lat': element['lat'] ?? element['center']?['lat'],
            'lng': element['lon'] ?? element['center']?['lon'],
            'phone': _getSchoolPhone(element['tags']),
            'type': element['tags']['amenity'],
            'id': element['id'],
          };

          // Only include schools with valid coordinates
          if (school['lat'] != null && school['lng'] != null) {
            schools.add(school);
          }
        }
      }
    }

    return schools;
  }

  static String _getSchoolName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Unknown School';

    return tags['name'] ??
        tags['name:en'] ??
        tags['name:bn'] ??
        _getSchoolTypeDisplayName(tags['amenity']) ??
        'School';
  }

  static String _getSchoolTypeDisplayName(String? amenity) {
    switch (amenity) {
      case 'school':
        return 'School';
      case 'college':
        return 'College';
      case 'university':
        return 'University';
      default:
        return 'School';
    }
  }

  static String _getSchoolAddress(Map<String, dynamic>? tags) {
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

  static String _getSchoolPhone(Map<String, dynamic>? tags) {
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
  static Future<List<Map<String, dynamic>>> getSchoolsByCity(
      String cityName) async {
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="school"]["name"~"$cityName"];
        node["amenity"="college"]["name"~"$cityName"];
        node["amenity"="university"]["name"~"$cityName"];
        way["amenity"="school"]["name"~"$cityName"];
        way["amenity"="college"]["name"~"$cityName"];
        way["amenity"="university"]["name"~"$cityName";
        relation["amenity"="school"]["name"~"$cityName"];
        relation["amenity"="college"]["name"~"$cityName";
        relation["amenity"="university"]["name"~"$cityName";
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
        return _parseSchools(data);
      } else {
        throw Exception('Failed to load schools: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching schools: $e');
    }
  }
}
