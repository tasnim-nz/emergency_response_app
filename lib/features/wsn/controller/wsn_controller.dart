import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/relay_log.dart';
import '../models/sos_message.dart';
import '../models/wsn_device.dart';
import '../services/bluetooth_service.dart';
import '../services/emergency_message_service.dart';
import '../services/wsn_relay_service.dart';

/// Small orchestrator: BLE neighbors + SOS payload + relay log.
/// Uses [ValueNotifier] fields; the UI listens with [Listenable.merge] + setState.
class WsnController {
  WsnController() {
    _localId = 'phone_${DateTime.now().millisecondsSinceEpoch % 1000000}';
    _relay = WsnRelayService(localNodeId: _localId);
    _emergency = EmergencyMessageService(localNodeId: _localId);
    _ble = BluetoothService()..simulationMode = useSimulation.value;

    _bleSub = _ble.devicesStream.listen((list) {
      devices.value = list;
    });

    useSimulation.addListener(_onSimulationChanged);
  }

  late final String _localId;
  late final WsnRelayService _relay;
  late final EmergencyMessageService _emergency;
  late final BluetoothService _ble;
  late final StreamSubscription<List<WsnDevice>> _bleSub;

  String get localNodeId => _localId;

  final ValueNotifier<List<WsnDevice>> devices =
      ValueNotifier<List<WsnDevice>>(const []);
  final ValueNotifier<bool> scanning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> useSimulation = ValueNotifier<bool>(true);
  final ValueNotifier<SosMessage?> draft = ValueNotifier<SosMessage?>(null);
  final ValueNotifier<List<RelayLog>> logs =
      ValueNotifier<List<RelayLog>>(const []);
  final ValueNotifier<WsnDevice?> selectedNeighbor =
      ValueNotifier<WsnDevice?>(null);

  void _onSimulationChanged() {
    _ble.simulationMode = useSimulation.value;
  }

  void _syncLogs() {
    logs.value = List<RelayLog>.from(_relay.logs);
  }

  /// Same rules as [BluetoothService.requestDiscoveryPermissions].
  Future<bool> requestBlePermissions() async {
    return _ble.requestDiscoveryPermissions();
  }

  Future<void> startScan() async {
    if (!useSimulation.value) {
      await requestBlePermissions();
    }
    scanning.value = true;
    _ble.simulationMode = useSimulation.value;
    await _ble.startScan();
  }

  Future<void> stopScan() async {
    await _ble.stopScan();
    scanning.value = false;
  }

  /// Build SOS from text and hold it as "prepared" (not yet relayed).
  void prepareDraftSos(String text) {
    draft.value = _emergency.createSos(text);
  }

  /// Move draft into the offline outbox and log a "queued" step.
  void queueDraftForRelay() {
    final d = draft.value;
    if (d == null) return;
    _relay.enqueueForRelay(d);
    draft.value = null;
    _syncLogs();
  }

  /// Demo hop: pretend we sent the latest queued message to [selectedNeighbor].
  void simulateRelayToSelected() {
    final neighbor = selectedNeighbor.value;
    if (neighbor == null) return;
    final out = _relay.outbox;
    if (out.isEmpty) return;
    final pending = out.first;
    final updated = _relay.simulateForwardToNeighbor(
      msg: pending,
      neighbor: neighbor,
    );
    if (updated != null) {
      _syncLogs();
    }
  }

  void clearNeighbors() {
    _ble.clearDevices();
    devices.value = const [];
    selectedNeighbor.value = null;
  }

  void clearRelayLogs() {
    _relay.clearLogs();
    _relay.clearOutbox();
    _syncLogs();
  }

  void dispose() {
    useSimulation.removeListener(_onSimulationChanged);
    unawaited(_bleSub.cancel());
    unawaited(_ble.dispose());
    devices.dispose();
    scanning.dispose();
    useSimulation.dispose();
    draft.dispose();
    logs.dispose();
    selectedNeighbor.dispose();
  }
}
