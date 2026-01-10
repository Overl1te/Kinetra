import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/home/ui/home_screen.dart';
import 'features/onboarding/ui/onboarding_screen.dart';

/// Точка входа в приложение.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Запрашиваем разрешение на камеру при старте
  await Permission.camera.request();
  
  // Проверяем, прошел ли пользователь онбординг (обучение)
  final prefs = await SharedPreferences.getInstance();
  final bool seenOnboarding = prefs.getBool('seen_onboarding') ?? false;

  // Выбираем стартовый экран
  runApp(KinetraApp(startScreen: seenOnboarding ? const HomeScreen() : const OnboardingScreen()));
}

/// Корневой виджет приложения.
class KinetraApp extends StatelessWidget {
  final Widget startScreen;
  
  const KinetraApp({super.key, required this.startScreen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kinetra',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      home: startScreen, 
    );
  }
}