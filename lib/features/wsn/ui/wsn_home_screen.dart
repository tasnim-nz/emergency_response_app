// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../controller/wsn_controller.dart';
import '../models/wsn_device.dart';

/// Teacher-friendly screen: scan neighbors, write SOS, queue relay, see logs.
class WsnHomeScreen extends StatefulWidget {
  const WsnHomeScreen({super.key});

  @override
  State<WsnHomeScreen> createState() => _WsnHomeScreenState();
}

class _WsnHomeScreenState extends State<WsnHomeScreen> {
  late final WsnController _c;
  late final Listenable _listenable;
  final TextEditingController _sosText = TextEditingController(
    text: 'Need help near Khulna University area',
  );

  @override
  void initState() {
    super.initState();
    _c = WsnController();
    _listenable = Listenable.merge([
      _c.devices,
      _c.scanning,
      _c.useSimulation,
      _c.draft,
      _c.logs,
      _c.selectedNeighbor,
    ]);
    _listenable.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _listenable.removeListener(_onChanged);
    _sosText.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final neighbors = _c.devices.value;
    final draft = _c.draft.value;
    final logs = _c.logs.value;
    final selected = _c.selectedNeighbor.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WSN demo (BLE)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'This phone = node ${_c.localNodeId}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Scan finds nearby BLE devices as neighbor nodes. '
            'True mesh relay needs matching code on every phone; '
            'this module uses a clear simulation for the hop story.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Simulation mode (recommended for class demo)'),
            subtitle: const Text('Off = try real BLE scan on device'),
            value: _c.useSimulation.value,
            onChanged: (v) => _c.useSimulation.value = v,
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _c.scanning.value ? null : () => _c.startScan(),
                  icon: const Icon(Icons.radar),
                  label: const Text('Scan neighbors'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _c.scanning.value ? () => _c.stopScan() : null,
                  child: const Text('Stop'),
                ),
              ),
            ],
          ),
          if (_c.scanning.value)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(),
            ),
          const SizedBox(height: 16),
          Text('Neighbors (${neighbors.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (neighbors.isEmpty)
            const Text('No neighbors yet â€” tap Scan.',
                style: TextStyle(color: Colors.black54))
          else
            ...neighbors.map((d) => _neighborTile(d, selected)),
          const SizedBox(height: 20),
          Text('SOS message', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _sosText,
            maxLines: 3,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Short emergency text',
            ),
          ),
          const SizedBox(height: 8),
          if (draft != null)
            Text('Prepared: ${draft.summary}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _c.prepareDraftSos(_sosText.text),
                  child: const Text('Prepare SOS'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: draft == null ? null : _c.queueDraftForRelay,
                  child: const Text('Queue relay'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: selected == null ? null : _c.simulateRelayToSelected,
            icon: const Icon(Icons.send),
            label: const Text('Simulate 1 hop to selected neighbor'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: _c.clearNeighbors,
                child: const Text('Clear neighbors'),
              ),
              TextButton(
                onPressed: _c.clearRelayLogs,
                child: const Text('Clear logs'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Relay log', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            const Text('No relay steps yet.',
                style: TextStyle(color: Colors.black54))
          else
            ...logs.reversed.map(
              (e) => Card(
                child: ListTile(
                  title: Text(e.action,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(e.line, style: const TextStyle(fontSize: 12)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _neighborTile(WsnDevice d, WsnDevice? selected) {
    final isSel = selected?.id == d.id;
    return Card(
      child: RadioListTile<String>(
        value: d.id,
        groupValue: selected?.id,
        onChanged: (_) => _c.selectedNeighbor.value = d,
        title: Text(d.displayName),
        subtitle: Text(
          [
            if (d.rssi != null) 'RSSI ${d.rssi}',
            if (d.isSimulated) 'simulated',
          ].join(' Â· '),
          style: const TextStyle(fontSize: 12),
        ),
        secondary:
            isSel ? const Icon(Icons.check_circle, color: Colors.green) : null,
      ),
    );
  }
}
