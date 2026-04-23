/// Rich SOS payload used by the offline WSN relay *simulation* (academic demo).
///
/// In a real mesh, this would be serialized to bytes and sent over BLE.
/// Here we keep it as a Dart object in memory only.
library;

/// Lifecycle of one SOS packet in the demo.
enum WsnSosStatus {
  /// User has not sent an SOS yet (no active packet).
  none,

  /// Built on this phone, not yet relayed.
  created,

  /// At least one simulated hop happened.
  relaying,

  /// [ttl] reached 0 — no more relays allowed in this demo.
  expired,
}

/// One emergency message traveling through the simulated WSN.
class WsnSosPacket {
  const WsnSosPacket({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.alertType,
    required this.ttl,
    required this.hopCount,
    required this.status,
    required this.receivedBy,
  });

  /// Unique id — duplicate prevention in relay uses this key.
  final String messageId;

  /// This phone’s WSN node id (string).
  final String senderId;

  /// Human-readable name for viva / UI (e.g. "You" or a profile name).
  final String senderName;

  /// GPS latitude. Use placeholder until you plug in real [location] package flow.
  final double latitude;

  /// GPS longitude.
  final double longitude;

  /// When the SOS was created on the origin phone.
  final DateTime timestamp;

  /// Short category, e.g. "medical", "fire", "general".
  final String alertType;

  /// Time-to-live: how many more *simulated relays* are allowed.
  /// Each successful relay decrements by 1. At 0 the packet is expired.
  final int ttl;

  /// How many hops have been simulated so far (starts at 0).
  final int hopCount;

  final WsnSosStatus status;

  /// Neighbor node ids (BLE ids) that already received this packet in the sim.
  /// Used to skip duplicate relays to the same node.
  final List<String> receivedBy;

  /// True if this [nodeId] already got the message in our simulation.
  bool alreadySentTo(String nodeId) => receivedBy.contains(nodeId);

  WsnSosPacket copyWith({
    String? messageId,
    String? senderId,
    String? senderName,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    String? alertType,
    int? ttl,
    int? hopCount,
    WsnSosStatus? status,
    List<String>? receivedBy,
  }) {
    return WsnSosPacket(
      messageId: messageId ?? this.messageId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      alertType: alertType ?? this.alertType,
      ttl: ttl ?? this.ttl,
      hopCount: hopCount ?? this.hopCount,
      status: status ?? this.status,
      receivedBy: receivedBy ?? List<String>.from(this.receivedBy),
    );
  }

  String get shortSummary =>
      '$alertType SOS | hops $hopCount | TTL $ttl | ${status.name}';
}
