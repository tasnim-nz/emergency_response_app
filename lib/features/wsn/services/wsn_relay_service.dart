import '../models/relay_log.dart';
import '../models/sos_message.dart';
import '../models/wsn_device.dart';

/// Handles the *idea* of hop-by-hop relay and keeps a simple in-memory log.
///
/// **Viva note:** Sending bytes to another phone usually means: open a BLE
/// connection, pick a characteristic, write a payload. That needs matching code
/// on the other phone. Here we only **record** what a relay would do, plus an
/// optional simulated hop for the demo story.
class WsnRelayService {
  WsnRelayService({required this.localNodeId});

  final String localNodeId;

  final List<RelayLog> _logs = [];
  final List<SosMessage> _outbox = [];

  List<RelayLog> get logs => List.unmodifiable(_logs);
  List<SosMessage> get outbox => List.unmodifiable(_outbox);

  void logReceive(SosMessage msg, {String? note}) {
    _logs.add(
      RelayLog(
        at: DateTime.now(),
        messageId: msg.id,
        fromNodeId: msg.senderNodeId,
        toNodeId: localNodeId,
        action: 'received',
        note: note,
      ),
    );
  }

  /// Queue message for relay (offline-friendly: stays in memory on this device).
  void enqueueForRelay(SosMessage msg) {
    _outbox.add(msg);
    _logs.add(
      RelayLog(
        at: DateTime.now(),
        messageId: msg.id,
        fromNodeId: localNodeId,
        toNodeId: 'pending',
        action: 'queued',
        note: 'Waiting for neighbor',
      ),
    );
  }

  /// Pretend we forwarded one hop to a chosen neighbor (demo / simulation).
  SosMessage? simulateForwardToNeighbor({
    required SosMessage msg,
    required WsnDevice neighbor,
  }) {
    if (!msg.canRelayMore) return null;

    final updated = msg.copyWith(hopCount: msg.hopCount + 1);

    _logs.add(
      RelayLog(
        at: DateTime.now(),
        messageId: msg.id,
        fromNodeId: localNodeId,
        toNodeId: neighbor.id,
        action: 'simulated_forward',
        note: 'Payload would be sent over BLE in a full build',
      ),
    );

    // Replace queue entry if present (simple demo behavior).
    final i = _outbox.indexWhere((m) => m.id == msg.id);
    if (i != -1) {
      _outbox[i] = updated;
    }

    return updated;
  }

  void clearLogs() {
    _logs.clear();
  }

  void clearOutbox() {
    _outbox.clear();
  }
}
