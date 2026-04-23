import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({Key? key}) : super(key: key);

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.redAccent)),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 16)),
          const Divider(height: 30),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
        backgroundColor: Colors.redAccent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      drawer: const AppDrawer(currentRoute: '/about'),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSection('How to Use the App',
              'Use the Dashboard to find the nearest emergency services like Hospitals, Police Stations, and Fire Stations quickly. Select a category and view service locations nearby.'),
          _buildSection('Emergency Features',
              'Logged-in users can report specific emergencies via the Select Emergency menu. These incidents are securely saved to your history for reference.'),
          _buildSection('SOS Usage',
              'The SOS button in the sidebar will immediately fetch your GPS location and generate an SMS to pre-defined emergency contacts. This function does not require internet, only cellular service.'),
          _buildSection('Safety Tips',
              '• Always be aware of your surroundings.\n• Keep your phone charged.\n• Store important numbers in your contacts.\n• In extreme emergencies, trigger the SOS button immediately.'),
        ],
      ),
    );
  }
}
