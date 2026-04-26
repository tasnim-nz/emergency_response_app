import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'fire_stations_map_screen.dart';
import 'first_aid_guide_screen.dart';
import 'medical_facilities_map_screen.dart';
import 'police_stations_map_screen.dart';
import 'ambulance_services_map_screen.dart';
import 'schools_map_screen.dart';
import 'open_fields_map_screen.dart';
import '../features/wsn/ui/wsn_nodes_screen.dart';
import '../widgets/app_drawer.dart';
import '../services/app_settings.dart';

import '../theme/brand_theme.dart';

// ─────────────────────────────────────────────
// DASHBOARD SCREEN
// ─────────────────────────────────────────────
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.banglaNotifier,
      builder: (context, isBangla, child) {
        return Scaffold(
          backgroundColor: c.bg,
          drawer: const AppDrawer(currentRoute: '/dashboard'),
          body: SafeArea(
            top: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _HeaderSection(isBangla: isBangla),
                ),
                SliverPadding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Text(
                        AppSettings.translate(
                          eng: 'Emergency Services',
                          bn: 'জরুরী সেবাসমূহ',
                        ),
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _EmergencyGrid(isBangla: isBangla),
                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// HEADER SECTION
// ─────────────────────────────────────────────
class _HeaderSection extends StatelessWidget {
  final bool isBangla;
  const _HeaderSection({required this.isBangla});

  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, statusBarHeight + 24, 24, 44),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: c.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(
            color: c.rose500.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: hamburger | title | notification
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Builder(
                builder: (context) => GestureDetector(
                  onTap: () => Scaffold.of(context).openDrawer(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.menu_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              Text(
                AppSettings.translate(
                  eng: 'Khulna Emergency',
                  bn: 'খুলনা জরুরী সেবা',
                ),
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Location row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: Colors.white, size: 14),
              ),
              const SizedBox(width: 6),
              Text(
                AppSettings.translate(
                  eng: 'Khulna, Bangladesh',
                  bn: 'খুলনা, বাংলাদেশ',
                ),
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            AppSettings.translate(
              eng: 'Emergency\nServices',
              bn: 'জরুরী\nসেবাসমূহ',
            ),
            style: GoogleFonts.inter(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.15,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            AppSettings.translate(
              eng: 'Quick access to life-saving services',
              bn: 'জীবন রক্ষাকারী সেবাসমূহে দ্রুত অ্যাক্সেস',
            ),
            style: GoogleFonts.inter(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 20),

          // Quick stats bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25), width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('999',
                    AppSettings.translate(eng: 'Emergency', bn: 'জরুরী')),
                Container(width: 1, height: 28, color: Colors.white30),
                _buildStatItem(
                    '8', AppSettings.translate(eng: 'Services', bn: 'সেবা')),
                Container(width: 1, height: 28, color: Colors.white30),
                _buildStatItem('24/7',
                    AppSettings.translate(eng: 'Available', bn: 'উপলব্ধ')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// CATEGORY MODEL
// ─────────────────────────────────────────────
class _EmergencyCategory {
  final String title;
  final IconData icon;
  final List<Color> gradientColors;
  final Color iconColor;
  final bool isDarkText;
  final VoidCallback onTap;

  const _EmergencyCategory({
    required this.title,
    required this.icon,
    required this.gradientColors,
    required this.iconColor,
    required this.isDarkText,
    required this.onTap,
  });
}

// ─────────────────────────────────────────────
// EMERGENCY GRID
// ─────────────────────────────────────────────
class _EmergencyGrid extends StatelessWidget {
  final bool isBangla;
  const _EmergencyGrid({required this.isBangla});

  @override
  Widget build(BuildContext context) {
    final List<_EmergencyCategory> categories = [
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'Hospital', bn: 'হাসপাতাল'),
        icon: Icons.local_hospital_rounded,
        gradientColors: [const Color(0xFFFDE7D2), const Color(0xFFFFCC99)],
        iconColor: const Color(0xFFE65100),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MedicalFacilitiesMapScreen()),
        ),
      ),
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'Fire', bn: 'ফায়ার'),
        icon: Icons.local_fire_department_rounded,
        gradientColors: [const Color(0xFFFFF4D2), const Color(0xFFFFD54F)],
        iconColor: const Color(0xFFFF8F00),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FireStationsMapScreen()),
        ),
      ),
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'Police', bn: 'পুলিশ'),
        icon: Icons.shield_rounded,
        gradientColors: [const Color(0xFF1A3A5F), const Color(0xFF3E7BBA)],
        iconColor: const Color(0xFF90CAF9),
        isDarkText: false,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PoliceStationsMapScreen()),
        ),
      ),
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'Ambulance', bn: 'অ্যাম্বুলেন্স'),
        icon: Icons.airport_shuttle_rounded,
        gradientColors: [const Color(0xFFD2FDEE), const Color(0xFF80CBC4)],
        iconColor: const Color(0xFF00695C),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AmbulanceServicesMapScreen()),
        ),
      ),
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'School', bn: 'স্কুল'),
        icon: Icons.school_rounded,
        gradientColors: [const Color(0xFFF3E9D2), const Color(0xFFE6C27A)],
        iconColor: const Color(0xFF795548),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SchoolsMapScreen()),
        ),
      ),
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'Open Field', bn: 'মাঠ'),
        icon: Icons.park_rounded,
        gradientColors: [const Color(0xFFD2F5FD), const Color(0xFF81D4FA)],
        iconColor: const Color(0xFF0288D1),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const OpenFieldsMapScreen()),
        ),
      ),
      // ── First Aid — pink gradient to match the guide screen ──
      _EmergencyCategory(
        title: AppSettings.translate(eng: 'First Aid', bn: 'প্রাথমিক চিকিৎসা'),
        icon: Icons.medical_services_rounded,
        gradientColors: [const Color(0xFFFF4D6D), const Color(0xFFC9184A)],
        iconColor: Colors.white,
        isDarkText: false,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FirstAidGuideScreen()),
        ),
      ),
      _EmergencyCategory(
        title: 'WSN',
        icon: Icons.bluetooth_searching_rounded,
        gradientColors: [const Color(0xFFEDE7F6), const Color(0xFFB39DDB)],
        iconColor: const Color(0xFF4527A0),
        isDarkText: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const WsnNodesScreen()),
        ),
      ),
    ];

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.88,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        return Hero(
          tag: 'card_${categories[index].title}',
          child: _EmergencyCard(
            category: categories[index],
            index: index,
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// EMERGENCY CARD
// ─────────────────────────────────────────────
class _EmergencyCard extends StatefulWidget {
  final _EmergencyCategory category;
  final int index;

  const _EmergencyCard({
    required this.category,
    required this.index,
  });

  @override
  State<_EmergencyCard> createState() => _EmergencyCardState();
}

class _EmergencyCardState extends State<_EmergencyCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          (widget.index * 0.08).clamp(0.0, 0.8),
          1.0,
          curve: Curves.easeOut,
        ),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(
          (widget.index * 0.08).clamp(0.0, 0.8),
          1.0,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) => setState(() => _scale = 0.95);
  void _onTapUp(TapUpDetails _) => setState(() => _scale = 1.0);
  void _onTapCancel() => setState(() => _scale = 1.0);

  bool get _isFirstAid =>
      widget.category.gradientColors.first == const Color(0xFFFF4D6D);

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: GestureDetector(
          onTapDown: _onTapDown,
          onTapUp: _onTapUp,
          onTapCancel: _onTapCancel,
          child: AnimatedScale(
            scale: _scale,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeInOut,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.category.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: _isFirstAid
                        ? const Color(0xFFFF4D6D).withValues(alpha: 0.35)
                        : Colors.black.withValues(alpha: 0.06),
                    blurRadius: _isFirstAid ? 20 : 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  splashColor: Colors.white.withValues(alpha: 0.2),
                  highlightColor: Colors.transparent,
                  onTap: widget.category.onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Icon container
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: _isFirstAid
                                ? Colors.white.withValues(alpha: 0.22)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: _isFirstAid
                                ? Border.all(
                                    color: Colors.white.withValues(alpha: 0.4),
                                    width: 1.5)
                                : null,
                            boxShadow: _isFirstAid
                                ? null
                                : [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                          ),
                          child: Icon(
                            widget.category.icon,
                            color: widget.category.iconColor,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.category.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: widget.category.isDarkText
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            height: 1.2,
                          ),
                        ),
                        // Small "tap" hint for First Aid card
                        if (_isFirstAid) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Guide & AI Chat',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
