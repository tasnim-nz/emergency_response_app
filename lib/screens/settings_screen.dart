import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import '../services/app_settings.dart';

// ─── Brand Colors ─────────────────────────────────────────────────────────────
class _C {
  static const bg = Color(0xFFFFF0F3);
  static const surface = Color(0xFFFFFFFF);
  static const rose50 = Color(0xFFFFF0F3);
  static const rose100 = Color(0xFFFFD6DE);
  static const rose200 = Color(0xFFFFADBD);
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

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: AppSettings.banglaNotifier,
          builder: (context, isBangla, _) {
            return Scaffold(
              backgroundColor: _C.bg,
              drawer: const AppDrawer(currentRoute: '/settings'),
              body: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── Header ────────────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: _SettingsHeader(isBangla: isBangla),
                  ),

                  // ── Body ─────────────────────────────────────────────────
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Appearance Section ────────────────────────────
                        _SectionLabel(
                          label: AppSettings.translate(
                              eng: 'Appearance', bn: 'চেহারা'),
                          icon: Icons.palette_rounded,
                        ),
                        const SizedBox(height: 10),

                        // Theme mode radio group
                        _SettingsCard(
                          children: [
                            _RadioTile<ThemeMode>(
                              title: AppSettings.translate(
                                  eng: 'System Default', bn: 'সিস্টেম ডিফল্ট'),
                              subtitle: AppSettings.translate(
                                  eng: 'Follow device settings',
                                  bn: 'ডিভাইস সেটিং অনুসরণ করুন'),
                              icon: Icons.phone_android_rounded,
                              value: ThemeMode.system,
                              groupValue: themeMode,
                              onChanged: (mode) async {
                                if (mode != null) {
                                  await AppSettings.setThemeMode(mode);
                                }
                              },
                            ),
                            _Divider(),
                            _RadioTile<ThemeMode>(
                              title: AppSettings.translate(
                                  eng: 'Light Mode', bn: 'লাইট মোড'),
                              subtitle: AppSettings.translate(
                                  eng: 'Always use light theme',
                                  bn: 'সবসময় লাইট থিম ব্যবহার করুন'),
                              icon: Icons.wb_sunny_rounded,
                              value: ThemeMode.light,
                              groupValue: themeMode,
                              onChanged: (mode) async {
                                if (mode != null) {
                                  await AppSettings.setThemeMode(mode);
                                }
                              },
                            ),
                            _Divider(),
                            _RadioTile<ThemeMode>(
                              title: AppSettings.translate(
                                  eng: 'Dark Mode', bn: 'ডার্ক মোড'),
                              subtitle: AppSettings.translate(
                                  eng: 'Always use dark theme',
                                  bn: 'সবসময় ডার্ক থিম ব্যবহার করুন'),
                              icon: Icons.nights_stay_rounded,
                              value: ThemeMode.dark,
                              groupValue: themeMode,
                              onChanged: (mode) async {
                                if (mode != null) {
                                  await AppSettings.setThemeMode(mode);
                                }
                              },
                            ),
                          ],
                        ),

                        // Current theme indicator
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 13, color: _C.textTertiary),
                              const SizedBox(width: 5),
                              Text(
                                '${AppSettings.translate(eng: 'Active theme', bn: 'সক্রিয় থিম')}: ${switch (themeMode) {
                                  ThemeMode.system => AppSettings.translate(
                                      eng: 'System', bn: 'সিস্টেম'),
                                  ThemeMode.dark => AppSettings.translate(
                                      eng: 'Dark', bn: 'ডার্ক'),
                                  ThemeMode.light => AppSettings.translate(
                                      eng: 'Light', bn: 'লাইট'),
                                }}',
                                style: TextStyle(
                                    fontSize: 12, color: _C.textTertiary),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ── Language Section ──────────────────────────────
                        _SectionLabel(
                          label: AppSettings.translate(
                              eng: 'Language', bn: 'ভাষা'),
                          icon: Icons.language_rounded,
                        ),
                        const SizedBox(height: 10),

                        _SettingsCard(
                          children: [
                            _SwitchTile(
                              title: AppSettings.translate(
                                  eng: 'বাংলা (Bangla)', bn: 'বাংলা'),
                              subtitle: AppSettings.translate(
                                  eng: 'Switch app language to Bangla',
                                  bn: 'অ্যাপের ভাষা বাংলায় পরিবর্তন করুন'),
                              icon: Icons.translate_rounded,
                              value: isBangla,
                              onChanged: (val) async {
                                await AppSettings.setBangla(val);
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ── About Section ─────────────────────────────────
                        _SectionLabel(
                          label: AppSettings.translate(
                              eng: 'About', bn: 'সম্পর্কে'),
                          icon: Icons.info_rounded,
                        ),
                        const SizedBox(height: 10),

                        _SettingsCard(
                          children: [
                            _InfoTile(
                              title: AppSettings.translate(
                                  eng: 'App Version', bn: 'অ্যাপ সংস্করণ'),
                              value: '1.0.0',
                              icon: Icons.rocket_launch_rounded,
                            ),
                            _Divider(),
                            _InfoTile(
                              title: AppSettings.translate(
                                  eng: 'Region', bn: 'অঞ্চল'),
                              value: AppSettings.translate(
                                  eng: 'Khulna, Bangladesh',
                                  bn: 'খুলনা, বাংলাদেশ'),
                              icon: Icons.location_on_rounded,
                            ),
                            _Divider(),
                            _InfoTile(
                              title: AppSettings.translate(
                                  eng: 'Emergency Number', bn: 'জরুরী নম্বর'),
                              value: '999',
                              icon: Icons.phone_rounded,
                              valueColor: _C.rose600,
                            ),
                          ],
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────
class _SettingsHeader extends StatelessWidget {
  final bool isBangla;
  const _SettingsHeader({required this.isBangla});

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, statusBarHeight + 16, 24, 32),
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
          // Back button row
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
              // Settings gear icon badge
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.tune_rounded,
                    color: Colors.white, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Avatar + title row
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                ),
                child: const Icon(Icons.settings_rounded,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppSettings.translate(eng: 'Settings', bn: 'সেটিংস'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppSettings.translate(
                        eng: 'Appearance & preferences', bn: 'চেহারা ও পছন্দ'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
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

// ─── Section Label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SectionLabel({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: _C.rose100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: _C.rose600),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _C.rose600,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }
}

// ─── Settings Card ────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.divider, width: 1),
        boxShadow: [
          BoxShadow(
            color: _C.rose400.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }
}

// ─── Divider ──────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, thickness: 1, color: _C.divider),
    );
  }
}

// ─── Radio Tile ───────────────────────────────────────────────────────────────
class _RadioTile<T> extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final T value;
  final T groupValue;
  final ValueChanged<T?> onChanged;

  const _RadioTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Icon badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: selected ? _C.rose100 : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  size: 20, color: selected ? _C.rose500 : _C.textTertiary),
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
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? _C.textPrimary : _C.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                        fontSize: 12, color: _C.textTertiary, height: 1.3),
                  ),
                ],
              ),
            ),
            // Custom radio indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _C.rose500 : _C.rose200,
                  width: selected ? 6 : 2,
                ),
                color: selected ? _C.rose500 : Colors.transparent,
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Switch Tile ──────────────────────────────────────────────────────────────
class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: value ? _C.rose100 : const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                size: 20, color: value ? _C.rose500 : _C.textTertiary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: value ? _C.textPrimary : _C.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                      fontSize: 12, color: _C.textTertiary, height: 1.3),
                ),
              ],
            ),
          ),
          // Custom switch
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: value ? _C.rose500 : const Color(0xFFE0E0E0),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Info Tile ────────────────────────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _InfoTile({
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _C.rose50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: _C.rose400),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: _C.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor ?? _C.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
