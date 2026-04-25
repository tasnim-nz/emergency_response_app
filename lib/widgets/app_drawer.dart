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
    final loggedIn = await StorageService.isLoggedIn();
    if (mounted) setState(() => _isLoggedIn = loggedIn);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.banglaNotifier,
      builder: (context, isBangla, child) {
        return Drawer(
          backgroundColor: _C.bg,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: Column(
            children: [
              // ── Profile Header ─────────────────────────────────────────
              _DrawerHeader(isLoggedIn: _isLoggedIn),

              // ── Nav Items ──────────────────────────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  children: [
                    _NavSection(
                      label: AppSettings.translate(eng: 'Main', bn: 'প্রধান'),
                    ),
                    _NavTile(
                      title: AppSettings.translate(
                          eng: 'Dashboard', bn: 'ড্যাশবোর্ড'),
                      icon: Icons.dashboard_rounded,
                      route: '/dashboard',
                      currentRoute: widget.currentRoute,
                      onTap: () => _go(context, const DashboardScreen()),
                    ),
                    _NavTile(
                      title: AppSettings.translate(
                          eng: 'Emergency Feed', bn: 'জরুরী ফিড'),
                      icon: Icons.feed_rounded,
                      route: '/emergency_feed',
                      currentRoute: widget.currentRoute,
                      onTap: () => _go(context, const EmergencyFeedScreen()),
                    ),
                    _NavTile(
                      title: AppSettings.translate(
                          eng: 'SOS Button', bn: 'এসওএস বাটন'),
                      icon: Icons.sos_rounded,
                      route: '/sos',
                      currentRoute: widget.currentRoute,
                      isHighlight: true,
                      onTap: () => _go(context, const EmergencyScreen()),
                    ),
                    if (_isLoggedIn) ...[
                      const SizedBox(height: 8),
                      _NavSection(
                        label: AppSettings.translate(
                            eng: 'My Account', bn: 'আমার অ্যাকাউন্ট'),
                      ),
                      _NavTile(
                        title: AppSettings.translate(
                            eng: 'Select Emergency', bn: 'জরুরী নির্বাচন করুন'),
                        icon: Icons.report_problem_rounded,
                        route: '/select_emergency',
                        currentRoute: widget.currentRoute,
                        onTap: () =>
                            _go(context, const SelectEmergencyScreen()),
                      ),
                      _NavTile(
                        title: AppSettings.translate(
                            eng: 'Incident History', bn: 'ঘটনার ইতিহাস'),
                        icon: Icons.history_rounded,
                        route: '/history',
                        currentRoute: widget.currentRoute,
                        onTap: () =>
                            _go(context, const IncidentHistoryScreen()),
                      ),
                    ],
                    const SizedBox(height: 8),
                    _NavSection(
                      label:
                          AppSettings.translate(eng: 'General', bn: 'সাধারণ'),
                    ),
                    _NavTile(
                      title:
                          AppSettings.translate(eng: 'Settings', bn: 'সেটিংস'),
                      icon: Icons.settings_rounded,
                      route: '/settings',
                      currentRoute: widget.currentRoute,
                      onTap: () => _go(context, const SettingsScreen()),
                    ),
                    _NavTile(
                      title: AppSettings.translate(
                          eng: 'About', bn: 'আমাদের সম্পর্কে'),
                      icon: Icons.info_rounded,
                      route: '/about',
                      currentRoute: widget.currentRoute,
                      onTap: () => _go(context, const AboutScreen()),
                    ),
                  ],
                ),
              ),

              // ── Divider ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Divider(color: _C.divider, thickness: 1, height: 1),
              ),

              // ── Login / Logout ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                child: _LoginLogoutTile(
                  isLoggedIn: _isLoggedIn,
                  onTap: () async {
                    if (_isLoggedIn) {
                      try {
                        await FirebaseAuth.instance.signOut();
                      } catch (_) {}
                      await StorageService.setLoginState(false);
                      if (!mounted) return;
                      _go(context, const DashboardScreen());
                    } else {
                      _go(context, const LoginScreen());
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _go(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

// ─── Drawer Header ────────────────────────────────────────────────────────────
class _DrawerHeader extends StatelessWidget {
  final bool isLoggedIn;
  const _DrawerHeader({required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, statusBarHeight + 20, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(28),
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4), width: 1.5),
            ),
            child:
                const Icon(Icons.person_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 14),
          Text(
            isLoggedIn
                ? AppSettings.translate(
                    eng: 'Registered User', bn: 'নিবন্ধিত ব্যবহারকারী')
                : AppSettings.translate(
                    eng: 'Guest User', bn: 'অতিথি ব্যবহারকারী'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isLoggedIn
                ? 'user@khulna.app'
                : AppSettings.translate(
                    eng: 'Log in to access more features',
                    bn: 'আরও ফিচার পেতে লগ ইন করুন'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 14),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color:
                        isLoggedIn ? const Color(0xFF69FF85) : Colors.white60,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isLoggedIn
                      ? AppSettings.translate(eng: 'Online', bn: 'অনলাইন')
                      : AppSettings.translate(
                          eng: 'Guest mode', bn: 'অতিথি মোড'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nav Section Label ────────────────────────────────────────────────────────
class _NavSection extends StatelessWidget {
  final String label;
  const _NavSection({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: _C.textTertiary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

// ─── Nav Tile ─────────────────────────────────────────────────────────────────
class _NavTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final String route;
  final String currentRoute;
  final VoidCallback onTap;
  final bool isHighlight;

  const _NavTile({
    required this.title,
    required this.icon,
    required this.route,
    required this.currentRoute,
    required this.onTap,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final selected = currentRoute == route;

    // SOS tile gets special treatment
    if (isHighlight) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF4D6D), Color(0xFFC9184A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _C.rose500.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sos_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '999',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: selected ? _C.rose100 : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: selected ? Border.all(color: _C.divider, width: 1) : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected ? _C.rose500 : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected ? Colors.white : _C.textTertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? _C.textPrimary : _C.textSecondary,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _C.rose500,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Login / Logout Tile ──────────────────────────────────────────────────────
class _LoginLogoutTile extends StatelessWidget {
  final bool isLoggedIn;
  final VoidCallback onTap;

  const _LoginLogoutTile({required this.isLoggedIn, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: isLoggedIn ? const Color(0xFFFFF0F3) : _C.rose500,
            borderRadius: BorderRadius.circular(14),
            border: isLoggedIn ? Border.all(color: _C.divider, width: 1) : null,
            boxShadow: isLoggedIn
                ? null
                : [
                    BoxShadow(
                      color: _C.rose500.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isLoggedIn
                      ? _C.rose100
                      : Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isLoggedIn ? Icons.logout_rounded : Icons.login_rounded,
                  size: 18,
                  color: isLoggedIn ? _C.rose600 : Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isLoggedIn
                    ? AppSettings.translate(eng: 'Logout', bn: 'লগআউট')
                    : AppSettings.translate(
                        eng: 'Login / Sign up', bn: 'লগইন / সাইনআপ'),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: isLoggedIn ? _C.rose600 : Colors.white,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isLoggedIn
                    ? _C.rose400
                    : Colors.white.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
