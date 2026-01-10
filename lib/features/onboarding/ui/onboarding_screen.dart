import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../home/ui/home_screen.dart';

/// Экран онбординга. Показывается только при первом запуске.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  /// Сохраняет флаг о прохождении обучения и переходит на главный экран.
  Future<void> _onIntroEnd(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);

    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bodyStyle = TextStyle(fontSize: 18.0, color: Colors.grey);
    const pageDecoration = PageDecoration(
      titleTextStyle: TextStyle(fontSize: 28.0, fontWeight: FontWeight.w700, color: Colors.white),
      bodyTextStyle: bodyStyle,
      bodyPadding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
      pageColor: Color(0xFF121212),
      imagePadding: EdgeInsets.zero,
    );

    return IntroductionScreen(
      globalBackgroundColor: const Color(0xFF121212),
      allowImplicitScrolling: true,
      pages: [
        PageViewModel(
          title: "Добро пожаловать!",
          body: "Kinetra — твой персональный AI тренер. Мы используем камеру для анализа твоей техники.",
          image: const Icon(Icons.fitness_center, size: 150, color: Colors.greenAccent),
          decoration: pageDecoration,
        ),
        PageViewModel(
          title: "Как поставить телефон?",
          body: "Поставь телефон на пол или стол, отойди на 2 метра. Камера должна видеть тебя ПОЛНОСТЬЮ (с ног до головы).",
          image: const Icon(Icons.phone_android, size: 150, color: Colors.blueAccent),
          decoration: pageDecoration,
        ),
        PageViewModel(
          title: "Свет и Одежда",
          body: "Тренируйся в хорошо освещенном месте. Лучше, если одежда контрастирует с фоном.",
          image: const Icon(Icons.light_mode, size: 150, color: Colors.orangeAccent),
          decoration: pageDecoration,
        ),
      ],
      onDone: () => _onIntroEnd(context),
      onSkip: () => _onIntroEnd(context),
      showSkipButton: true,
      skip: const Text("Пропустить", style: TextStyle(color: Colors.white54)),
      next: const Icon(Icons.arrow_forward, color: Colors.greenAccent),
      done: const Text("НАЧАТЬ", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.greenAccent)),
      dotsDecorator: const DotsDecorator(
        size: Size(10.0, 10.0),
        color: Colors.grey,
        activeColor: Colors.greenAccent,
        activeSize: Size(22.0, 10.0),
        activeShape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(25.0))),
      ),
    );
  }
}