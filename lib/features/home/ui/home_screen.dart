import 'package:flutter/material.dart';
import '../../workout/logic/workout_logic.dart';
import '../../workout/ui/workout_screen.dart';
import '../../profile/ui/profile_screen.dart';
import '../../settings/ui/settings_screen.dart';
import '../../history/ui/history_screen.dart'; // 👇 Импорт истории

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("KINETRA", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2, color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.settings, color: Colors.white70),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white70), // Кнопка истории
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white70),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2, // 2 колонки
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: 1.1, // Чуть квадратнее
          children: [
            _GridCard(
              title: "ПРИСЕДЫ",
              icon: Icons.accessibility_new,
              color: Colors.greenAccent,
              onTap: () => _startWorkout(context, ExerciseType.squat),
            ),
            _GridCard(
              title: "ОТЖИМАНИЯ",
              icon: Icons.fitness_center,
              color: Colors.orangeAccent,
              onTap: () => _startWorkout(context, ExerciseType.pushUp),
            ),
            _GridCard(
              title: "ПЛАНКА",
              icon: Icons.timer,
              color: Colors.blueAccent,
              onTap: () => _startWorkout(context, ExerciseType.plank),
            ),
            _GridCard(
              title: "ПРЫЖКИ",
              icon: Icons.nordic_walking,
              color: Colors.purpleAccent,
              onTap: () => _startWorkout(context, ExerciseType.jumpingJack),
            ),
            _GridCard(
              title: "ВЫПАДЫ",
              icon: Icons.directions_walk,
              color: Colors.redAccent,
              onTap: () => _startWorkout(context, ExerciseType.lunge),
            ),
          ],
        ),
      ),
    );
  }

  void _startWorkout(BuildContext context, ExerciseType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WorkoutScreen(initialExercise: type),
      ),
    );
  }
}

// Новая карточка для сетки
class _GridCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _GridCard({required this.title, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.grey[900],
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 15),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}