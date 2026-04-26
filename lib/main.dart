import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'features/wsn/services/wsn_notification_service.dart';
import 'services/app_settings.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await AppSettings.init();
  await WsnNotificationService.init();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialize failed: $e');
  }
  runApp(const KhulnaEmergencyResponseApp());
}

class KhulnaEmergencyResponseApp extends StatelessWidget {
  const KhulnaEmergencyResponseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettings.themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return ValueListenableBuilder<bool>(
          valueListenable: AppSettings.banglaNotifier,
          builder: (_, bool isBangla, __) {
            return MaterialApp(
              title: isBangla
                  ? 'খুলনা ইমার্জেন্সি রেসপন্স'
                  : 'Khulna Emergency Responses',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: rootScaffoldMessengerKey,
              themeMode: currentMode,
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFFF4D6D),
                  brightness: Brightness.light,
                  surface: const Color(0xFFFFF0F3),
                  onSurface: const Color(0xFF1A0A0E),
                  surfaceVariant: Colors.white,
                ),
                scaffoldBackgroundColor: const Color(0xFFFFF0F3),
                appBarTheme: const AppBarTheme(
                  centerTitle: false,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                ),
                dividerColor: const Color(0xFFFFE4EA),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFFF4D6D),
                  brightness: Brightness.dark,
                  surface: const Color(0xFF1A0A0E),
                  onSurface: Colors.white,
                  surfaceVariant: const Color(0xFF2D141A),
                ),
                scaffoldBackgroundColor: const Color(0xFF1A0A0E),
                appBarTheme: const AppBarTheme(
                  centerTitle: false,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                ),
                dividerColor: const Color(0xFF3D1F26),
              ),
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}
