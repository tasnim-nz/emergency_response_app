import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/emergency_contact.dart';

class EmergencyContactService {
  static const String _contactsKey = 'emergency_contacts';

  Future<void> saveContacts(List<EmergencyContact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(
      contacts.map((contact) => contact.toJson()).toList(),
    );
    await prefs.setString(_contactsKey, encodedData);
  }

  Future<List<EmergencyContact>> getContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? contactsString = prefs.getString(_contactsKey);

    if (contactsString == null || contactsString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decodedData = jsonDecode(contactsString);
      return decodedData
          .map((item) => EmergencyContact.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }
}
