// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../workout/logic/workout_logic.dart';
import '../../workout/ui/workout_screen.dart';
import '../../profile/ui/profile_screen.dart';
import '../../settings/ui/settings_screen.dart';
import '../../history/ui/history_screen.dart';
import '../../settings/settings_logic.dart';

/// Главный экран приложения с навигацией и выбором упражнений.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Используем Provider для доступа к глобальным настройкам (например, таймеру)
    return ChangeNotifierProvider(
      create: (_) => SettingsLogic(),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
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
                icon: const Icon(Icons.history, color: Colors.white70),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.person, color: Colors.white70),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              ),
            ],
            bottom: const TabBar(
              indicatorColor: Colors.greenAccent,
              labelColor: Colors.greenAccent,
              unselectedLabelColor: Colors.white54,
              tabs: [
                Tab(text: "ТРЕНИРОВКА", icon: Icon(Icons.fitness_center)),
                Tab(text: "ВЫНОСЛИВОСТЬ", icon: Icon(Icons.timer)),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              // Вкладка 1: Обычный режим
              _buildGrid(context, WorkoutMode.normal),
              
              // Вкладка 2: Режим на время (с выбором таймера)
              _buildEnduranceTab(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Строит вкладку "Выносливость" с панелью выбора времени.
  Widget _buildEnduranceTab(BuildContext context) {
    return Column(
      children: [
        // Панель быстрого выбора времени таймера
        Consumer<SettingsLogic>(
          builder: (context, settings, _) {
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                border: const Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer_outlined, color: Colors.white70),
                  const SizedBox(width: 15),
                  _TimerChip(settings: settings, value: 30),
                  const SizedBox(width: 10),
                  _TimerChip(settings: settings, value: 60),
                  const SizedBox(width: 10),
                  _TimerChip(settings: settings, value: 90),
                ],
              ),
            );
          }
        ),
        
        // Сетка упражнений
        Expanded(
          child: _buildGrid(context, WorkoutMode.endurance),
        ),
      ],
    );
  }

  /// Строит сетку карточек с упражнениями.
  Widget _buildGrid(BuildContext context, WorkoutMode mode) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 1.1,
        children: [
          _GridCard(
            title: "ПРИСЕДЫ",
            icon: Icons.accessibility_new,
            color: Colors.greenAccent,
            onTap: () => _startWorkout(context, ExerciseType.squat, mode),
          ),
          _GridCard(
            title: "ОТЖИМАНИЯ",
            icon: Icons.fitness_center,
            color: Colors.orangeAccent,
            onTap: () => _startWorkout(context, ExerciseType.pushUp, mode),
          ),
          if (mode == WorkoutMode.normal)
            _GridCard(
              title: "ПЛАНКА",
              icon: Icons.timer,
              color: Colors.blueAccent,
              onTap: () => _startWorkout(context, ExerciseType.plank, mode),
            ),
          _GridCard(
            title: "ПРЫЖКИ",
            icon: Icons.nordic_walking,
            color: Colors.purpleAccent,
            onTap: () => _startWorkout(context, ExerciseType.jumpingJack, mode),
          ),
          _GridCard(
            title: "ВЫПАДЫ",
            icon: Icons.directions_walk,
            color: Colors.redAccent,
            onTap: () => _startWorkout(context, ExerciseType.lunge, mode),
          ),
          _GridCard(
            title: "БИЦЕПС",
            icon: Icons.fitness_center,
            color: Colors.yellowAccent,
            onTap: () => _startWorkout(context, ExerciseType.bicepCurl, mode),
          ),
          _GridCard(
            title: "ПРЕСС",
            icon: Icons.sports_gymnastics,
            color: Colors.pinkAccent,
            onTap: () => _startWorkout(context, ExerciseType.sitUp, mode),
          ),
        ],
      ),
    );
  }

  /// Переход на экран тренировки.
  void _startWorkout(BuildContext context, ExerciseType type, WorkoutMode mode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WorkoutScreen(initialExercise: type, mode: mode),
      ),
    );
  }
}

/// Виджет кнопки выбора времени (чип).
class _TimerChip extends StatelessWidget {
  final SettingsLogic settings;
  final int value;

  const _TimerChip({required this.settings, required this.value});

  @override
  Widget build(BuildContext context) {
    final isSelected = settings.enduranceDuration == value;
    return GestureDetector(
      onTap: () => settings.setEnduranceDuration(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.greenAccent : Colors.grey[800],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.greenAccent : Colors.transparent,
            width: 1.5
          ),
        ),
        child: Text(
          "$valueс",
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

/// Виджет карточки упражнения.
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
                color: color.withOpacity(0.2),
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