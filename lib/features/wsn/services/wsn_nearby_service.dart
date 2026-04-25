// ignore_for_file: unnecessary_import

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../main.dart'; // To access rootScaffoldMessengerKey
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

  final ValueNotifier<Map<String, String>> knownNodes =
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
        'Permission denied. Allow Bluetooth and Location permissions.';
    return false;
  }

  Future<void> startAdvertising() async {
    if (!await ensurePermissions()) return;
    if (isAdvertising.value) return;

    _log('Advertising start requested');
    advertiseState.value = 'Starting...';

    final name = localNodeName.value;
    try {
      final ok = await _nearby.startAdvertising(
        name,
        strategy,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );

      isAdvertising.value = ok;
      advertiseState.value = ok ? 'Advertising' : 'Failed';
      statusText.value =
          ok ? 'Advertising as $name' : 'Advertising failed to start.';
      _log(ok ? 'Advertising started as "$name"' : 'Advertising failed');
    } catch (e) {
      isAdvertising.value = false;
      advertiseState.value = 'Error';
      statusText.value = 'Advertising error: $e';
      _log('Advertising error: $e');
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

  Future<void> startDiscovery() async {
    if (!await ensurePermissions()) return;
    if (isDiscovering.value) return;

    _log('Discovery start requested');
    discoveryState.value = 'Starting...';

    final name = localNodeName.value;
    try {
      final ok = await _nearby.startDiscovery(
        name,
        strategy,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: _serviceId,
      );

      isDiscovering.value = ok;
      discoveryState.value = ok ? 'Discovering' : 'Failed';
      statusText.value =
          ok ? 'Discovering nearby nodes...' : 'Discovery failed to start.';
      _log(ok ? 'Discovery started as "$name"' : 'Discovery failed');
    } catch (e) {
      isDiscovering.value = false;
      discoveryState.value = 'Error';
      statusText.value = 'Discovery error: $e';
      _log('Discovery error: $e');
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

  Future<void> requestConnection(String endpointId) async {
    if (_pendingConnectionIds.contains(endpointId)) {
      _log('Duplicate connection request ignored: $endpointId');
      return;
    }
    if (_connectedById.containsKey(endpointId)) {
      _log('Already connected: $endpointId');
      return;
    }

    if (!await ensurePermissions()) return;

    final name = localNodeName.value;
    _pendingConnectionIds.add(endpointId);
    _updateNode(endpointId, isDiscovered: true, isConnected: false);

    _log('Requesting connection to $endpointId');
    try {
      await _nearby.requestConnection(
        name,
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

  Future<void> sendMessage(String text, {String? targetName}) async {
    final type = targetName == null ? 'BROADCAST' : 'DIRECT';

    // Encrypt DIRECT messages; leave BROADCAST as plain text
    final String dataPayload;
    if (type == 'DIRECT') {
      dataPayload = WsnCryptoService.instance.encryptMessage(text.trim());
    } else {
      dataPayload = text.trim();
    }

    final msg = WsnMessage(
      messageId: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: localNodeId,
      senderName: localNodeName.value,
      targetId: targetName,
      type: type,
      data: dataPayload,
      visitedNodes: [localNodeId],
      timestamp: DateTime.now(),
      isMine: true,
      isDeliveredLocally: true,
      status: 'pending',
    );

    // Store plain text locally so sender sees readable text
    final localMsg = msg.copyWith(data: text.trim());

    _processedMessageIds.add(msg.messageId);

    // Save locally as pending (plain text for sender's display)
    sentMessages.value = [localMsg, ...sentMessages.value];

    // Send encrypted payload over the wire
    final payloadBytes = utf8.encode(jsonEncode(msg.toJson()));

    try {
      final connectedIds = _connectedById.keys.toList();

      if (connectedIds.isEmpty) {
        _log('[WSN-RELAY] No connected endpoints to send or relay to');
        _updateMessageStatus(msg.messageId, 'failed');
      } else {
        _log(
            '[WSN-RELAY] Broadcasting/Relaying to ${connectedIds.length} neighbor(s)');
        for (final id in connectedIds) {
          await _nearby.sendBytesPayload(
              id, Uint8List.fromList(payloadBytes));
        }
        _updateMessageStatus(msg.messageId, 'sent');
      }
    } catch (e) {
      _log('Failed to send message: $e');
      _updateMessageStatus(msg.messageId, 'failed');
    }
  }

  Future<void> _handleReceivedMessage(
      WsnMessage msg, String fromEndpointId) async {
    if (_processedMessageIds.contains(msg.messageId)) {
      _log('[WSN-RELAY] Ignored duplicate message: ${msg.messageId}');
      return;
    }
    _processedMessageIds.add(msg.messageId);

    _log(
        '[WSN-RELAY] Message received: ${msg.messageId} from ${msg.senderName} (${msg.senderId}) target: ${msg.targetId}');
    _log('[WSN-RELAY] Visited nodes before: ${msg.visitedNodes}');

    if (msg.senderId.isNotEmpty && msg.senderName.isNotEmpty) {
      final currentKnown = Map<String, String>.from(knownNodes.value);
      if (currentKnown[msg.senderId] != msg.senderName) {
        currentKnown[msg.senderId] = msg.senderName;
        knownNodes.value = currentKnown;
      }
    }

    if (msg.visitedNodes.contains(localNodeId)) {
      _log('[WSN-RELAY] Loop detected. Dropping message.');
      return;
    }

    final newVisited = List<String>.from(msg.visitedNodes);
    newVisited.add(localNodeId);
    _log('[WSN-RELAY] Visited nodes after: $newVisited');

    bool isForMe = msg.type == 'DIRECT' && msg.targetId == localNodeName.value;
    bool isBroadcast = msg.type == 'BROADCAST';

    if (isForMe) {
      _log(
          '[WSN-RELAY] Current node is the target. Decrypting and displaying locally.');
      final decryptedData = WsnCryptoService.instance.decryptMessage(msg.data);
      _addToReceived(
          msg.copyWith(status: 'received', visitedNodes: newVisited, data: decryptedData));
    } else if (isBroadcast) {
      _log('[WSN-RELAY] Broadcast message. Displaying locally and forwarding.');
      _addToReceived(
          msg.copyWith(status: 'broadcast', visitedNodes: newVisited));

      // Show relay notification for broadcast message
      _showRelayNotificationIfNeeded(msg);

      _forwardMessage(msg.copyWith(visitedNodes: newVisited), fromEndpointId);
    } else {
      // This is a relay node (message is for someone else)
      _log(
          '[WSN-RELAY] Target is ${msg.targetId}. Current node is not target. Forwarding.');

      // Show relay notification - this device is acting as middleman
      _showRelayNotificationIfNeeded(msg);

      _forwardMessage(msg.copyWith(visitedNodes: newVisited, isForwarded: true),
          fromEndpointId);
    }
  }

  /// Show a relay notification if not already shown for this message.
  void _showRelayNotificationIfNeeded(WsnMessage msg) {
    if (_forwardingNotificationShown.contains(msg.messageId)) {
      return; // Already showed notification for this message
    }

    _forwardingNotificationShown.add(msg.messageId);

    // Show in-app snackbar
    _showRelaySnackBar(msg);

    // Show system notification (async, non-blocking)
    final senderId = msg.senderId.trim();
    final senderName = msg.senderName.trim();

    if (senderId.isNotEmpty && senderName.isNotEmpty) {
      // Calculate TTL from hops (assuming initial TTL was defined somewhere)
      // For now, use a default or infer from visitedNodes length
      final hopsCount = msg.visitedNodes.length;
      final estimatedTtl =
          (5 - hopsCount).clamp(0, 5); // Estimate based on hops

      WsnNotificationService.showForwardingNotification(
        senderId: senderId,
        senderName: senderName,
        ttlRemaining: estimatedTtl,
        messageId: msg.messageId,
      );
    }
  }

  /// Show an in-app snackbar when relaying a message.
  void _showRelaySnackBar(WsnMessage msg) {
    try {
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            'Forwarding message from ${msg.senderName}...',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.blue.shade700,
        ),
      );
    } catch (e) {
      debugPrint('[WSN] Error showing relay snackbar: $e');
    }
  }

  void _addToReceived(WsnMessage msg) {
    receivedMessages.value = [msg, ...receivedMessages.value];
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('New message from ${msg.senderName}: ${msg.data}'),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _forwardMessage(WsnMessage msg, String sourceEndpointId) async {
    final connectedIds = _connectedById.keys.toList();
    final eligibleNeighbors =
        connectedIds.where((id) => id != sourceEndpointId && !msg.visitedNodes.contains(id)).toList();

    _log(
        '[WSN-RELAY] Eligible neighbors for forwarding: $eligibleNeighbors (Skipped source: $sourceEndpointId)');

    if (eligibleNeighbors.isEmpty) {
      _log('[WSN-RELAY] No relay path available. Not forwarding.');
      return;
    }

    final payloadBytes = utf8.encode(jsonEncode(msg.toJson()));
    for (final id in eligibleNeighbors) {
      try {
        _log('[WSN-RELAY] Forwarding to neighbor: $id');
        await _nearby.sendBytesPayload(id, Uint8List.fromList(payloadBytes));
        _log('[WSN-RELAY] Forward send success to $id');
      } catch (e) {
        _log('[WSN-RELAY] Forward send failure to $id: $e');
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
      statusText.value = 'Reject connection error: $e';
      _log('Reject connection error: $e');
    }
  }

  Future<void> disconnectFromEndpoint(String endpointId) async {
    _log('Disconnecting from $endpointId');
    try {
      await _nearby.disconnectFromEndpoint(endpointId);
    } catch (e) {
      statusText.value = 'Disconnect error: $e';
      _log('Disconnect error: $e');
    }

    _pendingConnectionIds.remove(endpointId);
    _connectedById.remove(endpointId);
    _updateNode(endpointId, isConnected: false);
  }

  List<NodeDevice> get allNodes {
    final map = <String, NodeDevice>{};
    map.addAll(_discoveredById);
    for (final entry in _connectedById.entries) {
      map[entry.key] = entry.value;
    }
    final list = map.values.toList()
      ..sort((a, b) {
        if (a.isConnected != b.isConnected) {
          return a.isConnected ? -1 : 1;
        }
        if (a.isDiscovered != b.isDiscovered) {
          return a.isDiscovered ? -1 : 1;
        }
        return b.lastSeen.compareTo(a.lastSeen);
      });
    return list;
  }

  bool isConnecting(String endpointId) {
    return _pendingConnectionIds.contains(endpointId);
  }

  String connectionLabel(NodeDevice node) {
    if (isConnecting(node.endpointId)) return 'Connecting';
    if (node.isConnected) return 'Connected';
    if (node.isDiscovered) return 'Discovered';
    return 'Disconnected';
  }

  void _onEndpointFound(
    String endpointId,
    String endpointName,
    String _,
  ) {
    final name = _sanitizeName(endpointName);
    _log('Endpoint found: $endpointId ($name)');
    _updateNode(
      endpointId,
      endpointName: name,
      isDiscovered: true,
      isConnected: _connectedById.containsKey(endpointId),
    );
  }

  void _onEndpointLost(String? endpointId) {
    if (endpointId == null) return;
    _log('Endpoint lost: $endpointId');
    if (_connectedById.containsKey(endpointId)) {
      _updateNode(endpointId, isDiscovered: false);
    } else {
      _discoveredById.remove(endpointId);
      _publishNodes();
    }
  }

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) {
    final name = _sanitizeName(info.endpointName);
    _log('Connection initiated: $endpointId ($name)');

    _pendingConnectionIds.add(endpointId);
    _updateNode(
      endpointId,
      endpointName: name,
      isDiscovered: true,
      isConnected: false,
    );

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

    _log('Connection failed: $endpointId ($name) status=$status');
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

  String _nameFor(String endpointId) {
    return _discoveredById[endpointId]?.endpointName ??
        _connectedById[endpointId]?.endpointName ??
        endpointId;
  }

  String _sanitizeName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Unknown Node';
    return trimmed;
  }

  void _updateNode(
    String endpointId, {
    String? endpointName,
    bool? isConnected,
    bool? isDiscovered,
  }) {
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

    if (updated.isConnected) {
      _connectedById[endpointId] = updated;
    }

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

    // Clean up notification tracking
    _forwardingNotificationShown.clear();
    _processedMessageIds.clear();
  }

  void _log(String message) {
    debugPrint('[WSN] $message');
  }
}
