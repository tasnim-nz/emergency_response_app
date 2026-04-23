import '../models/sos_message.dart';

/// Builds SOS payloads on this phone (your WSN "node id" is [localNodeId]).
class EmergencyMessageService {
  EmergencyMessageService({required this.localNodeId});

  final String localNodeId;

  /// Create a new SOS from user text.
  SosMessage createSos(String text) {
    final trimmed = text.trim();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    return SosMessage(
      id: id,
      text: trimmed.isEmpty ? 'SOS' : trimmed,
      createdAt: DateTime.now(),
      senderNodeId: localNodeId,
    );
  }

  /// Same payload, but marked as if it arrived from the mesh (for exercises).
  SosMessage importForeignSample({
    required String text,
    required String originalSenderId,
    int hopCount = 1,
  }) {
    final id = '${DateTime.now().millisecondsSinceEpoch}_in';
    return SosMessage(
      id: id,
      text: text,
      createdAt: DateTime.now(),
      senderNodeId: originalSenderId,
      hopCount: hopCount,
    );
  }
}
