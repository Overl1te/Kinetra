import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
// Импортируем новый экран
import 'features/home/ui/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Permission.camera.request();

  runApp(const KinetraApp());
}

class KinetraApp extends StatelessWidget {
  const KinetraApp({super.key});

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
      home: const HomeScreen(), // 👈 СТАРТУЕМ С МЕНЮ
    );
  }
}