class NodeDevice {
  const NodeDevice({
    required this.endpointId,
    required this.endpointName,
    required this.isConnected,
    required this.isDiscovered,
    required this.lastSeen,
  });

  final String endpointId;
  final String endpointName;
  final bool isConnected;
  final bool isDiscovered;
  final DateTime lastSeen;

  String get displayName {
    final name = endpointName.trim();
    return name.isEmpty ? 'Unknown Node' : name;
  }

  NodeDevice copyWith({
    String? endpointId,
    String? endpointName,
    bool? isConnected,
    bool? isDiscovered,
    DateTime? lastSeen,
  }) {
    return NodeDevice(
      endpointId: endpointId ?? this.endpointId,
      endpointName: endpointName ?? this.endpointName,
      isConnected: isConnected ?? this.isConnected,
      isDiscovered: isDiscovered ?? this.isDiscovered,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}
