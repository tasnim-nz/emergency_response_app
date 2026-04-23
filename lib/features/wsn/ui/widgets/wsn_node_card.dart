import 'package:flutter/material.dart';

import '../../models/wsn_device.dart';

/// One row/card for a discovered WSN neighbor (reuse anywhere, e.g. relay screen later).
class WsnNodeCard extends StatelessWidget {
  const WsnNodeCard({
    super.key,
    required this.device,
    this.onTap,
    this.selected = false,
  });

  final WsnDevice device;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rssi = device.rssi;

    // Simple signal bar: map RSSI roughly from -100..-40 dBm to 0..4 bars.
    final bars = _rssiBars(rssi);

    return Card(
      elevation: selected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : theme.dividerColor.withValues(alpha: 0.25),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: device.isSimulated
                        ? Colors.orange.shade100
                        : theme.colorScheme.primaryContainer,
                    child: Icon(
                      device.isSimulated ? Icons.science : Icons.sensors,
                      color: device.isSimulated
                          ? Colors.orange.shade800
                          : theme.colorScheme.onPrimaryContainer,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device.displayName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: ${device.id}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.black54,
                            fontFamily: 'monospace',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _connectionChip(theme),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    rssi != null ? 'RSSI $rssi dBm' : 'RSSI â€”',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(width: 12),
                  ...List.generate(4, (i) {
                    final active = i < bars;
                    return Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Container(
                        width: 6,
                        height: 8.0 + i * 4,
                        decoration: BoxDecoration(
                          color: active
                              ? theme.colorScheme.primary
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  if (device.isSimulated)
                    Text(
                      'Simulated',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.orange.shade800,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _connectionChip(ThemeData theme) {
    final connected =
        device.connectionState == WsnConnectionState.connected;
    return Chip(
      avatar: Icon(
        connected ? Icons.link : Icons.link_off,
        size: 18,
        color: connected ? Colors.green.shade700 : Colors.grey.shade600,
      ),
      label: Text(
        device.connectionLabel,
        style: theme.textTheme.labelSmall,
      ),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  /// Returns 0â€“4 "bars" for display only.
  static int _rssiBars(int? rssi) {
    if (rssi == null) return 0;
    if (rssi >= -55) return 4;
    if (rssi >= -65) return 3;
    if (rssi >= -75) return 2;
    if (rssi >= -85) return 1;
    return 0;
  }
}

