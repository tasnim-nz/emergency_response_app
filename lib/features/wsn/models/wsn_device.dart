import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// Whether we think this node has an active BLE link from *this* phone.
/// (Scanned devices are usually not connected until you add a "Connect" step.)
enum WsnConnectionState {
  /// We are not tracking a live link (or not checked yet).
  unknown,

  /// Seen on scan; no active GATT connection from this app.
  disconnected,

  /// Optional: use when you add a real "Connect" button later.
  connecting,

  /// This peripheral is in FlutterBluePlus.connectedDevices.
  connected,
}

/// One nearby BLE device shown as a WSN "neighbor node".
class WsnDevice {
  const WsnDevice({
    required this.id,
    required this.name,
    this.rssi,
    required this.seenAt,
    this.isSimulated = false,
    this.connectionState = WsnConnectionState.disconnected,
  });

  /// Stable id from the stack (BLE [BluetoothDevice.remoteId] as string).
  final String id;

  /// Raw name from advertisement / platform (may be empty).
  final String name;

  /// Signal strength in dBm (higher = stronger, e.g. -40 is stronger than -90).
  final int? rssi;

  final DateTime seenAt;

  /// True when this row was injected for classroom demo (no real radio).
  final bool isSimulated;

  /// Best-effort: compared against [FlutterBluePlus.connectedDevices] after each scan update.
  final WsnConnectionState connectionState;

  /// Friendly label for lists and cards.
  String get displayName =>
      name.trim().isEmpty ? 'Unknown Node' : name.trim();

  String get connectionLabel => switch (connectionState) {
        WsnConnectionState.connected => 'Connected',
        WsnConnectionState.connecting => 'Connecting',
        WsnConnectionState.disconnected => 'Not connected',
        WsnConnectionState.unknown => 'Unknown',
      };

  /// Maps a plugin [ScanResult] into our simple model (keeps UI free of BLE types).
  factory WsnDevice.fromScanResult(
    ScanResult result, {
    required bool isCurrentlyConnected,
  }) {
    final rawName = _readAdvertisedName(result);
    return WsnDevice(
      id: result.device.remoteId.str,
      name: rawName,
      rssi: result.rssi,
      seenAt: DateTime.now(),
      isSimulated: false,
      connectionState: isCurrentlyConnected
          ? WsnConnectionState.connected
          : WsnConnectionState.disconnected,
    );
  }

  /// Prefer platform name, then name bytes from the advertisement packet.
  static String _readAdvertisedName(ScanResult r) {
    final platform = r.device.platformName.trim();
    if (platform.isNotEmpty) return platform;
    final adv = r.advertisementData.advName.trim();
    if (adv.isNotEmpty) return adv;
    return '';
  }

  WsnDevice copyWith({
    String? id,
    String? name,
    int? rssi,
    DateTime? seenAt,
    bool? isSimulated,
    WsnConnectionState? connectionState,
  }) {
    return WsnDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      rssi: rssi ?? this.rssi,
      seenAt: seenAt ?? this.seenAt,
      isSimulated: isSimulated ?? this.isSimulated,
      connectionState: connectionState ?? this.connectionState,
    );
  }
}
