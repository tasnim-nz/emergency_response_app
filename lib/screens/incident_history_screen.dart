import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/storage_service.dart';

// ─── Brand Colors (shared with LoginScreen) ───────────────────────────────────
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

class IncidentHistoryScreen extends StatefulWidget {
  const IncidentHistoryScreen({Key? key}) : super(key: key);

  @override
  _IncidentHistoryScreenState createState() => _IncidentHistoryScreenState();
}

class _IncidentHistoryScreenState extends State<IncidentHistoryScreen> {
  List<Map<String, dynamic>> _incidents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadIncidents();
  }

  Future<void> _loadIncidents() async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid ?? 'current_mock_user';
    final incidents = await StorageService.getIncidentsForUser(uid);
    if (mounted) {
      setState(() {
        _incidents = incidents.reversed.toList();
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteIncident(String id) async {
    final int incidentId = int.tryParse(id) ?? -1;
    if (incidentId != -1) {
      await StorageService.deleteIncident(incidentId);
      _loadIncidents();
    }
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Incident?',
          style: TextStyle(
            color: _C.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: const Text(
          'This record will be permanently removed from your history.',
          style: TextStyle(color: _C.textSecondary, fontSize: 14),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                  color: _C.textTertiary, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteIncident(id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.rose600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  /// Returns an icon suited to the incident type
  IconData _iconForType(String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'medical':
        return Icons.medical_services_rounded;
      case 'police':
        return Icons.local_police_rounded;
      case 'flood':
        return Icons.water_rounded;
      default:
        return Icons.report_rounded;
    }
  }

  /// Returns a subtle tint for the avatar background
  Color _tintForType(String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'fire':
        return const Color(0xFFFFE4EA);
      case 'medical':
        return const Color(0xFFFFD6DE);
      case 'flood':
        return const Color(0xFFFFD6DE);
      default:
        return _C.rose100;
    }
  }

  String _formatDate(String? raw) {
    final date = DateTime.tryParse(raw ?? '');
    if (date == null) return 'Unknown time';
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year}  $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _C.bg,
      drawer: const AppDrawer(currentRoute: '/history'),
      body: Column(
        children: [
          // ── Gradient Header (mirrors LoginScreen) ──────────────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, statusBarHeight + 16, 24, 28),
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
            child: Row(
              children: [
                // Back button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1.2),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 16),
                // Title + subtitle
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Incident History',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your reported emergencies',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // History icon badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.history_rounded,
                      color: Colors.white, size: 24),
                ),
              ],
            ),
          ),

          // ── Body ────────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _C.rose500))
                : _incidents.isEmpty
                    ? _EmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                        itemCount: _incidents.length,
                        itemBuilder: (context, index) {
                          final item = _incidents[index];
                          return _IncidentCard(
                            item: item,
                            icon: _iconForType(item['type']),
                            tint: _tintForType(item['type']),
                            dateString: _formatDate(item['timestamp']),
                            onDelete: () =>
                                _confirmDelete(context, item['id'].toString()),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ─── Incident Card ─────────────────────────────────────────────────────────────
class _IncidentCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final IconData icon;
  final Color tint;
  final String dateString;
  final VoidCallback onDelete;

  const _IncidentCard({
    required this.item,
    required this.icon,
    required this.tint,
    required this.dateString,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.divider, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0DFF4D6D),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: _C.rose600, size: 24),
            ),
            const SizedBox(width: 14),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type badge + delete
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4EA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${item['type'] ?? 'Unknown'} Emergency',
                          style: const TextStyle(
                            color: _C.rose700,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0F3),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: _C.divider, width: 1),
                          ),
                          child: const Icon(Icons.delete_outline_rounded,
                              color: _C.rose500, size: 17),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Description
                  Text(
                    item['description'] ?? 'No description provided.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _C.textSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Divider
                  Divider(color: _C.divider, thickness: 1, height: 1),
                  const SizedBox(height: 10),

                  // Timestamp row
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 13, color: _C.textTertiary),
                      const SizedBox(width: 5),
                      Text(
                        dateString,
                        style: const TextStyle(
                          color: _C.textTertiary,
                          fontSize: 12,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty State ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: _C.rose100,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.history_rounded,
                  color: _C.rose400, size: 44),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Incidents Yet',
              style: TextStyle(
                color: _C.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your reported emergencies will\nappear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _C.textTertiary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
