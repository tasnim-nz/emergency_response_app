/// Types of lines we show in the relay demo log (easy to map to UI colors).
enum WsnRelayDemoLogType {
  /// SOS packet was created on this device.
  messageCreated,

  /// BLE scan finished; we know how many neighbors exist.
  nodesDetected,

  /// Simulated forward to one neighbor.
  relayedToNode,

  /// We refused to send again to the same neighbor (same [messageId] + node).
  relaySkippedDuplicate,

  /// TTL hit 0 — relay chain stops.
  relayStoppedTtl,

  /// General info (e.g. “turn on Bluetooth”).
  info,
}

/// One row in the on-screen activity log.
class WsnRelayDemoLog {
  const WsnRelayDemoLog({
    required this.at,
    required this.type,
    required this.message,
  });

  final DateTime at;
  final WsnRelayDemoLogType type;

  /// Short sentence for the ListTile title or subtitle.
  final String message;

  String get timeLabel {
    final t = at.toLocal();
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
