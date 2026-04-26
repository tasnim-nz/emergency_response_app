import 'package:flutter/material.dart';

class BrandTheme {
  final BuildContext context;
  BrandTheme(this.context);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get bg => Theme.of(context).colorScheme.surface;
  Color get surface => Theme.of(context).colorScheme.surfaceVariant;
  
  Color get rose50 => isDark ? const Color(0xFF2D141A) : const Color(0xFFFFF0F3);
  Color get rose100 => isDark ? const Color(0xFF4D1F2B) : const Color(0xFFFFD6DE);
  Color get rose200 => isDark ? const Color(0xFF7A2D3F) : const Color(0xFFFFADBD);
  Color get rose400 => const Color(0xFFFF6B8A);
  Color get rose500 => const Color(0xFFFF4D6D);
  Color get rose600 => const Color(0xFFE8294F);
  Color get rose700 => const Color(0xFFC9184A);
  
  Color get divider => Theme.of(context).dividerColor;
  
  Color get textPrimary => Theme.of(context).colorScheme.onSurface;
  Color get textSecondary => isDark ? Colors.white70 : const Color(0xFF7A5562);
  Color get textTertiary => isDark ? Colors.white54 : const Color(0xFFB08090);

  // Gradient helper
  List<Color> get primaryGradient => [rose500, rose700];
}
