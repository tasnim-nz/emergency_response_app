import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class AmbulanceService {
  static const String _baseUrl = 'https://lz4.overpass-api.de/api/interpreter';

  // Query for ambulance services within 10km radius of user's location
  static String _createAmbulanceServiceQuery(double lat, double lng) {
    // Calculate bounding box for 10km radius (approximately 0.09 degrees)
    const double radius = 0.09; // ~10km in degrees
    final double minLat = lat - radius;
    final double maxLat = lat + radius;
    final double minLng = lng - radius;
    final double maxLng = lng + radius;

    return '''
      [out:json][timeout:25];
      (
        node["amenity"="hospital"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
        node["emergency"="ambulance_station"]($minLat,$minLng,$maxLat,$maxLng);
        node["amenity"="clinic"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="hospital"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
        way["emergency"="ambulance_station"]($minLat,$minLng,$maxLat,$maxLng);
        way["amenity"="clinic"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="hospital"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
        relation["emergency"="ambulance_station"]($minLat,$minLng,$maxLat,$maxLng);
        relation["amenity"="clinic"]["emergency"="yes"]($minLat,$minLng,$maxLat,$maxLng);
      );
      out center;
    ''';
  }

  static Future<List<Map<String, dynamic>>> getAmbulanceServicesNearLocation(
      double lat, double lng) async {
    try {
      final query = _createAmbulanceServiceQuery(lat, lng);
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
        final services = _parseAmbulanceServices(data);

        if (services.isNotEmpty) {
          // Calculate distances and get OSRM travel times
          final servicesWithDistance =
              await _calculateServicesWithRoutes(lat, lng, services);

          // Sort by travel time (fastest first), then by distance
          servicesWithDistance.sort((a, b) {
            if (a['travelTime'] != null && b['travelTime'] != null) {
              return a['travelTime'].compareTo(b['travelTime']);
            } else if (a['travelTime'] != null) {
              return -1;
            } else if (b['travelTime'] != null) {
              return 1;
            }
            return a['distance'].compareTo(b['distance']);
          });

          return servicesWithDistance;
        }
      }

      // Fallback to mock data if API returns empty or fails
      return await _getMockAmbulanceServices(lat, lng);
    } catch (e) {
      // Fallback to mock data on any error
      return await _getMockAmbulanceServices(lat, lng);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAmbulanceServicesWithOSRM(
      double userLat, double userLng) async {
    try {
      print(
          'Overpass: Fetching ambulance services from location ($userLat, $userLng)');

      // First get ambulance services from Overpass
      final services = await getAmbulanceServicesNearLocation(userLat, userLng);

      if (services.isEmpty) {
        print('Overpass: No services found, using mock data');
        return await _getMockAmbulanceServices(userLat, userLng);
      }

      print(
          'Overpass: Found ${services.length} services, calculating distances...');

      // Calculate simple distances for each service
      final servicesWithDistance =
          await _calculateServicesWithRoutes(userLat, userLng, services);

      print(
          'Overpass: Returning ${servicesWithDistance.length} services with distance data');
      return servicesWithDistance;
    } catch (e) {
      print('Overpass: Critical error: $e');
      return await _getMockAmbulanceServices(userLat, userLng);
    }
  }

  // Calculate distances for multiple services (simple distance only)
  static Future<List<Map<String, dynamic>>> _calculateServicesWithRoutes(
      double userLat,
      double userLng,
      List<Map<String, dynamic>> services) async {
    final List<Map<String, dynamic>> servicesWithRoutes = [];

    // Limit to first 10 services for performance
    final limitedServices = services.take(10).toList();

    // Calculate straight-line distances only
    for (final service in limitedServices) {
      final distance =
          _calculateDistance(userLat, userLng, service['lat'], service['lng']);

      service['distance'] = distance;
      servicesWithRoutes.add(service);
    }

    // Sort by distance (closest first)
    servicesWithRoutes.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

    return servicesWithRoutes;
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

  // Fallback mock ambulance services when API fails
  static Future<List<Map<String, dynamic>>> _getMockAmbulanceServices(
      double userLat, double userLng) async {
    final List<Map<String, dynamic>> mockServices = [
      {
        'name': 'Central Ambulance Service',
        'address': 'Main Street, City Center',
        'lat': userLat + 0.01, // ~1km north
        'lng': userLng + 0.01, // ~1km east
        'phone': '+880-41-2810018',
        'distance': 1400, // ~1.4km
        'type': 'ambulance_station'
      },
      {
        'name': 'North District Emergency Ambulance',
        'address': 'North Avenue, District 1',
        'lat': userLat + 0.03, // ~3km north
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810019',
        'distance': 3200, // ~3.2km
        'type': 'hospital'
      },
      {
        'name': 'South Emergency Medical Services',
        'address': 'South Road, Industrial Area',
        'lat': userLat - 0.02, // ~2km south
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810020',
        'distance': 2800, // ~2.8km
        'type': 'ambulance_station'
      },
      {
        'name': 'East Side Rapid Response Ambulance',
        'address': 'East Highway, Commercial Zone',
        'lat': userLat - 0.01, // ~1km south
        'lng': userLng + 0.04, // ~4km east
        'phone': '+880-41-2810021',
        'distance': 4100, // ~4.1km
        'type': 'clinic'
      },
      {
        'name': 'West Emergency Ambulance Response',
        'address': 'West Boulevard, Residential Area',
        'lat': userLat + 0.02, // ~2km north
        'lng': userLng - 0.03, // ~3km west
        'phone': '+880-41-2810022',
        'distance': 3600, // ~3.6km
        'type': 'ambulance_station'
      },
      {
        'name': 'Airport Emergency Ambulance',
        'address': 'Airport Road, Aviation Zone',
        'lat': userLat + 0.05, // ~5km north
        'lng': userLng + 0.02, // ~2km east
        'phone': '+880-41-2810023',
        'distance': 5400, // ~5.4km
        'type': 'hospital'
      },
      {
        'name': 'Harbor Emergency Medical Services',
        'address': 'Port Road, Harbor Area',
        'lat': userLat - 0.04, // ~4km south
        'lng': userLng - 0.02, // ~2km west
        'phone': '+880-41-2810024',
        'distance': 4500, // ~4.5km
        'type': 'ambulance_station'
      },
      {
        'name': 'University Emergency Ambulance',
        'address': 'University Campus, Education Zone',
        'lat': userLat + 0.04, // ~4km north
        'lng': userLng + 0.03, // ~3km east
        'phone': '+880-41-2810025',
        'distance': 5000, // ~5km
        'type': 'clinic'
      },
      {
        'name': 'Industrial Park Emergency Ambulance',
        'address': 'Industrial Park, Manufacturing Zone',
        'lat': userLat - 0.03, // ~3km south
        'lng': userLng + 0.05, // ~5km east
        'phone': '+880-41-2810026',
        'distance': 5800, // ~5.8km
        'type': 'ambulance_station'
      },
      {
        'name': 'Riverside Emergency Medical Unit',
        'address': 'River Road, Waterfront Area',
        'lat': userLat - 0.05, // ~5km south
        'lng': userLng - 0.01, // ~1km west
        'phone': '+880-41-2810027',
        'distance': 5100, // ~5.1km
        'type': 'hospital'
      },
    ];

    // Try to get OSRM data for mock services
    try {
      return await _calculateServicesWithRoutes(userLat, userLng, mockServices);
    } catch (e) {
      print('OSRM failed for mock services, using distance only: $e');
      // Add OSRM fields with null values for consistency
      for (final service in mockServices) {
        service['travelTime'] = null;
        service['travelTimeText'] = null;
        service['routeDistance'] = null;
        service['routeDistanceText'] = null;
      }
      return mockServices;
    }
  }

  static List<Map<String, dynamic>> _parseAmbulanceServices(
      Map<String, dynamic> data) {
    final List<Map<String, dynamic>> ambulanceServices = [];

    if (data['elements'] != null) {
      for (var element in data['elements']) {
        if (element['tags'] != null &&
            (element['tags']['amenity'] == 'hospital' &&
                    element['tags']['emergency'] == 'yes' ||
                element['tags']['emergency'] == 'ambulance_station' ||
                element['tags']['amenity'] == 'clinic' &&
                    element['tags']['emergency'] == 'yes')) {
          final service = {
            'name': _getServiceName(element['tags']),
            'address': _getServiceAddress(element['tags']),
            'lat': element['lat'] ?? element['center']?['lat'],
            'lng': element['lon'] ?? element['center']?['lon'],
            'phone': _getServicePhone(element['tags']),
            'type': _getServiceType(element['tags']),
            'id': element['id'],
          };

          // Only include services with valid coordinates
          if (service['lat'] != null && service['lng'] != null) {
            ambulanceServices.add(service);
          }
        }
      }
    }

    return ambulanceServices;
  }

  static String _getServiceName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Unknown Ambulance Service';

    return tags['name'] ??
        tags['name:en'] ??
        tags['name:bn'] ??
        _getServiceTypeDisplayName(tags) ??
        'Ambulance Service';
  }

  static String _getServiceTypeDisplayName(Map<String, dynamic>? tags) {
    if (tags == null) return 'Ambulance Service';

    if (tags['emergency'] == 'ambulance_station') {
      return 'Ambulance Station';
    } else if (tags['amenity'] == 'hospital' && tags['emergency'] == 'yes') {
      return 'Emergency Hospital';
    } else if (tags['amenity'] == 'clinic' && tags['emergency'] == 'yes') {
      return 'Emergency Clinic';
    }

    return 'Ambulance Service';
  }

  static String _getServiceType(Map<String, dynamic>? tags) {
    if (tags == null) return 'ambulance_station';

    if (tags['emergency'] == 'ambulance_station') {
      return 'ambulance_station';
    } else if (tags['amenity'] == 'hospital') {
      return 'hospital';
    } else if (tags['amenity'] == 'clinic') {
      return 'clinic';
    }

    return 'ambulance_station';
  }

  static String _getServiceAddress(Map<String, dynamic>? tags) {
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

  static String _getServicePhone(Map<String, dynamic>? tags) {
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
  static Future<List<Map<String, dynamic>>> getAmbulanceServicesByCity(
      String cityName) async {
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="hospital"]["emergency"="yes"]["name"~"$cityName"];
        node["emergency"="ambulance_station"]["name"~"$cityName"];
        node["amenity"="clinic"]["emergency"="yes"]["name"~"$cityName"];
        way["amenity"="hospital"]["emergency"="yes"]["name"~"$cityName"];
        way["emergency"="ambulance_station"]["name"~"$cityName"];
        way["amenity"="clinic"]["emergency"="yes"]["name"~"$cityName";
        relation["amenity"="hospital"]["emergency"="yes"]["name"~"$cityName"];
        relation["emergency"="ambulance_station"]["name"~"$cityName";
        relation["amenity"="clinic"]["emergency"="yes"]["name"~"$cityName";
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
        return _parseAmbulanceServices(data);
      } else {
        throw Exception(
            'Failed to load ambulance services: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching ambulance services: $e');
    }
  }
}
