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
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFD50000),
                  brightness: Brightness.light,
                ),
                appBarTheme: const AppBarTheme(centerTitle: false),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFD50000),
                  brightness: Brightness.dark,
                ),
                appBarTheme: const AppBarTheme(centerTitle: false),
              ),
              home: const SplashScreen(),
            );
          },
        );
      },
    );
  }
}
