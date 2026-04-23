/// One step in the offline relay story (receive / forward / simulated).
class RelayLog {
  const RelayLog({
    required this.at,
    required this.messageId,
    required this.fromNodeId,
    required this.toNodeId,
    required this.action,
    this.note,
  });

  final DateTime at;
  final String messageId;
  final String fromNodeId;
  final String toNodeId;

  /// Examples: "received", "forwarded", "simulated_forward"
  final String action;

  final String? note;

  String get line =>
      '[${at.toIso8601String()}] $action | msg $messageId | $fromNodeId → $toNodeId${note != null ? ' | $note' : ''}';
}
