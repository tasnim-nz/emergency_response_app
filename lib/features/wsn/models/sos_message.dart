/// Emergency payload prepared on this phone and meant for hop-by-hop relay.
class SosMessage {
  const SosMessage({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.senderNodeId,
    this.hopLimit = 5,
    this.hopCount = 0,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final String senderNodeId;

  /// Max hops allowed (simple flood guard for the demo).
  final int hopLimit;

  /// How many relays have happened (0 = created on this phone).
  final int hopCount;

  bool get canRelayMore => hopCount < hopLimit;

  SosMessage copyWith({
    String? id,
    String? text,
    DateTime? createdAt,
    String? senderNodeId,
    int? hopLimit,
    int? hopCount,
  }) {
    return SosMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      senderNodeId: senderNodeId ?? this.senderNodeId,
      hopLimit: hopLimit ?? this.hopLimit,
      hopCount: hopCount ?? this.hopCount,
    );
  }

  /// Short line for lists and logs (easy to explain in viva).
  String get summary =>
      'SOS#$id | hops $hopCount/$hopLimit | from $senderNodeId';
}
