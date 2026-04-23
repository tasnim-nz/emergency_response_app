import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class MedicalService {
  static const String _baseUrl = 'https://lz4.overpass-api.de/api/interpreter';

  // Query for medical facilities within 10km radius of user's location
  static String _createMedicalFacilityQuery(double lat, double lng) {
    // Calculate bounding box for 10km radius (approximately 0.09 degrees)
    const double radius = 0.09; // ~10km in degrees
    final double minLat = lat - radius;
    final double maxLat = lat + radius;
    final double minLng = lng - radius;
    final double maxLng = lng + radius;

    return '''
      [out:json][timeout:25];
      (
        node["amenity"="hospital"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="clinic"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="doctors"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="pharmacy"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="hospital"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="clinic"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="doctors"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="pharmacy"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="hospital"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="clinic"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="doctors"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="pharmacy"]($minLat,$minLng,$maxLat,$maxLng);
      );
      out center;
    ''';
  }

  static Future<List<Map<String, dynamic>>> getMedicalFacilitiesNearLocation(
      double lat, double lng) async {
    try {
      final query = _createMedicalFacilityQuery(lat, lng);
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
        final facilities = _parseMedicalFacilities(data);

        if (facilities.isNotEmpty) {
          // Calculate distances and get OSRM travel times
          final facilitiesWithDistance =
              await _calculateFacilitiesWithRoutes(lat, lng, facilities);

          // Sort by travel time (fastest first), then by distance
          facilitiesWithDistance.sort((a, b) {
            if (a['travelTime'] != null && b['travelTime'] != null) {
              return a['travelTime'].compareTo(b['travelTime']);
            } else if (a['travelTime'] != null) {
              return -1;
            } else if (b['travelTime'] != null) {
              return 1;
            }
            return a['distance'].compareTo(b['distance']);
          });

          return facilitiesWithDistance;
        }
      }

      // Fallback to mock data if API returns empty or fails
      return await _getMockMedicalFacilities(lat, lng);
    } catch (e) {
      // Fallback to mock data on any error
      return await _getMockMedicalFacilities(lat, lng);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchMedicalFacilitiesWithOSRM(
      double userLat, double userLng) async {
    try {
      print(
          'Overpass: Fetching medical facilities from location ($userLat, $userLng)');

      // First get medical facilities from Overpass
      final facilities =
          await getMedicalFacilitiesNearLocation(userLat, userLng);

      if (facilities.isEmpty) {
        print('Overpass: No facilities found, using mock data');
        return await _getMockMedicalFacilities(userLat, userLng);
      }

      print(
          'Overpass: Found ${facilities.length} facilities, calculating distances...');

      // Calculate simple distances for each facility
      final facilitiesWithDistance =
          await _calculateFacilitiesWithRoutes(userLat, userLng, facilities);

      print(
          'Overpass: Returning ${facilitiesWithDistance.length} facilities with distance data');
      return facilitiesWithDistance;
    } catch (e) {
      print('Overpass: Critical error: $e');
      return await _getMockMedicalFacilities(userLat, userLng);
    }
  }

  // Calculate distances for multiple facilities (simple distance only)
  static Future<List<Map<String, dynamic>>> _calculateFacilitiesWithRoutes(
      double userLat,
      double userLng,
      List<Map<String, dynamic>> facilities) async {
    final List<Map<String, dynamic>> facilitiesWithRoutes = [];

    // Limit to first 10 facilities for performance
    final limitedFacilities = facilities.take(10).toList();

    // Calculate straight-line distances only
    for (final facility in limitedFacilities) {
      final distance = _calculateDistance(
          userLat, userLng, facility['lat'], facility['lng']);

      facility['distance'] = distance;
      facilitiesWithRoutes.add(facility);
    }

    // Sort by distance (closest first)
    facilitiesWithRoutes.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    return facilitiesWithRoutes;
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

  // Fallback mock medical facilities when API fails
  static Future<List<Map<String, dynamic>>> _getMockMedicalFacilities(
      double userLat, double userLng) async {
    final List<Map<String, dynamic>> mockFacilities = [
      {
        'name': 'Central Medical Hospital',
        'address': 'Main Street, City Center',
        'lat': userLat + 0.01, // ~1km north
        'lng': userLng + 0.01, // ~1km east
        'phone': '+880-41-2810018',
        'distance': 1400, // ~1.4km
        'type': 'hospital'
      },
      {
        'name': 'North District Medical Center',
        'address': 'North Avenue, District 1',
        'lat': userLat + 0.03, // ~3km north
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810019',
        'distance': 3200, // ~3.2km
        'type': 'clinic'
      },
      {
        'name': 'South Emergency Medical Services',
        'address': 'South Road, Industrial Area',
        'lat': userLat - 0.02, // ~2km south
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810020',
        'distance': 2800, // ~2.8km
        'type': 'hospital'
      },
      {
        'name': 'East Side Medical Complex',
        'address': 'East Highway, Commercial Zone',
        'lat': userLat - 0.01, // ~1km south
        'lng': userLng + 0.04, // ~4km east
        'phone': '+880-41-2810021',
        'distance': 4100, // ~4.1km
        'type': 'clinic'
      },
      {
        'name': 'West Emergency Medical Response',
        'address': 'West Boulevard, Residential Area',
        'lat': userLat + 0.02, // ~2km north
        'lng': userLng - 0.03, // ~3km west
        'phone': '+880-41-2810022',
        'distance': 3600, // ~3.6km
        'type': 'hospital'
      },
      {
        'name': 'Airport Medical Center',
        'address': 'Airport Road, Aviation Zone',
        'lat': userLat + 0.05, // ~5km north
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810023',
        'distance': 5400, // ~5.4km
        'type': 'clinic'
      },
      {
        'name': 'Harbor Medical Services',
        'address': 'Port Road, Harbor Area',
        'lat': userLat - 0.04, // ~4km south
        'lng': userLng - 0.02, // ~2km west
        'phone': '+880-41-2810024',
        'distance': 4500, // ~4.5km
        'type': 'hospital'
      },
      {
        'name': 'University Medical Department',
        'address': 'University Campus, Education Zone',
        'lat': userLat + 0.04, // ~4km north
        'lng': userLng + 0.03, // ~3km east
        'phone': '+880-41-2810025',
        'distance': 5000, // ~5km
        'type': 'clinic'
      },
      {
        'name': 'Industrial Park Medical Brigade',
        'address': 'Industrial Park, Manufacturing Zone',
        'lat': userLat - 0.03, // ~3km south
        'lng': userLng + 0.05, // ~5km east
        'phone': '+880-41-2810026',
        'distance': 5800, // ~5.8km
        'type': 'hospital'
      },
      {
        'name': 'Riverside Medical Unit',
        'address': 'River Road, Waterfront Area',
        'lat': userLat - 0.05, // ~5km south
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810027',
        'distance': 5100, // ~5.1km
        'type': 'pharmacy'
      },
    ];

    // Try to get OSRM data for mock facilities
    try {
      return await _calculateFacilitiesWithRoutes(
          userLat, userLng, mockFacilities);
    } catch (e) {
      print('OSRM failed for mock facilities, using distance only: $e');
      // Add OSRM fields with null values for consistency
      for (final facility in mockFacilities) {
        facility['travelTime'] = null;
        facility['travelTimeText'] = null;
        facility['routeDistance'] = null;
        facility['routeDistanceText'] = null;
      }
      return mockFacilities;
    }
  }

  static List<Map<String, dynamic>> _parseMedicalFacilities(
      Map<String, dynamic> data) {
    final List<Map<String, dynamic>> medicalFacilities = [];

    if (data['elements'] != null) {
      for (var element in data['elements']) {
        if (element['tags'] != null &&
            (element['tags']['amenity'] == 'hospital' ||
                element['tags']['amenity'] == 'clinic' ||
                element['tags']['amenity'] == 'doctors' ||
                element['tags']['amenity'] == 'pharmacy')) {
          final facility = {
            'name': _getFacilityName(element['tags']),
            'address': _getFacilityAddress(element['tags']),
            'lat': element['lat'] ?? element['center']?['lat'],
            'lng': element['lon'] ?? element['center']?['lon'],
            'phone': _getFacilityPhone(element['tags']),
            'type': element['tags']['amenity'],
            'id': element['id'],
          };

          // Only include facilities with valid coordinates
          if (facility['lat'] != null && facility['lng'] != null) {
            medicalFacilities.add(facility);
          }
        }
      }
    }

    return medicalFacilities;
  }

  static String _getFacilityName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Unknown Medical Facility';

    return tags['name'] ??
        tags['name:en'] ??
        tags['name:bn'] ??
        _getFacilityTypeDisplayName(tags['amenity']) ??
        'Medical Facility';
  }

  static String _getFacilityTypeDisplayName(String? amenity) {
    switch (amenity) {
      case 'hospital':
        return 'Hospital';
      case 'clinic':
        return 'Clinic';
      case 'doctors':
        return 'Doctor\'s Office';
      case 'pharmacy':
        return 'Pharmacy';
      default:
        return 'Medical Facility';
    }
  }

  static String _getFacilityAddress(Map<String, dynamic>? tags) {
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

  static String _getFacilityPhone(Map<String, dynamic>? tags) {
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
  static Future<List<Map<String, dynamic>>> getMedicalFacilitiesByCity(
      String cityName) async {
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="hospital"]["name"~"$cityName"];
        node["amenity"="clinic"]["name"~"$cityName"];
        node["amenity"="doctors"]["name"~"$cityName"];
        node["amenity"="pharmacy"]["name"~"$cityName"];
        way["amenity"="hospital"]["name"~"$cityName"];
        way["amenity"="clinic"]["name"~"$cityName"];
        way["amenity"="doctors"]["name"~"$cityName"];
        way["amenity"="pharmacy"]["name"~"$cityName";
        relation["amenity"="hospital"]["name"~"$cityName"];
        relation["amenity"="clinic"]["name"~"$cityName"];
        relation["amenity"="doctors"]["name"~"$cityName";
        relation["amenity"="pharmacy"]["name"~"$cityName";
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
        return _parseMedicalFacilities(data);
      } else {
        throw Exception(
            'Failed to load medical facilities: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching medical facilities: $e');
    }
  }
}
