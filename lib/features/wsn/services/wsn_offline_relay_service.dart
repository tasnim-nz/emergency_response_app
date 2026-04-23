import '../models/wsn_device.dart';
import '../models/wsn_relay_demo_log.dart';
import '../models/wsn_sos_packet.dart';

/// Result of one simulated relay attempt (UI can show SnackBars from this).
enum RelayAttemptOutcome {
  ok,
  duplicate,
  expired,
  noPacket,
  noTargets,
}

/// In-memory offline relay *simulation* for classroom / viva.
///
/// Rules (easy to explain):
/// 1. Each SOS has a [WsnSosPacket.messageId] and a [WsnSosPacket.ttl].
/// 2. When we "forward" to a neighbor, **hopCount++** and **ttl--**.
/// 3. We never send the **same messageId** to the **same neighbor id** twice
///    (we track ids in [WsnSosPacket.receivedBy]).
/// 4. When **ttl == 0**, the packet is **expired** — no more relays.
class WsnOfflineRelayService {
  WsnOfflineRelayService();

  /// The SOS currently being walked through the demo (one at a time).
  WsnSosPacket? _active;

  /// Append-only story of what happened (shown in the UI).
  final List<WsnRelayDemoLog> _history = [];

  WsnSosPacket? get activePacket => _active;

  List<WsnRelayDemoLog> get history => List.unmodifiable(_history);

  void _addLog(WsnRelayDemoLogType type, String message) {
    _history.add(WsnRelayDemoLog(
      at: DateTime.now(),
      type: type,
      message: message,
    ));
  }

  /// Call when user taps **Send SOS** — replaces any previous active packet.
  void prepareSosPacket(WsnSosPacket packet) {
    _active = packet;
    print(
        '📨 [WSN] SOS Prepared: id=${packet.messageId} | From=${packet.senderName}');
    _addLog(
      WsnRelayDemoLogType.messageCreated,
      'SOS created | id=${packet.messageId} | TTL=${packet.ttl} | '
      'from ${packet.senderName} (${packet.senderId})',
    );
  }

  /// Call after a BLE scan so the log shows how many nodes were seen.
  void logNodesDetected(List<WsnDevice> nodes) {
    if (nodes.isEmpty) {
      _addLog(
        WsnRelayDemoLogType.nodesDetected,
        'Scan finished: 0 neighbor nodes (try Demo mode or move closer to devices).',
      );
      return;
    }
    final names = nodes.take(4).map((n) => n.displayName).join(', ');
    final more = nodes.length > 4 ? '…' : '';
    _addLog(
      WsnRelayDemoLogType.nodesDetected,
      'Scan finished: ${nodes.length} node(s) — e.g. $names$more',
    );
  }

  void logInfo(String message) {
    _addLog(WsnRelayDemoLogType.info, message);
  }

  /// Simulate one hop to a specific [neighbor].
  ///
  /// Duplicate rule: if [neighbor.id] is already inside [receivedBy], we **do not**
  /// change TTL/hops — we only append a **relaySkippedDuplicate** log.
  RelayAttemptOutcome relayToNeighbor(WsnDevice neighbor) {
    final p = _active;
    if (p == null) {
      _addLog(
          WsnRelayDemoLogType.info, 'No active SOS — tap **Send SOS** first.');
      return RelayAttemptOutcome.noPacket;
    }

    if (p.status == WsnSosStatus.expired || p.ttl <= 0) {
      _addLog(
        WsnRelayDemoLogType.relayStoppedTtl,
        'Relay blocked: TTL is already 0 (message expired).',
      );
      return RelayAttemptOutcome.expired;
    }

    // --- Duplicate prevention (same message, same neighbor) ---
    if (p.alreadySentTo(neighbor.id)) {
      _addLog(
        WsnRelayDemoLogType.relaySkippedDuplicate,
        'Skipped duplicate | msg ${p.messageId} → node ${neighbor.displayName} '
        '(${neighbor.id}) already in receivedBy',
      );
      return RelayAttemptOutcome.duplicate;
    }

    // --- Successful simulated forward ---
    final newHop = p.hopCount + 1;
    final newTtl = p.ttl - 1;
    final newReceived = List<String>.from(p.receivedBy)..add(neighbor.id);

    var next = p.copyWith(
      hopCount: newHop,
      ttl: newTtl,
      receivedBy: newReceived,
      status: WsnSosStatus.relaying,
    );

    if (newTtl <= 0) {
      next = next.copyWith(ttl: 0, status: WsnSosStatus.expired);
    }

    _active = next;

    _addLog(
      WsnRelayDemoLogType.relayedToNode,
      'Relayed hop #$newHop → ${neighbor.displayName} (${neighbor.id}) | '
      'RSSI ${neighbor.rssi ?? '—'} | TTL now ${next.ttl}',
    );

    if (next.status == WsnSosStatus.expired) {
      _addLog(
        WsnRelayDemoLogType.relayStoppedTtl,
        'TTL exhausted — relay chain stopped for msg ${next.messageId}.',
      );
      return RelayAttemptOutcome.expired;
    }

    return RelayAttemptOutcome.ok;
  }

  /// Picks the **first** device in [candidates] that is not in [receivedBy] yet.
  /// Good for “one button = one hop” demos.
  RelayAttemptOutcome relayToNextUnseenNeighbor(List<WsnDevice> candidates) {
    final p = _active;
    if (p == null) {
      _addLog(
          WsnRelayDemoLogType.info, 'No active SOS — tap **Send SOS** first.');
      return RelayAttemptOutcome.noPacket;
    }
    if (p.status == WsnSosStatus.expired || p.ttl <= 0) {
      _addLog(
        WsnRelayDemoLogType.relayStoppedTtl,
        'Cannot relay: TTL is 0.',
      );
      return RelayAttemptOutcome.expired;
    }

    // Always read the latest [_active] so [receivedBy] stays in sync after each hop.
    for (final n in candidates) {
      final current = _active;
      if (current == null) {
        return RelayAttemptOutcome.noPacket;
      }
      if (!current.alreadySentTo(n.id)) {
        return relayToNeighbor(n);
      }
    }

    _addLog(
      WsnRelayDemoLogType.info,
      'No unseen neighbors left — all known nodes already received this message, '
      'or the list is empty. Scan again or tap a node to force duplicate test.',
    );
    return RelayAttemptOutcome.noTargets;
  }

  /// Keeps forwarding to **unseen** neighbors until TTL runs out or the list is exhausted.
  /// Used by [EmergencyScreen] for a one-tap “full demo” after BLE scan.
  void runAutoRelayThroughMesh(List<WsnDevice> nodes) {
    print('🔄 [WSN] Starting auto relay through ${nodes.length} nodes...');
    var hopsDone = 0;
    while (true) {
      final p = _active;
      if (p == null || p.ttl <= 0 || p.status == WsnSosStatus.expired) {
        print(
            '🛑 [WSN] Auto relay stopped: packet=${p != null ? 'exists' : 'null'}, ttl=${p?.ttl}, status=${p?.status.name}');
        break;
      }
      final o = relayToNextUnseenNeighbor(nodes);
      hopsDone++;
      if (o == RelayAttemptOutcome.expired ||
          o == RelayAttemptOutcome.noTargets ||
          o == RelayAttemptOutcome.noPacket) {
        print('✅ [WSN] Auto relay finished: outcome=$o after $hopsDone hops');
        break;
      }
    }
  }

  /// Clear packet + logs (fresh demo run).
  void resetAll() {
    _active = null;
    _history.clear();
  }

  /// Clear only logs (keep active packet) — optional, not used by default UI.
  void clearLogsOnly() {
    _history.clear();
  }
}
