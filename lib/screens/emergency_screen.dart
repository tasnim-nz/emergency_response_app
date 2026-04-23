// =============================================================================
// EMERGENCY + WSN – ARCHITECTURE (short viva notes)
// =============================================================================
// 1) UI layer: this file ([EmergencyScreen]) – buttons, status box, dialogs only.
// 2) Radio layer: [BluetoothService] – scans BLE; outputs [WsnDevice] neighbors.
// 3) Packet layer: [WsnSosMessageService] – builds [WsnSosPacket] (id, TTL, GPS placeholder).
// 4) Logic layer: [WsnOfflineRelayService] – simulates hops, TTL, duplicate prevention, logs.
// 5) Memory history: [WsnSosHistoryStore] – past runs for the history screen (RAM only).
// 6) Backup: [WsnSosBackupSms] – opens SMS composer via url_launcher (no auto-send).
//
// Data flow for one SOS press:
//   Scan BLE → list nodes → create packet → relay sim (auto) → save history → SMS sheet → UI OK
// =============================================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../features/wsn/models/wsn_emergency_history_entry.dart';
import '../features/wsn/models/wsn_device.dart';
import '../features/wsn/models/wsn_relay_demo_log.dart';
import '../features/wsn/models/wsn_sos_packet.dart';
import '../features/wsn/services/bluetooth_service.dart';
import '../features/wsn/services/wsn_offline_relay_service.dart';
import '../features/wsn/services/wsn_sos_backup_sms.dart';
import '../features/wsn/services/wsn_sos_history_store.dart';
import '../features/wsn/services/wsn_sos_message_service.dart';
import 'wsn_emergency_history_screen.dart'; // ✅ fixed

/// Main emergency entry: big SOS, BLE discovery, simulated WSN relay, logs, SMS backup.
class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  late final String _localNodeId;
  late final BluetoothService _ble;
  StreamSubscription<List<WsnDevice>>? _bleSub;

  final _nameCtrl = TextEditingController(text: 'User');

  List<WsnDevice> _nodes = [];
  bool _useDemoBle = kIsWeb ? true : false; // Auto-enable on web

  bool _sending = false;

  // --- Demo status box (updated during / after sendSOS) ---
  int _nodesFound = 0;
  int _relayCount = 0;
  int _ttlLeft = 0;
  String _lastAction = 'Ready – tap SOS when you need help';

  @override
  void initState() {
    super.initState();
    _localNodeId = 'phone_${DateTime.now().millisecondsSinceEpoch % 1000000}';
    _ble = BluetoothService();

    // On web, auto-enable demo mode and show message
    if (kIsWeb) {
      _ble.statusMessage.value =
          '📱 Web browser detected: Demo BLE enabled (no real BLE). Real BLE only on Android/iOS.';
    }

    _bleSub = _ble.devicesStream.listen((list) {
      if (mounted) setState(() => _nodes = list);
    });
    _ble.isDiscoveryScanning.addListener(_onBleUi);
    _ble.statusMessage.addListener(_onBleUi);
  }

  void _onBleUi() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ble.isDiscoveryScanning.removeListener(_onBleUi);
    _ble.statusMessage.removeListener(_onBleUi);
    final s = _bleSub;
    _bleSub = null;
    if (s != null) unawaited(s.cancel());
    unawaited(_ble.dispose());
    _nameCtrl.dispose();
    super.dispose();
  }

  /// Wired to the big red button – full pipeline for the teacher demo.
  Future<void> sendSOS() async {
    if (_sending) return;

    setState(() {
      _sending = true;
      _lastAction = 'Scanning Bluetooth…';
      _nodesFound = 0;
      _relayCount = 0;
      _ttlLeft = 0;
    });

    final relay = WsnOfflineRelayService();
    bool smsOpened = false;
    late WsnSosPacket finalPacket;
    List<WsnRelayDemoLog> logsCopy = [];
    var nodesFound = 0;
    String outcome = '';

    try {
      print('🚨 [SOS] Starting SOS sequence...');
      // --- 1) Discover neighbors (real radio or demo fake nodes) ---
      await _ble.refreshDiscoveryScan(useSimulation: _useDemoBle);
      print('🚨 [SOS] BLE scan completed');
      await Future<void>.delayed(const Duration(milliseconds: 80));

      final nodes = List<WsnDevice>.from(_nodes);
      nodesFound = nodes.length;
      print('🚨 [SOS] Found $nodesFound BLE nodes');

      if (mounted) {
        setState(() {
          _nodesFound = nodesFound;
          _lastAction = nodesFound == 0
              ? 'Scan done – no BLE devices nearby'
              : 'Scan done – $nodesFound node(s) found';
        });
      }

      // --- 2) Build SOS packet (offline; GPS is placeholder until you wire [location]) ---
      final packet = WsnSosMessageService.instance.buildSampleEmergency(
        localNodeId: _localNodeId,
        senderDisplayName:
            _nameCtrl.text.trim().isEmpty ? 'Unknown' : _nameCtrl.text.trim(),
        initialTtl: 5,
      );
      print('🚨 [SOS] Created SOS packet: ${packet.messageId}');

      relay.prepareSosPacket(packet);
      relay.logNodesDetected(nodes);

      // --- 3) Simulated mesh relay (same rules as WSN lab: TTL, hops, no duplicate node) ---
      if (nodes.isEmpty) {
        print('⚠️ [SOS] No BLE devices - skipping relay');
        relay.logInfo(
          'Fallback: no nearby BLE devices – WSN relay skipped. '
          'Enable "Demo BLE" for class, or move closer to peripherals.',
        );
        outcome =
            'No BLE neighbors – relay skipped. SMS backup can still help.';
      } else {
        print('🚨 [SOS] Starting relay through ${nodes.length} nodes...');
        if (mounted) {
          setState(() => _lastAction = 'Simulating relay through neighbors…');
        }
        relay.runAutoRelayThroughMesh(nodes);
        final p = relay.activePacket;
        outcome = p == null
            ? 'Relay finished.'
            : 'Relay finished – reached ${p.receivedBy.length} node(s).';
        print('🚨 [SOS] Relay complete: outcome=$outcome');
      }

      finalPacket = relay.activePacket ?? packet;
      logsCopy = List<WsnRelayDemoLog>.from(relay.history);

      if (mounted) {
        setState(() {
          _relayCount = finalPacket.hopCount;
          _ttlLeft = finalPacket.ttl;
          _lastAction = outcome;
        });
      }

      // --- 4) SMS backup (optional composer – user taps Send on phone) ---
      print('🚨 [SOS] Attempting SMS backup...');
      smsOpened = await WsnSosBackupSms.tryOpenComposer(
        packet: finalPacket,
        nodesFound: nodesFound,
        relayHops: finalPacket.hopCount,
      );
      print('🚨 [SOS] SMS composer: $smsOpened');

      // --- 5) Save session for history screen ---
      WsnSosHistoryStore.instance.add(
        WsnEmergencyHistoryEntry(
          completedAt: DateTime.now(),
          messageId: finalPacket.messageId,
          senderName: finalPacket.senderName,
          nodesFound: nodesFound,
          nodesReached: finalPacket.receivedBy.length,
          relayHops: finalPacket.hopCount,
          ttlRemaining: finalPacket.ttl,
          finalStatus: finalPacket.status,
          outcomeSummary: outcome,
          relayLogs: logsCopy,
          smsComposerOpened: smsOpened,
        ),
      );
      print('✅ [SOS] SOS session saved to history');

      if (!mounted) return;

      // --- 6) Final success dialog ---
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade700, size: 32),
              const SizedBox(width: 12),
              const Expanded(child: Text('SOS cycle complete')),
            ],
          ),
          content: Text(
            '${smsOpened ? "SMS app opened as backup.\n\n" : ""}'
            '$outcome\n\n'
            'Message id: ${finalPacket.messageId}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e, st) {
      print('🔴 [SOS] Error during SOS sequence: $e');
      print('🔴 [SOS] Stack trace: $st');
      if (mounted) {
        setState(() => _lastAction = 'Error: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('SOS error: $e'),
            backgroundColor: Colors.red.shade900,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanning = _ble.isDiscoveryScanning.value;
    final bleHint = _ble.statusMessage.value;

    return Scaffold(
      backgroundColor: const Color(0xFF1B0000),
      appBar: AppBar(
        backgroundColor: Colors.red.shade900,
        foregroundColor: Colors.white,
        title: const Text('Emergency SOS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Past SOS history',
            icon: const Icon(Icons.history),
            // ✅ FIX: removed erroneous `const` — WsnEmergencyHistoryScreen
            // does not have a const constructor, so using const here caused
            // the "Not a constant expression" compiler crash.
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => WsnEmergencyHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'WSN-assisted SOS',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Scans BLE neighbors, simulates offline relay, then offers SMS backup.',
                style: TextStyle(color: Colors.red.shade100, height: 1.35),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _statusCard(context),
              if (bleHint != null && bleHint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Material(
                    color: Colors.orange.shade900.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        bleHint,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Your name (for SOS packet)',
                  labelStyle: TextStyle(color: Colors.red.shade200),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.red.shade400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!kIsWeb)
                SwitchListTile(
                  value: _useDemoBle,
                  onChanged: _sending
                      ? null
                      : (v) {
                          setState(() => _useDemoBle = v);
                        },
                  title: const Text(
                    'Demo BLE (fake neighbors)',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Use in emulator / class if no real devices.',
                    style: TextStyle(color: Colors.red.shade200, fontSize: 12),
                  ),
                  activeThumbColor: Colors.redAccent,
                )
              else
                SwitchListTile(
                  value: true,
                  onChanged: null,
                  title: const Text(
                    'Demo BLE (fake neighbors)',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: const Text(
                    'Always ON on web (BLE unavailable)',
                    style: TextStyle(color: Colors.yellow, fontSize: 12),
                  ),
                  activeThumbColor: Colors.redAccent,
                ),
              const SizedBox(height: 24),
              SizedBox(
                height: 120,
                child: ElevatedButton(
                  onPressed: _sending ? null : sendSOS,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.red.shade900,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 8,
                  ),
                  child: _sending
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Colors.white),
                            SizedBox(height: 12),
                            Text('Working…'),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.emergency, size: 40),
                            SizedBox(height: 8),
                            Text(
                              'SEND SOS',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              if (scanning)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: LinearProgressIndicator(
                    color: Colors.redAccent,
                    backgroundColor: Colors.black26,
                  ),
                ),
              const SizedBox(height: 24),
              Text(
                'Emergency: 999',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.red.shade200,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusCard(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.red.shade300, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Live status',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.red.shade900,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 20),
            _statusRow('Nodes found', '$_nodesFound'),
            _statusRow('Relay count (hops)', '$_relayCount'),
            _statusRow('TTL left', '$_ttlLeft'),
            const SizedBox(height: 8),
            Text(
              'Last action',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _lastAction,
              style: TextStyle(color: Colors.grey.shade900, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.red.shade900, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
