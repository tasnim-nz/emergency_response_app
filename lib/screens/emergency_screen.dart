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

import '../controllers/sos_controller.dart';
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
import 'emergency_contacts_screen.dart'; // Added for contacts
import '../theme/brand_theme.dart';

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
  bool _isPressed = false;

  // --- Demo status box (updated during / after sendSOS) ---
  // ignore: unused_field
  int _nodesFound = 0;
  // ignore: unused_field
  int _relayCount = 0;
  // ignore: unused_field
  int _ttlLeft = 0;
  // ignore: unused_field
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
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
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
    final c = BrandTheme(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: c.textPrimary,
        title: Text('Emergency SOS', style: TextStyle(fontWeight: FontWeight.bold, color: c.textPrimary)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Past SOS history',
            icon: const Icon(Icons.history),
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
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header
              Text(
                'Emergency SOS',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Quickly alert your emergency contacts',
                style: TextStyle(
                  fontSize: 16,
                  color: c.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // SOS Button
              GestureDetector(
                onTapDown: (_) {
                  if (!_sending) setState(() => _isPressed = true);
                },
                onTapUp: (_) {
                  if (!_sending) setState(() => _isPressed = false);
                },
                onTapCancel: () {
                  if (!_sending) setState(() => _isPressed = false);
                },
                onTap: _sending
                    ? null
                    : () async {
                        setState(() => _sending = true);
                        try {
                          await SosController().triggerSos(context);
                        } finally {
                          if (mounted) setState(() => _sending = false);
                        }
                      },
                child: AnimatedScale(
                  scale: _isPressed ? 0.95 : 1.0,
                  duration: const Duration(milliseconds: 100),
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: c.primaryGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: c.rose500.withValues(alpha: 0.4),
                          blurRadius: 30,
                          spreadRadius: 10,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _sending
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 16),
                                Text(
                                  'Processing...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.warning_rounded, size: 72, color: Colors.white),
                                SizedBox(height: 12),
                                Text(
                                  'SEND SOS',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 64),

              // Action Cards Row
              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.phone,
                      title: 'Call\nEmergency',
                      onTap: () {
                         SosController().makeEmergencyCall();
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.people,
                      title: 'Emergency\nContacts',
                      onTap: () {
                         Navigator.of(context).push(
                           MaterialPageRoute(
                             builder: (_) => const EmergencyContactsScreen(),
                           ),
                         );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Info Section Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Color(0xFFF43F5E)),
                        SizedBox(width: 12),
                        Text(
                          'Important Information',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Text(
                      '• Your location and message will be shared via SMS.',
                      style: TextStyle(color: Color(0xFF4B5563), height: 1.5),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• Ensure emergency contacts are added before using.',
                      style: TextStyle(color: Color(0xFF4B5563), height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.divider, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 36, color: c.rose500),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
