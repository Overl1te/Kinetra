import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/geometry_utils.dart';
import '../../history/data/workout_record.dart';

enum WorkoutState { neutral, up, down, holding }

enum ExerciseType { squat, pushUp, plank, jumpingJack, lunge }

class WorkoutLogic extends ChangeNotifier {
  int counter = 0;
  int bestScore = 0;
  WorkoutState state = WorkoutState.neutral;
  double currentAngle = 0.0;
  String feedback = "Приготовься";

  ExerciseType currentExercise = ExerciseType.squat;

  final FlutterTts _tts = FlutterTts();
  bool _voiceEnabled = true;
  bool _vibrationEnabled = true;
  Timer? _plankTimer;

  // 🔥 АНТИ-ДРЕБЕЗГ: Время последнего повторения
  DateTime _lastRepTime = DateTime.now();
  // Минимальная пауза между повторениями (мс)
  static const int repCooldown = 800;

  // --- НАСТРОЙКИ ПОРОГОВ ---
  // Squat
  static const double squatConfidence = 0.70;
  static const double squatUp = 165.0;
  static const double squatDown = 95.0; // Садиться ниже 100 градусов

  // Push-up (Сделали еще мягче)
  static const double pushUpConfidence =
      0.40; // Руки часто пропадают, ставим низкий порог
  static const double pushUpUp = 150.0;
  static const double pushUpDown =
      110.0; // 110 градусов - это уже явно согнутые руки

  // Lunges
  static const double lungeDown = 110.0;
  static const double lungeUp = 160.0;

  WorkoutLogic() {
    _initSettings();
    _initTts();
  }

  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _voiceEnabled = prefs.getBool('enableVoice') ?? true;
    _vibrationEnabled = prefs.getBool('enableVibration') ?? true;
    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'best_${currentExercise.name}';
    bestScore = prefs.getInt(key) ?? 0;
    notifyListeners();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage("ru-RU");
      await _tts.setSpeechRate(0.6);
      await _tts.setVolume(1.0); // Громкость на максимум
      await _tts.setPitch(1.0);
      debugPrint("TTS Initialized");
    } catch (e) {
      debugPrint("TTS Error: $e");
    }
  }

  void _feedbackAction(String text,
      {bool speak = false, bool vibration = false}) async {
    feedback = text;

    // Вибрация (Medium лучше чувствуется)
    if (_vibrationEnabled && vibration) {
      await HapticFeedback.mediumImpact();
    }

    // Голос
    if (_voiceEnabled && speak) {
      await _tts.speak(text);
    }
  }

  void setExercise(ExerciseType type) {
    currentExercise = type;
    reset();
    _loadBestScore();
  }

  // Сохранение при выходе
  Future<void> saveSessionToHistory() async {
    if (counter <= 0) return;

    final prefs = await SharedPreferences.getInstance();

    // Рекорд
    if (counter > bestScore) {
      bestScore = counter;
      await prefs.setInt('best_${currentExercise.name}', bestScore);
    }

    // Общий
    int totalReps = prefs.getInt('total_reps') ?? 0;
    await prefs.setInt('total_reps', totalReps + counter);

    // История
    final String? historyString = prefs.getString('history_list');
    List<WorkoutRecord> history = [];
    if (historyString != null) {
      try {
        history = WorkoutRecord.decode(historyString);
      } catch (e) {
        history = []; // Если формат битый
      }
    }

    history.insert(
        0,
        WorkoutRecord(
          type: currentExercise.name,
          count: counter,
          date: DateTime.now(),
        ));

    await prefs.setString('history_list', WorkoutRecord.encode(history));
  }

  void update(Pose pose) {
    switch (currentExercise) {
      case ExerciseType.squat:
        _processSquat(pose);
        break;
      case ExerciseType.pushUp:
        _processPushUp(pose);
        break;
      case ExerciseType.plank:
        _processPlank(pose);
        break;
      case ExerciseType.jumpingJack:
        _processJumpingJack(pose);
        break;
      case ExerciseType.lunge:
        _processLunge(pose);
        break;
    }
    notifyListeners();
  }

  // --- SQUAT ---
  void _processSquat(Pose pose) {
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftHip == null ||
        leftKnee == null ||
        leftAnkle == null ||
        rightHip == null ||
        rightKnee == null ||
        rightAnkle == null) {
      return;
    }

    // Выбираем ногу
    bool isLeft = leftHip.likelihood > rightHip.likelihood;

    final hip = isLeft ? leftHip : rightHip;
    final knee = isLeft ? leftKnee : rightKnee;
    final ankle = isLeft ? leftAnkle : rightAnkle;

    // Если уверенность низкая - игнор
    if (knee.likelihood < squatConfidence) return;

    currentAngle = GeometryUtils.getAngle(hip, knee, ankle);

    if (currentAngle < squatDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Вверх!", vibration: true);
      }
    } else if (currentAngle > squatUp) {
      if (state == WorkoutState.down) {
        // 🔥 Проверка времени (Cooldown)
        if (DateTime.now().difference(_lastRepTime).inMilliseconds >
            repCooldown) {
          counter++;
          _lastRepTime = DateTime.now();
          state = WorkoutState.up;
          _feedbackAction("$counter", speak: true, vibration: true);
        }
      } else {
        state = WorkoutState.up;
        feedback = "Садись...";
      }
    }
  }

  // --- PUSH-UP (Tuned) ---
  void _processPushUp(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    if (leftShoulder == null ||
        leftElbow == null ||
        leftWrist == null ||
        rightShoulder == null ||
        rightElbow == null ||
        rightWrist == null) {
      return;
    }

    // Очень низкий порог уверенности, так как запястья пропадают
    double leftScore =
        leftShoulder.likelihood + leftElbow.likelihood + leftWrist.likelihood;
    double rightScore = rightShoulder.likelihood +
        rightElbow.likelihood +
        rightWrist.likelihood;

    final shoulder = leftScore > rightScore ? leftShoulder : rightShoulder;
    final elbow = leftScore > rightScore ? leftElbow : rightElbow;
    final wrist = leftScore > rightScore ? leftWrist : rightWrist;

    if (elbow.likelihood < pushUpConfidence) return;

    currentAngle = GeometryUtils.getAngle(shoulder, elbow, wrist);

    if (currentAngle < pushUpDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Жми!", vibration: true);
      }
    } else if (currentAngle > pushUpUp) {
      if (state == WorkoutState.down) {
        if (DateTime.now().difference(_lastRepTime).inMilliseconds >
            repCooldown) {
          counter++;
          _lastRepTime = DateTime.now();
          state = WorkoutState.up;
          _feedbackAction("$counter", speak: true, vibration: true);
        }
      } else {
        state = WorkoutState.up;
        feedback = "Вниз...";
      }
    }
  }

  // --- PLANK ---
  void _processPlank(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];

    if (leftShoulder == null || leftHip == null || leftKnee == null) return;
    if (leftShoulder.likelihood < 0.6) return;

    currentAngle = GeometryUtils.getAngle(leftShoulder, leftHip, leftKnee);

    if (currentAngle > 165.0) {
      // Спина прямая
      if (state != WorkoutState.holding) {
        state = WorkoutState.holding;
        _feedbackAction("Держи!", speak: true);
        _startPlankTimer();
      }
    } else {
      if (state == WorkoutState.holding) {
        state = WorkoutState.neutral;
        _feedbackAction("Ровно!", speak: true, vibration: true);
        _stopPlankTimer();
      }
    }
  }

  // --- JUMPING JACKS (Tuned) ---
  void _processJumpingJack(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftShoulder == null ||
        rightShoulder == null ||
        leftWrist == null ||
        rightWrist == null ||
        leftAnkle == null ||
        rightAnkle == null) {
      return;
    }

    // В ML Kit Y=0 вверху экрана. Чем меньше Y, тем выше точка.
    // Руки выше плеч: wrist.y < shoulder.y
    bool handsUp =
        (leftWrist.y < leftShoulder.y) && (rightWrist.y < rightShoulder.y);

    // Ноги
    double feetDistance = (leftAnkle.x - rightAnkle.x).abs();
    double shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    bool feetApart =
        feetDistance > (shoulderWidth * 1.3); // Чуть уменьшили коэффициент

    if (handsUp && feetApart) {
      if (state != WorkoutState.up) {
        state = WorkoutState.up; // Верхняя точка прыжка
        feedback = "Вместе!";
      }
    } else {
      // Руки ниже плеч и ноги вместе
      bool handsDown =
          (leftWrist.y > leftShoulder.y) && (rightWrist.y > rightShoulder.y);
      bool feetClose = feetDistance < (shoulderWidth * 1.2);

      if (handsDown && feetClose && state == WorkoutState.up) {
        if (DateTime.now().difference(_lastRepTime).inMilliseconds > 600) {
          // Для прыжков кулдаун меньше
          counter++;
          _lastRepTime = DateTime.now();
          state = WorkoutState.down;
          _feedbackAction("$counter", speak: true, vibration: true);
        }
      }
    }
  }

  // --- LUNGES (Tuned) ---
  void _processLunge(Pose pose) {
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];

    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftHip == null ||
        leftKnee == null ||
        leftAnkle == null ||
        rightHip == null ||
        rightKnee == null ||
        rightAnkle == null) {
      return;
    }

    double leftAngle = GeometryUtils.getAngle(leftHip, leftKnee, leftAnkle);
    double rightAngle = GeometryUtils.getAngle(rightHip, rightKnee, rightAnkle);

    // Работаем с ногой, которая согнута сильнее (меньший угол)
    double workingAngle = leftAngle < rightAngle ? leftAngle : rightAngle;
    currentAngle = workingAngle;

    if (workingAngle < lungeDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Вверх!", vibration: true);
      }
    } else if (workingAngle > lungeUp) {
      if (state == WorkoutState.down) {
        if (DateTime.now().difference(_lastRepTime).inMilliseconds >
            repCooldown) {
          counter++;
          _lastRepTime = DateTime.now();
          state = WorkoutState.up;
          _feedbackAction("$counter", speak: true);
        }
      } else {
        state = WorkoutState.up;
        feedback = "Шаг...";
      }
    }
  }

  void _startPlankTimer() {
    _plankTimer?.cancel();
    _plankTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      counter++;
      // Говорим каждые 10 сек
      if (counter % 10 == 0) _feedbackAction("$counter", speak: true);
      notifyListeners();
    });
  }

  void _stopPlankTimer() {
    _plankTimer?.cancel();
    _plankTimer = null;
  }

  void reset() {
    _stopPlankTimer();
    saveSessionToHistory();
    counter = 0;
    state = WorkoutState.neutral;
    feedback = "Начинай!";
    currentAngle = 0.0;
    notifyListeners();
  }

  @override
  void dispose() {
    saveSessionToHistory();
    _stopPlankTimer();
    _tts.stop();
    super.dispose();
  }
}
