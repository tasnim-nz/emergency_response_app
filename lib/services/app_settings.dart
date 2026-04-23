import 'package:flutter/material.dart';
import 'package:khulna_emergency_response/services/storage_service.dart';

class AppSettings {
  static final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier(ThemeMode.system);
  static final ValueNotifier<bool> banglaNotifier = ValueNotifier(false);

  static Future<void> init() async {
    final mode = await StorageService.getThemeMode();
    final isBangla = await StorageService.isBangla();

    themeNotifier.value = mode;
    banglaNotifier.value = isBangla;
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    await StorageService.setThemeMode(mode);
    themeNotifier.value = mode;
  }

  static Future<void> setDarkMode(bool isDark) async {
    final mode = isDark ? ThemeMode.dark : ThemeMode.light;
    await setThemeMode(mode);
  }

  static Future<void> setBangla(bool isBangla) async {
    await StorageService.setBangla(isBangla);
    banglaNotifier.value = isBangla;
  }

  // A simple helper to get translated text based on current language
  static String translate({required String eng, required String bn}) {
    return banglaNotifier.value ? bn : eng;
  }
}
