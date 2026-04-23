import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/storage_service.dart';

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
    debugPrint('Fetching incidents for user: $uid');
    final incidents = await StorageService.getIncidentsForUser(uid);
    debugPrint('Fetched incidents: ${incidents.length}');
    if (mounted) {
      setState(() {
        _incidents = incidents.reversed.toList(); // Newest first
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteIncident(String id) async {
    final int incidentId = int.tryParse(id) ?? -1; // Convert to int
    if (incidentId != -1) {
      await StorageService.deleteIncident(incidentId);
      _loadIncidents();
    } else {
      debugPrint('Invalid incident ID: $id');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Incident History'),
        backgroundColor: Colors.redAccent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      drawer: const AppDrawer(currentRoute: '/history'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _incidents.isEmpty
              ? const Center(child: Text('No incidents reported yet.'))
              : ListView.builder(
                  itemCount: _incidents.length,
                  itemBuilder: (context, index) {
                    final item = _incidents[index];
                    final date = DateTime.tryParse(item['timestamp'] ?? '');
                    final dateString = date != null
                        ? '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}'
                        : 'Unknown time';

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.redAccent,
                          child: Icon(Icons.report, color: Colors.white),
                        ),
                        title: Text('${item['type']} Emergency'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(item['description'] ?? '',
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(dateString,
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteIncident(item['id']),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
