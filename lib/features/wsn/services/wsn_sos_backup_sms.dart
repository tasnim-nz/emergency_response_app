import 'package:url_launcher/url_launcher.dart';

import '../models/wsn_sos_packet.dart';

/// Opens the **system SMS screen** with a pre-filled emergency text.
///
/// This does **not** auto-send (OS requires user confirmation) — good for ethics + demo.
class WsnSosBackupSms {
  WsnSosBackupSms._();

  /// Bangladesh emergency short code used in your other UI; change if needed.
  static const String defaultEmergencyNumber = '999';

  static Future<bool> tryOpenComposer({
    required WsnSosPacket packet,
    required int nodesFound,
    required int relayHops,
    String number = defaultEmergencyNumber,
  }) async {
    final body =
        'Khulna Emergency SOS backup\n'
        'id: ${packet.messageId}\n'
        'from: ${packet.senderName}\n'
        'hops: $relayHops | BLE nodes seen: $nodesFound\n'
        'loc(approx): ${packet.latitude.toStringAsFixed(4)}, ${packet.longitude.toStringAsFixed(4)}';

    final uri = Uri(
      scheme: 'sms',
      path: number,
      queryParameters: <String, String>{'body': body},
    );

    if (!await canLaunchUrl(uri)) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.platformDefault);
  }
}
