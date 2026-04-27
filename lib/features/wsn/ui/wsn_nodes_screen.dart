import 'package:flutter/material.dart';

import '../models/node_device.dart';
import '../services/wsn_nearby_service.dart';
import 'wsn_chat_screen.dart';

class WsnNodesScreen extends StatefulWidget {
  const WsnNodesScreen({super.key});

  @override
  State<WsnNodesScreen> createState() => _WsnNodesScreenState();
}

class _WsnNodesScreenState extends State<WsnNodesScreen> {
  final WsnNearbyService _nearby = WsnNearbyService.instance;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
    _attachListeners();
  }

  Future<void> _init() async {
    await _nearby.init();
    _nameController.text = _nearby.localNodeName.value;
    if (mounted) setState(() {});
  }

  void _attachListeners() {
    _nearby.platformState.addListener(_rebuild);
    _nearby.permissionState.addListener(_rebuild);
    _nearby.discoveryState.addListener(_rebuild);
    _nearby.advertiseState.addListener(_rebuild);
    _nearby.statusText.addListener(_rebuild);
    _nearby.isDiscovering.addListener(_rebuild);
    _nearby.isAdvertising.addListener(_rebuild);
    _nearby.discoveredNodes.addListener(_rebuild);
    _nearby.connectedNodes.addListener(_rebuild);
    _nearby.localNodeName.addListener(_rebuild);
  }

  void _detachListeners() {
    _nearby.platformState.removeListener(_rebuild);
    _nearby.permissionState.removeListener(_rebuild);
    _nearby.discoveryState.removeListener(_rebuild);
    _nearby.advertiseState.removeListener(_rebuild);
    _nearby.statusText.removeListener(_rebuild);
    _nearby.isDiscovering.removeListener(_rebuild);
    _nearby.isAdvertising.removeListener(_rebuild);
    _nearby.discoveredNodes.removeListener(_rebuild);
    _nearby.connectedNodes.removeListener(_rebuild);
    _nearby.localNodeName.removeListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _detachListeners();
    _nameController.dispose();
    super.dispose();
  }

  void _applyName() {
    _nearby.setLocalNodeName(_nameController.text);
    _nameController.text = _nearby.localNodeName.value;
  }

  @override
  Widget build(BuildContext context) {
    final nodes = _nearby.allNodes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WSN Nearby'),
        actions: [
          IconButton(
            tooltip: 'History',
            onPressed: () {
              _nearby.clearNodes();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (!WsnNearbyService.isAndroid) ...[
            Card(
              color: Colors.orange.shade50,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Nearby Connections works only on Android.',
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _statusCard(),
          const SizedBox(height: 12),
          _identityCard(),
          const SizedBox(height: 12),
          _controlButtons(),
          const SizedBox(height: 12),
          Text(
            'Discovered Nodes (${nodes.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (nodes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'No nodes yet. Start advertising on both phones, then scan.'),
              ),
            )
          else
            ...nodes.map(_nodeTile),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 8),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const WsnChatScreen()),
            );
          },
          icon: const Icon(Icons.chat),
          label: const Text('Chat'),
        ),
      ),
    );
  }

  Widget _statusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Platform: ${_nearby.platformState.value}'),
            const SizedBox(height: 4),
            Text('Permissions: ${_nearby.permissionState.value}'),
            const SizedBox(height: 4),
            Text('Discovery: ${_nearby.discoveryState.value}'),
            const SizedBox(height: 4),
            Text('Advertise: ${_nearby.advertiseState.value}'),
            const SizedBox(height: 8),
            Text(
              _nearby.statusText.value,
              style: TextStyle(color: Colors.blueGrey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _identityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This phone identity',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Local node name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _applyName,
                child: const Text('Apply name'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlButtons() {
    final scanning = _nearby.isDiscovering.value;
    final advertising = _nearby.isAdvertising.value;
    final disabled = !WsnNearbyService.isAndroid;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: disabled ? null : () => _nearby.ensurePermissions(),
          icon: const Icon(Icons.shield_outlined),
          label: const Text('Permissions'),
        ),
        FilledButton.icon(
          onPressed:
              disabled || advertising ? null : () => _nearby.startAdvertising(),
          icon: const Icon(Icons.campaign_outlined),
          label: const Text('Start Adv'),
        ),
        OutlinedButton.icon(
          onPressed:
              disabled || !advertising ? null : () => _nearby.stopAdvertising(),
          icon: const Icon(Icons.campaign),
          label: const Text('Stop Adv'),
        ),
        FilledButton.icon(
          onPressed:
              disabled || scanning ? null : () => _nearby.startDiscovery(),
          icon: const Icon(Icons.bluetooth_searching),
          label: const Text('Discover'),
        ),
        OutlinedButton.icon(
          onPressed:
              disabled || !scanning ? null : () => _nearby.stopDiscovery(),
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Stop'),
        ),
      ],
    );
  }

  Widget _nodeTile(NodeDevice node) {
    final isConnected = node.isConnected;
    final isConnecting = _nearby.isConnecting(node.endpointId);
    final status = _nearby.connectionLabel(node);
    final color = _badgeColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(node.displayName,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            'ID: ${node.endpointId}\nRole: ${isConnected ? "Neighbor" : "Discovered"}',
            style: const TextStyle(fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _statusBadge(status, color),
            const SizedBox(height: 6),
            if (isConnected) ...[
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        _nearby.disconnectFromEndpoint(node.endpointId),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(60, 30),
                    ),
                    child: const Text('Disconnect',
                        style: TextStyle(fontSize: 10)),
                  ),
                ],
              ),
            ] else
              FilledButton(
                onPressed: isConnecting
                    ? null
                    : () => _nearby.requestConnection(node.endpointId),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(60, 30),
                ),
                child: Text(isConnecting ? 'Connecting' : 'Connect',
                    style: const TextStyle(fontSize: 10)),
              ),
          ],
        ),
      ),
    );
  }

  Color _badgeColor(String status) {
    return switch (status) {
      'Connected' => Colors.green,
      'Connecting' => Colors.orange,
      'Discovered' => Colors.blue,
      _ => Colors.grey,
    };
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12),
      ),
    );
  }
}

