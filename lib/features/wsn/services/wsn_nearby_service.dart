// ignore_for_file: unnecessary_import

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../main.dart';
import '../models/node_device.dart';
import '../models/wsn_message.dart';
import 'wsn_crypto_service.dart';
import 'wsn_notification_service.dart';

class WsnNearbyService {
  WsnNearbyService._();

  static final WsnNearbyService instance = WsnNearbyService._();

  static const Strategy strategy = Strategy.P2P_CLUSTER;
  static const String _serviceId = 'khulna_wsn_nearby';

  final Nearby _nearby = Nearby();

  final ValueNotifier<String> platformState =
      ValueNotifier<String>('Checking...');
  final ValueNotifier<String> permissionState =
      ValueNotifier<String>('Unknown');
  final ValueNotifier<String> discoveryState = ValueNotifier<String>('Idle');
  final ValueNotifier<String> advertiseState = ValueNotifier<String>('Stopped');
  final ValueNotifier<String> statusText = ValueNotifier<String>('Ready');

  final ValueNotifier<bool> isDiscovering = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isAdvertising = ValueNotifier<bool>(false);

  final ValueNotifier<String> localNodeName = ValueNotifier<String>('Node A');
  late final String localNodeId;

  final ValueNotifier<List<NodeDevice>> discoveredNodes =
      ValueNotifier<List<NodeDevice>>(const []);
  final ValueNotifier<List<NodeDevice>> connectedNodes =
      ValueNotifier<List<NodeDevice>>(const []);

  // FIX: knownNodes maps endpointId -> NodeDevice (not just name)
  // so UI can show name but send using endpointId as targetId.
  final ValueNotifier<Map<String, String>> knownNodes =
      ValueNotifier<Map<String, String>>({});

  // FIX: Also map nodeId (logical) -> name, separate from endpointId
  // When sender picks a target, they pick by endpointId, message carries endpointId as targetId.
  // But for multi-hop: sender must use the LOGICAL nodeId of the target (localNodeId of target device).
  // We store endpointId -> logicalNodeId mapping so we can set correct targetId in message.
  final Map<String, String> _endpointToLogicalId = {};
  // logicalNodeId -> endpointName mapping for display
  final ValueNotifier<Map<String, String>> logicalIdToName =
      ValueNotifier<Map<String, String>>({});

  final ValueNotifier<List<WsnMessage>> sentMessages =
      ValueNotifier<List<WsnMessage>>(const []);
  final ValueNotifier<List<WsnMessage>> receivedMessages =
      ValueNotifier<List<WsnMessage>>(const []);

  final Set<String> _processedMessageIds = <String>{};
  final Set<String> _forwardingNotificationShown = <String>{};

  final Map<String, NodeDevice> _discoveredById = <String, NodeDevice>{};
  final Map<String, NodeDevice> _connectedById = <String, NodeDevice>{};
  final Set<String> _pendingConnectionIds = <String>{};

  bool _initialized = false;

  static bool get isAndroid {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android;
  }

  Future<void> init() async {
    if (_initialized) return;

    localNodeId = 'node_${DateTime.now().millisecondsSinceEpoch % 1000000}';

    if (!isAndroid) {
      platformState.value = 'Unsupported platform';
      statusText.value =
          'Nearby Connections is available only on Android devices.';
      _initialized = true;
      return;
    }

    platformState.value = 'Android';
    WsnCryptoService.instance.init();
    _initialized = true;
  }

  void setLocalNodeName(String name) {
    final trimmed = name.trim();
    localNodeName.value = trimmed.isEmpty ? 'Unknown Node' : trimmed;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PERMISSIONS
  // ─────────────────────────────────────────────────────────────────────────
  Future<bool> ensurePermissions() async {
    if (!isAndroid) {
      permissionState.value = 'Unsupported platform';
      return false;
    }

    permissionState.value = 'Requesting permissions...';

    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;
      _log('Android SDK: $sdkInt');

      if (sdkInt < 31) {
        final loc = await Permission.location.request();
        _log('Android < 12 Permission: location=${loc.name}');
        permissionState.value = loc.isGranted ? 'Granted' : 'Partial';
      } else {
        final results = await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise,
          Permission.nearbyWifiDevices,
          Permission.location,
        ].request();

        final allGranted = results[Permission.bluetoothScan]!.isGranted &&
            results[Permission.bluetoothConnect]!.isGranted &&
            results[Permission.bluetoothAdvertise]!.isGranted &&
            results[Permission.nearbyWifiDevices]!.isGranted &&
            results[Permission.location]!.isGranted;

        permissionState.value = allGranted ? 'Granted' : 'Partial';
        _log('Android >= 12 Permissions: allGranted=$allGranted');
      }
    } catch (e) {
      _log('Permission check error: $e');
      permissionState.value = 'Error';
    }

    return true;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ADVERTISING
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> startAdvertising() async {
    await ensurePermissions();
    if (isAdvertising.value) return;

    _log('Advertising start requested');
    advertiseState.value = 'Starting...';

    // FIX: Advertise with localNodeId embedded in name so other devices
    // can extract our logical nodeId from the endpointName.
    // Format: "DisplayName|logicalNodeId"
    final advertiseName = '${localNodeName.value}|$localNodeId';

    try {
      final ok = await _nearby.startAdvertising(
        advertiseName,
        strategy,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );

      isAdvertising.value = ok;
      advertiseState.value = ok ? 'Advertising' : 'Failed';
      statusText.value = ok
          ? 'Advertising as ${localNodeName.value}'
          : 'Advertising failed to start.';
      _log(ok
          ? 'Advertising started as "${localNodeName.value}"'
          : 'Advertising failed');

      if (!ok) {
        Future.delayed(const Duration(seconds: 3), _retryAdvertising);
      }
    } catch (e) {
      isAdvertising.value = false;
      advertiseState.value = 'Error';
      statusText.value = 'Advertising error, retrying...';
      _log('Advertising error: $e. Retrying in 3s...');
      Future.delayed(const Duration(seconds: 3), _retryAdvertising);
    }
  }

  Future<void> _retryAdvertising() async {
    if (isAdvertising.value) return;
    _log('Retrying advertising...');
    final advertiseName = '${localNodeName.value}|$localNodeId';
    try {
      final ok = await _nearby.startAdvertising(
        advertiseName,
        strategy,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );
      isAdvertising.value = ok;
      advertiseState.value = ok ? 'Advertising' : 'Failed';
      statusText.value = ok
          ? 'Advertising as ${localNodeName.value}'
          : 'Advertising retry failed.';
    } catch (e) {
      _log('Advertising retry failed: $e');
      advertiseState.value = 'Failed';
    }
  }

  Future<void> stopAdvertising() async {
    try {
      await _nearby.stopAdvertising();
    } catch (_) {}
    isAdvertising.value = false;
    advertiseState.value = 'Stopped';
    statusText.value = 'Advertising stopped';
    _log('Advertising stopped');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DISCOVERY
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> startDiscovery() async {
    await ensurePermissions();
    if (isDiscovering.value) return;

    _log('Discovery start requested');
    discoveryState.value = 'Starting...';

    final advertiseName = '${localNodeName.value}|$localNodeId';
    try {
      final ok = await _nearby.startDiscovery(
        advertiseName,
        strategy,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: _serviceId,
      );

      isDiscovering.value = ok;
      discoveryState.value = ok ? 'Discovering' : 'Failed';
      statusText.value =
          ok ? 'Discovering nearby nodes...' : 'Discovery failed to start.';
      _log(ok
          ? 'Discovery started as "${localNodeName.value}"'
          : 'Discovery failed');

      if (!ok) {
        Future.delayed(const Duration(seconds: 3), _retryDiscovery);
      }
    } catch (e) {
      _log('Discovery error: $e. Retrying in 3s...');
      discoveryState.value = 'Error';
      statusText.value = 'Discovery error, retrying...';
      Future.delayed(const Duration(seconds: 3), _retryDiscovery);
    }
  }

  Future<void> _retryDiscovery() async {
    if (isDiscovering.value) return;
    _log('Retrying discovery...');
    final advertiseName = '${localNodeName.value}|$localNodeId';
    try {
      final ok = await _nearby.startDiscovery(
        advertiseName,
        strategy,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: _serviceId,
      );
      isDiscovering.value = ok;
      discoveryState.value = ok ? 'Discovering' : 'Failed';
      statusText.value = ok ? 'Discovering...' : 'Discovery retry failed.';
    } catch (e) {
      _log('Discovery retry failed: $e');
      discoveryState.value = 'Failed';
      statusText.value = 'Discovery failed after retry.';
    }
  }

  Future<void> stopDiscovery() async {
    try {
      await _nearby.stopDiscovery();
    } catch (_) {}
    isDiscovering.value = false;
    discoveryState.value = 'Stopped';
    statusText.value = 'Discovery stopped';
    _log('Discovery stopped');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CONNECTION
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> requestConnection(String endpointId) async {
    if (_pendingConnectionIds.contains(endpointId)) {
      _log('Duplicate connection request ignored: $endpointId');
      return;
    }
    if (_connectedById.containsKey(endpointId)) {
      _log('Already connected: $endpointId');
      return;
    }

    await ensurePermissions();

    final advertiseName = '${localNodeName.value}|$localNodeId';
    _pendingConnectionIds.add(endpointId);
    _updateNode(endpointId, isDiscovered: true, isConnected: false);

    _log('Requesting connection to $endpointId');
    try {
      await _nearby.requestConnection(
        advertiseName,
        endpointId,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      _pendingConnectionIds.remove(endpointId);
      _updateNode(endpointId, isConnected: false);
      statusText.value = 'Connection request error: $e';
      _log('Connection request error: $e');
    }
  }

  Future<void> acceptConnection(String endpointId) async {
    _log('Accepting connection from $endpointId');
    try {
      await _nearby.acceptConnection(
        endpointId,
        onPayLoadRecieved: (id, payload) {
          _log('Payload received from $id (${payload.type})');
          if (payload.type == PayloadType.BYTES && payload.bytes != null) {
            try {
              final jsonStr = utf8.decode(payload.bytes!);
              final Map<String, dynamic> data = jsonDecode(jsonStr);
              final msg = WsnMessage.fromJson(data);
              _handleReceivedMessage(msg, id);
            } catch (e) {
              _log('Failed to decode payload from $id: $e');
            }
          }
        },
        onPayloadTransferUpdate: (id, update) {
          _log('Payload update from $id (status: ${update.status})');
        },
      );
    } catch (e) {
      statusText.value = 'Accept connection error: $e';
      _log('Accept connection error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SEND MESSAGE
  // FIX: targetId in the message = LOGICAL nodeId of the target device,
  // so multi-hop relay can match correctly using localNodeId.
  // UI should pass endpointId via targetId; we convert to logicalNodeId here.
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> sendMessage(String text, {String? targetId}) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return;

    // FIX: Convert endpointId -> logicalNodeId for the targetId field
    // so intermediate nodes can match `msg.targetId == localNodeId` correctly.
    final String? targetLogicalId =
        targetId != null ? (_endpointToLogicalId[targetId] ?? targetId) : null;

    final type = targetLogicalId == null ? 'BROADCAST' : 'DIRECT';

    final String wirePayload;
    if (type == 'DIRECT') {
      wirePayload = WsnCryptoService.instance.encryptMessage(trimmedText);
    } else {
      wirePayload = trimmedText;
    }

    final messageId = DateTime.now().millisecondsSinceEpoch.toString();

    final wireMsg = WsnMessage(
      messageId: messageId,
      senderId: localNodeId,
      senderName: localNodeName.value,
      targetId: targetLogicalId, // logical nodeId, NOT endpointId
      type: type,
      data: wirePayload,
      visitedNodes: [localNodeId],
      timestamp: DateTime.now(),
      isMine: true,
      isDeliveredLocally: true,
      status: 'pending',
    );

    final localMsg = wireMsg.copyWith(data: trimmedText, status: 'pending');

    _processedMessageIds.add(messageId);
    sentMessages.value = [localMsg, ...sentMessages.value];

    final payloadBytes = utf8.encode(jsonEncode(wireMsg.toJson()));
    final connectedIds = _connectedById.keys.toList();

    if (connectedIds.isEmpty) {
      _log('[WSN-SEND] No connected endpoints');
      _updateMessageStatus(messageId, 'failed');
      return;
    }

    bool anySuccess = false;
    for (final id in connectedIds) {
      try {
        _log('[WSN-SEND] Sending to $id (type=$type)');
        await _nearby.sendBytesPayload(id, Uint8List.fromList(payloadBytes));
        anySuccess = true;
        _log('[WSN-SEND] Send success to $id');
      } catch (e) {
        _log('[WSN-SEND] Send failed to $id: $e');
      }
    }

    _updateMessageStatus(messageId, anySuccess ? 'sent' : 'failed');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // RECEIVE / RELAY
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _handleReceivedMessage(
      WsnMessage msg, String fromEndpointId) async {
    if (_processedMessageIds.contains(msg.messageId)) {
      _log('[WSN-RELAY] Ignored duplicate: ${msg.messageId}');
      return;
    }
    _processedMessageIds.add(msg.messageId);

    _log('[WSN-RELAY] Received ${msg.messageId} from ${msg.senderName} '
        'type=${msg.type} target=${msg.targetId} myLogicalId=$localNodeId');

    // Track sender's logical nodeId -> name mapping for display
    if (msg.senderId.isNotEmpty && msg.senderName.isNotEmpty) {
      final currentKnown = Map<String, String>.from(knownNodes.value);
      if (currentKnown[msg.senderId] != msg.senderName) {
        currentKnown[msg.senderId] = msg.senderName;
        knownNodes.value = currentKnown;
      }

      // Also update logicalIdToName for dropdown use
      final currentLogical = Map<String, String>.from(logicalIdToName.value);
      if (currentLogical[msg.senderId] != msg.senderName) {
        currentLogical[msg.senderId] = msg.senderName;
        logicalIdToName.value = currentLogical;
      }
    }

    // Loop detection
    if (msg.visitedNodes.contains(localNodeId)) {
      _log('[WSN-RELAY] Loop detected. Dropping.');
      return;
    }

    final newVisited = List<String>.from(msg.visitedNodes)..add(localNodeId);

    // FIX: Match targetId (logical nodeId) against MY localNodeId
    final bool isForMe = msg.type == 'DIRECT' && msg.targetId == localNodeId;
    final bool isBroadcast = msg.type == 'BROADCAST';

    if (isForMe) {
      // ✅ This DIRECT message is addressed to me — decrypt and show
      _log('[WSN-RELAY] ✅ DIRECT message for me — decrypting');
      final decryptedData = WsnCryptoService.instance.decryptMessage(msg.data);
      _addToReceived(msg.copyWith(
          status: 'received', visitedNodes: newVisited, data: decryptedData));

      WsnNotificationService.showDirectMessageNotification(
        senderId: msg.senderId,
        senderName: msg.senderName,
        messageId: msg.messageId,
      );
    } else if (isBroadcast) {
      // 📡 BROADCAST — show locally AND forward to others
      _log('[WSN-RELAY] 📡 BROADCAST — showing and forwarding');
      _addToReceived(
          msg.copyWith(status: 'broadcast', visitedNodes: newVisited));
      _forwardMessage(msg.copyWith(visitedNodes: newVisited), fromEndpointId);
    } else {
      // 🔀 DIRECT but NOT for me — relay silently, do NOT show in chat
      _log(
          '[WSN-RELAY] 🔀 DIRECT for ${msg.targetId} (I am $localNodeId) — relaying silently');
      // FIX: Only show a small relay indicator (no chat bubble, no full notification)
      _showRelayNotificationIfNeeded(msg);
      _forwardMessage(msg.copyWith(visitedNodes: newVisited, isForwarded: true),
          fromEndpointId);
      // NOTE: Do NOT call _addToReceived here — intermediate node must NOT see the message
    }
  }

  void _showRelayNotificationIfNeeded(WsnMessage msg) {
    if (_forwardingNotificationShown.contains(msg.messageId)) return;
    _forwardingNotificationShown.add(msg.messageId);

    // FIX: Show only a subtle snackbar — no push notification for relay
    _showRelaySnackBar(msg);
  }

  void _showRelaySnackBar(WsnMessage msg) {
    try {
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            '↗ Relaying message from ${msg.senderName}...',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.blue.shade700,
        ),
      );
    } catch (e) {
      debugPrint('[WSN] Relay snackbar error: $e');
    }
  }

  void _addToReceived(WsnMessage msg) {
    receivedMessages.value = [msg, ...receivedMessages.value];
    // Show snackbar only for messages actually delivered to this node
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(
          msg.type == 'BROADCAST'
              ? '📡 Broadcast from ${msg.senderName}: ${msg.data}'
              : '💬 Message from ${msg.senderName}: ${msg.data}',
        ),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _forwardMessage(WsnMessage msg, String sourceEndpointId) async {
    final connectedIds = _connectedById.keys.toList();
    final eligible = connectedIds
        .where((id) => id != sourceEndpointId && !msg.visitedNodes.contains(id))
        .toList();

    _log('[WSN-RELAY] Eligible for forwarding: $eligible');
    if (eligible.isEmpty) {
      _log('[WSN-RELAY] No relay path. Dropping.');
      return;
    }

    final payloadBytes = utf8.encode(jsonEncode(msg.toJson()));
    for (final id in eligible) {
      try {
        await _nearby.sendBytesPayload(id, Uint8List.fromList(payloadBytes));
        _log('[WSN-RELAY] Forwarded to $id');
      } catch (e) {
        _log('[WSN-RELAY] Forward failed to $id: $e');
      }
    }
  }

  void _updateMessageStatus(String id, String status) {
    final newList = sentMessages.value.map((m) {
      if (m.messageId == id) return m.copyWith(status: status);
      return m;
    }).toList();
    sentMessages.value = newList;
  }

  Future<void> rejectConnection(String endpointId) async {
    _log('Rejecting connection from $endpointId');
    try {
      await _nearby.rejectConnection(endpointId);
    } catch (e) {
      _log('Reject connection error: $e');
    }
  }

  Future<void> disconnectFromEndpoint(String endpointId) async {
    _log('Disconnecting from $endpointId');
    try {
      await _nearby.disconnectFromEndpoint(endpointId);
    } catch (e) {
      _log('Disconnect error: $e');
    }
    _pendingConnectionIds.remove(endpointId);
    _connectedById.remove(endpointId);
    _endpointToLogicalId.remove(endpointId);
    _updateNode(endpointId, isConnected: false);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NODE MANAGEMENT
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns list of all known nodes with their display names.
  /// UI should use node.endpointId as the key but show node.endpointName.
  List<NodeDevice> get allNodes {
    final map = <String, NodeDevice>{};
    map.addAll(_discoveredById);
    for (final entry in _connectedById.entries) {
      map[entry.key] = entry.value;
    }
    return map.values.toList()
      ..sort((a, b) {
        if (a.isConnected != b.isConnected) return a.isConnected ? -1 : 1;
        if (a.isDiscovered != b.isDiscovered) return a.isDiscovered ? -1 : 1;
        return b.lastSeen.compareTo(a.lastSeen);
      });
  }

  bool isConnecting(String endpointId) =>
      _pendingConnectionIds.contains(endpointId);

  String connectionLabel(NodeDevice node) {
    if (isConnecting(node.endpointId)) return 'Connecting';
    if (node.isConnected) return 'Connected';
    if (node.isDiscovered) return 'Discovered';
    return 'Disconnected';
  }

  // FIX: Parse "DisplayName|logicalNodeId" format from endpointName.
  // Returns (displayName, logicalNodeId) tuple.
  (String displayName, String? logicalId) _parseEndpointName(String raw) {
    final parts = raw.split('|');
    if (parts.length == 2 && parts[1].isNotEmpty) {
      return (_sanitizeName(parts[0]), parts[1]);
    }
    return (_sanitizeName(raw), null);
  }

  void _onEndpointFound(String endpointId, String endpointName, String _) {
    final (displayName, logicalId) = _parseEndpointName(endpointName);
    _log(
        'Endpoint found: $endpointId (display=$displayName, logicalId=$logicalId)');

    // Store endpointId -> logicalId mapping
    if (logicalId != null) {
      _endpointToLogicalId[endpointId] = logicalId;

      // Update logicalIdToName for dropdown display
      final currentLogical = Map<String, String>.from(logicalIdToName.value);
      currentLogical[logicalId] = displayName;
      logicalIdToName.value = currentLogical;
    }

    _updateNode(endpointId,
        endpointName: displayName,
        isDiscovered: true,
        isConnected: _connectedById.containsKey(endpointId));
  }

  void _onEndpointLost(String? endpointId) {
    if (endpointId == null) return;
    _log('Endpoint lost: $endpointId');
    if (_connectedById.containsKey(endpointId)) {
      _updateNode(endpointId, isDiscovered: false);
    } else {
      _discoveredById.remove(endpointId);
      _endpointToLogicalId.remove(endpointId);
      _publishNodes();
    }
  }

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) {
    final (displayName, logicalId) = _parseEndpointName(info.endpointName);
    _log(
        'Connection initiated: $endpointId (display=$displayName, logicalId=$logicalId)');

    if (logicalId != null) {
      _endpointToLogicalId[endpointId] = logicalId;

      final currentLogical = Map<String, String>.from(logicalIdToName.value);
      currentLogical[logicalId] = displayName;
      logicalIdToName.value = currentLogical;
    }

    _pendingConnectionIds.add(endpointId);
    _updateNode(endpointId,
        endpointName: displayName, isDiscovered: true, isConnected: false);

    // Always accept on both sides
    acceptConnection(endpointId);
  }

  void _onConnectionResult(String endpointId, Status status) {
    _pendingConnectionIds.remove(endpointId);
    final name = _nameFor(endpointId);

    if (status == Status.CONNECTED) {
      _log('Connection success: $endpointId ($name)');
      _connectedById[endpointId] = NodeDevice(
        endpointId: endpointId,
        endpointName: name,
        isConnected: true,
        isDiscovered: true,
        lastSeen: DateTime.now(),
      );
      _updateNode(endpointId, isConnected: true, isDiscovered: true);
      statusText.value = 'Connected to $name';
      return;
    }

    _log('Connection failed: $endpointId status=$status');
    _connectedById.remove(endpointId);
    _updateNode(endpointId, isConnected: false);
    statusText.value = 'Connection failed: $status';
  }

  void _onDisconnected(String endpointId) {
    final name = _nameFor(endpointId);
    _log('Disconnected: $endpointId ($name)');
    _pendingConnectionIds.remove(endpointId);
    _connectedById.remove(endpointId);

    if (_discoveredById.containsKey(endpointId)) {
      _updateNode(endpointId, isConnected: false, isDiscovered: true);
    } else {
      _updateNode(endpointId, isConnected: false, isDiscovered: false);
    }
    statusText.value = 'Disconnected from $name';
  }

  String _nameFor(String endpointId) =>
      _discoveredById[endpointId]?.endpointName ??
      _connectedById[endpointId]?.endpointName ??
      endpointId;

  String _sanitizeName(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'Unknown Node' : trimmed;
  }

  void _updateNode(String endpointId,
      {String? endpointName, bool? isConnected, bool? isDiscovered}) {
    if (endpointName != null) {
      final currentKnown = Map<String, String>.from(knownNodes.value);
      final sanitized = _sanitizeName(endpointName);
      if (currentKnown[endpointId] != sanitized) {
        currentKnown[endpointId] = sanitized;
        knownNodes.value = currentKnown;
      }
    }

    final existing = _discoveredById[endpointId] ?? _connectedById[endpointId];
    final updated = (existing ??
            NodeDevice(
              endpointId: endpointId,
              endpointName: endpointName ?? 'Unknown Node',
              isConnected: false,
              isDiscovered: false,
              lastSeen: DateTime.now(),
            ))
        .copyWith(
      endpointName: endpointName ?? existing?.endpointName ?? 'Unknown Node',
      isConnected: isConnected ?? existing?.isConnected ?? false,
      isDiscovered: isDiscovered ?? existing?.isDiscovered ?? false,
      lastSeen: DateTime.now(),
    );

    if (updated.isConnected) _connectedById[endpointId] = updated;
    if (updated.isDiscovered) {
      _discoveredById[endpointId] = updated;
    } else if (!updated.isConnected) {
      _discoveredById.remove(endpointId);
    }

    _publishNodes();
  }

  void _publishNodes() {
    discoveredNodes.value =
        List<NodeDevice>.unmodifiable(_discoveredById.values);
    connectedNodes.value = List<NodeDevice>.unmodifiable(_connectedById.values);
  }

  void clearNodes() {
    _discoveredById.clear();
    _connectedById.clear();
    _pendingConnectionIds.clear();
    _endpointToLogicalId.clear();
    _publishNodes();
    statusText.value = 'Cleared nearby nodes.';
    _log('Nearby node lists cleared');
  }

  Future<void> stopAllEndpoints() async {
    try {
      await _nearby.stopAllEndpoints();
    } catch (_) {}
    _pendingConnectionIds.clear();
    _connectedById.clear();
    _endpointToLogicalId.clear();
    _publishNodes();
    statusText.value = 'All endpoints disconnected.';
    _log('All endpoints stopped');
  }

  void dispose() {
    platformState.dispose();
    permissionState.dispose();
    discoveryState.dispose();
    advertiseState.dispose();
    statusText.dispose();
    isDiscovering.dispose();
    isAdvertising.dispose();
    localNodeName.dispose();
    discoveredNodes.dispose();
    connectedNodes.dispose();
    knownNodes.dispose();
    logicalIdToName.dispose();
    _forwardingNotificationShown.clear();
    _processedMessageIds.clear();
  }

  void _log(String message) => debugPrint('[WSN] $message');
}
