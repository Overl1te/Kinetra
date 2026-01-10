// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Экран "О приложении". Содержит информацию о проекте и ссылки.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Открывает ссылку во внешнем браузере.
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      debugPrint("Could not launch $url");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("О ПРИЛОЖЕНИИ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SingleChildScrollView( 
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Логотип
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fitness_center, size: 50, color: Colors.greenAccent),
              ),
              const SizedBox(height: 20),
              
              const Text(
                "KINETRA",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.0,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "AI Fitness Trainer",
                style: TextStyle(color: Colors.greenAccent, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              
              const Text(
                "Kinetra использует технологии компьютерного зрения (ML Kit) для анализа ваших движений в реальном времени. Тренируйтесь правильно и эффективно!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16, height: 1.5),
              ),
              
              const SizedBox(height: 30),
              
              // Карточка разработчика
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    const Text("Разработчик", style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 5),
                    const Text("Overl1te", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    
                    // Кнопки соцсетей
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LinkButton(
                          icon: Icons.code,
                          label: "GitHub",
                          color: Colors.white,
                          onTap: () => _launchURL("https://github.com/Overl1te/kinetra"),
                        ),
                        const SizedBox(width: 15),
                        _LinkButton(
                          icon: Icons.favorite,
                          label: "Поддержать",
                          color: Colors.pinkAccent,
                          onTap: () => _launchURL("https://www.donationalerts.com/r/overl1te"),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              const Text(
                "Made with 💚 and Flutter",
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Виджет кнопки-ссылки.
class _LinkButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _LinkButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}