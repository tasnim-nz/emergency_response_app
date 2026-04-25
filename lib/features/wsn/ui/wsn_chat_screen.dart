// Real-device Testing Guide:
// 1. Ensure Bluetooth and Location are ON on all test phones.
// 2. Grant all requested permissions (Bluetooth Scan/Connect/Advertise, Location).
// 3. Two-phone direct test: Start Advertising on Phone B. Start Discovery on Phone A. Connect A to B. Send message.
// 4. Three-phone relay test (A -> B -> C): Direct A to B, and B to C. Ensure A is NOT connected to C.
//    Send a targeted message from A with targetName matching C's node name. B will log [WSN-RELAY] forward, C will receive.
// 5. Multi-hop (A -> B -> C -> D): Same as above but deeper chain.

import 'package:flutter/material.dart';

import '../models/node_device.dart';
import '../models/wsn_message.dart';
import '../services/wsn_nearby_service.dart';

class WsnChatScreen extends StatefulWidget {
  const WsnChatScreen({super.key});

  @override
  State<WsnChatScreen> createState() => _WsnChatScreenState();
}

class _WsnChatScreenState extends State<WsnChatScreen> {
  final WsnNearbyService _nearby = WsnNearbyService.instance;
  final TextEditingController _msgController = TextEditingController();
  String? _selectedTargetName;
  bool _isComposing = false;

  @override
  void initState() {
    super.initState();
    _nearby.connectedNodes.addListener(_rebuild);
    _nearby.knownNodes.addListener(_rebuild);
    _nearby.sentMessages.addListener(_rebuild);
    _nearby.receivedMessages.addListener(_rebuild);
    _msgController.addListener(() {
      setState(() {
        _isComposing = _msgController.text.trim().isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _nearby.connectedNodes.removeListener(_rebuild);
    _nearby.knownNodes.removeListener(_rebuild);
    _nearby.sentMessages.removeListener(_rebuild);
    _nearby.receivedMessages.removeListener(_rebuild);
    _msgController.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    _nearby.sendMessage(text, targetName: _selectedTargetName);
    _msgController.clear();
  }

  List<WsnMessage> get _allMessages {
    final List<WsnMessage> list = [
      ..._nearby.sentMessages.value,
      ..._nearby.receivedMessages.value
    ];
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final connectedNodes = _nearby.connectedNodes.value;
    final knownNodes = _nearby.knownNodes.value;
    final messages = _allMessages;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WSN Chat'),
      ),
      body: Column(
        children: [
          _buildNodeSelector(connectedNodes, knownNodes),
          _buildDebugPanel(),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      'No messages yet.\nConnect to a node to chat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final msg = messages[i];
                      return _buildMessageBubble(msg);
                    },
                  ),
          ),
          _buildInputArea(connectedNodes.isEmpty),
        ],
      ),
    );
  }

  bool _showDebug = false;

  Widget _buildDebugPanel() {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _showDebug = !_showDebug;
            });
          },
          child: Container(
            color: Colors.grey.shade200,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.bug_report, size: 14, color: Colors.black54),
                const SizedBox(width: 4),
                const Text('Debug Panel',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                Icon(_showDebug ? Icons.expand_less : Icons.expand_more,
                    size: 16, color: Colors.black54)
              ],
            ),
          ),
        ),
        if (_showDebug)
          Container(
            color: Colors.grey.shade100,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My Node Name: ${_nearby.localNodeName.value}',
                    style: const TextStyle(fontSize: 10)),
                Text('My Node ID: ${_nearby.localNodeId}',
                    style: const TextStyle(fontSize: 10)),
                Text(
                    'Discovered Nodes: ${_nearby.discoveredNodes.value.length}',
                    style: const TextStyle(fontSize: 10)),
                Text('Connected Nodes: ${_nearby.connectedNodes.value.length}',
                    style: const TextStyle(fontSize: 10)),
                Text('Known Nodes: ${_nearby.knownNodes.value.length}',
                    style: const TextStyle(fontSize: 10)),
                Text('Selected Target: ${_selectedTargetName ?? "Broadcast"}',
                    style: const TextStyle(fontSize: 10)),
              ],
            ),
          )
      ],
    );
  }

  Widget _buildNodeSelector(List<NodeDevice> connectedNodes, Map<String, String> knownNodes) {
    final connectedNames = connectedNodes.map((n) => n.endpointName).toSet();
    final knownItems = knownNodes.entries.map((e) {
      final name = e.value;
      final isConnected = connectedNames.contains(name);
      return DropdownMenuItem<String?>(
        value: name,
        child: Text('$name ${isConnected ? '(Connected)' : '(Distant/Offline)'}'),
      );
    }).toList();

    knownItems.sort((a, b) {
      final aStr = (a.child as Text).data!;
      final bStr = (b.child as Text).data!;
      if (aStr.contains('(Connected)') && !bStr.contains('(Connected)')) return -1;
      if (!aStr.contains('(Connected)') && bStr.contains('(Connected)')) return 1;
      return aStr.compareTo(bStr);
    });

    return Container(
      color: Colors.blueGrey.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text('Send to: ',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButton<String?>(
              isExpanded: true,
              value: _selectedTargetName,
              hint: const Text('Select Node'),
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All Known Nodes (Broadcast)'),
                ),
                ...knownItems,
              ],
              onChanged: (val) {
                setState(() => _selectedTargetName = val);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(WsnMessage msg) {
    final isMine = msg.isMine;
    final align = isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bgColor = isMine ? Colors.green.shade100 : Colors.blue.shade100;
    const fgColor = Colors.black87;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isMine ? 'Me' : msg.senderName,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(width: 4),
              Text(
                "${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}",
                style: const TextStyle(fontSize: 10, color: Colors.black38),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.all(12),
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16).copyWith(
                bottomLeft: isMine ? const Radius.circular(16) : Radius.zero,
                bottomRight: isMine ? Radius.zero : const Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: align,
              children: [
                if (!isMine &&
                    msg.targetId != null &&
                    msg.targetId != _nearby.localNodeName.value)
                  Text(
                    'To: ${msg.targetId}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                if (!isMine &&
                    msg.targetId != null &&
                    msg.targetId != _nearby.localNodeName.value)
                  const SizedBox(height: 2),
                Text(msg.data, style: TextStyle(color: fgColor)),
                if (!isMine && msg.visitedNodes.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      'Path: ${msg.visitedNodes.map((id) => _nearby.knownNodes.value[id] ?? id).join(' → ')}',
                      style: const TextStyle(fontSize: 8, color: Colors.blueGrey),
                    ),
                  ),
                const SizedBox(height: 4),
                if (isMine) _buildStatusChip(msg.status),
                if (!isMine && msg.status == 'forwarded')
                  _buildStatusChip(msg.status),
                if (!isMine && msg.status == 'broadcast')
                  _buildStatusChip(msg.status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'pending':
        color = Colors.orange;
        break;
      case 'sent':
        color = Colors.green;
        break;
      case 'failed':
        color = Colors.red;
        break;
      case 'forwarded':
        color = Colors.purple;
        break;
      case 'broadcast':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 8,
          color: color.withValues(alpha: 0.8),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInputArea(bool disabled) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedTargetName == null)
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0, left: 4.0),
              child: Text('Sending as Broadcast Message',
                  style: TextStyle(
                      fontSize: 10,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic)),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgController,
                  enabled: !disabled,
                  decoration: InputDecoration(
                    hintText: disabled
                        ? 'Connect to send messages'
                        : 'Type a message...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: disabled || !_isComposing
                    ? Colors.grey
                    : Colors.blue.shade700,
                child: IconButton(
                  onPressed: disabled || !_isComposing ? null : _sendMessage,
                  icon: const Icon(Icons.send, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


