import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import '../services/app_settings.dart';

import '../theme/brand_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final c = BrandTheme(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: AppSettings.banglaNotifier,
          builder: (context, isBangla, _) {
            return Scaffold(
              backgroundColor: c.bg,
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
                          c: c,
                          label: AppSettings.translate(
                              eng: 'Appearance', bn: 'চেহারা'),
                          icon: Icons.palette_rounded,
                        ),
                        const SizedBox(height: 10),

                        // Theme mode radio group
                        _SettingsCard(
                          c: c,
                          children: [
                            _RadioTile<ThemeMode>(
                              c: c,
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
                            _Divider(c: c),
                            _RadioTile<ThemeMode>(
                              c: c,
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
                            _Divider(c: c),
                            _RadioTile<ThemeMode>(
                              c: c,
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
                                  size: 13, color: c.textTertiary),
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
                                    fontSize: 12, color: c.textTertiary),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ── Language Section ──────────────────────────────
                        _SectionLabel(
                          c: c,
                          label: AppSettings.translate(
                              eng: 'Language', bn: 'ভাষা'),
                          icon: Icons.language_rounded,
                        ),
                        const SizedBox(height: 10),

                        _SettingsCard(
                          c: c,
                          children: [
                            _SwitchTile(
                              c: c,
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
                          c: c,
                          label: AppSettings.translate(
                              eng: 'About', bn: 'সম্পর্কে'),
                          icon: Icons.info_rounded,
                        ),
                        const SizedBox(height: 10),

                        _SettingsCard(
                          c: c,
                          children: [
                            _InfoTile(
                              c: c,
                              title: AppSettings.translate(
                                  eng: 'App Version', bn: 'অ্যাপ সংস্করণ'),
                              value: '1.0.0',
                              icon: Icons.rocket_launch_rounded,
                            ),
                            _Divider(c: c),
                            _InfoTile(
                              c: c,
                              title: AppSettings.translate(
                                  eng: 'Region', bn: 'অঞ্চল'),
                              value: AppSettings.translate(
                                  eng: 'Khulna, Bangladesh',
                                  bn: 'খুলনা, বাংলাদেশ'),
                              icon: Icons.location_on_rounded,
                            ),
                            _Divider(c: c),
                            _InfoTile(
                              c: c,
                              title: AppSettings.translate(
                                  eng: 'Emergency Number', bn: 'জরুরী নম্বর'),
                              value: '999',
                              icon: Icons.phone_rounded,
                              valueColor: c.rose600,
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
    final c = BrandTheme(context);
    final statusBarHeight = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, statusBarHeight + 16, 24, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: c.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        boxShadow: [
          BoxShadow(
            color: c.rose500.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 10),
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
  final BrandTheme c;
  const _SectionLabel({required this.label, required this.icon, required this.c});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.rose100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: c.rose600),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: c.rose600,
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
  final BrandTheme c;
  const _SettingsCard({required this.children, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.divider, width: 1),
        boxShadow: [
          BoxShadow(
            color: c.rose400.withValues(alpha: 0.06),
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
  final BrandTheme c;
  const _Divider({required this.c});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, thickness: 1, color: c.divider),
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
  final BrandTheme c;

  const _RadioTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.c,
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
                color: selected ? c.rose100 : c.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  size: 20, color: selected ? c.rose500 : c.textTertiary),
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
                      color: selected ? c.textPrimary : c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                        fontSize: 12, color: c.textTertiary, height: 1.3),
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
                  color: selected ? c.rose500 : c.rose200,
                  width: selected ? 6 : 2,
                ),
                color: selected ? c.rose500 : Colors.transparent,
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
  final BrandTheme c;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
    required this.c,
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
              color: value ? c.rose100 : c.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                size: 20, color: value ? c.rose500 : c.textTertiary),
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
                    color: value ? c.textPrimary : c.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                      fontSize: 12, color: c.textTertiary, height: 1.3),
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
                color: value ? c.rose500 : const Color(0xFFE0E0E0),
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
  final BrandTheme c;

  const _InfoTile({
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
    required this.c,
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
              color: c.rose50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: c.rose400),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: c.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor ?? c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
