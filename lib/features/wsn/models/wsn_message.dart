class WsnMessage {
  WsnMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.targetId,
    required this.data,
    required this.visitedNodes,
    required this.timestamp,
    this.isMine = false,
    this.isDeliveredLocally = false,
    this.status = 'pending',
    this.isForwarded = false,
    this.type = 'BROADCAST',
  });

  final String messageId;
  final String senderId;
  final String senderName;
  final String? targetId;
  final String data;
  final List<String> visitedNodes;
  final DateTime timestamp;
  final bool isMine;
  final bool isDeliveredLocally;
  final String status;
  final bool isForwarded;
  final String type;

  WsnMessage copyWith({
    String? messageId,
    String? senderId,
    String? senderName,
    String? targetId,
    String? data,
    List<String>? visitedNodes,
    DateTime? timestamp,
    bool? isMine,
    bool? isDeliveredLocally,
    String? status,
    bool? isForwarded,
    String? type,
  }) {
    return WsnMessage(
      messageId: messageId ?? this.messageId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      targetId: targetId ?? this.targetId,
      data: data ?? this.data,
      visitedNodes: visitedNodes ?? this.visitedNodes,
      timestamp: timestamp ?? this.timestamp,
      isMine: isMine ?? this.isMine,
      isDeliveredLocally: isDeliveredLocally ?? this.isDeliveredLocally,
      status: status ?? this.status,
      isForwarded: isForwarded ?? this.isForwarded,
      type: type ?? this.type,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': messageId,
      'senderId': senderId,
      'senderName': senderName,
      'targetId': targetId,
      'data': data,
      'visitedNodes': visitedNodes,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'isForwarded': isForwarded,
      'type': type,
    };
  }

  factory WsnMessage.fromJson(Map<String, dynamic> json) {
    return WsnMessage(
      messageId: json['messageId'] as String? ?? 'unknown',
      senderId: json['senderId'] as String? ?? 'unknown',
      senderName: json['senderName'] as String? ?? 'Unknown Node',
      targetId: json['targetId'] as String?,
      data: json['data'] as String? ?? '',
      visitedNodes:
          (json['visitedNodes'] as List?)?.cast<String>() ?? <String>[],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      isMine: false,
      isDeliveredLocally: false,
      status: json['status'] as String? ?? 'received',
      isForwarded: json['isForwarded'] as bool? ?? false,
      type: json['type'] as String? ?? 'BROADCAST',
    );
  }
}
