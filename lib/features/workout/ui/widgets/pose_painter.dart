import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../../logic/workout_logic.dart';

class PosePainter extends CustomPainter {
  final Pose? pose;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool isFrontCamera;
  final ExerciseType currentExercise;
  final bool showSkeleton; // 👈 Новый флаг

  PosePainter(
    this.pose, 
    this.imageSize, 
    this.rotation, 
    this.isFrontCamera, 
    this.currentExercise,
    this.showSkeleton // 👈 В конструктор
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (pose == null) return;

    final paintLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.white.withValues(alpha: 0.6);

    final paintPoint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.redAccent;

    // --- Функции трансляции координат (те же) ---
    double translateX(double x, InputImageRotation rotation, Size size, Size absoluteImageSize) {
      switch (rotation) {
        case InputImageRotation.rotation90deg:
        case InputImageRotation.rotation270deg:
          double result = x * size.width / (Platform.isIOS ? absoluteImageSize.width : absoluteImageSize.height);
          if (isFrontCamera) return size.width - result;
          return result;
        default:
          return x * size.width / absoluteImageSize.width;
      }
    }

    double translateY(double y, InputImageRotation rotation, Size size, Size absoluteImageSize) {
      switch (rotation) {
        case InputImageRotation.rotation90deg:
        case InputImageRotation.rotation270deg:
          return y * size.height / (Platform.isIOS ? absoluteImageSize.height : absoluteImageSize.width);
        default:
          return y * size.height / absoluteImageSize.height;
      }
    }

    Offset getOffset(PoseLandmark landmark) {
      return Offset(
        translateX(landmark.x, rotation, size, imageSize),
        translateY(landmark.y, rotation, size, imageSize),
      );
    }

    void paintLineBetween(PoseLandmarkType type1, PoseLandmarkType type2) {
      final p1 = pose!.landmarks[type1];
      final p2 = pose!.landmarks[type2];
      if (p1 != null && p2 != null && p1.likelihood > 0.5 && p2.likelihood > 0.5) {
        canvas.drawLine(getOffset(p1), getOffset(p2), paintLine);
      }
    }

    // --- РИСУЕМ СКЕЛЕТ ТОЛЬКО ЕСЛИ ВКЛЮЧЕНО ---
    if (showSkeleton) {
      // Руки
      paintLineBetween(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow);
      paintLineBetween(PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist);
      paintLineBetween(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow);
      paintLineBetween(PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist);
      // Тело
      paintLineBetween(PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip);
      paintLineBetween(PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip);
      paintLineBetween(PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
      paintLineBetween(PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
      // Ноги
      paintLineBetween(PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee);
      paintLineBetween(PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle);
      paintLineBetween(PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee);
      paintLineBetween(PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle);
      
      // Точки
      pose!.landmarks.forEach((_, landmark) {
        if (landmark.likelihood > 0.5) {
          canvas.drawCircle(getOffset(landmark), 5, paintPoint);
        }
      });
    }

    // --- УМНАЯ ДУГА (Рисуем всегда или по желанию) ---
    void drawAngleArc(PoseLandmark p1, PoseLandmark p2, PoseLandmark p3) {
      if (p1.likelihood < 0.5 || p2.likelihood < 0.5 || p3.likelihood < 0.5) return;
      final center = getOffset(p2);
      canvas.drawCircle(center, 8, Paint()..color = Colors.greenAccent);
      canvas.drawCircle(center, 12, Paint()..color = Colors.greenAccent.withValues(alpha: 0.3)..style = PaintingStyle.stroke..strokeWidth=2);
      // Линии угла рисуем даже если скелет выключен, чтобы видеть геометрию упражнения
      canvas.drawLine(getOffset(p1), center, paintLine..color = Colors.greenAccent);
      canvas.drawLine(getOffset(p3), center, paintLine..color = Colors.greenAccent);
    }

    // Рисуем дугу в зависимости от упражнения
    if (currentExercise == ExerciseType.squat) {
      final leftHip = pose!.landmarks[PoseLandmarkType.leftHip];
      final leftKnee = pose!.landmarks[PoseLandmarkType.leftKnee];
      final leftAnkle = pose!.landmarks[PoseLandmarkType.leftAnkle];
      final rightHip = pose!.landmarks[PoseLandmarkType.rightHip];
      final rightKnee = pose!.landmarks[PoseLandmarkType.rightKnee];
      final rightAnkle = pose!.landmarks[PoseLandmarkType.rightAnkle];

      if (leftKnee != null && leftHip != null && leftAnkle != null && leftKnee.likelihood > 0.8) {
         drawAngleArc(leftHip, leftKnee, leftAnkle);
      } else if (rightKnee != null && rightHip != null && rightAnkle != null) {
         drawAngleArc(rightHip, rightKnee, rightAnkle);
      }
    } else if (currentExercise == ExerciseType.pushUp) {
      final leftShoulder = pose!.landmarks[PoseLandmarkType.leftShoulder];
      final leftElbow = pose!.landmarks[PoseLandmarkType.leftElbow];
      final leftWrist = pose!.landmarks[PoseLandmarkType.leftWrist];
      if (leftElbow != null && leftShoulder != null && leftWrist != null && leftElbow.likelihood > 0.6) {
         drawAngleArc(leftShoulder, leftElbow, leftWrist);
      }
    } else if (currentExercise == ExerciseType.plank) {
      // Для планки рисуем угол бедра
      final leftShoulder = pose!.landmarks[PoseLandmarkType.leftShoulder];
      final leftHip = pose!.landmarks[PoseLandmarkType.leftHip];
      final leftKnee = pose!.landmarks[PoseLandmarkType.leftKnee];
      if (leftHip != null && leftShoulder != null && leftKnee != null && leftHip.likelihood > 0.6) {
         drawAngleArc(leftShoulder, leftHip, leftKnee);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) {
    return oldDelegate.pose != pose || oldDelegate.showSkeleton != showSkeleton;
  }
}