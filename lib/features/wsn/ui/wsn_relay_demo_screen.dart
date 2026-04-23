import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/wsn_device.dart';
import '../models/wsn_relay_demo_log.dart';
import '../models/wsn_sos_packet.dart';
import '../services/bluetooth_service.dart';
import '../services/wsn_offline_relay_service.dart';
import '../services/wsn_sos_message_service.dart';
import 'wsn_home_screen.dart';

/// Academic demo: BLE discovery + **simulated** hop-by-hop SOS relay (all offline).
class WsnRelayDemoScreen extends StatefulWidget {
  const WsnRelayDemoScreen({super.key});

  @override
  State<WsnRelayDemoScreen> createState() => _WsnRelayDemoScreenState();
}

class _WsnRelayDemoScreenState extends State<WsnRelayDemoScreen> {
  /// This phoneâ€™s logical node id (same idea as in your other WSN screens).
  late final String _localNodeId;

  final _senderNameCtrl = TextEditingController(text: 'Demo user');

  final _relay = WsnOfflineRelayService();
  final _msg = WsnSosMessageService.instance;

  late final BluetoothService _ble;
  StreamSubscription<List<WsnDevice>>? _bleSub;

  List<WsnDevice> _nodes = [];
  bool _demoScan = true;

  Timer? _autoRelayTimer;
  bool _autoRelayOn = false;

  @override
  void initState() {
    super.initState();
    _localNodeId = 'phone_${DateTime.now().millisecondsSinceEpoch % 1000000}';
    _ble = BluetoothService();

    // On web, always use demo scan
    if (kIsWeb) {
      _demoScan = true;
      _ble.statusMessage.value =
          'ðŸ“± Web browser detected: Demo scan always enabled.';
    }

    _bleSub = _ble.devicesStream.listen((list) {
      if (mounted) setState(() => _nodes = list);
    });
    _ble.isDiscoveryScanning.addListener(_onBleFlag);
    _ble.statusMessage.addListener(_onBleFlag);
  }

  void _onBleFlag() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _autoRelayTimer?.cancel();
    _ble.isDiscoveryScanning.removeListener(_onBleFlag);
    _ble.statusMessage.removeListener(_onBleFlag);
    final s = _bleSub;
    _bleSub = null;
    if (s != null) unawaited(s.cancel());
    unawaited(_ble.dispose());
    _senderNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanNeighbors() async {
    await _ble.refreshDiscoveryScan(useSimulation: _demoScan);
    if (!mounted) return;
    // Log how many nodes we see after this pass (for the activity log).
    _relay.logNodesDetected(_nodes);
    setState(() {});
  }

  void _sendSos() {
    final packet = _msg.buildSampleEmergency(
      localNodeId: _localNodeId,
      senderDisplayName: _senderNameCtrl.text.trim().isEmpty
          ? 'Unknown sender'
          : _senderNameCtrl.text.trim(),
    );
    _relay.prepareSosPacket(packet);
    setState(() {});
  }

  void _relayOneHopAutoPick() {
    _relay.relayToNextUnseenNeighbor(_nodes);
    setState(() {});
  }

  void _relayTo(WsnDevice d) {
    _relay.relayToNeighbor(d);
    setState(() {});
  }

  /// Useful in class: proves duplicate prevention (same node twice).
  void _tryDuplicateFirst() {
    if (_nodes.isEmpty) {
      _relay.logInfo('Scan for nodes first â€” list is empty.');
      setState(() {});
      return;
    }
    _relay.relayToNeighbor(_nodes.first);
    setState(() {});
  }

  void _toggleAutoRelay() {
    if (_autoRelayOn) {
      _autoRelayTimer?.cancel();
      _autoRelayTimer = null;
      setState(() => _autoRelayOn = false);
      return;
    }

    setState(() => _autoRelayOn = true);
    _autoRelayTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
      if (!mounted) return;
      final out = _relay.relayToNextUnseenNeighbor(_nodes);
      setState(() {});

      final ttlDone = _relay.activePacket?.ttl == 0 ||
          _relay.activePacket?.status == WsnSosStatus.expired;
      if (out == RelayAttemptOutcome.expired ||
          out == RelayAttemptOutcome.noTargets ||
          ttlDone) {
        _autoRelayTimer?.cancel();
        _autoRelayTimer = null;
        if (mounted) setState(() => _autoRelayOn = false);
      }
    });
  }

  void _resetDemo() {
    _autoRelayTimer?.cancel();
    _autoRelayTimer = null;
    _autoRelayOn = false;
    _relay.resetAll();
    _ble.clearDevices();
    setState(() => _nodes = []);
  }

  @override
  Widget build(BuildContext context) {
    final packet = _relay.activePacket;
    final logs = _relay.history;
    final scanning = _ble.isDiscoveryScanning.value;
    final bleHint = _ble.statusMessage.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WSN relay demo'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const WsnHomeScreen()),
              );
            },
            child: const Text('Legacy', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _heroCard(context, packet),
          const SizedBox(height: 16),
          TextField(
            controller: _senderNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Sender display name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _sendSos,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.emergency_share),
            label: const Text('Send SOS'),
          ),
          const SizedBox(height: 8),
          Text(
            'This creates a new in-memory packet (replaces the previous one). '
            'Node id for this phone: $_localNodeId',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          Text('Neighbors (BLE)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (!kIsWeb)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Demo scan (fake neighbors)'),
              value: _demoScan,
              onChanged: scanning
                  ? null
                  : (v) {
                      setState(() => _demoScan = v);
                    },
            )
          else
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Demo scan (fake neighbors)'),
              subtitle: const Text('Always ON on web'),
              value: true,
              onChanged: null,
            ),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: scanning ? null : _scanNeighbors,
                  icon: scanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.radar),
                  label: Text(scanning ? 'Scanningâ€¦' : 'Scan neighbors'),
                ),
              ),
            ],
          ),
          if (bleHint != null && bleHint.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(bleHint,
                  style: TextStyle(color: Colors.orange.shade800)),
            ),
          const SizedBox(height: 12),
          Text('Found ${_nodes.length} node(s)',
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          ..._nodes.map(
            (d) => Card(
              child: ListTile(
                leading: Icon(Icons.bluetooth, color: Colors.indigo.shade400),
                title: Text(d.displayName),
                subtitle: Text('${d.id}\nRSSI ${d.rssi ?? "â€”"} dBm'),
                isThreeLine: true,
                trailing: FilledButton(
                  onPressed: packet == null ||
                          packet.status == WsnSosStatus.expired ||
                          packet.ttl <= 0
                      ? null
                      : () => _relayTo(d),
                  child: const Text('Relay'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: packet == null ||
                        packet.status == WsnSosStatus.expired ||
                        packet.ttl <= 0
                    ? null
                    : _relayOneHopAutoPick,
                child: const Text('Relay 1 hop (next new)'),
              ),
              OutlinedButton(
                onPressed: packet == null ? null : _tryDuplicateFirst,
                child: const Text('Test duplicate (1st node)'),
              ),
              OutlinedButton(
                onPressed: _toggleAutoRelay,
                child: Text(_autoRelayOn ? 'Stop auto relay' : 'Auto relay'),
              ),
              TextButton(
                onPressed: _resetDemo,
                child: const Text('Reset demo'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text('Activity log',
                  style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text('${logs.length} event(s)',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No events yet.\nSend SOS and scan to start the story.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            )
          else
            ...logs.reversed.map((e) => _logTile(e)),
        ],
      ),
    );
  }

  Widget _heroCard(BuildContext context, WsnSosPacket? packet) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.shade700,
            Colors.red.shade700,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: packet == null
          ? Text(
              'No active SOS\nTap **Send SOS** to begin',
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active packet',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  packet.alertType.toUpperCase(),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _kv('Message id', packet.messageId, Colors.white),
                _kv('Hop count', '${packet.hopCount}', Colors.white),
                _kv('TTL (relays left)', '${packet.ttl}', Colors.white),
                _kv('Status', packet.status.name, Colors.white),
                const SizedBox(height: 8),
                Text(
                  'Lat ${packet.latitude.toStringAsFixed(4)}, '
                  'Lng ${packet.longitude.toStringAsFixed(4)} (placeholder OK)',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.white70),
                ),
              ],
            ),
    );
  }

  Widget _kv(String k, String v, Color c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: TextStyle(color: c, fontSize: 14),
          children: [
            TextSpan(
                text: '$k: ',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: v),
          ],
        ),
      ),
    );
  }

  Widget _logTile(WsnRelayDemoLog e) {
    final (icon, color) = switch (e.type) {
      WsnRelayDemoLogType.messageCreated => (
          Icons.add_circle_outline,
          Colors.green.shade700
        ),
      WsnRelayDemoLogType.nodesDetected => (
          Icons.wifi_tethering,
          Colors.blue.shade700
        ),
      WsnRelayDemoLogType.relayedToNode => (Icons.send, Colors.deepPurple),
      WsnRelayDemoLogType.relaySkippedDuplicate => (
          Icons.block,
          Colors.orange.shade800
        ),
      WsnRelayDemoLogType.relayStoppedTtl => (
          Icons.timer_off,
          Colors.red.shade700
        ),
      WsnRelayDemoLogType.info => (Icons.info_outline, Colors.grey.shade700),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(e.message, style: const TextStyle(fontSize: 13)),
        subtitle: Text(e.timeLabel,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ),
    );
  }
}

