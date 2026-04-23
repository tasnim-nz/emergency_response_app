import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class OpenFieldService {
  static const String _baseUrl = 'https://lz4.overpass-api.de/api/interpreter';

  // Query for open fields and parks within 10km radius of user's location
  static String _createOpenFieldQuery(double lat, double lng) {
    // Calculate bounding box for 10km radius (approximately 0.09 degrees)
    const double radius = 0.09; // ~10km in degrees
    final double minLat = lat - radius;
    final double maxLat = lat + radius;
    final double minLng = lng - radius;
    final double maxLng = lng + radius;

    return '''
      [out:json][timeout:25];
      (
        node["leisure"="park"]($minLat,$minLng,$maxLat,$maxLng);
        node["leisure"="garden"]($minLat,$minLng,$maxLat,$maxLng);
        node["leisure"="playground"]($minLat,$minLng,$maxLat,$maxLng);
        node["leisure"="sports_centre"]($minLat,$minLng,$maxLat,$maxLng);
        node["leisure"="pitch"]($minLat,$minLng,$maxLat,$maxLng);
        node["leisure"="field"]($minLat,$minLng,$maxLat,$maxLng);
        node["landuse"="grass"]($minLat,$minLng,$maxLat,$maxLng);
        node["landuse"="recreation_ground"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="park"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="garden"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="playground"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="sports_centre"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="pitch"]($minLat,$minLng,$maxLat,$maxLng);
        way["leisure"="field"]($minLat,$minLng,$maxLat,$maxLng);
        way["landuse"="grass"]($minLat,$minLng,$maxLat,$maxLng);
        way["landuse"="recreation_ground"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="park"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="garden"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="playground"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="sports_centre"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="pitch"]($minLat,$minLng,$maxLat,$maxLng);
        relation["leisure"="field"]($minLat,$minLng,$maxLat,$maxLng);
        relation["landuse"="grass"]($minLat,$minLng,$maxLat,$maxLng);
        relation["landuse"="recreation_ground"]($minLat,$minLng,$maxLat,$maxLng);
      );
      out center;
    ''';
  }

  static Future<List<Map<String, dynamic>>> getOpenFieldsNearLocation(
      double lat, double lng) async {
    try {
      final query = _createOpenFieldQuery(lat, lng);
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
        final fields = _parseOpenFields(data);

        if (fields.isNotEmpty) {
          // Calculate distances and get OSRM travel times
          final fieldsWithDistance =
              await _calculateFieldsWithRoutes(lat, lng, fields);

          // Sort by travel time (fastest first), then by distance
          fieldsWithDistance.sort((a, b) {
            if (a['travelTime'] != null && b['travelTime'] != null) {
              return a['travelTime'].compareTo(b['travelTime']);
            } else if (a['travelTime'] != null) {
              return -1;
            } else if (b['travelTime'] != null) {
              return 1;
            }
            return a['distance'].compareTo(b['distance']);
          });

          return fieldsWithDistance;
        }
      }

      // Fallback to mock data if API returns empty or fails
      return await _getMockOpenFields(lat, lng);
    } catch (e) {
      // Fallback to mock data on any error
      return await _getMockOpenFields(lat, lng);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchOpenFieldsWithOSRM(
      double userLat, double userLng) async {
    try {
      print(
          'Overpass: Fetching open fields from location ($userLat, $userLng)');

      // First get open fields from Overpass
      final fields = await getOpenFieldsNearLocation(userLat, userLng);

      if (fields.isEmpty) {
        print('Overpass: No fields found, using mock data');
        return await _getMockOpenFields(userLat, userLng);
      }

      print(
          'Overpass: Found ${fields.length} fields, calculating distances...');

      // Calculate simple distances for each field
      final fieldsWithDistance =
          await _calculateFieldsWithRoutes(userLat, userLng, fields);

      print(
          'Overpass: Returning ${fieldsWithDistance.length} fields with distance data');
      return fieldsWithDistance;
    } catch (e) {
      print('Overpass: Critical error: $e');
      return await _getMockOpenFields(userLat, userLng);
    }
  }

  // Calculate distances for multiple fields (simple distance only)
  static Future<List<Map<String, dynamic>>> _calculateFieldsWithRoutes(
      double userLat, double userLng, List<Map<String, dynamic>> fields) async {
    final List<Map<String, dynamic>> fieldsWithRoutes = [];

    // Limit to first 10 fields for performance
    final limitedFields = fields.take(10).toList();

    // Calculate straight-line distances only
    for (final field in limitedFields) {
      final distance =
          _calculateDistance(userLat, userLng, field['lat'], field['lng']);

      field['distance'] = distance;
      fieldsWithRoutes.add(field);
    }

    // Sort by distance (closest first)
    fieldsWithRoutes.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    return fieldsWithRoutes;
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

  // Fallback mock open fields when API fails
  static Future<List<Map<String, dynamic>>> _getMockOpenFields(
      double userLat, double userLng) async {
    final List<Map<String, dynamic>> mockFields = [
      {
        'name': 'Central City Park',
        'address': 'Main Street, City Center',
        'lat': userLat + 0.01, // ~1km north
        'lng': userLng + 0.01, // ~1km east
        'phone': '+880-41-2810018',
        'distance': 1400, // ~1.4km
        'type': 'park'
      },
      {
        'name': 'North District Playground',
        'address': 'North Avenue, District 1',
        'lat': userLat + 0.03, // ~3km north
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810019',
        'distance': 3200, // ~3.2km
        'type': 'playground'
      },
      {
        'name': 'South Recreation Ground',
        'address': 'South Road, Industrial Area',
        'lat': userLat - 0.02, // ~2km south
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810020',
        'distance': 2800, // ~2.8km
        'type': 'recreation_ground'
      },
      {
        'name': 'East Side Sports Field',
        'address': 'East Highway, Commercial Zone',
        'lat': userLat - 0.01, // ~1km south
        'lng': userLng + 0.04, // ~4km east
        'phone': '+880-41-2810021',
        'distance': 4100, // ~4.1km
        'type': 'pitch'
      },
      {
        'name': 'West Community Garden',
        'address': 'West Boulevard, Residential Area',
        'lat': userLat + 0.02, // ~2km north
        'lng': userLng - 0.03, // ~3km west
        'phone': '+880-41-2810022',
        'distance': 3600, // ~3.6km
        'type': 'garden'
      },
      {
        'name': 'Airport Open Field',
        'address': 'Airport Road, Aviation Zone',
        'lat': userLat + 0.05, // ~5km north
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810023',
        'distance': 5400, // ~5.4km
        'type': 'field'
      },
      {
        'name': 'Harbor Waterfront Park',
        'address': 'Port Road, Harbor Area',
        'lat': userLat - 0.04, // ~4km south
        'lng': userLng - 0.02, // ~2km west
        'phone': '+880-41-2810024',
        'distance': 4500, // ~4.5km
        'type': 'park'
      },
      {
        'name': 'University Sports Centre',
        'address': 'University Campus, Education Zone',
        'lat': userLat + 0.04, // ~4km north
        'lng': userLng + 0.03, // ~3km east
        'phone': '+880-41-2810025',
        'distance': 5000, // ~5km
        'type': 'sports_centre'
      },
      {
        'name': 'Industrial Park Green Space',
        'address': 'Industrial Park, Manufacturing Zone',
        'lat': userLat - 0.03, // ~3km south
        'lng': userLng + 0.05, // ~5km east
        'phone': '+880-41-2810026',
        'distance': 5800, // ~5.8km
        'type': 'grass'
      },
      {
        'name': 'Riverside Open Field',
        'address': 'River Road, Waterfront Area',
        'lat': userLat - 0.05, // ~5km south
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810027',
        'distance': 5100, // ~5.1km
        'type': 'field'
      },
    ];

    // Try to get OSRM data for mock fields
    try {
      return await _calculateFieldsWithRoutes(userLat, userLng, mockFields);
    } catch (e) {
      print('OSRM failed for mock fields, using distance only: $e');
      // Add OSRM fields with null values for consistency
      for (final field in mockFields) {
        field['travelTime'] = null;
        field['travelTimeText'] = null;
        field['routeDistance'] = null;
        field['routeDistanceText'] = null;
      }
      return mockFields;
    }
  }

  static List<Map<String, dynamic>> _parseOpenFields(
      Map<String, dynamic> data) {
    final List<Map<String, dynamic>> openFields = [];

    if (data['elements'] != null) {
      for (var element in data['elements']) {
        if (element['tags'] != null &&
            (element['tags']['leisure'] == 'park' ||
                element['tags']['leisure'] == 'garden' ||
                element['tags']['leisure'] == 'playground' ||
                element['tags']['leisure'] == 'sports_centre' ||
                element['tags']['leisure'] == 'pitch' ||
                element['tags']['leisure'] == 'field' ||
                element['tags']['landuse'] == 'grass' ||
                element['tags']['landuse'] == 'recreation_ground')) {
          final field = {
            'name': _getFieldName(element['tags']),
            'address': _getFieldAddress(element['tags']),
            'lat': element['lat'] ?? element['center']?['lat'],
            'lng': element['lon'] ?? element['center']?['lon'],
            'phone': _getFieldPhone(element['tags']),
            'type': _getFieldType(element['tags']),
            'id': element['id'],
          };

          // Only include fields with valid coordinates
          if (field['lat'] != null && field['lng'] != null) {
            openFields.add(field);
          }
        }
      }
    }

    return openFields;
  }

  static String _getFieldName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Unknown Open Field';

    return tags['name'] ??
        tags['name:en'] ??
        tags['name:bn'] ??
        _getFieldTypeDisplayName(tags) ??
        'Open Field';
  }

  static String _getFieldTypeDisplayName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Open Field';

    if (tags['leisure'] != null) {
      switch (tags['leisure']) {
        case 'park':
          return 'Park';
        case 'garden':
          return 'Garden';
        case 'playground':
          return 'Playground';
        case 'sports_centre':
          return 'Sports Centre';
        case 'pitch':
          return 'Sports Field';
        case 'field':
          return 'Field';
        default:
          return 'Open Field';
      }
    } else if (tags['landuse'] != null) {
      switch (tags['landuse']) {
        case 'grass':
          return 'Grass Field';
        case 'recreation_ground':
          return 'Recreation Ground';
        default:
          return 'Open Field';
      }
    }

    return 'Open Field';
  }

  static String _getFieldType(Map<String, dynamic>? tags) {
    if (tags == null) return 'field';

    return tags['leisure'] ?? tags['landuse'] ?? 'field';
  }

  static String _getFieldAddress(Map<String, dynamic>? tags) {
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

  static String _getFieldPhone(Map<String, dynamic>? tags) {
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
  static Future<List<Map<String, dynamic>>> getOpenFieldsByCity(
      String cityName) async {
    final query = '''
      [out:json][timeout:25];
      (
        node["leisure"="park"]["name"~"$cityName"];
        node["leisure"="garden"]["name"~"$cityName"];
        node["leisure"="playground"]["name"~"$cityName"];
        node["leisure"="sports_centre"]["name"~"$cityName"];
        node["leisure"="pitch"]["name"~"$cityName"];
        node["leisure"="field"]["name"~"$cityName"];
        node["landuse"="grass"]["name"~"$cityName"];
        node["landuse"="recreation_ground"]["name"~"$cityName"];
        way["leisure"="park"]["name"~"$cityName"];
        way["leisure"="garden"]["name"~"$cityName"];
        way["leisure"="playground"]["name"~"$cityName"];
        way["leisure"="sports_centre"]["name"~"$cityName"];
        way["leisure"="pitch"]["name"~"$cityName"];
        way["leisure"="field"]["name"~"$cityName";
        way["landuse"="grass"]["name"~"$cityName"];
        way["landuse"="recreation_ground"]["name"~"$cityName";
        relation["leisure"="park"]["name"~"$cityName"];
        relation["leisure"="garden"]["name"~"$cityName";
        relation["leisure"="playground"]["name"~"$cityName";
        relation["leisure"="sports_centre"]["name"~"$cityName";
        relation["leisure"="pitch"]["name"~"$cityName";
        relation["leisure"="field"]["name"~"$cityName";
        relation["landuse"="grass"]["name"~"$cityName";
        relation["landuse"="recreation_ground"]["name"~"$cityName";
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
        return _parseOpenFields(data);
      } else {
        throw Exception('Failed to load open fields: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching open fields: $e');
    }
  }
}
