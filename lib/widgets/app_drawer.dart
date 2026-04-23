import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/storage_service.dart';

import '../screens/dashboard_screen.dart';
import '../screens/select_emergency_screen.dart';
import '../screens/incident_history_screen.dart';
import '../screens/about_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/login_screen.dart';
import '../screens/emergency_screen.dart';
import '../screens/emergency_feed_screen.dart';
import '../services/app_settings.dart';

class AppDrawer extends StatefulWidget {
  final String currentRoute;
  const AppDrawer({Key? key, required this.currentRoute}) : super(key: key);

  @override
  AppDrawerState createState() => AppDrawerState();
}

class AppDrawerState extends State<AppDrawer> {
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    bool loggedIn = await StorageService.isLoggedIn();
    if (mounted) {
      setState(() {
        _isLoggedIn = loggedIn;
      });
    }
  }

  Widget _buildListTile(
      String title, IconData icon, String route, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    bool isSelected = widget.currentRoute == route;
    return ListTile(
      leading: Icon(icon, color: isSelected ? scheme.primary : null),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? scheme.primary : null,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
        valueListenable: AppSettings.banglaNotifier,
        builder: (context, isBangla, child) {
          final scheme = Theme.of(context).colorScheme;
          return Drawer(
            child: Column(
              children: [
                UserAccountsDrawerHeader(
                  decoration: BoxDecoration(color: scheme.primary),
                  accountName: Text(_isLoggedIn
                      ? AppSettings.translate(
                          eng: "Registered User", bn: "নিবন্ধিত ব্যবহারকারী")
                      : AppSettings.translate(
                          eng: "Guest User", bn: "অতিথি ব্যবহারকারী")),
                  accountEmail: Text(_isLoggedIn
                      ? "user@khulna.app"
                      : AppSettings.translate(
                          eng: "Log in to access more features",
                          bn: "আরও ফিচার পেতে লগ ইন করুন")),
                  currentAccountPicture: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 40, color: Colors.grey),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildListTile(
                          AppSettings.translate(
                              eng: 'Dashboard', bn: 'ড্যাশবোর্ড'),
                          Icons.dashboard,
                          '/dashboard', () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const DashboardScreen()));
                      }),
                      if (_isLoggedIn)
                        _buildListTile(
                            AppSettings.translate(
                                eng: 'Select Emergency',
                                bn: 'জরুরী নির্বাচন করুন'),
                            Icons.report_problem,
                            '/select_emergency', () {
                          Navigator.pop(context);
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const SelectEmergencyScreen()));
                        }),
                      _buildListTile(
                          AppSettings.translate(
                              eng: 'Emergency Feed', bn: 'জরুরী ফিড'),
                          Icons.feed,
                          '/emergency_feed', () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EmergencyFeedScreen()));
                      }),
                      _buildListTile(
                          AppSettings.translate(
                              eng: 'SOS Button', bn: 'এসওএস বাটন'),
                          Icons.sos,
                          '/sos', () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const EmergencyScreen()),
                        );
                      }),
                      _buildListTile(
                          AppSettings.translate(
                              eng: 'Incident History', bn: 'ঘটনার ইতিহাস'),
                          Icons.history,
                          '/history', () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const IncidentHistoryScreen()));
                      }),
                      _buildListTile(
                          AppSettings.translate(
                              eng: 'About', bn: 'আমাদের সম্পর্কে'),
                          Icons.info,
                          '/about', () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const AboutScreen()));
                      }),
                      _buildListTile(
                          AppSettings.translate(eng: 'Settings', bn: 'সেটিংস'),
                          Icons.settings,
                          '/settings', () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()));
                      }),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(_isLoggedIn ? Icons.logout : Icons.login),
                  title: Text(_isLoggedIn
                      ? AppSettings.translate(eng: 'Logout', bn: 'লগআউট')
                      : AppSettings.translate(
                          eng: 'Login / Signup', bn: 'লগইন / সাইনআপ')),
                  onTap: () async {
                    if (_isLoggedIn) {
                      try {
                        await FirebaseAuth.instance.signOut();
                      } catch (_) {}
                      await StorageService.setLoginState(false);
                      if (!mounted) return;
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DashboardScreen()));
                    } else {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()));
                    }
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        });
  }
}
