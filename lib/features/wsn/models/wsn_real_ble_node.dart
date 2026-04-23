import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';

class WsnRealBleNode {
  const WsnRealBleNode({
    required this.deviceId,
    required this.nodeName,
    required this.rssi,
    required this.connectionState,
    required this.lastSeen,
    required this.peripheral,
  });

  final String deviceId;
  final String nodeName;
  final int rssi;
  final ConnectionState connectionState;
  final DateTime lastSeen;
  final Peripheral peripheral;

  WsnRealBleNode copyWith({
    String? deviceId,
    String? nodeName,
    int? rssi,
    ConnectionState? connectionState,
    DateTime? lastSeen,
    Peripheral? peripheral,
  }) {
    return WsnRealBleNode(
      deviceId: deviceId ?? this.deviceId,
      nodeName: nodeName ?? this.nodeName,
      rssi: rssi ?? this.rssi,
      connectionState: connectionState ?? this.connectionState,
      lastSeen: lastSeen ?? this.lastSeen,
      peripheral: peripheral ?? this.peripheral,
    );
  }
}
