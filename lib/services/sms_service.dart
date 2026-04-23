import 'package:url_launcher/url_launcher.dart';

class SMSService {
  static const List<String> emergencyContacts = ['+8801234567890'];

  static Future<void> sendEmergencySMS(double lat, double lng) async {
    String message =
        "🚨 EMERGENCY!\nI need help.\nLocation: https://maps.google.com/?q=$lat,$lng";

    String phones = emergencyContacts.join(',');
    final Uri smsUri =
        Uri.parse('sms:$phones?body=${Uri.encodeComponent(message)}');

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    } else {
      throw 'Could not open SMS app.';
    }
  }
}
