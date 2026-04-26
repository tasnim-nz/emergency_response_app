import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:location/location.dart';
import '../widgets/app_drawer.dart';
import '../services/storage_service.dart';
import '../services/emergency_service.dart';
import 'emergency_feed_screen.dart';

import '../theme/brand_theme.dart';

// ─── Theme Awareness ─────────────────────────────────────────────────────────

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
  bool _useFirestore = true;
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
            _showSnack('Location services disabled. Using default location.');
          }
          return {'lat': 22.8456, 'lng': 89.5600};
        }
      }

      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          if (mounted) {
            _showSnack('Location permission denied. Using default location.');
          }
          return {'lat': 22.8456, 'lng': 89.5600};
        }
      }

      final locationData = await _location.getLocation();
      return {
        'lat': locationData.latitude ?? 22.8456,
        'lng': locationData.longitude ?? 89.5600,
      };
    } catch (e) {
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
      _showSnack('Failed to pick image: $e');
    }
  }

  Future<void> _showImageSourcePicker() async {
    if (_isSubmitting) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ImageSourceSheet(
        hasImage: _selectedImage != null,
        onCamera: () {
          Navigator.pop(context);
          _pickImage(ImageSource.camera);
        },
        onGallery: () {
          Navigator.pop(context);
          _pickImage(ImageSource.gallery);
        },
        onRemove: () {
          Navigator.pop(context);
          if (!mounted) return;
          setState(() => _selectedImage = null);
        },
      ),
    );
  }

  Future<String?> uploadToCloudinary(File imageFile) async {
    try {
      final url =
          Uri.parse('https://api.cloudinary.com/v1_1/dbrlugywi/image/upload');
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = 'emergency_response'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response =
          await request.send().timeout(const Duration(seconds: 15));
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonMap = jsonDecode(responseString);

      if (response.statusCode == 200 && jsonMap['secure_url'] != null) {
        return jsonMap['secure_url'];
      } else {
        debugPrint(
            'Cloudinary upload error: ${jsonMap['error']?['message'] ?? 'Unknown error'}');
        return null;
      }
    } catch (e) {
      debugPrint('Cloudinary upload exception: $e');
      return null;
    }
  }

  void _submitEmergency() async {
    if (_descController.text.trim().isEmpty) {
      _showSnack('Please enter a description');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final location = await _getCurrentLocation();
      final latitude = location?['lat'] ?? 22.8456;
      final longitude = location?['lng'] ?? 89.5600;
      String? imageUrl;

      if (_useFirestore && _selectedImage != null) {
        imageUrl = await uploadToCloudinary(_selectedImage!);
        if (imageUrl == null && mounted) {
          _showSnack(
              'Image upload failed. Incident will be submitted without image.');
        }
      }

      final incident = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': _selectedType,
        'description': _descController.text,
        'timestamp': DateTime.now().toIso8601String(),
        'userId': 'current_mock_user',
        'lat': latitude,
        'lng': longitude,
        'imageUrl': imageUrl,
        'imagePath': _selectedImage?.path,
      };

      await StorageService.saveIncident(incident);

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
      _showSnack('Emergency reported successfully!', isSuccess: true);
      _descController.clear();
      setState(() => _selectedImage = null);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const EmergencyFeedScreen()),
      );
    } catch (e) {
      if (mounted) _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
    final c = BrandTheme(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isSuccess ? const Color(0xFF388E3C) : c.rose600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Scaffold(
      backgroundColor: c.bg,
      drawer: const AppDrawer(currentRoute: '/select_emergency'),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _ReportHeader()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Type Selector ──────────────────────────────────────
                _SectionLabel(
                    label: 'Emergency Type', icon: Icons.category_rounded),
                const SizedBox(height: 10),
                _TypeSelector(
                  types: _types,
                  selected: _selectedType,
                  onSelected: _isSubmitting
                      ? null
                      : (t) => setState(() => _selectedType = t),
                ),

                const SizedBox(height: 24),

                // ── Description ────────────────────────────────────────
                _SectionLabel(
                    label: 'Description', icon: Icons.edit_note_rounded),
                const SizedBox(height: 10),
                _DescriptionField(
                  controller: _descController,
                  enabled: !_isSubmitting,
                ),

                const SizedBox(height: 24),

                // ── Image Picker ───────────────────────────────────────
                _SectionLabel(
                    label: 'Photo (Optional)', icon: Icons.add_a_photo_rounded),
                const SizedBox(height: 10),
                _ImagePickerTile(
                  selectedImage: _selectedImage,
                  isSubmitting: _isSubmitting,
                  onTap: _showImageSourcePicker,
                ),

                const SizedBox(height: 24),

                // ── Share to Feed toggle ───────────────────────────────
                _SectionLabel(
                    label: 'Share to Feed', icon: Icons.cloud_upload_rounded),
                const SizedBox(height: 10),
                _ShareToggle(
                  value: _useFirestore,
                  enabled: !_isSubmitting,
                  onChanged: (v) => setState(() => _useFirestore = v),
                ),

                const SizedBox(height: 28),

                // ── Submit ─────────────────────────────────────────────
                _SubmitButton(
                  isSubmitting: _isSubmitting,
                  onTap: _submitEmergency,
                ),

                const SizedBox(height: 16),

                // ── Info banner ────────────────────────────────────────
                _InfoBanner(),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Report Header ────────────────────────────────────────────────────────────
class _ReportHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, statusBarHeight + 20, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x40FF4D6D),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const EmergencyFeedScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.feed_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                ),
                child: const Icon(Icons.report_problem_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report Emergency',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Help services respond quickly',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Section Label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SectionLabel({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.rose100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 14, color: c.rose600),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: c.rose600,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }
}

// ─── Type Selector ────────────────────────────────────────────────────────────
class _TypeSelector extends StatelessWidget {
  final List<String> types;
  final String selected;
  final ValueChanged<String>? onSelected;

  const _TypeSelector(
      {required this.types, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: types.map((t) {
        final isSelected = t == selected;
        final color = _typeColor(t);
        return GestureDetector(
          onTap: onSelected != null ? () => onSelected!(t) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? color.withValues(alpha: 0.1) : c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? color : c.divider,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_typeIcon(t),
                    size: 18, color: isSelected ? color : c.textTertiary),
                const SizedBox(width: 8),
                Text(
                  t,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? color : c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _typeColor(String t) {
    switch (t.toLowerCase()) {
      case 'fire':
        return const Color(0xFFD32F2F);
      case 'accident':
        return const Color(0xFFE65100);
      case 'medical':
        return const Color(0xFF1565C0);
      case 'crime':
        return const Color(0xFF6A1B9A);
      default:
        return const Color(0xFF7A5562);
    }
  }

  IconData _typeIcon(String t) {
    switch (t.toLowerCase()) {
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'accident':
        return Icons.directions_car_rounded;
      case 'medical':
        return Icons.local_hospital_rounded;
      case 'crime':
        return Icons.shield_rounded;
      default:
        return Icons.warning_rounded;
    }
  }
}

// ─── Description Field ────────────────────────────────────────────────────────
class _DescriptionField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;

  const _DescriptionField({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.divider, width: 1),
        boxShadow: [
          BoxShadow(
            color: c.rose400.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        maxLines: 5,
        minLines: 3,
        style: TextStyle(fontSize: 14.5, color: c.textPrimary, height: 1.5),
        decoration: InputDecoration(
          hintText:
              'Describe the emergency — location, severity, people affected…',
          hintStyle: TextStyle(color: c.textTertiary, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}

// ─── Image Picker Tile ────────────────────────────────────────────────────────
class _ImagePickerTile extends StatelessWidget {
  final File? selectedImage;
  final bool isSubmitting;
  final VoidCallback onTap;

  const _ImagePickerTile({
    required this.selectedImage,
    required this.isSubmitting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    if (selectedImage != null) {
      return Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              selectedImage!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: isSubmitting ? null : onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: c.rose50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.divider, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.edit_rounded, size: 16, color: c.rose500),
                  SizedBox(width: 6),
                  Text('Change Image',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.rose500)),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: isSubmitting ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: c.divider, width: 1.5, style: BorderStyle.solid),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: c.rose100,
                borderRadius: BorderRadius.circular(14),
              ),
              child:
                  Icon(Icons.add_a_photo_rounded, color: c.rose500, size: 24),
            ),
            const SizedBox(height: 10),
            Text('Tap to add a photo',
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary)),
            const SizedBox(height: 3),
            Text('Camera or gallery',
                style: TextStyle(fontSize: 12, color: c.textTertiary)),
          ],
        ),
      ),
    );
  }
}

// ─── Share Toggle ─────────────────────────────────────────────────────────────
class _ShareToggle extends StatelessWidget {
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _ShareToggle(
      {required this.value, required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: value ? c.rose500.withValues(alpha: 0.06) : c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: value ? c.rose200 : c.divider,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: value ? c.rose100 : const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.cloud_upload_rounded,
                size: 20, color: value ? c.rose500 : c.textTertiary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Share to Emergency Feed',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Other users will see this in real-time',
                  style: TextStyle(fontSize: 12, color: c.textTertiary),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: enabled ? () => onChanged(!value) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                color: value ? c.rose500 : const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 1))
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Submit Button ────────────────────────────────────────────────────────────
class _SubmitButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onTap;

  const _SubmitButton({required this.isSubmitting, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return GestureDetector(
      onTap: isSubmitting ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 56,
        decoration: BoxDecoration(
          gradient: isSubmitting
              ? null
              : const LinearGradient(
                  colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: isSubmitting ? const Color(0xFFE0E0E0) : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSubmitting
              ? []
              : [
                  BoxShadow(
                    color: c.rose500.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  )
                ],
        ),
        child: Center(
          child: isSubmitting
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: c.rose500,
                    strokeWidth: 2.5,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 10),
                    Text(
                      'SUBMIT EMERGENCY',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─── Info Banner ──────────────────────────────────────────────────────────────
class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFE082), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: Color(0xFFF57F17), size: 16),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Your location and contact information will be included with the report to help emergency services reach you quickly.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF795548),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Image Source Sheet ───────────────────────────────────────────────────────
class _ImageSourceSheet extends StatelessWidget {
  final bool hasImage;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRemove;

  const _ImageSourceSheet({
    required this.hasImage,
    required this.onCamera,
    required this.onGallery,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: c.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text('Add Photo',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary)),
          const SizedBox(height: 16),
          _SheetTile(
            icon: Icons.photo_camera_rounded,
            label: 'Take Photo',
            onTap: onCamera,
          ),
          const SizedBox(height: 8),
          _SheetTile(
            icon: Icons.photo_library_rounded,
            label: 'Choose from Gallery',
            onTap: onGallery,
          ),
          if (hasImage) ...[
            const SizedBox(height: 8),
            _SheetTile(
              icon: Icons.delete_outline_rounded,
              label: 'Remove Image',
              onTap: onRemove,
              isDestructive: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SheetTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    final color = isDestructive ? const Color(0xFFD32F2F) : c.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: isDestructive ? const Color(0xFFFFF5F5) : c.rose50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDestructive ? const Color(0xFFFFCDD2) : c.divider,
              width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }
}
