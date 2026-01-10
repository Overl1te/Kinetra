import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/geometry_utils.dart';
import '../../history/data/workout_record.dart';

/// Состояния движения упражнения.
enum WorkoutState { neutral, up, down, holding }

/// Типы поддерживаемых упражнений.
enum ExerciseType { squat, pushUp, plank, jumpingJack, lunge, bicepCurl, sitUp }

/// Режимы тренировки: обычная (на счет) и на выносливость (на время).
enum WorkoutMode { normal, endurance }

/// Основной класс бизнес-логики тренировки.
/// Отвечает за обработку данных ML Kit, подсчет повторений, таймеры и обратную связь.
class WorkoutLogic extends ChangeNotifier {
  // --- Состояние тренировки ---
  int counter = 0;
  int bestScore = 0;
  WorkoutState state = WorkoutState.neutral;
  double currentAngle = 0.0;
  String feedback = "Приготовься";
  
  ExerciseType currentExercise = ExerciseType.squat;
  WorkoutMode currentMode = WorkoutMode.normal;

  // --- Таймеры ---
  Timer? _plankTimer;
  Timer? _enduranceTimer;
  int enduranceTimeLeft = 60; 
  int totalEnduranceTime = 60;
  bool isEnduranceActive = false;
  bool isEnduranceFinished = false;
  
  // --- Сервисы ---
  final FlutterTts _tts = FlutterTts();
  bool _voiceEnabled = true;
  bool _vibrationEnabled = true;

  // --- Анти-дребезг (Debounce) ---
  DateTime _lastRepTime = DateTime.now();
  static const int repCooldown = 800; // Минимальное время между повторениями (мс)

  // --- Константы порогов упражнений (Углы и Вероятности) ---
  static const double squatConfidence = 0.75;
  static const double squatUp = 160.0;   
  static const double squatDown = 100.0; 
  
  static const double pushUpConfidence = 0.40;
  static const double pushUpUp = 150.0;   
  static const double pushUpDown = 110.0;  
  
  static const double lungeDown = 110.0; 
  static const double lungeUp = 160.0;
  
  static const double curlDown = 160.0; 
  static const double curlUp = 50.0;
  
  static const double sitUpDown = 150.0;
  static const double sitUpUp = 80.0;

  WorkoutLogic() {
    _initSettings();
    _initTts();
  }

  /// Инициализация настроек пользователя из памяти.
  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _voiceEnabled = prefs.getBool('enableVoice') ?? true;
    _vibrationEnabled = prefs.getBool('enableVibration') ?? true;
    totalEnduranceTime = prefs.getInt('enduranceDuration') ?? 60;
    
    _loadBestScore();
  }

  /// Загрузка рекорда для текущего упражнения.
  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    String suffix = currentMode == WorkoutMode.endurance ? "_endurance" : "";
    final key = 'best_${currentExercise.name}$suffix';
    bestScore = prefs.getInt(key) ?? 0;
    notifyListeners();
  }

  /// Настройка Text-to-Speech.
  Future<void> _initTts() async {
    try {
      await _tts.setLanguage("ru-RU");
      await _tts.setSpeechRate(0.6);
    } catch (e) {
      debugPrint("TTS Error: $e");
    }
  }

  /// Метод обратной связи: обновляет текст, вибрирует и говорит голосом.
  void _feedbackAction(String text, {bool speak = false, bool vibration = false}) async {
    feedback = text;
    
    if (_vibrationEnabled && vibration) {
      await HapticFeedback.mediumImpact(); 
    }
    
    if (_voiceEnabled && speak) {
      await _tts.speak(text);
    }
  }

  /// Установка текущего упражнения и режима.
  void setExercise(ExerciseType type, WorkoutMode mode) {
    currentExercise = type;
    currentMode = mode;
    
    // Перезагружаем настройки перед стартом на случай изменений
    _initSettings().then((_) {
        reset();
        
        // Логика старта таймера для режима выносливости
        if (currentMode == WorkoutMode.endurance) {
          feedback = "Старт через 3...";
          _feedbackAction("3", speak: true);
          
          Future.delayed(const Duration(seconds: 1), () {
            if (!hasListeners) return;
            feedback = "2...";
            _feedbackAction("2", speak: true);
          });
          
          Future.delayed(const Duration(seconds: 2), () {
            if (!hasListeners) return;
            feedback = "1...";
            _feedbackAction("1", speak: true);
          });
          
          Future.delayed(const Duration(seconds: 3), () {
            if (!hasListeners) return;
            _startEnduranceTimer();
            feedback = "Погнали!";
            _feedbackAction("Старт!", speak: true, vibration: true);
          });
        }
    });
  }

  /// Запуск таймера обратного отсчета для режима выносливости.
  void _startEnduranceTimer() {
    isEnduranceActive = true;
    enduranceTimeLeft = totalEnduranceTime;
    _loadBestScore();
    
    _enduranceTimer?.cancel();
    _enduranceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (enduranceTimeLeft > 0) {
        enduranceTimeLeft--;
        // Оповещения о времени
        if (enduranceTimeLeft == 30) _feedbackAction("30 секунд", speak: true);
        if (enduranceTimeLeft == 10) _feedbackAction("10 секунд!", speak: true);
        if (enduranceTimeLeft <= 5 && enduranceTimeLeft > 0) _feedbackAction("$enduranceTimeLeft", speak: true);
      } else {
        _finishEndurance();
      }
      notifyListeners();
    });
  }

  /// Завершение режима выносливости.
  void _finishEndurance() {
    isEnduranceActive = false;
    isEnduranceFinished = true;
    _enduranceTimer?.cancel();
    _feedbackAction("Время вышло! $counter", speak: true, vibration: true);
    feedback = "Финиш!";
    saveSessionToHistory();
    notifyListeners();
  }

  /// Сохранение сессии в историю, обновление рекордов и стриков.
  Future<void> saveSessionToHistory() async {
    if (counter <= 0) return;
    
    final prefs = await SharedPreferences.getInstance();
    
    // 1. Обновление стрика (серии дней)
    DateTime now = DateTime.now();
    int lastTs = prefs.getInt('last_workout_ts') ?? 0;
    int currentStreak = prefs.getInt('current_streak') ?? 0;
    
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime lastDate = DateTime.fromMillisecondsSinceEpoch(lastTs);
    DateTime lastDateOnly = DateTime(lastDate.year, lastDate.month, lastDate.day);
    DateTime yesterday = today.subtract(const Duration(days: 1));

    if (lastTs == 0) {
      currentStreak = 1; // Первая тренировка
    } else if (!lastDateOnly.isAtSameMomentAs(today)) {
      if (lastDateOnly.isAtSameMomentAs(yesterday)) {
        currentStreak++; // Серия продолжается
      } else {
        currentStreak = 1; // Серия прервана
      }
    }
    await prefs.setInt('current_streak', currentStreak);
    await prefs.setInt('last_workout_ts', now.millisecondsSinceEpoch);

    // 2. Сохранение рекорда
    String suffix = currentMode == WorkoutMode.endurance ? "_endurance" : "";
    String recordKey = 'best_${currentExercise.name}$suffix';
    
    int currentBest = prefs.getInt(recordKey) ?? 0;
    if (counter > currentBest) {
      bestScore = counter;
      await prefs.setInt(recordKey, bestScore);
    }

    // 3. Обновление общего счетчика повторений
    int totalReps = prefs.getInt('total_reps') ?? 0;
    await prefs.setInt('total_reps', totalReps + counter); 

    // 4. Добавление записи в историю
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

  /// Основной метод обновления состояния на основе данных ML Kit.
  void update(Pose pose) {
    // Если режим выносливости не активен или закончен - игнорируем позу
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

  /// Логика обработки приседаний.
  void _processSquat(Pose pose) {
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftHip == null || leftKnee == null || leftAnkle == null || 
        rightHip == null || rightKnee == null || rightAnkle == null) {return;}

    // Определяем, какая сторона лучше видна
    bool isLeft = leftHip.likelihood > 0.6; 
    final hip = isLeft ? leftHip : rightHip;
    final knee = isLeft ? leftKnee : rightKnee;
    final ankle = isLeft ? leftAnkle : rightAnkle;
    
    if (knee.likelihood < squatConfidence) return;

    currentAngle = GeometryUtils.getAngle(hip, knee, ankle);

    // Фаза "Внизу" (присед)
    if (currentAngle < squatDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Вверх!", vibration: true);
      }
    } 
    // Фаза "Вверху" (встал)
    else if (currentAngle > squatUp) {
      if (state == WorkoutState.down) {
        if (DateTime.now().difference(_lastRepTime).inMilliseconds > repCooldown) {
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

  /// Логика обработки отжиманий.
  void _processPushUp(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    if (leftShoulder == null || leftElbow == null || leftWrist == null || 
        rightShoulder == null || rightElbow == null || rightWrist == null) {return;}

    // Выбираем сторону с большей вероятностью распознавания
    final shoulder = leftShoulder.likelihood > rightShoulder.likelihood ? leftShoulder : rightShoulder;
    final elbow = leftShoulder.likelihood > rightShoulder.likelihood ? leftElbow : rightElbow;
    final wrist = leftShoulder.likelihood > rightShoulder.likelihood ? leftWrist : rightWrist;

    if (elbow.likelihood < pushUpConfidence) return;

    currentAngle = GeometryUtils.getAngle(shoulder, elbow, wrist);

    // Внизу (согнутые руки)
    if (currentAngle < pushUpDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Жми!", vibration: true);
      }
    } 
    // Вверху (прямые руки)
    else if (currentAngle > pushUpUp) {
      if (state == WorkoutState.down) {
         if (DateTime.now().difference(_lastRepTime).inMilliseconds > repCooldown) {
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

  /// Логика обработки планки.
  void _processPlank(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    
    if (leftShoulder == null || leftHip == null || leftKnee == null) return;
    if (leftShoulder.likelihood < 0.6) return;

    currentAngle = GeometryUtils.getAngle(leftShoulder, leftHip, leftKnee);

    // Прямая спина
    if (currentAngle > 165.0) { 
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

  /// Логика обработки прыжков (Jumping Jacks).
  void _processJumpingJack(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftShoulder == null || rightShoulder == null || leftWrist == null || 
        rightWrist == null || leftAnkle == null || rightAnkle == null) {
      return; 
    }

    // Руки выше плеч
    bool handsUp = (leftWrist.y < leftShoulder.y) && (rightWrist.y < rightShoulder.y);
    // Ноги шире плеч
    double feetDistance = (leftAnkle.x - rightAnkle.x).abs();
    double shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    bool feetApart = feetDistance > (shoulderWidth * 1.3);

    // Фаза "Звезда" (Руки вверх, ноги врозь)
    if (handsUp && feetApart) {
      if (state != WorkoutState.up) {
        state = WorkoutState.up;
        feedback = "Вместе!";
      }
    } 
    // Фаза "Солдатик" (Руки вниз, ноги вместе)
    else {
      bool handsDown = (leftWrist.y > leftShoulder.y) && (rightWrist.y > rightShoulder.y);
      bool feetClose = feetDistance < (shoulderWidth * 1.2);
      
      if (handsDown && feetClose && state == WorkoutState.up) {
         if (DateTime.now().difference(_lastRepTime).inMilliseconds > 600) { // Меньший кулдаун для прыжков
            counter++;
            _lastRepTime = DateTime.now();
            state = WorkoutState.down;
            _feedbackAction("$counter", speak: true, vibration: true);
         }
      }
    }
  }

  /// Логика обработки выпадов.
  void _processLunge(Pose pose) {
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];
    final rightAnkle = pose.landmarks[PoseLandmarkType.rightAnkle];

    if (leftHip == null || leftKnee == null || leftAnkle == null ||
        rightHip == null || rightKnee == null || rightAnkle == null) {
      return;
    }

    double leftAngle = GeometryUtils.getAngle(leftHip, leftKnee, leftAnkle);
    double rightAngle = GeometryUtils.getAngle(rightHip, rightKnee, rightAnkle);
    
    // Работаем с ногой, которая согнута сильнее (активная нога)
    double workingAngle = leftAngle < rightAngle ? leftAngle : rightAngle;
    currentAngle = workingAngle;

    // Внизу (выпад)
    if (workingAngle < lungeDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Вверх!", vibration: true);
      }
    } 
    // Вверху (стоя)
    else if (workingAngle > lungeUp) {
      if (state == WorkoutState.down) {
         if (DateTime.now().difference(_lastRepTime).inMilliseconds > repCooldown) {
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

  /// Логика обработки бицепса.
  void _processBicepCurl(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = pose.landmarks[PoseLandmarkType.rightElbow];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];

    if (leftShoulder == null || leftElbow == null || leftWrist == null ||
        rightShoulder == null || rightElbow == null || rightWrist == null) {return;}

    double leftAngle = GeometryUtils.getAngle(leftShoulder, leftElbow, leftWrist);
    double rightAngle = GeometryUtils.getAngle(rightShoulder, rightElbow, rightWrist);
    
    bool isLeftVisible = leftElbow.likelihood > rightElbow.likelihood;
    double activeAngle = isLeftVisible ? leftAngle : rightAngle;
    currentAngle = activeAngle;

    // Рука выпрямлена
    if (activeAngle > curlDown) {
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Тяни!", vibration: true);
      }
    } 
    // Рука согнута
    else if (activeAngle < curlUp) {
      if (state == WorkoutState.down) {
         if (DateTime.now().difference(_lastRepTime).inMilliseconds > repCooldown) {
            counter++;
            _lastRepTime = DateTime.now();
            state = WorkoutState.up;
            _feedbackAction("$counter", speak: true, vibration: true);
         }
      } else {
        state = WorkoutState.up;
        feedback = "Опускай...";
      }
    }
  }

  /// Логика обработки пресса (Sit-ups).
  void _processSitUp(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    final rightKnee = pose.landmarks[PoseLandmarkType.rightKnee];

    if (leftShoulder == null || leftHip == null || leftKnee == null ||
        rightShoulder == null || rightHip == null || rightKnee == null) {return;}

    bool isLeft = leftHip.likelihood > rightHip.likelihood;
    final shoulder = isLeft ? leftShoulder : rightShoulder;
    final hip = isLeft ? leftHip : rightHip;
    final knee = isLeft ? leftKnee : rightKnee;

    if (hip.likelihood < 0.5) return;

    // Угол между плечом, тазом и коленом
    currentAngle = GeometryUtils.getAngle(shoulder, hip, knee);

    // Лежим на спине
    if (currentAngle > sitUpDown) { 
      if (state == WorkoutState.up || state == WorkoutState.neutral) {
        state = WorkoutState.down;
        _feedbackAction("Вверх!", vibration: true);
      }
    } 
    // Сели
    else if (currentAngle < sitUpUp) { 
      if (state == WorkoutState.down) {
         if (DateTime.now().difference(_lastRepTime).inMilliseconds > repCooldown) {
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

  // --- Утилиты таймера планки ---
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

  /// Сброс состояния тренировки.
  void reset() {
    _stopPlankTimer();
    _enduranceTimer?.cancel();
    if (currentMode != WorkoutMode.endurance) saveSessionToHistory(); 
    
    counter = 0;
    enduranceTimeLeft = 60;
    isEnduranceActive = false;
    isEnduranceFinished = false;
    state = WorkoutState.neutral;
    feedback = "Приготовься";
    currentAngle = 0.0;
    notifyListeners();
  }
  
  @override
  void dispose() {
    if (currentMode != WorkoutMode.endurance) saveSessionToHistory();
    _stopPlankTimer();
    _enduranceTimer?.cancel();
    _tts.stop();
    super.dispose();
  }
}