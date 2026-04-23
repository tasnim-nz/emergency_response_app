import 'wsn_relay_demo_log.dart';
import 'wsn_sos_packet.dart';

/// One completed SOS run from [EmergencyScreen] (stored only in RAM for the demo).
class WsnEmergencyHistoryEntry {
  const WsnEmergencyHistoryEntry({
    required this.completedAt,
    required this.messageId,
    required this.senderName,
    required this.nodesFound,
    required this.nodesReached,
    required this.relayHops,
    required this.ttlRemaining,
    required this.finalStatus,
    required this.outcomeSummary,
    required this.relayLogs,
    required this.smsComposerOpened,
  });

  final DateTime completedAt;
  final String messageId;
  final String senderName;

  /// Devices seen right after the BLE scan.
  final int nodesFound;

  /// Distinct neighbor ids that received a simulated relay.
  final int nodesReached;

  final int relayHops;
  final int ttlRemaining;
  final WsnSosStatus finalStatus;

  /// One line for teachers (e.g. "Relayed to 3 nodes" / "No BLE neighbors").
  final String outcomeSummary;

  /// Copy of the relay log lines from that run.
  final List<WsnRelayDemoLog> relayLogs;

  /// True if we launched the SMS app as backup (user may cancel send).
  final bool smsComposerOpened;
}
