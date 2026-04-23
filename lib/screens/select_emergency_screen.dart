import 'package:flutter/material.dart';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:location/location.dart';
import '../widgets/app_drawer.dart';
import '../services/storage_service.dart';
import '../services/emergency_service.dart';
import 'incident_history_screen.dart';
import 'emergency_feed_screen.dart';

class SelectEmergencyScreen extends StatefulWidget {
  const SelectEmergencyScreen({Key? key}) : super(key: key);

  @override
  _SelectEmergencyScreenState createState() => _SelectEmergencyScreenState();
}

class _SelectEmergencyScreenState extends State<SelectEmergencyScreen> {
  final TextEditingController _descController = TextEditingController();
  final List<String> _types = ['Fire', 'Accident', 'Medical', 'Crime', 'Other'];
  String _selectedType = 'Fire';

  bool _isSubmitting = false;
  bool _useFirestore = true; // Toggle between Firestore and local storage
  File? _selectedImage;

  final Location _location = Location();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<Map<String, double>?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Location services are disabled. Using default location.'),
              ),
            );
          }
          // Return default location (Khulna, Bangladesh)
          return {'lat': 22.8456, 'lng': 89.5600};
        }
      }

      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('Location permission denied. Using default location.'),
              ),
            );
          }
          // Return default location (Khulna, Bangladesh)
          return {'lat': 22.8456, 'lng': 89.5600};
        }
      }

      final LocationData locationData = await _location.getLocation();
      return {
        'lat': locationData.latitude ?? 22.8456,
        'lng': locationData.longitude ?? 89.5600,
      };
    } catch (e) {
      print('Error getting location: $e');
      // Return default location (Khulna, Bangladesh)
      return {'lat': 22.8456, 'lng': 89.5600};
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (picked == null) return;

      if (!mounted) return;
      setState(() => _selectedImage = File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _showImageSourcePicker() async {
    if (_isSubmitting) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_selectedImage != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('Remove selected image'),
                  onTap: () {
                    Navigator.pop(context);
                    if (!mounted) return;
                    setState(() => _selectedImage = null);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _submitEmergency() async {
    if (_descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Get current location
      final location = await _getCurrentLocation();
      final latitude = location?['lat'] ?? 22.8456;
      final longitude = location?['lng'] ?? 89.5600;
      String? imageUrl;

      if (_useFirestore && _selectedImage != null) {
        final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final Reference storageRef = FirebaseStorage.instance
            .ref()
            .child('emergency_images/$fileName');

        await storageRef.putFile(_selectedImage!);
        imageUrl = await storageRef.getDownloadURL();
      }

      // Save to local storage
      final incident = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': _selectedType,
        'description': _descController.text,
        'timestamp': DateTime.now().toIso8601String(),
        'userId': 'current_mock_user',
        'lat': latitude,
        'lng': longitude,
        'imagePath': _selectedImage?.path,
      };

      await StorageService.saveIncident(incident);

      // Save to Firestore if enabled
      if (_useFirestore) {
        await EmergencyService.saveEmergency(
          type: _selectedType,
          description: _descController.text,
          latitude: latitude,
          longitude: longitude,
          imageUrl: imageUrl,
        );
      }

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency Reported Successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // Clear the form
      _descController.clear();
      setState(() => _selectedImage = null);

      // Navigate to Emergency Feed screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const EmergencyFeedScreen()),
      );
    } catch (e) {
      print('Error submitting emergency: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Emergency'),
        backgroundColor: Colors.redAccent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.feed),
            tooltip: 'View Emergency Feed',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const EmergencyFeedScreen()),
              );
            },
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/select_emergency'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Report an Emergency',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Help emergency services respond quickly by providing accurate information.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 24),

            // Emergency Type Dropdown
            Text(
              'Emergency Type *',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedType,
              items: _types
                  .map((t) => DropdownMenuItem(
                        value: t,
                        child: Row(
                          children: [
                            _getEmergencyIcon(t),
                            const SizedBox(width: 8),
                            Text(t),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _selectedType = val!),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: _getEmergencyIcon(_selectedType),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 24),

            // Description Text Field
            Text(
              'Description *',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText:
                    'Describe the emergency (e.g., location, severity, affected people)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
              maxLines: 5,
              minLines: 3,
            ),
            const SizedBox(height: 24),

            // Optional image picker
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _isSubmitting ? null : _showImageSourcePicker,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(
                  _selectedImage == null
                      ? 'Add Image (Optional)'
                      : 'Change Image (Optional)',
                ),
              ),
            ),
            if (_selectedImage != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _selectedImage!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Firestore Toggle
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border.all(color: Colors.blue.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.cloud_upload, color: Colors.blue.shade700),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share to Emergency Feed',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          'Other users will see this in real-time',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Colors.grey.shade600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _useFirestore,
                    onChanged: _isSubmitting
                        ? null
                        : (val) => setState(() => _useFirestore = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Submit Button
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitEmergency,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  disabledBackgroundColor: Colors.grey.shade400,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'SUBMIT EMERGENCY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Additional Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                border: Border.all(color: Colors.amber.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info, color: Colors.amber.shade700, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your location and contact information will be included with the report to help emergency services reach you quickly.',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey.shade700,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getEmergencyIcon(String type) {
    IconData iconData;
    Color color;

    switch (type.toLowerCase()) {
      case 'fire':
        iconData = Icons.fire_extinguisher;
        color = Colors.red;
        break;
      case 'accident':
        iconData = Icons.directions_car;
        color = Colors.orange;
        break;
      case 'medical':
        iconData = Icons.local_hospital;
        color = Colors.blue;
        break;
      case 'crime':
        iconData = Icons.security;
        color = Colors.purple;
        break;
      default:
        iconData = Icons.warning;
        color = Colors.grey;
    }

    return Icon(iconData, color: color);
  }
}
