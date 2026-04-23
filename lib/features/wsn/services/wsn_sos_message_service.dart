import 'dart:math';

import '../models/wsn_sos_packet.dart';

/// Builds SOS packets and unique ids — no network, all local.
///
/// **Later:** replace [latitude]/[longitude] placeholders with values from your
/// existing `location` package flow (same pattern as your map screens).
class WsnSosMessageService {
  WsnSosMessageService._();
  static final WsnSosMessageService instance = WsnSosMessageService._();

  final _random = Random();

  /// Every new SOS gets a fresh id so the relay layer can detect duplicates.
  String newMessageId() {
    final t = DateTime.now().microsecondsSinceEpoch;
    final r = _random.nextInt(900) + 100;
    return 'sos_${t}_$r';
  }

  /// Default coordinates near Khulna (placeholder until real GPS is wired).
  static const double placeholderLat = 22.8456;
  static const double placeholderLng = 89.5403;

  /// Ready-made packet for the professor demo (tweak [ttl] / [alertType] as you like).
  WsnSosPacket buildSampleEmergency({
    required String localNodeId,
    required String senderDisplayName,
    double? latitude,
    double? longitude,
    String alertType = 'general',
    int initialTtl = 5,
  }) {
    return WsnSosPacket(
      messageId: newMessageId(),
      senderId: localNodeId,
      senderName: senderDisplayName,
      latitude: latitude ?? placeholderLat,
      longitude: longitude ?? placeholderLng,
      timestamp: DateTime.now(),
      alertType: alertType,
      ttl: initialTtl,
      hopCount: 0,
      status: WsnSosStatus.created,
      receivedBy: const [],
    );
  }

  /// Optional: build with explicit coords when you connect real location.
  WsnSosPacket buildWithGps({
    required String localNodeId,
    required String senderDisplayName,
    required double latitude,
    required double longitude,
    String alertType = 'general',
    int initialTtl = 5,
  }) {
    return WsnSosPacket(
      messageId: newMessageId(),
      senderId: localNodeId,
      senderName: senderDisplayName,
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.now(),
      alertType: alertType,
      ttl: initialTtl,
      hopCount: 0,
      status: WsnSosStatus.created,
      receivedBy: const [],
    );
  }
}
