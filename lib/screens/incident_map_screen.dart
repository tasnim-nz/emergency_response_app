import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';

class IncidentMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String title;
  final String incidentType;
  final String incidentDescription;
  final String incidentId;
  final String timestamp;

  const IncidentMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.incidentType,
    required this.incidentDescription,
    required this.incidentId,
    required this.timestamp,
  });

  @override
  State<IncidentMapScreen> createState() => _IncidentMapScreenState();
}

class _IncidentMapScreenState extends State<IncidentMapScreen> {
  final MapController _mapController = MapController();
  List<Marker> _nearbyMarkers = [];
  List<LatLng> _routePoints = [];

  bool _loadingServices = false;
  bool _loadingRoute = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startProgressiveLoading();
  }

  Future<void> _startProgressiveLoading() async {
    await _fetchNearbyServices();
    await _fetchRoute();
  }

  Future<void> _fetchNearbyServices() async {
    if (!mounted) return;
    setState(() {
      _loadingServices = true;
      _errorMessage = null;
    });

    final query = '''
      [out:json];
      (
        node["amenity"="hospital"](around:2000, ${widget.latitude}, ${widget.longitude});
        node["amenity"="police"](around:2000, ${widget.latitude}, ${widget.longitude});
      );
      out body;
    ''';

    try {
      final response = await http
          .post(
            Uri.parse('https://overpass-api.de/api/interpreter'),
            body: query,
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<Marker> markers = [];

        for (var element in data['elements']) {
          final lat = element['lat'] as double;
          final lon = element['lon'] as double;
          final amenity = element['tags']['amenity'];
          final name = element['tags']['name'] ??
              (amenity == 'hospital' ? 'Hospital' : 'Police');

          markers.add(
            Marker(
              point: LatLng(lat, lon),
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: () => _showPlaceInfo(name, amenity),
                child: Icon(
                  amenity == 'hospital'
                      ? Icons.local_hospital
                      : Icons.local_police,
                  color: amenity == 'hospital' ? Colors.green : Colors.blue,
                  size: 30,
                ),
              ),
            ),
          );
        }

        if (mounted) {
          setState(() {
            _nearbyMarkers = markers;
            _loadingServices = false;
          });
        }
      } else {
        throw Exception('Failed to load services');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingServices = false;
          _errorMessage = "Nearby help data unavailable";
        });
      }
    }
  }

  Future<void> _fetchRoute() async {
    if (!mounted) return;
    setState(() => _loadingRoute = true);

    try {
      Position? userPos;
      try {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          userPos = await Geolocator.getCurrentPosition(
            locationSettings:
                const LocationSettings(accuracy: LocationAccuracy.high),
          ).timeout(const Duration(seconds: 10));
        }
      } catch (e) {
        debugPrint("Location error: $e");
      }

      if (userPos == null) {
        if (mounted) setState(() => _loadingRoute = false);
        return;
      }

      final url =
          'http://router.project-osrm.org/route/v1/driving/${userPos.longitude},${userPos.latitude};${widget.longitude},${widget.latitude}?geometries=geojson';
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final coordinates =
              data['routes'][0]['geometry']['coordinates'] as List;
          final List<LatLng> points = coordinates
              .map((c) => LatLng(c[1] as double, c[0] as double))
              .toList();

          if (mounted) {
            setState(() {
              _routePoints = points;
              _loadingRoute = false;
            });
          }
        }
      } else {
        throw Exception("Route failed");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingRoute = false;
          _errorMessage = _errorMessage == null
              ? "Navigation unavailable"
              : "$_errorMessage & Navigation unavailable";
        });
      }
    }
  }

  void _showPlaceInfo(String name, String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$type: $name'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _shareIncident() {
    final googleMapsUrl =
        'https://www.google.com/maps?q=${widget.latitude},${widget.longitude}';
    final shareText = '''
🚨 EMERGENCY ALERT 🚨

Type: ${widget.incidentType}
Description: ${widget.incidentDescription}

Location: $googleMapsUrl
Incident ID: ${widget.incidentId}
Time: ${widget.timestamp}
''';

    Share.share(shareText, subject: 'Emergency Alert: ${widget.incidentType}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFFFF4D6D),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareIncident,
            tooltip: 'Share Incident',
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(widget.latitude, widget.longitude),
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.khulna_emergency_response',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: const Color(0xFFFF4D6D),
                      strokeWidth: 4.0,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(widget.latitude, widget.longitude),
                    width: 60,
                    height: 60,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 45,
                    ),
                  ),
                  ..._nearbyMarkers,
                ],
              ),
            ],
          ),

          // Loading indicator
          if (_loadingServices || _loadingRoute)
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFFFF4D6D)),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _loadingServices
                            ? "Searching nearby help..."
                            : "Calculating route...",
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Error message
          if (_errorMessage != null)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: Colors.amber, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.brown),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 14),
                        onPressed: () => setState(() => _errorMessage = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
