enum WsnRealSosStatus {
  created,
  sent,
  received,
  acknowledged,
  failed,
}

class WsnRealSosPacket {
  const WsnRealSosPacket({
    required this.messageId,
    required this.senderNodeId,
    required this.senderName,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.alertType,
    required this.note,
    required this.ttl,
    required this.hopCount,
    required this.status,
  });

  final String messageId;
  final String senderNodeId;
  final String senderName;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String alertType;
  final String note;
  final int ttl;
  final int hopCount;
  final WsnRealSosStatus status;

  WsnRealSosPacket copyWith({
    String? messageId,
    String? senderNodeId,
    String? senderName,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
    String? alertType,
    String? note,
    int? ttl,
    int? hopCount,
    WsnRealSosStatus? status,
  }) {
    return WsnRealSosPacket(
      messageId: messageId ?? this.messageId,
      senderNodeId: senderNodeId ?? this.senderNodeId,
      senderName: senderName ?? this.senderName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
      alertType: alertType ?? this.alertType,
      note: note ?? this.note,
      ttl: ttl ?? this.ttl,
      hopCount: hopCount ?? this.hopCount,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': messageId,
      'senderNodeId': senderNodeId,
      'senderName': senderName,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
      'alertType': alertType,
      'note': note,
      'ttl': ttl,
      'hopCount': hopCount,
      'status': status.name,
    };
  }

  factory WsnRealSosPacket.fromJson(Map<String, dynamic> json) {
    final statusName =
        (json['status'] as String?) ?? WsnRealSosStatus.created.name;
    final parsedStatus = WsnRealSosStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => WsnRealSosStatus.created,
    );

    return WsnRealSosPacket(
      messageId: (json['messageId'] as String?) ?? '',
      senderNodeId: (json['senderNodeId'] as String?) ?? '',
      senderName: (json['senderName'] as String?) ?? 'Unknown',
      latitude: ((json['latitude'] as num?) ?? 0).toDouble(),
      longitude: ((json['longitude'] as num?) ?? 0).toDouble(),
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      alertType: (json['alertType'] as String?) ?? 'general',
      note: (json['note'] as String?) ?? '',
      ttl: (json['ttl'] as int?) ?? 5,
      hopCount: (json['hopCount'] as int?) ?? 0,
      status: parsedStatus,
    );
  }
}
