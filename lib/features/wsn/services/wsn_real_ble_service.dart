import 'dart:async';
import 'dart:convert';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wsn_real_ble_node.dart';
import '../models/wsn_real_sos_packet.dart';

class WsnRealBleService {
  WsnRealBleService._();

  static final WsnRealBleService instance = WsnRealBleService._();

  static final UUID wsnServiceUuid =
      UUID.fromString('12345678-1234-1234-1234-1234567890ab');
  static final UUID sosWriteCharUuid =
      UUID.fromString('12345678-1234-1234-1234-1234567890ac');
  static final UUID ackNotifyCharUuid =
      UUID.fromString('12345678-1234-1234-1234-1234567890ad');

  static const String _nodeIdKey = 'wsn_real_node_id';
  static const String _sentHistoryKey = 'wsn_real_sent_history';
  static const String _receivedHistoryKey = 'wsn_real_received_history';

  final CentralManager _central = CentralManager();
  final PeripheralManager _peripheral = PeripheralManager();

  final ValueNotifier<String> platformState =
      ValueNotifier<String>('Checking...');
  final ValueNotifier<String> permissionState =
      ValueNotifier<String>('Unknown');
  final ValueNotifier<String> bluetoothState = ValueNotifier<String>('Unknown');
  final ValueNotifier<String> scanState = ValueNotifier<String>('Idle');
  final ValueNotifier<String> advertiseState = ValueNotifier<String>('Stopped');
  final ValueNotifier<String> statusText = ValueNotifier<String>('Ready');

  final ValueNotifier<bool> isScanning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isAdvertising = ValueNotifier<bool>(false);

  final ValueNotifier<List<WsnRealBleNode>> discoveredNodes =
      ValueNotifier<List<WsnRealBleNode>>(const []);
  final ValueNotifier<WsnRealBleNode?> connectedNode =
      ValueNotifier<WsnRealBleNode?>(null);

  final ValueNotifier<List<WsnRealSosPacket>> sentMessages =
      ValueNotifier<List<WsnRealSosPacket>>(const []);
  final ValueNotifier<List<WsnRealSosPacket>> receivedMessages =
      ValueNotifier<List<WsnRealSosPacket>>(const []);
  final ValueNotifier<Set<String>> ackedMessageIds =
      ValueNotifier<Set<String>>(<String>{});

  String nodeId = '';
  String nodeName = '';

  bool _initialized = false;

  final Map<String, WsnRealBleNode> _nodesById = <String, WsnRealBleNode>{};
  final Map<String, ConnectionState> _connectionStatesById =
      <String, ConnectionState>{};

  Timer? _scanTimeout;

  StreamSubscription<DiscoveredEventArgs>? _discoveredSub;
  StreamSubscription<PeripheralConnectionStateChangedEventArgs>? _connSub;
  StreamSubscription<GATTCharacteristicNotifiedEventArgs>? _notifiedSub;
  StreamSubscription<BluetoothLowEnergyStateChangedEventArgs>? _centralStateSub;

  StreamSubscription<CentralConnectionStateChangedEventArgs>?
      _peripheralConnSub;
  StreamSubscription<GATTCharacteristicWriteRequestedEventArgs>? _writeReqSub;
  StreamSubscription<GATTCharacteristicNotifyStateChangedEventArgs>?
      _notifyStateSub;
  StreamSubscription<BluetoothLowEnergyStateChangedEventArgs>?
      _peripheralStateSub;

  GATTCharacteristic? _localSosWriteCharacteristic;
  GATTCharacteristic? _localAckNotifyCharacteristic;
  GATTCharacteristic? _remoteSosWriteCharacteristic;
  GATTCharacteristic? _remoteAckNotifyCharacteristic;

  final Set<String> _subscribedCentralIds = <String>{};

  static bool get isAndroid {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  Future<void> init() async {
    if (_initialized) return;

    if (!isAndroid) {
      platformState.value = 'Unsupported platform';
      statusText.value =
          'This real WSN BLE feature is available only on Android.';
      _initialized = true;
      return;
    }

    platformState.value = 'Android';
    await _loadOrCreateIdentity();
    await _loadHistory();
    _listenToBleEvents();
    _updateBluetoothState();

    _initialized = true;
  }

  void _listenToBleEvents() {
    _discoveredSub = _central.discovered.listen(_onDiscovered);
    _connSub =
        _central.connectionStateChanged.listen(_onPeripheralConnectionChanged);
    _notifiedSub =
        _central.characteristicNotified.listen(_onCharacteristicNotified);
    _centralStateSub =
        _central.stateChanged.listen((_) => _updateBluetoothState());

    _peripheralConnSub =
        _peripheral.connectionStateChanged.listen(_onCentralConnectionChanged);
    _writeReqSub = _peripheral.characteristicWriteRequested
        .listen(_onCharacteristicWriteRequested);
    _notifyStateSub = _peripheral.characteristicNotifyStateChanged
        .listen(_onNotifyStateChanged);
    _peripheralStateSub =
        _peripheral.stateChanged.listen((_) => _updateBluetoothState());
  }

  Future<void> _loadOrCreateIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(_nodeIdKey);
    if (savedId != null && savedId.isNotEmpty) {
      nodeId = savedId;
    } else {
      final millis = DateTime.now().millisecondsSinceEpoch;
      nodeId = 'node_$millis';
      await prefs.setString(_nodeIdKey, nodeId);
    }

    final suffix =
        nodeId.length >= 4 ? nodeId.substring(nodeId.length - 4) : nodeId;
    nodeName = 'WSN Node - $suffix';
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final sentRaw = prefs.getStringList(_sentHistoryKey) ?? <String>[];
    final recvRaw = prefs.getStringList(_receivedHistoryKey) ?? <String>[];

    sentMessages.value = sentRaw
        .map((e) =>
            WsnRealSosPacket.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();

    receivedMessages.value = recvRaw
        .map((e) =>
            WsnRealSosPacket.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveSentHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data = sentMessages.value.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_sentHistoryKey, data);
  }

  Future<void> _saveReceivedHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data =
        receivedMessages.value.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_receivedHistoryKey, data);
  }

  Future<void> _updateBluetoothState() async {
    try {
      final cState = _central.state;
      final pState = _peripheral.state;
      bluetoothState.value =
          'Central: ${cState.name}, Peripheral: ${pState.name}';
    } catch (_) {
      bluetoothState.value = 'Unknown';
    }
  }

  Future<bool> ensurePermissions() async {
    if (!isAndroid) {
      permissionState.value = 'Unsupported platform';
      return false;
    }

    permissionState.value = 'Requesting permissions...';

    final scan = await Permission.bluetoothScan.request();
    final connect = await Permission.bluetoothConnect.request();
    final advertise = await Permission.bluetoothAdvertise.request();

    bool granted = scan.isGranted && connect.isGranted && advertise.isGranted;

    if (!granted) {
      final loc = await Permission.locationWhenInUse.request();
      granted = granted || loc.isGranted;
    }

    if (granted) {
      permissionState.value = 'Granted';
      return true;
    }

    final permanentlyDenied = scan.isPermanentlyDenied ||
        connect.isPermanentlyDenied ||
        advertise.isPermanentlyDenied;
    permissionState.value = permanentlyDenied ? 'Permanently denied' : 'Denied';
    statusText.value =
        'Permission denied. Allow Bluetooth Scan/Connect/Advertise in app settings.';
    return false;
  }

  Future<void> startAdvertising() async {
    if (!isAndroid) {
      statusText.value =
          'This real WSN BLE feature is available only on Android.';
      return;
    }

    final ok = await ensurePermissions();
    if (!ok) return;

    try {
      await _peripheral.stopAdvertising();
    } catch (_) {}

    try {
      await _peripheral.removeAllServices();

      _localSosWriteCharacteristic = GATTCharacteristic.mutable(
        uuid: sosWriteCharUuid,
        properties: const <GATTCharacteristicProperty>[
          GATTCharacteristicProperty.write,
          GATTCharacteristicProperty.writeWithoutResponse,
        ],
        permissions: const <GATTCharacteristicPermission>[
          GATTCharacteristicPermission.write,
        ],
        descriptors: const <GATTDescriptor>[],
      );

      _localAckNotifyCharacteristic = GATTCharacteristic.mutable(
        uuid: ackNotifyCharUuid,
        properties: const <GATTCharacteristicProperty>[
          GATTCharacteristicProperty.notify,
          GATTCharacteristicProperty.indicate,
          GATTCharacteristicProperty.read,
        ],
        permissions: const <GATTCharacteristicPermission>[
          GATTCharacteristicPermission.read,
        ],
        descriptors: const <GATTDescriptor>[],
      );

      final service = GATTService(
        uuid: wsnServiceUuid,
        isPrimary: true,
        includedServices: const <GATTService>[],
        characteristics: <GATTCharacteristic>[
          _localSosWriteCharacteristic!,
          _localAckNotifyCharacteristic!,
        ],
      );

      await _peripheral.addService(service);

      final ad = Advertisement(
        name: nodeName,
        serviceUUIDs: <UUID>[wsnServiceUuid],
      );

      await _peripheral.startAdvertising(ad);
      isAdvertising.value = true;
      advertiseState.value = 'Advertising';
      statusText.value = 'Advertising as $nodeName';
    } catch (e) {
      isAdvertising.value = false;
      advertiseState.value = 'Error';
      statusText.value =
          'Failed to start advertising. Peripheral mode may not be supported on this phone. Error: $e';
    }
  }

  Future<void> stopAdvertising() async {
    try {
      await _peripheral.stopAdvertising();
      isAdvertising.value = false;
      advertiseState.value = 'Stopped';
      statusText.value = 'Advertising stopped';
    } catch (e) {
      statusText.value = 'Stop advertising error: $e';
    }
  }

  Future<void> startScan(
      {Duration duration = const Duration(seconds: 8)}) async {
    if (!isAndroid) {
      statusText.value =
          'This real WSN BLE feature is available only on Android.';
      return;
    }

    final ok = await ensurePermissions();
    if (!ok) return;

    await stopScan();
    _nodesById.clear();
    discoveredNodes.value = const <WsnRealBleNode>[];

    scanState.value = 'Scanning...';
    isScanning.value = true;
    statusText.value = 'Scanning nearby WSN nodes...';

    try {
      await _central.startDiscovery(serviceUUIDs: <UUID>[wsnServiceUuid]);

      _scanTimeout?.cancel();
      _scanTimeout = Timer(duration, () {
        unawaited(stopScan());
      });
    } catch (e) {
      isScanning.value = false;
      scanState.value = 'Error';
      statusText.value = 'Scan failed: $e';
    }
  }

  Future<void> stopScan() async {
    _scanTimeout?.cancel();
    _scanTimeout = null;

    try {
      await _central.stopDiscovery();
    } catch (_) {}

    if (isScanning.value) {
      isScanning.value = false;
      scanState.value = 'Stopped';
      statusText.value =
          'Scan stopped. Found ${discoveredNodes.value.length} node(s).';
    }
  }

  void _onDiscovered(DiscoveredEventArgs args) {
    final id = args.peripheral.uuid.toString();
    final name = (args.advertisement.name == null ||
            args.advertisement.name!.trim().isEmpty)
        ? 'Unknown Node'
        : args.advertisement.name!.trim();

    final state = _connectionStatesById[id] ?? ConnectionState.disconnected;

    _nodesById[id] = WsnRealBleNode(
      deviceId: id,
      nodeName: name,
      rssi: args.rssi,
      connectionState: state,
      lastSeen: DateTime.now(),
      peripheral: args.peripheral,
    );

    _publishSortedNodes();
  }

  void _onPeripheralConnectionChanged(
      PeripheralConnectionStateChangedEventArgs args) {
    final id = args.peripheral.uuid.toString();
    _connectionStatesById[id] = args.state;

    final existing = _nodesById[id];
    if (existing != null) {
      _nodesById[id] = existing.copyWith(connectionState: args.state);
    }

    if (args.state == ConnectionState.connected) {
      connectedNode.value = _nodesById[id];
      statusText.value = 'Connected to ${_nodesById[id]?.nodeName ?? id}';
    } else {
      if (connectedNode.value?.deviceId == id) {
        connectedNode.value = null;
        _remoteSosWriteCharacteristic = null;
        _remoteAckNotifyCharacteristic = null;
      }
      statusText.value = 'Disconnected from $id';
    }

    _publishSortedNodes();
  }

  void _publishSortedNodes() {
    final list = _nodesById.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    discoveredNodes.value = list;
  }

  Future<void> connectToNode(WsnRealBleNode node) async {
    if (!isAndroid) return;

    final ok = await ensurePermissions();
    if (!ok) return;

    try {
      statusText.value = 'Connecting to ${node.nodeName}...';
      await _central.connect(node.peripheral);

      final services = await _central.discoverGATT(node.peripheral);
      _remoteSosWriteCharacteristic = null;
      _remoteAckNotifyCharacteristic = null;

      for (final service in services) {
        if (service.uuid != wsnServiceUuid) continue;
        for (final c in service.characteristics) {
          if (c.uuid == sosWriteCharUuid) {
            _remoteSosWriteCharacteristic = c;
          } else if (c.uuid == ackNotifyCharUuid) {
            _remoteAckNotifyCharacteristic = c;
          }
        }
      }

      if (_remoteAckNotifyCharacteristic != null) {
        await _central.setCharacteristicNotifyState(
          node.peripheral,
          _remoteAckNotifyCharacteristic!,
          state: true,
        );
      }

      statusText.value = 'Connected and GATT ready with ${node.nodeName}';
    } catch (e) {
      statusText.value = 'Connect failed: $e';
    }
  }

  Future<void> disconnectConnectedNode() async {
    final current = connectedNode.value;
    if (current == null) return;

    try {
      await _central.disconnect(current.peripheral);
      statusText.value = 'Disconnected';
    } catch (e) {
      statusText.value = 'Disconnect error: $e';
    }
  }

  Future<void> sendSos({
    required String note,
    String alertType = 'general',
    double latitude = 22.8456,
    double longitude = 89.5403,
  }) async {
    final node = connectedNode.value;
    final writeChar = _remoteSosWriteCharacteristic;

    if (node == null || writeChar == null) {
      statusText.value = 'Connect to a node before sending SOS.';
      return;
    }

    final packet = WsnRealSosPacket(
      messageId: 'sos_${DateTime.now().microsecondsSinceEpoch}',
      senderNodeId: nodeId,
      senderName: nodeName,
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.now(),
      alertType: alertType,
      note: note,
      ttl: 5,
      hopCount: 0,
      status: WsnRealSosStatus.sent,
    );

    try {
      final bytes = Uint8List.fromList(
        utf8.encode(jsonEncode(packet.toJson())),
      );

      await _central.writeCharacteristic(
        node.peripheral,
        writeChar,
        value: bytes,
        type: GATTCharacteristicWriteType.withResponse,
      );

      sentMessages.value = <WsnRealSosPacket>[packet, ...sentMessages.value];
      await _saveSentHistory();
      statusText.value = 'SOS sent to ${node.nodeName}. Waiting for ACK...';
    } catch (e) {
      final failed = packet.copyWith(status: WsnRealSosStatus.failed);
      sentMessages.value = <WsnRealSosPacket>[failed, ...sentMessages.value];
      await _saveSentHistory();
      statusText.value = 'SOS send failed: $e';
    }
  }

  Future<void> _onCharacteristicWriteRequested(
      GATTCharacteristicWriteRequestedEventArgs args) async {
    if (args.characteristic.uuid != sosWriteCharUuid) {
      return;
    }

    try {
      final decoded = utf8.decode(args.request.value);
      final json = jsonDecode(decoded) as Map<String, dynamic>;
      final packet = WsnRealSosPacket.fromJson(json).copyWith(
        status: WsnRealSosStatus.received,
      );

      receivedMessages.value = <WsnRealSosPacket>[
        packet,
        ...receivedMessages.value
      ];
      await _saveReceivedHistory();

      await _peripheral.respondWriteRequest(args.request);

      final ackChar = _localAckNotifyCharacteristic;
      final centralId = args.central.uuid.toString();

      if (ackChar != null && _subscribedCentralIds.contains(centralId)) {
        final ack = <String, dynamic>{
          'type': 'ack',
          'messageId': packet.messageId,
          'fromNodeId': nodeId,
          'timestamp': DateTime.now().toIso8601String(),
        };

        await _peripheral.notifyCharacteristic(
          args.central,
          ackChar,
          value: Uint8List.fromList(utf8.encode(jsonEncode(ack))),
        );
      }

      statusText.value = 'Received SOS from ${packet.senderName}';
    } catch (e) {
      try {
        await _peripheral.respondWriteRequestWithError(
          args.request,
          error: GATTError.unlikelyError,
        );
      } catch (_) {}
      statusText.value = 'Failed to parse incoming SOS: $e';
    }
  }

  Future<void> _onCharacteristicNotified(
      GATTCharacteristicNotifiedEventArgs args) async {
    if (args.characteristic.uuid != ackNotifyCharUuid) {
      return;
    }

    try {
      final decoded = utf8.decode(args.value);
      final json = jsonDecode(decoded) as Map<String, dynamic>;
      if (json['type'] != 'ack') return;

      final msgId = json['messageId'] as String?;
      if (msgId == null) return;

      final set = <String>{...ackedMessageIds.value, msgId};
      ackedMessageIds.value = set;

      sentMessages.value = sentMessages.value
          .map(
            (m) => m.messageId == msgId
                ? m.copyWith(status: WsnRealSosStatus.acknowledged)
                : m,
          )
          .toList();
      await _saveSentHistory();

      statusText.value = 'ACK received for $msgId';
    } catch (e) {
      statusText.value = 'ACK parse error: $e';
    }
  }

  void _onNotifyStateChanged(
      GATTCharacteristicNotifyStateChangedEventArgs args) {
    if (args.characteristic.uuid != ackNotifyCharUuid) {
      return;
    }

    final id = args.central.uuid.toString();
    if (args.state) {
      _subscribedCentralIds.add(id);
    } else {
      _subscribedCentralIds.remove(id);
    }
  }

  void _onCentralConnectionChanged(
      CentralConnectionStateChangedEventArgs args) {
    statusText.value =
        'Central ${args.central.uuid} is ${args.state.name} to this phone';
  }

  Future<void> clearHistory() async {
    sentMessages.value = const <WsnRealSosPacket>[];
    receivedMessages.value = const <WsnRealSosPacket>[];
    ackedMessageIds.value = <String>{};

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sentHistoryKey);
    await prefs.remove(_receivedHistoryKey);
  }

  void dispose() {
    _scanTimeout?.cancel();
    _discoveredSub?.cancel();
    _connSub?.cancel();
    _notifiedSub?.cancel();
    _centralStateSub?.cancel();
    _peripheralConnSub?.cancel();
    _writeReqSub?.cancel();
    _notifyStateSub?.cancel();
    _peripheralStateSub?.cancel();
  }
}
