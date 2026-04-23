import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/wsn_device.dart';

/// BLE discovery for WSN: scan, merge results, sort by signal, expose a device list.
///
/// Two usage styles:
/// 1) [startScan] / [stopScan] — open-ended scan (used by [WsnHomeScreen] relay demo).
/// 2) [refreshDiscoveryScan] — timed scan for the nodes screen (shows loading, then stops).
class BluetoothService {
  BluetoothService() {
    if (!isAndroidPlatform) {
      platformState.value = 'Unsupported platform';
      bluetoothState.value = 'N/A';
      permissionState.value = 'N/A';
      scanStatus.value = 'Unavailable';
      statusMessage.value =
          'WSN BLE scanning is available only on Android phones.';
    } else {
      platformState.value = 'Android';
    }
  }

  // --- Streams / notifiers (UI can listen with setState or ValueNotifier listeners) ---

  final StreamController<List<WsnDevice>> _devicesController =
      StreamController<List<WsnDevice>>.broadcast();

  /// Latest merged list of unique devices (by id), sorted strongest RSSI first.
  Stream<List<WsnDevice>> get devicesStream => _devicesController.stream;

  /// True while a timed discovery scan is running ([refreshDiscoveryScan]).
  final ValueNotifier<bool> isDiscoveryScanning = ValueNotifier<bool>(false);

  /// Short user-facing status, e.g. permission or Bluetooth off.
  final ValueNotifier<String?> statusMessage = ValueNotifier<String?>(null);

  /// High-level status shown in the UI status box.
  final ValueNotifier<String> platformState =
      ValueNotifier<String>('Checking...');
  final ValueNotifier<String> bluetoothState = ValueNotifier<String>('Unknown');
  final ValueNotifier<String> permissionState =
      ValueNotifier<String>('Unknown');
  final ValueNotifier<String> scanStatus = ValueNotifier<String>('Idle');

  StreamSubscription<List<ScanResult>>? _scanSub;
  final Map<String, WsnDevice> _devices = {};
  bool _simulationMode = false;

  // Kept for compatibility with existing WSN controller code.
  // Android-only discovery ignores this value.
  bool get simulationMode => _simulationMode;

  set simulationMode(bool value) {
    _simulationMode = value;
  }

  static bool get isAndroidPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  /// Android 12+: BLUETOOTH_SCAN / CONNECT. Older Android often needs location for scan.
  Future<bool> requestDiscoveryPermissions() async {
    if (!isAndroidPlatform) {
      permissionState.value = 'Unsupported platform';
      return false;
    }

    permissionState.value = 'Requesting Bluetooth permission...';
    final scan = await Permission.bluetoothScan.request();
    final connect = await Permission.bluetoothConnect.request();

    if (scan.isGranted && connect.isGranted) {
      permissionState.value = 'Granted';
      return true;
    }

    // Pre-Android 12 style policy: BLE scan may require location permission.
    permissionState.value = 'Requesting location permission...';
    final loc = await Permission.locationWhenInUse.request();
    if (loc.isGranted) {
      permissionState.value = 'Granted (location fallback)';
      return true;
    }

    if (scan.isPermanentlyDenied || connect.isPermanentlyDenied) {
      permissionState.value = 'Permanently denied';
    } else {
      permissionState.value = 'Denied';
    }
    return false;
  }

  Future<bool> isAdapterOn() async {
    try {
      final state = await FlutterBluePlus.adapterState.first;
      bluetoothState.value = _adapterStateLabel(state);
      return state == BluetoothAdapterState.on;
    } catch (_) {
      bluetoothState.value = 'Unknown';
      return false;
    }
  }

  String _adapterStateLabel(BluetoothAdapterState state) {
    return switch (state) {
      BluetoothAdapterState.on => 'ON',
      BluetoothAdapterState.off => 'OFF',
      BluetoothAdapterState.turningOn => 'Turning ON',
      BluetoothAdapterState.turningOff => 'Turning OFF',
      _ => 'Unavailable',
    };
  }

  /// Ids of devices this app currently holds a connection to (from the plugin).
  Set<String> _connectedIds() {
    try {
      return FlutterBluePlus.connectedDevices
          .map((d) => d.remoteId.str)
          .toSet();
    } catch (_) {
      return {};
    }
  }

  /// Open scan used by the relay demo: keeps running until [stopScan].
  Future<void> startScan() async {
    await refreshDiscoveryScan(duration: const Duration(seconds: 7));
  }

  /// One-shot scan for [WsnNodesScreen]: shows loading, runs [duration], then stops.
  Future<void> refreshDiscoveryScan({
    Duration duration = const Duration(seconds: 7),
    bool useSimulation = false,
  }) async {
    print('🔵 [WSN] Refresh scan started');
    statusMessage.value = null;
    scanStatus.value = 'Preparing scan...';

    if (!isAndroidPlatform) {
      platformState.value = 'Unsupported platform';
      bluetoothState.value = 'N/A';
      permissionState.value = 'N/A';
      scanStatus.value = 'Unavailable';
      statusMessage.value =
          'WSN BLE scanning is available only on Android phones.';
      _devices.clear();
      _emit();
      print('⚠️ [WSN] Android-only BLE feature');
      return;
    }

    platformState.value = 'Android';

    if (!await isAdapterOn()) {
      statusMessage.value = 'Turn Bluetooth on, then try again.';
      scanStatus.value = 'Bluetooth is OFF';
      _devices.clear();
      _emit();
      print('⚠️ [WSN] Bluetooth adapter is off');
      return;
    }

    await stopScan();
    _devices.clear();
    _emit();

    final ok = await requestDiscoveryPermissions();
    if (!ok) {
      statusMessage.value =
          'Permission denied. Allow Bluetooth Scan/Connect permission to discover nearby nodes.';
      scanStatus.value = 'Permission denied';
      print('❌ [WSN] Bluetooth permissions denied');
      return;
    }

    isDiscoveryScanning.value = true;
    scanStatus.value = 'Scanning...';
    try {
      // Listen before starting so we do not miss early packets.
      _scanSub = FlutterBluePlus.scanResults.listen(_mergeScanResults);
      // Plugin stops automatically after [duration].
      await FlutterBluePlus.startScan(timeout: duration);
      scanStatus.value = 'Scan complete';
      statusMessage.value =
          'Scan finished. Found ${_devices.length} nearby node(s).';
      print('✅ [WSN] Real scan completed - ${_devices.length} nodes found');
    } catch (e) {
      print('🔴 [WSN] Real scan error: $e');
      scanStatus.value = 'Scan error';
      statusMessage.value = 'Scan error: $e';
    } finally {
      await stopScan();
      isDiscoveryScanning.value = false;
    }
  }

  void _mergeScanResults(List<ScanResult> results) {
    final now = DateTime.now();
    final connected = _connectedIds();

    for (final r in results) {
      final id = r.device.remoteId.str;
      final isConn = connected.contains(id);
      _devices[id] = WsnDevice.fromScanResult(
        r,
        isCurrentlyConnected: isConn,
      ).copyWith(seenAt: now);
    }
    _emit();
  }

  Future<void> stopScan() async {
    await _scanSub?.cancel();
    _scanSub = null;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  void clearDevices() {
    _devices.clear();
    _emit();
  }

  /// Stronger signal first (higher dBm). Unknown RSSI last.
  void _emit() {
    final list = _devices.values.toList()
      ..sort((a, b) {
        final ar = a.rssi ?? -1000;
        final br = b.rssi ?? -1000;
        final cmp = br.compareTo(ar);
        if (cmp != 0) return cmp;
        return a.displayName.compareTo(b.displayName);
      });
    if (!_devicesController.isClosed) {
      _devicesController.add(List.unmodifiable(list));
    }
  }

  Future<void> dispose() async {
    await stopScan();
    isDiscoveryScanning.dispose();
    statusMessage.dispose();
    platformState.dispose();
    bluetoothState.dispose();
    permissionState.dispose();
    scanStatus.dispose();
    await _devicesController.close();
  }
}
