import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import '../services/app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    // Listen to changes so the UI text changes immediately when language is toggled.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: AppSettings.banglaNotifier,
          builder: (context, isBangla, _) {
            // Re-read settings whenever they change, though state is managed below.
            return Scaffold(
              appBar: AppBar(
                title:
                    Text(AppSettings.translate(eng: 'Settings', bn: 'সেটিংস')),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),
              drawer: const AppDrawer(currentRoute: '/settings'),
              body: ListView(
                children: [
                  RadioListTile<ThemeMode>(
                    title: Text(AppSettings.translate(
                        eng: 'Use System Theme',
                        bn: 'সিস্টেম থিম ব্যবহার করুন')),
                    value: ThemeMode.system,
                    groupValue: themeMode,
                    onChanged: (mode) async {
                      if (mode != null) {
                        await AppSettings.setThemeMode(mode);
                      }
                    },
                  ),
                  SwitchListTile(
                    title: Text(AppSettings.translate(
                        eng: 'Dark Mode', bn: 'ডার্ক মোড')),
                    subtitle: Text(AppSettings.translate(
                        eng: 'Toggle light/dark theme',
                        bn: 'লাইট/ডার্ক থিম পরিবর্তন করুন')),
                    value: themeMode == ThemeMode.dark,
                    onChanged: themeMode == ThemeMode.system
                        ? null
                        : (val) async {
                            await AppSettings.setDarkMode(val);
                          },
                  ),
                  ListTile(
                    title: Text(AppSettings.translate(
                        eng: 'Theme Mode', bn: 'থিম মোড')),
                    subtitle: Text(switch (themeMode) {
                      ThemeMode.system =>
                        AppSettings.translate(eng: 'System', bn: 'সিস্টেম'),
                      ThemeMode.dark =>
                        AppSettings.translate(eng: 'Dark', bn: 'ডার্ক'),
                      ThemeMode.light =>
                        AppSettings.translate(eng: 'Light', bn: 'লাইট'),
                    }),
                  ),
                  SwitchListTile(
                    title: Text(AppSettings.translate(
                        eng: 'Language (Bangla)', bn: 'ভাষা (বাংলা)')),
                    subtitle: Text(AppSettings.translate(
                        eng: 'Toggle language', bn: 'ভাষা পরিবর্তন করুন')),
                    value: isBangla,
                    onChanged: (val) async {
                      await AppSettings.setBangla(val);
                    },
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
