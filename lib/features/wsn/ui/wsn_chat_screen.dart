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
  final ScrollController _scrollController = ScrollController();

  String? _selectedTargetId;
  bool _isComposing = false;
  bool _showDebug = false;

  @override
  void initState() {
    super.initState();
    _nearby.connectedNodes.addListener(_rebuild);
    _nearby.knownNodes.addListener(_rebuild);
    _nearby.sentMessages.addListener(_rebuildAndScroll);
    _nearby.receivedMessages.addListener(_rebuildAndScroll);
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
    _nearby.sentMessages.removeListener(_rebuildAndScroll);
    _nearby.receivedMessages.removeListener(_rebuildAndScroll);
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _rebuildAndScroll() {
    if (!mounted) return;
    setState(() {});
    // Auto-scroll to bottom when new message arrives
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    _nearby.sendMessage(text, targetId: _selectedTargetId);
    _msgController.clear();
  }

  /// Merge sent + received, deduplicate by messageId, sort oldest-first.
  List<WsnMessage> get _allMessages {
    final Map<String, WsnMessage> seen = {};

    // Sent messages first so isMine=true wins over any relay echo
    for (final m in _nearby.sentMessages.value) {
      seen[m.messageId] = m;
    }
    // Received messages — only add if not already present as sent
    for (final m in _nearby.receivedMessages.value) {
      seen.putIfAbsent(m.messageId, () => m);
    }

    final list = seen.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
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
                    controller: _scrollController,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, i) =>
                        _buildMessageBubble(messages[i]),
                  ),
          ),
          _buildInputArea(connectedNodes.isEmpty),
        ],
      ),
    );
  }

  Widget _buildDebugPanel() {
    return Column(
      children: [
        GestureDetector(
          onTap: () => setState(() => _showDebug = !_showDebug),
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
                    size: 16, color: Colors.black54),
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
                    'Discovered: ${_nearby.discoveredNodes.value.length}  '
                    'Connected: ${_nearby.connectedNodes.value.length}  '
                    'Known: ${_nearby.knownNodes.value.length}',
                    style: const TextStyle(fontSize: 10)),
                Text(
                    'Selected Target: ${_selectedTargetId != null ? (_nearby.knownNodes.value[_selectedTargetId] ?? _selectedTargetId) : "Broadcast"}',
                    style: const TextStyle(fontSize: 10)),
                Text(
                    'Sent: ${_nearby.sentMessages.value.length}  '
                    'Received: ${_nearby.receivedMessages.value.length}',
                    style: const TextStyle(fontSize: 10)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildNodeSelector(
      List<NodeDevice> connectedNodes, Map<String, String> knownNodes) {
    final connectedEndpointIds =
        connectedNodes.map((n) => n.endpointId).toSet();

    // Exclude our own node
    final filteredKnown =
        knownNodes.entries.where((e) => e.key != _nearby.localNodeId).toList();

    final knownItems = filteredKnown.map((e) {
      final nodeId = e.key;
      final name = e.value;
      final isConnected = connectedEndpointIds.contains(nodeId);
      return DropdownMenuItem<String?>(
        value: nodeId,
        child:
            Text('$name${isConnected ? ' (Connected)' : ' (Distant/Offline)'}'),
      );
    }).toList()
      ..sort((a, b) {
        final aStr = (a.child as Text).data!;
        final bStr = (b.child as Text).data!;
        if (aStr.contains('(Connected)') && !bStr.contains('(Connected)')) {
          return -1;
        }
        if (!aStr.contains('(Connected)') && bStr.contains('(Connected)')) {
          return 1;
        }
        return aStr.compareTo(bStr);
      });

    // Reset to broadcast if selected target disappeared
    if (_selectedTargetId != null &&
        !knownNodes.containsKey(_selectedTargetId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedTargetId = null);
      });
    }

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
              value: _selectedTargetId,
              hint: const Text('Select Node'),
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All Known Nodes (Broadcast)'),
                ),
                ...knownItems,
              ],
              onChanged: (val) => setState(() => _selectedTargetId = val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(WsnMessage msg) {
    final isMine = msg.isMine;
    final align = isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final mainAxisAlign =
        isMine ? MainAxisAlignment.end : MainAxisAlignment.start;
    final bgColor = isMine ? Colors.green.shade100 : Colors.blue.shade100;

    final knownNodes = _nearby.knownNodes.value;
    final targetDisplayName = msg.targetId != null
        ? (knownNodes[msg.targetId] ?? msg.targetId!)
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: align,
        children: [
          // Sender / timestamp row
          Row(
            mainAxisAlignment: mainAxisAlign,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMine)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(Icons.chat_bubble_outline,
                      size: 12, color: Colors.grey.shade500),
                ),
              Text(
                isMine ? 'Me' : msg.senderName,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(width: 4),
              Text(
                '${msg.timestamp.hour.toString().padLeft(2, '0')}:'
                '${msg.timestamp.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 10, color: Colors.black38),
              ),
            ],
          ),
          const SizedBox(height: 2),
          // Bubble
          Row(
            mainAxisAlignment: mainAxisAlign,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(16).copyWith(
                      bottomLeft:
                          isMine ? const Radius.circular(16) : Radius.zero,
                      bottomRight:
                          isMine ? Radius.zero : const Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: align,
                    children: [
                      if (targetDisplayName != null) ...[
                        Text(
                          'To: $targetDisplayName',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      // Message text
                      Text(msg.data,
                          style: const TextStyle(color: Colors.black87)),
                      // Relay path (received multi-hop)
                      if (!isMine && msg.visitedNodes.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Path: ${msg.visitedNodes.map((id) => knownNodes[id] ?? id).join(' → ')}',
                            style: const TextStyle(
                                fontSize: 8, color: Colors.blueGrey),
                          ),
                        ),
                      const SizedBox(height: 4),
                      // Status chip — shown for own messages and all received/broadcast
                      _buildStatusChip(msg.status),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    // FIX: 'received' case was missing → showed grey instead of teal
    final Color color;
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
      case 'received':
        color = Colors.teal; // ← was missing before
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
          if (_selectedTargetId == null)
            const Padding(
              padding: EdgeInsets.only(bottom: 8, left: 4),
              child: Text(
                'Sending as Broadcast Message',
                style: TextStyle(
                    fontSize: 10,
                    color: Colors.black54,
                    fontStyle: FontStyle.italic),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgController,
                  enabled: !disabled,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) =>
                      disabled || !_isComposing ? null : _sendMessage(),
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
