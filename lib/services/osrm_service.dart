import 'dart:convert';
import 'package:http/http.dart' as http;

class OSRMService {
  static const String _baseUrl = 'https://router.project-osrm.org';
  
  // Calculate route and travel time between two points
  static Future<Map<String, dynamic>?> getRoute(
    double startLat, 
    double startLng, 
    double endLat, 
    double endLng
  ) async {
    try {
      print('OSRM: Requesting route from ($startLat, $startLng) to ($endLat, $endLng)');
      
      final url = '$_baseUrl/route/v1/driving/'
          '${startLng.toStringAsFixed(6)},${startLat.toStringAsFixed(6)};'
          '${endLng.toStringAsFixed(6)},${endLat.toStringAsFixed(6)}'
          '?overview=full&geometries=geojson&alternatives=false';
      
      print('OSRM: URL: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'KhulnaEmergency/1.0'},
      ).timeout(const Duration(seconds: 10));
      
      print('OSRM: Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          print('OSRM: Route found successfully');
          return route;
        } else {
          print('OSRM: No routes in response');
        }
      } else {
        print('OSRM: HTTP error ${response.statusCode}');
      }
      return null;
    } catch (e) {
      print('OSRM Route Error: $e');
      return null;
    }
  }
  
  // Get travel time in seconds
  static Future<int?> getTravelTime(
    double startLat, 
    double startLng, 
    double endLat, 
    double endLng
  ) async {
    try {
      final route = await getRoute(startLat, startLng, endLat, endLng);
      if (route != null && route['duration'] != null) {
        return (route['duration'] as num).toInt();
      }
      return null;
    } catch (e) {
      print('OSRM Travel Time Error: $e');
      return null;
    }
  }
  
  // Get distance in meters
  static Future<double?> getDistance(
    double startLat, 
    double startLng, 
    double endLat, 
    double endLng
  ) async {
    try {
      final route = await getRoute(startLat, startLng, endLat, endLng);
      if (route != null && route['distance'] != null) {
        return (route['distance'] as num).toDouble();
      }
      return null;
    } catch (e) {
      print('OSRM Distance Error: $e');
      return null;
    }
  }
  
  // Get formatted travel time (e.g., "5 min", "12 km")
  static Future<Map<String, String>?> getFormattedRouteInfo(
    double startLat, 
    double startLng, 
    double endLat, 
    double endLng
  ) async {
    try {
      final route = await getRoute(startLat, startLng, endLat, endLng);
      if (route != null) {
        final duration = route['duration'] as num? ?? 0;
        final distance = route['distance'] as num? ?? 0;
        
        // Format duration
        String timeText;
        if (duration < 60) {
          timeText = '${duration.round()} sec';
        } else if (duration < 3600) {
          final minutes = (duration / 60).round();
          timeText = '$minutes min';
        } else {
          final hours = (duration / 3600).floor();
          final minutes = ((duration % 3600) / 60).round();
          timeText = '${hours}h ${minutes}min';
        }
        
        // Format distance
        String distanceText;
        if (distance < 1000) {
          distanceText = '${distance.round()} m';
        } else {
          final km = (distance / 1000).toStringAsFixed(1);
          distanceText = '$km km';
        }
        
        return {
          'time': timeText,
          'distance': distanceText,
          'duration': duration.toString(),
          'distanceMeters': distance.toString(),
        };
      }
      return null;
    } catch (e) {
      print('OSRM Formatted Route Error: $e');
      return null;
    }
  }
  
  // Get multiple routes for comparison (fastest, shortest)
  static Future<List<Map<String, dynamic>>> getMultipleRoutes(
    double startLat, 
    double startLng, 
    double endLat, 
    double endLng
  ) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/route/v1/driving/$startLng,$startLat;$endLng,$endLat'
        '?alternatives=true&overview=full&geometries=geojson&steps=true'
      );
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          return List<Map<String, dynamic>>.from(data['routes']);
        }
      }
      return [];
    } catch (e) {
      print('OSRM Multiple Routes Error: $e');
      return [];
    }
  }
  
  // Get nearest road segment to a point (for snapping to road network)
  static Future<Map<String, dynamic>?> getNearestRoad(
    double lat, 
    double lng
  ) async {
    try {
      final url = Uri.parse('$_baseUrl/nearest/v1/driving/$lng,$lat');
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['waypoints'] != null && data['waypoints'].isNotEmpty) {
          return data['waypoints'][0];
        }
      }
      return null;
    } catch (e) {
      print('OSRM Nearest Road Error: $e');
      return null;
    }
  }
  
  // Batch route calculations for multiple destinations
  static Future<List<Map<String, dynamic>>> calculateRoutesToMultipleDestinations(
    double startLat, 
    double startLng, 
    List<Map<String, double>> destinations
  ) async {
    final List<Map<String, dynamic>> results = [];
    
    for (final dest in destinations) {
      try {
        final routeInfo = await getFormattedRouteInfo(
          startLat, 
          startLng, 
          dest['lat']!, 
          dest['lng']!
        );
        
        if (routeInfo != null) {
          results.add({
            'lat': dest['lat'],
            'lng': dest['lng'],
            'time': routeInfo['time'],
            'distance': routeInfo['distance'],
            'duration': int.parse(routeInfo['duration']!),
            'distanceMeters': double.parse(routeInfo['distanceMeters']!),
          });
        }
      } catch (e) {
        print('Batch route calculation error for ${dest['lat']}, ${dest['lng']}: $e');
      }
    }
    
    // Sort by duration (fastest first)
    results.sort((a, b) => (a['duration'] as int).compareTo(b['duration'] as int));
    
    return results;
  }
}
