// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../settings/settings_logic.dart';
import '../logic/workout_logic.dart';
import 'widgets/camera_view.dart';

/// Экран тренировки. Отображает камеру, интерфейс поверх нее и результаты.
class WorkoutScreen extends StatelessWidget {
  final ExerciseType initialExercise;
  final WorkoutMode mode;

  const WorkoutScreen({super.key, required this.initialExercise, required this.mode});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) {
          final logic = WorkoutLogic();
          logic.setExercise(initialExercise, mode); // Инициализация логики с выбранным упражнением
          return logic;
        }),
        ChangeNotifierProvider(create: (_) => SettingsLogic()),
      ],
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Consumer<WorkoutLogic>(
            builder: (context, logic, _) {
              // В режиме выносливости показываем таймер
              if (mode == WorkoutMode.endurance) {
                return Text(
                  "ВРЕМЯ: ${logic.enduranceTimeLeft}",
                  style: TextStyle(
                    color: logic.enduranceTimeLeft < 10 ? Colors.redAccent : Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                    fontSize: 24,
                    shadows: const [Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1))]
                  ),
                );
              }
              // В обычном режиме - название упражнения
              return Text(
                _getTitle(initialExercise),
                style: const TextStyle(
                  color: Colors.white, 
                  fontWeight: FontWeight.w900, 
                  letterSpacing: 1.5,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1))]
                ),
              );
            },
          ),
          centerTitle: true,
        ),
        body: Consumer<WorkoutLogic>(
          builder: (context, logic, child) {
            // Если тренировка на время завершена - показываем результаты
            if (logic.isEnduranceFinished) {
              return _buildResultScreen(context, logic);
            }

            return Stack(
              children: [
                // Слой камеры и распознавания поз
                CameraView(
                  currentExercise: initialExercise,
                  onPoseDetected: (pose) {
                    logic.update(pose);
                  },
                ),

                // Слой интерфейса (счетчик, подсказки)
                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 60),

                      // Информационная панель
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 25),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.8), 
                              Colors.black.withOpacity(0.6)
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Текущий счет
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("СЧЕТ", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
                                    Text(
                                      initialExercise == ExerciseType.plank 
                                          ? _formatTime(logic.counter) 
                                          : "${logic.counter}",
                                      style: TextStyle(
                                        color: _getColor(initialExercise), 
                                        fontSize: initialExercise == ExerciseType.plank ? 48 : 64, 
                                        fontWeight: FontWeight.w900,
                                        height: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(width: 1, height: 50, color: Colors.white10),
                                // Рекорд
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text("РЕКОРД", style: TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold)),
                                    Text(
                                      initialExercise == ExerciseType.plank 
                                          ? _formatTime(logic.bestScore)
                                          : "${logic.bestScore}",
                                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            
                            const Divider(color: Colors.white10, height: 20),

                            // Текстовая подсказка (Вниз/Вверх/Держи)
                            Text(
                              logic.feedback,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                            ),
                            
                            const SizedBox(height: 5),
                            
                            // Текущий угол сустава
                            Text(
                                "${logic.currentAngle.toStringAsFixed(0)}°",
                                style: TextStyle(
                                  color: _getAngleColor(logic),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold
                                ),
                            ),
                          ],
                        ),
                      ),
                      
                      const Spacer(),
                      
                      // Кнопка сброса (доступна только в обычном режиме)
                      if (mode == WorkoutMode.normal)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: FloatingActionButton.extended(
                          onPressed: logic.reset,
                          backgroundColor: Colors.white12,
                          elevation: 0,
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          label: const Text("СБРОС", style: TextStyle(color: Colors.white)),
                        ),
                      )
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Экран результатов после завершения таймера.
  Widget _buildResultScreen(BuildContext context, WorkoutLogic logic) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(30),
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
            const SizedBox(height: 20),
            const Text("ФИНИШ!", style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text("Результат: ${logic.counter}", style: const TextStyle(color: Colors.greenAccent, fontSize: 40, fontWeight: FontWeight.bold)),
            
            if (logic.counter >= logic.bestScore && logic.counter > 0)
               const Padding(
                 padding: EdgeInsets.only(top: 10),
                 child: Text("НОВЫЙ РЕКОРД! 🔥", style: TextStyle(color: Colors.orangeAccent, fontSize: 18, fontWeight: FontWeight.bold)),
               ),
            
            const SizedBox(height: 30),
            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white, 
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      side: const BorderSide(color: Colors.white24)
                    ),
                    child: const Text("МЕНЮ"),
                  ),
                ),
                const SizedBox(width: 15),
                // Кнопка "Поделиться"
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      String exerciseName = _getTitle(initialExercise);
                      Share.share('Я сделал ${logic.counter} повторений в упражнении "$exerciseName" в Kinetra! 🚀\nСможешь больше?');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent, 
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      foregroundColor: Colors.black
                    ),
                    icon: const Icon(Icons.share, size: 20),
                    label: const Text("SHARE", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  /// Возвращает название упражнения.
  String _getTitle(ExerciseType type) {
    switch (type) {
      case ExerciseType.squat: return "ПРИСЕДАНИЯ";
      case ExerciseType.pushUp: return "ОТЖИМАНИЯ";
      case ExerciseType.plank: return "ПЛАНКА";
      case ExerciseType.jumpingJack: return "ПРЫЖКИ";
      case ExerciseType.lunge: return "ВЫПАДЫ";
      case ExerciseType.bicepCurl: return "БИЦЕПС";
      case ExerciseType.sitUp: return "ПРЕСС";
    }
  }

  /// Возвращает основной цвет для упражнения.
  Color _getColor(ExerciseType type) {
    switch (type) {
      case ExerciseType.squat: return Colors.greenAccent;
      case ExerciseType.pushUp: return Colors.orangeAccent;
      case ExerciseType.plank: return Colors.blueAccent;
      case ExerciseType.jumpingJack: return Colors.purpleAccent;
      case ExerciseType.lunge: return Colors.redAccent;
      case ExerciseType.bicepCurl: return Colors.yellowAccent;
      case ExerciseType.sitUp: return Colors.pinkAccent;
    }
  }

  /// Форматирует секунды в MM:SS.
  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return "$m:${s.toString().padLeft(2, '0')}";
  }

  /// Цвет текста угла (зеленый при успехе).
  Color _getAngleColor(WorkoutLogic logic) {
    return logic.state == WorkoutState.down 
        ? Colors.greenAccent
        : Colors.grey[500]!;
  }
}