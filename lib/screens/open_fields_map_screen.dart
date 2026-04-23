import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/open_field_service.dart';
import '../services/osrm_service.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;

class OpenFieldsMapScreen extends StatefulWidget {
  const OpenFieldsMapScreen({super.key});

  @override
  State<OpenFieldsMapScreen> createState() => _OpenFieldsMapScreenState();
}

class _OpenFieldsMapScreenState extends State<OpenFieldsMapScreen> {
  List<Map<String, dynamic>> _openFields = [];
  bool _isLoading = true;
  String _errorMessage = '';
  LocationData? _userLocation;
  late Location _locationService;
  List<LatLng> _routePoints = [];
  bool _showingRoute = false;

  @override
  void initState() {
    super.initState();
    _locationService = Location();
    _getUserLocationAndLoadFields();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open Fields Near You'),
        backgroundColor: Colors.teal[600],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh),
            onPressed: _getUserLocationAndLoadFields,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showOpenFieldsList(context),
        backgroundColor: Colors.teal[600],
        child: const Icon(Icons.list, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading open fields...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.teal,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _getUserLocationAndLoadFields,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_openFields.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.park_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No open fields found in your area',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return FlutterMap(
      options: MapOptions(
        initialCenter: _userLocation != null
            ? LatLng(_userLocation!.latitude!, _userLocation!.longitude!)
            : const LatLng(22.8456, 89.5403), // Fallback to Khulna center
        initialZoom: 13.0,
      ),
      children: [
        TileLayer(
          urlTemplate: Theme.of(context).brightness == Brightness.dark
              ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
              : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.example.khulna_emergency_response',
        ),
        if (_showingRoute && _routePoints.isNotEmpty)
          PolylineLayer(
            polylines: [
              Polyline(
                points: _routePoints,
                strokeWidth: 4.0,
                color: Colors.teal,
                borderColor: Colors.white,
                borderStrokeWidth: 2.0,
              ),
            ],
          ),
        MarkerLayer(
          markers: _createMarkers(context),
        ),
        if (_userLocation != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point:
                    LatLng(_userLocation!.latitude!, _userLocation!.longitude!),
                radius: 100, // 100m radius circle
                color: Colors.blue.withValues(alpha: 0.3),
                borderColor: Colors.blue,
                borderStrokeWidth: 2,
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _getUserLocationAndLoadFields() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // First check network connectivity
      if (!await _checkNetworkConnectivity()) {
        setState(() {
          _errorMessage =
              'No internet connection. Please check your network and try again.';
          _isLoading = false;
        });
        return;
      }

      // Request location permission
      var status = await Permission.locationWhenInUse.request();
      if (!status.isGranted) {
        setState(() {
          _errorMessage =
              'Location permission is required to find nearby open fields. Please enable it in Settings.';
          _isLoading = false;
        });
        return;
      }

      // Check if location service is enabled
      bool serviceEnabled = await _locationService.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _locationService.requestService();
        if (!serviceEnabled) {
          setState(() {
            _errorMessage =
                'Location services are disabled. Please enable them in Settings.';
            _isLoading = false;
          });
          return;
        }
      }

      // Get current location
      LocationData locationData = await _locationService.getLocation();

      setState(() {
        _userLocation = locationData;
      });

      // Load open fields near user's location
      final fields = await OpenFieldService.getOpenFieldsNearLocation(
        locationData.latitude!,
        locationData.longitude!,
      );

      setState(() {
        _openFields = fields;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage =
            'Error: ${e.toString()}. Please check internet connection and permissions.';
        _isLoading = false;
      });
    }
  }

  Future<bool> _checkNetworkConnectivity() async {
    try {
      // Try multiple endpoints for better reliability
      final endpoints = [
        'https://jsonplaceholder.typicode.com/posts/1', // Lightweight API
        'https://httpbin.org/get', // Test endpoint
        'https://api.ipify.org?format=json', // IP check
      ];

      for (String endpoint in endpoints) {
        try {
          final response = await http
              .get(
                Uri.parse(endpoint),
              )
              .timeout(const Duration(seconds: 3));
          if (response.statusCode == 200) {
            return true;
          }
        } catch (e) {
          continue; // Try next endpoint
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  List<Marker> _createMarkers(BuildContext context) {
    final markers = <Marker>[];

    // Add user location marker
    if (_userLocation != null) {
      markers.add(
        Marker(
          point: LatLng(_userLocation!.latitude!, _userLocation!.longitude!),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.my_location,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      );
    }

    // Add open field markers
    markers.addAll(_openFields.map((field) {
      return Marker(
        point: LatLng(field['lat'], field['lng']),
        width: 80,
        height: 80,
        child: GestureDetector(
          onTap: () => _showFieldDetails(context, field),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _getFieldColor(field['type']),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _getFieldIcon(field['type']),
                  color: Colors.white,
                  size: 24,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  field['name'].split(' ')[0], // Show first word only
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _getFieldColor(field['type']),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList());

    return markers;
  }

  Color _getFieldColor(String? type) {
    switch (type) {
      case 'park':
        return Colors.green;
      case 'garden':
        return Colors.pink;
      case 'playground':
        return Colors.orange;
      case 'sports_centre':
        return Colors.blue;
      case 'pitch':
        return Colors.purple;
      case 'field':
        return Colors.teal;
      case 'grass':
        return Colors.lime;
      case 'recreation_ground':
        return Colors.brown;
      default:
        return Colors.teal;
    }
  }

  IconData _getFieldIcon(String? type) {
    switch (type) {
      case 'park':
        return Icons.park;
      case 'garden':
        return Icons.yard;
      case 'playground':
        return Icons.toys;
      case 'sports_centre':
        return Icons.sports_soccer;
      case 'pitch':
        return Icons.sports_volleyball;
      case 'field':
        return Icons.grass;
      case 'grass':
        return Icons.terrain;
      case 'recreation_ground':
        return Icons.nature_people;
      default:
        return Icons.park;
    }
  }

  void _showFieldDetails(BuildContext context, Map<String, dynamic> field) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
              maxWidth: MediaQuery.of(context).size.width * 0.95,
            ),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    field['name'],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Icon(
                    _getFieldIcon(field['type']),
                    size: 50,
                    color: _getFieldColor(field['type']),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    field['address'],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ðŸ“ž ${field['phone']}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text(
                            'Close',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                      if (_userLocation != null)
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              _showRouteToField(field);
                            },
                            icon: const Icon(Icons.directions, size: 22),
                            label: Text(
                                _showingRoute ? 'Hide Route' : 'Show Route'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            _makePhoneCall(field['phone']);
                          },
                          icon: const Icon(Icons.call, size: 22),
                          label: const Text('Call Now'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showRouteToField(Map<String, dynamic> field) async {
    if (_userLocation == null) return;

    if (_showingRoute) {
      // Hide route
      setState(() {
        _showingRoute = false;
        _routePoints = [];
      });
      return;
    }

    try {
      // Get route from OSRM
      final route = await OSRMService.getRoute(
        _userLocation!.latitude!,
        _userLocation!.longitude!,
        field['lat'],
        field['lng'],
      );

      if (route != null && route['geometry'] != null) {
        // Parse GeoJSON geometry coordinates
        final coordinates = route['geometry']['coordinates'] as List;
        final List<LatLng> points = [];

        for (final coord in coordinates) {
          if (coord is List && coord.length >= 2) {
            // OSRM returns [lng, lat] format
            final lng = coord[0] as double;
            final lat = coord[1] as double;
            points.add(LatLng(lat, lng));
          }
        }

        setState(() {
          _routePoints = points;
          _showingRoute = true;
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Route to ${field['name']} displayed'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        // Fallback: show straight line
        setState(() {
          _routePoints = [
            LatLng(_userLocation!.latitude!, _userLocation!.longitude!),
            LatLng(field['lat'], field['lng']),
          ];
          _showingRoute = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Route data unavailable, showing straight line'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      // Error: show straight line as fallback
      setState(() {
        _routePoints = [
          LatLng(_userLocation!.latitude!, _userLocation!.longitude!),
          LatLng(field['lat'], field['lng']),
        ];
        _showingRoute = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error loading route, showing straight line'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _makePhoneCall(String phoneNumber) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact Field'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phone, color: Colors.teal, size: 40),
            const SizedBox(height: 16),
            Text(
              phoneNumber,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Use your phone dialer to call this number',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Please dial: $phoneNumber'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }

  void _showOpenFieldsList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text(
                    'Open Fields in Khulna',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: controller,
                      itemCount: _openFields.length,
                      itemBuilder: (context, index) {
                        final field = _openFields[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          elevation: 2,
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _getFieldColor(field['type'])
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                _getFieldIcon(field['type']),
                                color: _getFieldColor(field['type']),
                                size: 24,
                              ),
                            ),
                            title: Text(
                              field['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(field['address']),
                                const SizedBox(height: 4),
                                Text(
                                  field['phone'],
                                  style: const TextStyle(
                                    color: Colors.teal,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Distance: ${(field['distance'] / 1000).toStringAsFixed(1)} km',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: Icon(Icons.info_outline,
                                  color: _getFieldColor(field['type'])),
                              onPressed: () =>
                                  _showFieldDetails(context, field),
                            ),
                            onTap: () => _showFieldDetails(context, field),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
