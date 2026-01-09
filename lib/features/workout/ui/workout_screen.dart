import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/settings_logic.dart';
import '../logic/workout_logic.dart';
import 'widgets/camera_view.dart';

class WorkoutScreen extends StatelessWidget {
  final ExerciseType initialExercise;

  const WorkoutScreen({super.key, required this.initialExercise});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) {
          final logic = WorkoutLogic();
          logic.setExercise(initialExercise);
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
          title: Text(
            _getTitle(initialExercise),
            style: const TextStyle(
              color: Colors.white, 
              fontWeight: FontWeight.w900, 
              letterSpacing: 1.5,
              shadows: [Shadow(color: Colors.black, offset: Offset(1, 1), blurRadius: 4)]
            ),
          ),
          centerTitle: true,
        ),
        body: Consumer<WorkoutLogic>(
          builder: (context, logic, child) {
            return Stack(
              children: [
                CameraView(
                  currentExercise: initialExercise,
                  onPoseDetected: (pose) {
                    logic.update(pose);
                  },
                ),

                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 60),

                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 25),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.8), 
                              Colors.black.withValues(alpha: 0.6)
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

                            Text(
                              logic.feedback,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                            ),
                            
                            const SizedBox(height: 5),
                            
                            Text(
                                "${logic.currentAngle.toStringAsFixed(0)}°",
                                style: TextStyle(
                                  color: _getAngleColor(logic, initialExercise),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold
                                ),
                            ),
                          ],
                        ),
                      ),
                      
                      const Spacer(),
                      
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

  // 👇 ДОБАВЛЕНЫ НОВЫЕ КЕЙСЫ
  String _getTitle(ExerciseType type) {
    switch (type) {
      case ExerciseType.squat: return "ПРИСЕДАНИЯ";
      case ExerciseType.pushUp: return "ОТЖИМАНИЯ";
      case ExerciseType.plank: return "ПЛАНКА";
      case ExerciseType.jumpingJack: return "ПРЫЖКИ";
      case ExerciseType.lunge: return "ВЫПАДЫ";
    }
  }

  // 👇 ДОБАВЛЕНЫ НОВЫЕ ЦВЕТА
  Color _getColor(ExerciseType type) {
    switch (type) {
      case ExerciseType.squat: return Colors.greenAccent;
      case ExerciseType.pushUp: return Colors.orangeAccent;
      case ExerciseType.plank: return Colors.blueAccent;
      case ExerciseType.jumpingJack: return Colors.purpleAccent;
      case ExerciseType.lunge: return Colors.redAccent;
    }
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return "$m:${s.toString().padLeft(2, '0')}";
  }

  Color _getAngleColor(WorkoutLogic logic, ExerciseType type) {
    if (type == ExerciseType.plank) {
      return logic.state == WorkoutState.holding ? Colors.blue : Colors.grey[500]!;
    }
    // Для остальных упражнений успех - это состояние DOWN (внизу) или UP (для прыжков)
    // Упростим: если счетчик меняется, значит все ок. Но пока оставим логику по стейту.
    bool isSuccessState = logic.state == WorkoutState.down;
    if (type == ExerciseType.jumpingJack) isSuccessState = logic.state == WorkoutState.up; // Для прыжков успех вверху

    return isSuccessState ? _getColor(type) : Colors.grey[500]!;
  }
}