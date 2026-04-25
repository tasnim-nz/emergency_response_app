import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/emergency_contact.dart';
import '../services/emergency_contact_service.dart';

class SosController {
  static const String _historyKey = 'sos_event_history';
  final EmergencyContactService _contactService = EmergencyContactService();

  /// Main entry point to trigger the SOS sequence.
  Future<void> triggerSos(BuildContext context) async {
    try {
      // 1. GPS Location & Permissions
      final Position? position = await _getCurrentLocation(context);
      if (position == null) return; // Error dialog already shown in helper

      // 2. Load Contacts
      final List<EmergencyContact> allContacts = await _contactService.getContacts();
      if (allContacts.isEmpty) {
        _showErrorDialog(context, 'No Emergency contact found',
            'Please add emergency contacts in the contacts screen before using SOS.');
        return;
      }

      // 3. Selection Dialog
      final List<EmergencyContact>? selectedContacts = await _showContactSelectionDialog(context, allContacts);
      
      if (selectedContacts == null || selectedContacts.isEmpty) {
        // User cancelled or no selection
        if (selectedContacts != null && selectedContacts.isEmpty) {
           _showErrorDialog(context, 'No Selection', 'Please select at least one contact to send SOS.');
        }
        return;
      }

      // 4. Build SOS Message
      final String timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      final String sessionId = 'SOS-${DateTime.now().millisecondsSinceEpoch}';
      final String googleMapsUrl =
          'https://www.google.com/maps?q=${position.latitude},${position.longitude}';

      final String message = 'SOS! I need help!\n\n'
          'Location:\n$googleMapsUrl\n\n'
          'Time: $timestamp\n'
          'ID: $sessionId';

      // 5. Open SMS App
      final List<String> phoneNumbers = selectedContacts.map((c) => c.phone).toList();
      final bool smsSuccess = await _launchSms(phoneNumbers, message);
      
      if (smsSuccess) {
        // 6. Save History
        await _saveHistory(message, timestamp, position);

        // 7. Success Confirmation
        _showSuccessDialog(context);
      } else {
        _showErrorDialog(context, 'SMS Failed',
            'Could not open the SMS app. Please try calling emergency services directly.');
      }
    } catch (e) {
      _showErrorDialog(context, 'SOS Error', 'An unexpected error occurred: $e');
    }
  }

  /// Helper to get current GPS location with permission handling.
  Future<Position?> _getCurrentLocation(BuildContext context) async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showErrorDialog(context, 'Location Services Disabled',
          'Please enable location services to send your coordinates.');
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showErrorDialog(context, 'Permission Denied',
            'Location permission is required to fetch your emergency coordinates.');
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showErrorDialog(context, 'Permission Permanently Denied',
          'Location permissions are permanently denied. Please enable them in system settings.');
      return null;
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// Dialog to let user select which contacts to notify.
  Future<List<EmergencyContact>?> _showContactSelectionDialog(
      BuildContext context, List<EmergencyContact> contacts) async {
    List<EmergencyContact> selectedContacts = List.from(contacts);
    
    return showDialog<List<EmergencyContact>>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Select Contacts', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Choose contacts to send your SOS message to:'),
                    const SizedBox(height: 16),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: contacts.length,
                        itemBuilder: (context, index) {
                          final contact = contacts[index];
                          final isSelected = selectedContacts.contains(contact);
                          return CheckboxListTile(
                            activeColor: const Color(0xFFE11D48),
                            title: Text(contact.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                            subtitle: Text(contact.phone),
                            value: isSelected,
                            onChanged: (bool? value) {
                              setDialogState(() {
                                if (value == true) {
                                  selectedContacts.add(contact);
                                } else {
                                  selectedContacts.remove(contact);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE11D48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.pop(context, selectedContacts),
                  child: const Text('SEND SOS'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Launch SMS app with pre-filled message.
  Future<bool> _launchSms(List<String> recipients, String body) async {
    final String recipientString = recipients.join(',');
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: recipientString,
      queryParameters: <String, String>{
        'body': body,
      },
    );

    try {
      if (await canLaunchUrl(smsUri)) {
        return await launchUrl(smsUri);
      } else {
        // Fallback to single primary contact if multi-recipient fails
        if (recipients.isNotEmpty) {
          final Uri singleSmsUri = Uri(
            scheme: 'sms',
            path: recipients.first,
            queryParameters: <String, String>{
              'body': body,
            },
          );
          if (await canLaunchUrl(singleSmsUri)) {
            return await launchUrl(singleSmsUri);
          }
        }
      }
    } catch (e) {
      debugPrint('Error launching SMS: $e');
    }
    return false;
  }

  /// Emergency call functionality.
  Future<void> makeEmergencyCall() async {
    final Uri telUri = Uri(scheme: 'tel', path: '999');
    if (await canLaunchUrl(telUri)) {
      await launchUrl(telUri);
    }
  }

  /// Save SOS event to independent history store.
  Future<void> _saveHistory(String message, String time, Position pos) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> history = prefs.getStringList(_historyKey) ?? [];

    final Map<String, dynamic> event = {
      'message': message,
      'timestamp': time,
      'latitude': pos.latitude,
      'longitude': pos.longitude,
      'status': 'SMS Opened',
    };

    history.insert(0, jsonEncode(event));
    
    // Limit history size to 50 entries
    if (history.length > 50) history.removeLast();
    
    await prefs.setStringList(_historyKey, history);
  }

  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
          if (title.contains('SMS') || title.contains('Location'))
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                makeEmergencyCall();
              },
              child: const Text('CALL 999', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  void _showSuccessDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('SOS Triggered', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
            'SMS app opened with your location. Please press "Send" manually in your messenger to complete the SOS.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('DONE'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              makeEmergencyCall();
            },
            child: const Text('CALL 999', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

