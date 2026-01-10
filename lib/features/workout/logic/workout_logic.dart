import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/geometry_utils.dart';
import '../../history/data/workout_record.dart';

enum WorkoutState { neutral, up, down, holding }
enum ExerciseType { squat, pushUp, plank, jumpingJack, lunge, bicepCurl, sitUp }
enum WorkoutMode { normal, endurance }

class WorkoutLogic extends ChangeNotifier {
  // --- Основные переменные ---
  int counter = 0;
  int bestScore = 0;
  WorkoutState state = WorkoutState.neutral;
  double currentAngle = 0.0;
  String feedback = "Встань в кадр";
  
  ExerciseType currentExercise = ExerciseType.squat;
  WorkoutMode currentMode = WorkoutMode.normal;

  // --- Таймеры ---
  Timer? _plankTimer;
  Timer? _enduranceTimer;
  int enduranceTimeLeft = 60; 
  int totalEnduranceTime = 60;
  bool isEnduranceActive = false;
  bool isEnduranceFinished = false;
  
  // --- Аудио и обратная связь ---
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _voiceEnabled = true;
  bool _vibrationEnabled = true;

  // --- СГЛАЖИВАНИЕ (Anti-Jitter) ---
  final List<double> _angleBuffer = [];
  static const int _bufferSize = 5;

  // --- ПОРОГИ ---
  static const double squatDownThreshold = 85.0; 
  static const double squatUpThreshold = 170.0;
  static const double pushUpDownThreshold = 70.0;
  static const double pushUpUpThreshold = 165.0;
  static const double lungeDownThreshold = 95.0;
  static const double lungeUpThreshold = 160.0;
  static const double sitUpDownThreshold = 135.0; 
  static const double sitUpUpThreshold = 60.0;    
  static const double curlDownThreshold = 160.0; 
  static const double curlUpThreshold = 45.0;    
  static const double minConfidence = 0.65;

  WorkoutLogic() {
    _initSettings();
    _initTts();
  }

  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _voiceEnabled = prefs.getBool('enableVoice') ?? true;
    _vibrationEnabled = prefs.getBool('enableVibration') ?? true;
    totalEnduranceTime = prefs.getInt('enduranceDuration') ?? 60;
    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    String suffix = currentMode == WorkoutMode.endurance ? "_endurance" : "";
    final key = 'best_${currentExercise.name}$suffix';
    bestScore = prefs.getInt(key) ?? 0;
    notifyListeners();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage("ru-RU");
      await _tts.setSpeechRate(0.6);
    } catch (_) {}
  }

  void _feedbackAction(String text, {bool speak = false, bool vibration = false}) async {
    if (feedback == text && int.tryParse(text) == null) return;
    
    feedback = text;
    
    if (_vibrationEnabled && vibration) await HapticFeedback.mediumImpact();
    if (_voiceEnabled && speak) await _tts.speak(text);
    
    if (_voiceEnabled && vibration && int.tryParse(text) != null) {
       try { await _audioPlayer.play(AssetSource('sounds/ding.mp3')); } catch (_) {}
    }
  }

  void setExercise(ExerciseType type, WorkoutMode mode) {
    currentExercise = type;
    currentMode = mode;
    _initSettings().then((_) {
        reset();
        if (currentMode == WorkoutMode.endurance) {
          _startEnduranceSequence();
        }
    });
  }

  void _startEnduranceSequence() {
    feedback = "Старт через 3...";
    _feedbackAction("3", speak: true);
    Future.delayed(const Duration(seconds: 1), () => _feedbackAction("2", speak: true));
    Future.delayed(const Duration(seconds: 2), () => _feedbackAction("1", speak: true));
    Future.delayed(const Duration(seconds: 3), () {
      _startEnduranceTimer();
      _feedbackAction("Начали!", speak: true, vibration: true);
    });
  }

  void _startEnduranceTimer() {
    isEnduranceActive = true;
    enduranceTimeLeft = totalEnduranceTime;
    _enduranceTimer?.cancel();
    _enduranceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (enduranceTimeLeft > 0) {
        enduranceTimeLeft--;
        if (enduranceTimeLeft <= 5 && enduranceTimeLeft > 0) {
          _feedbackAction("$enduranceTimeLeft", speak: true);
        }
      } else {
        _finishEndurance();
      }
      notifyListeners();
    });
  }

  void _finishEndurance() {
    isEnduranceActive = false;
    isEnduranceFinished = true;
    _enduranceTimer?.cancel();
    _feedbackAction("Стоп! Итог: $counter", speak: true, vibration: true);
    saveSessionToHistory();
    notifyListeners();
  }

  Future<void> saveSessionToHistory() async {
    if (counter <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    
    DateTime now = DateTime.now();
    int lastTs = prefs.getInt('last_workout_ts') ?? 0;
    int currentStreak = prefs.getInt('current_streak') ?? 0;
    
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime lastDate = DateTime.fromMillisecondsSinceEpoch(lastTs);
    DateTime lastDateDay = DateTime(lastDate.year, lastDate.month, lastDate.day);
    
    if (lastTs == 0) {
      currentStreak = 1;
    } else if (today.difference(lastDateDay).inDays == 1) {
      currentStreak++; 
    } else if (today.difference(lastDateDay).inDays > 1) {
      currentStreak = 1; 
    }
    
    await prefs.setInt('current_streak', currentStreak);
    await prefs.setInt('last_workout_ts', now.millisecondsSinceEpoch);

    String suffix = currentMode == WorkoutMode.endurance ? "_endurance" : "";
    String recordKey = 'best_${currentExercise.name}$suffix';
    int currentBest = prefs.getInt(recordKey) ?? 0;
    if (counter > currentBest) {
      bestScore = counter;
      await prefs.setInt(recordKey, bestScore);
    }

    int totalReps = prefs.getInt('total_reps') ?? 0;
    await prefs.setInt('total_reps', totalReps + counter); 

    final String? historyString = prefs.getString('history_list');
    List<WorkoutRecord> history = [];
    if (historyString != null) {
      try { history = WorkoutRecord.decode(historyString); } catch (_) {}
    }
    history.insert(0, WorkoutRecord(
      type: currentExercise.name + (currentMode == WorkoutMode.endurance ? " (${totalEnduranceTime}s)" : ""),
      count: counter,
      date: DateTime.now(),
    ));
    await prefs.setString('history_list', WorkoutRecord.encode(history));
  }

  void update(Pose pose) {
    if (currentMode == WorkoutMode.endurance && (!isEnduranceActive || isEnduranceFinished)) return;

    switch (currentExercise) {
      case ExerciseType.squat: _processSquat(pose); break;
      case ExerciseType.pushUp: _processPushUp(pose); break;
      case ExerciseType.plank: _processPlank(pose); break;
      case ExerciseType.jumpingJack: _processJumpingJack(pose); break;
      case ExerciseType.lunge: _processLunge(pose); break;
      case ExerciseType.bicepCurl: _processBicepCurl(pose); break;
      case ExerciseType.sitUp: _processSitUp(pose); break;
    }
    notifyListeners();
  }

  double _smoothAngle(double newAngle) {
    _angleBuffer.add(newAngle);
    if (_angleBuffer.length > _bufferSize) {
      _angleBuffer.removeAt(0);
    }
    return _angleBuffer.reduce((a, b) => a + b) / _angleBuffer.length;
  }

  // --- ЛОГИКА УПРАЖНЕНИЙ ---

  void _processSquat(Pose pose) {
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    // Проверяем видимость каждой стороны
    bool leftVisible = _isVisible([leftHip, leftKnee, leftAnkle]);
    bool rightVisible = _isVisible([rightHip, rightKnee, rightAnkle]);

    // Если ни одна сторона не видна полностью - выходим
    if (!leftVisible && !rightVisible) return;

    // Определяем, какую сторону использовать
    bool useLeft;
    if (leftVisible && rightVisible) {
      // Если видны обе, выбираем ту, где уверенность нейросети выше
      useLeft = (leftHip!.likelihood + leftKnee!.likelihood) > 
                (rightHip!.likelihood + rightKnee!.likelihood);
    } else {
      useLeft = leftVisible;
    }
    
    // Используем '!' смело, так как логика выше гарантирует наличие точек выбранной стороны
    double rawAngle = GeometryUtils.getAngle(
      useLeft ? leftHip! : rightHip!,
      useLeft ? leftKnee! : rightKnee!,
      useLeft ? leftAnkle! : rightAnkle!,
    );

    currentAngle = _smoothAngle(rawAngle);

    if (currentAngle < squatDownThreshold) { 
      state = WorkoutState.down;
      feedback = "Вверх!";
    } else if (currentAngle > squatUpThreshold) {
      if (state == WorkoutState.down) {
        counter++;
        state = WorkoutState.up;
        _feedbackAction("$counter", speak: true, vibration: true);
      } else {
        state = WorkoutState.up;
        feedback = "Садись...";
      }
    }
  }

  void _processPushUp(Pose pose) {
    final lSh = pose.landmarks[PoseLandmarkType.leftShoulder];
    final lEl = pose.landmarks[PoseLandmarkType.leftElbow];
    final lWr = pose.landmarks[PoseLandmarkType.leftWrist];
    final rSh = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rEl = pose.landmarks[PoseLandmarkType.rightElbow];
    final rWr = pose.landmarks[PoseLandmarkType.rightWrist];

    bool leftVisible = _isVisible([lSh, lEl, lWr]);
    bool rightVisible = _isVisible([rSh, rEl, rWr]);

    if (!leftVisible && !rightVisible) return;

    double rawAngle;
    if (leftVisible && rightVisible) {
      // Если видны обе руки, берем среднее для точности
      double angleL = GeometryUtils.getAngle(lSh!, lEl!, lWr!);
      double angleR = GeometryUtils.getAngle(rSh!, rEl!, rWr!);
      rawAngle = (angleL + angleR) / 2;
    } else if (leftVisible) {
      rawAngle = GeometryUtils.getAngle(lSh!, lEl!, lWr!);
    } else {
      rawAngle = GeometryUtils.getAngle(rSh!, rEl!, rWr!);
    }

    currentAngle = _smoothAngle(rawAngle);

    if (currentAngle < pushUpDownThreshold) {
      state = WorkoutState.down;
      feedback = "Жми!";
    } else if (currentAngle > pushUpUpThreshold) {
      if (state == WorkoutState.down) {
        counter++;
        state = WorkoutState.up;
        _feedbackAction("$counter", speak: true, vibration: true);
      } else {
        state = WorkoutState.up;
        feedback = "Вниз...";
      }
    }
  }

  void _processPlank(Pose pose) {
    final lSh = pose.landmarks[PoseLandmarkType.leftShoulder];
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final lKnee = pose.landmarks[PoseLandmarkType.leftKnee];

    if (!_isVisible([lSh, lHip, lKnee])) return;

    currentAngle = _smoothAngle(GeometryUtils.getAngle(lSh!, lHip!, lKnee!));

    bool isStraight = currentAngle > 165.0 && currentAngle < 195.0;

    if (isStraight) {
      if (state != WorkoutState.holding) {
        state = WorkoutState.holding;
        _feedbackAction("Держи!", speak: true);
        _startPlankTimer();
      }
    } else {
      if (state == WorkoutState.holding) {
        state = WorkoutState.neutral;
        _feedbackAction("Выпрямись!", speak: true, vibration: true);
        _stopPlankTimer();
      }
    }
  }

  void _processJumpingJack(Pose pose) {
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rHip = pose.landmarks[PoseLandmarkType.rightHip];
    final lAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];
    final lWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    if (!_isVisible([lHip, rHip, lAnkle, rAnkle, lWrist, rWrist])) return;

    double midHipY = (lHip!.y + rHip!.y) / 2;
    // Используем '!', так как _isVisible проверил wrists
    bool handsUp = lWrist!.y < midHipY && rWrist!.y < midHipY; 
    
    final nose = pose.landmarks[PoseLandmarkType.nose];
    if (nose != null) {
      handsUp = lWrist.y < nose.y && rWrist!.y < nose.y;
    }

    double footDist = (lAnkle!.x - rAnkle!.x).abs();
    double hipWidth = (lHip.x - rHip.x).abs();
    bool feetApart = footDist > (hipWidth * 1.5);
    bool feetClose = footDist < (hipWidth * 1.2);

    if (handsUp && feetApart) {
      state = WorkoutState.up;
      feedback = "Вместе!";
    } else if (!handsUp && feetClose) {
      if (state == WorkoutState.up) {
        counter++;
        state = WorkoutState.down;
        _feedbackAction("$counter", speak: true, vibration: true);
      }
    }
  }

  void _processLunge(Pose pose) {
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final lKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final lAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    bool leftVisible = _isVisible([lHip, lKnee, lAnkle]);
    bool rightVisible = _isVisible([rHip, rKnee, rAnkle]);

    if (!leftVisible && !rightVisible) return;

    double rawAngle;
    if (leftVisible && rightVisible) {
      double angleL = GeometryUtils.getAngle(lHip!, lKnee!, lAnkle!);
      double angleR = GeometryUtils.getAngle(rHip!, rKnee!, rAnkle!);
      // Активная нога та, где угол меньше (согнута)
      rawAngle = angleL < angleR ? angleL : angleR;
    } else if (leftVisible) {
      rawAngle = GeometryUtils.getAngle(lHip!, lKnee!, lAnkle!);
    } else {
      rawAngle = GeometryUtils.getAngle(rHip!, rKnee!, rAnkle!);
    }

    currentAngle = _smoothAngle(rawAngle);

    if (currentAngle < lungeDownThreshold) {
      state = WorkoutState.down;
      feedback = "Вверх!";
    } else if (currentAngle > lungeUpThreshold) {
      if (state == WorkoutState.down) {
        counter++;
        state = WorkoutState.up;
        _feedbackAction("$counter", speak: true, vibration: true);
      } else {
        state = WorkoutState.up;
        feedback = "Шаг...";
      }
    }
  }

  void _processBicepCurl(Pose pose) {
    final lSh = pose.landmarks[PoseLandmarkType.leftShoulder];
    final lEl = pose.landmarks[PoseLandmarkType.leftElbow];
    final lWr = pose.landmarks[PoseLandmarkType.leftWrist];
    final rSh = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rEl = pose.landmarks[PoseLandmarkType.rightElbow];
    final rWr = pose.landmarks[PoseLandmarkType.rightWrist];

    bool leftVisible = _isVisible([lSh, lEl, lWr]);
    bool rightVisible = _isVisible([rSh, rEl, rWr]);

    if (!leftVisible && !rightVisible) return;

    double rawAngle;
    if (leftVisible && rightVisible) {
      // Сравниваем уверенность предплечья, чтобы понять какой рукой делают
      if (lEl!.likelihood > rEl!.likelihood) {
        rawAngle = GeometryUtils.getAngle(lSh!, lEl, lWr!);
      } else {
        rawAngle = GeometryUtils.getAngle(rSh!, rEl, rWr!);
      }
    } else if (leftVisible) {
      rawAngle = GeometryUtils.getAngle(lSh!, lEl!, lWr!);
    } else {
      rawAngle = GeometryUtils.getAngle(rSh!, rEl!, rWr!);
    }

    currentAngle = _smoothAngle(rawAngle);

    if (currentAngle < curlUpThreshold) {
      state = WorkoutState.up;
      feedback = "Опускай";
    } else if (currentAngle > curlDownThreshold) {
      if (state == WorkoutState.up) {
        counter++;
        state = WorkoutState.down;
        _feedbackAction("$counter", speak: true, vibration: true);
      } else {
        state = WorkoutState.down;
        feedback = "Тяни!";
      }
    }
  }

  void _processSitUp(Pose pose) {
    final lSh = pose.landmarks[PoseLandmarkType.leftShoulder];
    final lHip = pose.landmarks[PoseLandmarkType.leftHip];
    final lKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final rSh = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rKnee = pose.landmarks[PoseLandmarkType.rightKnee];

    bool leftVisible = _isVisible([lSh, lHip, lKnee]);
    bool rightVisible = _isVisible([rSh, rHip, rKnee]);

    if (!leftVisible && !rightVisible) return;

    double rawAngle;
    if (leftVisible && rightVisible) {
        // Берем ту сторону, где бедро виднее
        if (lHip!.likelihood > rHip!.likelihood) {
            rawAngle = GeometryUtils.getAngle(lSh!, lHip, lKnee!);
        } else {
            rawAngle = GeometryUtils.getAngle(rSh!, rHip, rKnee!);
        }
    } else if (leftVisible) {
        rawAngle = GeometryUtils.getAngle(lSh!, lHip!, lKnee!);
    } else {
        rawAngle = GeometryUtils.getAngle(rSh!, rHip!, rKnee!);
    }

    currentAngle = _smoothAngle(rawAngle);

    if (currentAngle > sitUpDownThreshold) {
      state = WorkoutState.down;
      feedback = "Подъем!";
    } else if (currentAngle < sitUpUpThreshold) {
      if (state == WorkoutState.down) {
        counter++;
        state = WorkoutState.up;
        _feedbackAction("$counter", speak: true, vibration: true);
      } else {
        state = WorkoutState.up;
        feedback = "Ложись...";
      }
    }
  }

  bool _isVisible(List<PoseLandmark?> landmarks) {
    for (var lm in landmarks) {
      if (lm == null || lm.likelihood < minConfidence) return false;
    }
    return true;
  }

  void _startPlankTimer() {
    _plankTimer?.cancel();
    _plankTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      counter++;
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
    _enduranceTimer?.cancel();
    if (currentMode != WorkoutMode.endurance) saveSessionToHistory();
    
    counter = 0;
    _angleBuffer.clear();
    state = WorkoutState.neutral;
    feedback = "Приготовься";
    currentAngle = 0.0;
    
    enduranceTimeLeft = totalEnduranceTime;
    isEnduranceActive = false;
    isEnduranceFinished = false;
    
    notifyListeners();
  }
  
  @override
  void dispose() {
    if (currentMode != WorkoutMode.endurance) saveSessionToHistory();
    _stopPlankTimer();
    _enduranceTimer?.cancel();
    _tts.stop();
    _audioPlayer.dispose();
    super.dispose();
  }
}