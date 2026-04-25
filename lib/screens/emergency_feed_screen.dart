import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../services/emergency_service.dart';
import 'incident_map_screen.dart';

// ─── Brand Colors ─────────────────────────────────────────────────────────────
class _C {
  static const bg = Color(0xFFFFF0F3);
  static const surface = Color(0xFFFFFFFF);
  static const rose50 = Color(0xFFFFF0F3);
  static const rose100 = Color(0xFFFFD6DE);
  static const rose400 = Color(0xFFFF6B8A);
  static const rose500 = Color(0xFFFF4D6D);
  static const rose600 = Color(0xFFE8294F);
  static const rose700 = Color(0xFFC9184A);
  static const divider = Color(0xFFFFE4EA);
  static const textPrimary = Color(0xFF1A0A0E);
  static const textSecondary = Color(0xFF7A5562);
  static const textTertiary = Color(0xFFB08090);
}
// ─────────────────────────────────────────────────────────────────────────────

class EmergencyFeedScreen extends StatefulWidget {
  const EmergencyFeedScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyFeedScreen> createState() => _EmergencyFeedScreenState();
}

class _EmergencyFeedScreenState extends State<EmergencyFeedScreen> {
  String _filterType = 'All';
  final List<String> _typeFilters = [
    'All',
    'Fire',
    'Accident',
    'Medical',
    'Crime',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverToBoxAdapter(child: _FeedHeader()),

          // ── Filter chips ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _FilterBar(
              filters: _typeFilters,
              selected: _filterType,
              onSelected: (f) => setState(() => _filterType = f),
            ),
          ),

          // ── Feed ────────────────────────────────────────────────────────
          SliverToBoxAdapter(child: _buildFeed()),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    final stream = _filterType == 'All'
        ? EmergencyService.getEmergenciesFeed()
        : EmergencyService.getEmergenciesByType(_filterType);

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _LoadingState();
        }
        if (snapshot.hasError) {
          return _ErrorState(
            error: snapshot.error.toString(),
            onRetry: () => setState(() {}),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _EmptyState(filterType: _filterType);
        }

        final docs = snapshot.data!.docs;
        return RefreshIndicator(
          color: _C.rose500,
          onRefresh: () async => setState(() {}),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return _EmergencyCard(docId: doc.id, data: data);
            },
          ),
        );
      },
    );
  }
}

// ─── Feed Header ──────────────────────────────────────────────────────────────
class _FeedHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, statusBarHeight + 20, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x40FF4D6D),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3), width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF69FF85),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text('Live',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                ),
                child: const Icon(Icons.feed_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emergency Feed',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Real-time incident reports',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Filter Bar ───────────────────────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterBar({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final f = filters[i];
          final isSelected = f == selected;
          return GestureDetector(
            onTap: () => onSelected(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? _C.rose500 : _C.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? _C.rose500 : _C.divider,
                  width: 1.5,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: _C.rose500.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (f != 'All') ...[
                    Icon(
                      _typeIcon(f),
                      size: 14,
                      color: isSelected ? Colors.white : _C.textTertiary,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    f,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : _C.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'accident':
        return Icons.directions_car_rounded;
      case 'medical':
        return Icons.local_hospital_rounded;
      case 'crime':
        return Icons.shield_rounded;
      default:
        return Icons.warning_rounded;
    }
  }
}

// ─── Emergency Card ───────────────────────────────────────────────────────────
class _EmergencyCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _EmergencyCard({required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    final type = data['type'] ?? 'Unknown';
    final description = data['description'] ?? 'No description';
    final userEmail = data['userEmail'] ?? 'Anonymous';
    final latitude = (data['lat'] ?? 0.0) as num;
    final longitude = (data['lng'] ?? 0.0) as num;
    final status = data['status'] ?? 'active';
    final imageUrl = data['imageUrl'] as String?;

    DateTime? timestamp;
    if (data['timestamp'] != null) {
      timestamp = (data['timestamp'] as Timestamp).toDate();
    }
    final timeAgo = timestamp != null ? _getTimeAgo(timestamp) : 'Time unknown';

    final typeColor = _typeColor(type);
    final typeBg = _typeBgColor(type);
    final typeIcon = _typeIcon(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.divider, width: 1),
        boxShadow: [
          BoxShadow(
            color: _C.rose400.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card Header ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: typeBg,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: typeColor.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type,
                        style: TextStyle(
                          color: typeColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 11, color: _C.textTertiary),
                          const SizedBox(width: 3),
                          Text(timeAgo,
                              style: TextStyle(
                                  fontSize: 11, color: _C.textTertiary)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: status == 'active'
                        ? const Color(0xFFFFF3E0)
                        : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: status == 'active'
                          ? const Color(0xFFFF8F00)
                          : const Color(0xFF388E3C),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: status == 'active'
                          ? const Color(0xFFE65100)
                          : const Color(0xFF2E7D32),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Description ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _C.textTertiary,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: _C.textPrimary,
                    height: 1.45,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // ── Image ──────────────────────────────────────────────────────
          if (imageUrl != null && imageUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: _C.rose50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image_rounded,
                            color: _C.textTertiary, size: 18),
                        const SizedBox(width: 6),
                        Text('Could not load image',
                            style: TextStyle(
                                color: _C.textTertiary, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],

          // ── Meta row ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Icon(Icons.location_on_rounded,
                    size: 14, color: _C.textTertiary),
                const SizedBox(width: 4),
                Text(
                  '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}',
                  style: TextStyle(fontSize: 12, color: _C.textTertiary),
                ),
                const Spacer(),
                Icon(Icons.person_rounded, size: 14, color: _C.textTertiary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    userEmail,
                    style: TextStyle(fontSize: 12, color: _C.textTertiary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // ── Action Buttons ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'View Map',
                    icon: Icons.map_rounded,
                    isPrimary: false,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => IncidentMapScreen(
                            latitude: latitude.toDouble(),
                            longitude: longitude.toDouble(),
                            title: '$type Location',
                            incidentType: type,
                            incidentDescription: description,
                            incidentId: docId,
                            timestamp: timeAgo,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    label: 'Share',
                    icon: Icons.share_rounded,
                    isPrimary: true,
                    onTap: () {
                      final googleMapsUrl = 'https://www.google.com/maps?q=$latitude,$longitude';
                      final shareText = 
                        '🚨 EMERGENCY ALERT 🚨\n\n'
                        'Type: $type\n'
                        'Description: $description\n\n'
                        'Location: $googleMapsUrl\n'
                        'Incident ID: $docId';
                      
                      Share.share(shareText, subject: 'Emergency Alert: $type');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _typeColor(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return const Color(0xFFD32F2F);
      case 'accident':
        return const Color(0xFFE65100);
      case 'medical':
        return const Color(0xFF1565C0);
      case 'crime':
        return const Color(0xFF6A1B9A);
      default:
        return _C.textSecondary;
    }
  }

  Color _typeBgColor(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return const Color(0xFFFFF5F5);
      case 'accident':
        return const Color(0xFFFFF3E0);
      case 'medical':
        return const Color(0xFFE3F2FD);
      case 'crime':
        return const Color(0xFFF3E5F5);
      default:
        return _C.rose50;
    }
  }

  IconData _typeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'accident':
        return Icons.directions_car_rounded;
      case 'medical':
        return Icons.local_hospital_rounded;
      case 'crime':
        return Icons.shield_rounded;
      default:
        return Icons.warning_rounded;
    }
  }

  String _getTimeAgo(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d, yyyy').format(timestamp);
  }
}

// ─── Action Button ────────────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: isPrimary ? _C.rose500 : _C.rose50,
          borderRadius: BorderRadius.circular(12),
          border: isPrimary ? null : Border.all(color: _C.divider, width: 1.5),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: _C.rose500.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isPrimary ? Colors.white : _C.rose500),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isPrimary ? Colors.white : _C.rose500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── States ───────────────────────────────────────────────────────────────────
class _LoadingState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 300,
      child: Center(
        child: CircularProgressIndicator(color: _C.rose500),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _C.rose100,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.wifi_off_rounded,
                    color: _C.rose500, size: 30),
              ),
              const SizedBox(height: 16),
              const Text('Could not load feed',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: _C.textPrimary)),
              const SizedBox(height: 6),
              Text(error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: _C.textTertiary)),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: onRetry,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
                  decoration: BoxDecoration(
                    color: _C.rose500,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('Retry',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String filterType;
  const _EmptyState({required this.filterType});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _C.rose100,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: _C.rose500, size: 36),
            ),
            const SizedBox(height: 18),
            Text(
              filterType == 'All'
                  ? 'No emergencies reported'
                  : 'No $filterType emergencies',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: _C.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Stay safe — all clear right now',
              style: TextStyle(fontSize: 13, color: _C.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
