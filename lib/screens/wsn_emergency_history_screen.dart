import 'package:flutter/material.dart';

import '../features/wsn/models/wsn_emergency_history_entry.dart';
import '../features/wsn/models/wsn_relay_demo_log.dart';
import '../features/wsn/services/wsn_sos_history_store.dart';

/// Lists past SOS runs from [WsnSosHistoryStore] (memory only).
class WsnEmergencyHistoryScreen extends StatelessWidget {
  const WsnEmergencyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = WsnSosHistoryStore.instance.entriesNewestFirst;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        title: const Text('SOS & relay history'),
      ),
      body: items.isEmpty
          ? Center(
              child: Text(
                'No SOS sessions yet.\nOpen Emergency and tap SEND SOS.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, height: 1.4),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final e = items[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      e.messageId,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                      '${_fmt(e.completedAt)}\n'
                      'Nodes: ${e.nodesFound} seen → ${e.nodesReached} reached | '
                      'Hops: ${e.relayHops} | TTL left: ${e.ttlRemaining}\n'
                      '${e.outcomeSummary}',
                    ),
                    isThreeLine: true,
                    trailing: Icon(
                      e.smsComposerOpened ? Icons.sms : Icons.sms_outlined,
                      color: Colors.red.shade700,
                    ),
                    onTap: () => _openDetail(context, e),
                  ),
                );
              },
            ),
    );
  }

  String _fmt(DateTime d) {
    final x = d.toLocal();
    return '${x.day}/${x.month}/${x.year} ${x.hour}:${x.minute.toString().padLeft(2, '0')}';
  }

  void _openDetail(BuildContext context, WsnEmergencyHistoryEntry e) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (_, scroll) => Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scroll,
            children: [
              Text(
                'Session detail',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.red.shade900,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              _detailRow('Message id', e.messageId),
              _detailRow('Sender', e.senderName),
              _detailRow('Final status', e.finalStatus.name),
              _detailRow('Nodes found (BLE scan)', '${e.nodesFound}'),
              _detailRow('Nodes reached (relay)', '${e.nodesReached}'),
              _detailRow('Total relay hops', '${e.relayHops}'),
              _detailRow('TTL remaining', '${e.ttlRemaining}'),
              _detailRow(
                  'SMS composer opened', e.smsComposerOpened ? 'Yes' : 'No'),
              const Divider(height: 24),
              Text(
                'Outcome',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade800,
                ),
              ),
              Text(e.outcomeSummary),
              const Divider(height: 24),
              Text(
                'Relay log (${e.relayLogs.length} lines)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade800,
                ),
              ),
              const SizedBox(height: 8),
              ...e.relayLogs.reversed.map((l) => _logLine(l)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(k, style: TextStyle(color: Colors.grey.shade700)),
          ),
          Expanded(
              child:
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  Widget _logLine(WsnRelayDemoLog l) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        '[${l.timeLabel}] ${l.message}',
        style: const TextStyle(fontSize: 12, height: 1.3),
      ),
    );
  }
}
