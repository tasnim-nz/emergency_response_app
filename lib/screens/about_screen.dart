import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';

import '../theme/brand_theme.dart';

// ─── Theme Awareness ─────────────────────────────────────────────────────────

class AboutScreen extends StatelessWidget {
  const AboutScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: c.bg,
      drawer: const AppDrawer(currentRoute: '/about'),
      body: Column(
        children: [
          // ── Gradient Header ──────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, statusBarHeight + 16, 24, 28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: c.primaryGradient,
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
                        width: 1.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Title + subtitle
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'About',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'App guide & safety info',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // Icon badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),

          // ── Content ──────────────────────────────────────────────────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: const [
                _SectionCard(
                  icon: Icons.dashboard_rounded,
                  title: 'How to Use the App',
                  content:
                      'Use the Dashboard to find the nearest emergency services like Hospitals, Police Stations, and Fire Stations quickly. Select a category and view service locations nearby.',
                ),
                SizedBox(height: 12),
                _SectionCard(
                  icon: Icons.warning_amber_rounded,
                  title: 'Emergency Features',
                  content:
                      'Logged-in users can report specific emergencies via the Select Emergency menu. These incidents are securely saved to your history for reference.',
                ),
                SizedBox(height: 12),
                _SectionCard(
                  icon: Icons.sos_rounded,
                  title: 'SOS Usage',
                  content:
                      'The SOS button in the sidebar will immediately fetch your GPS location and generate an SMS to pre-defined emergency contacts. This function does not require internet, only cellular service.',
                ),
                SizedBox(height: 12),
                _SafetyTipsCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section Card ──────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.divider, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0DFF4D6D),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE4EA),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: c.rose600, size: 22),
            ),
            const SizedBox(width: 14),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    content,
                    style: TextStyle(
                      color: c.textSecondary,
                      fontSize: 13.5,
                      height: 1.55,
                    ),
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

// ─── Safety Tips Card ─────────────────────────────────────────────────────────
class _SafetyTipsCard extends StatelessWidget {
  const _SafetyTipsCard();

  static const _tips = [
    'Always be aware of your surroundings.',
    'Keep your phone charged at all times.',
    'Store important numbers in your contacts.',
    'In extreme emergencies, trigger the SOS button immediately.',
  ];

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.divider, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0DFF4D6D),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4EA),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.health_and_safety_rounded,
                    color: c.rose600,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Safety Tips',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: c.divider, thickness: 1, height: 1),
            const SizedBox(height: 14),
            // Tip rows
            ..._tips.asMap().entries.map((e) {
              final isLast = e.key == _tips.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      margin: const EdgeInsets.only(top: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4EA),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${e.key + 1}',
                          style: TextStyle(
                            color: c.rose600,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        e.value,
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
