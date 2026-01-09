import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class GeometryUtils {
  /// Считает угол в градусах между тремя точками.
  /// [p1] - Начальная точка (например, Бедро)
  /// [p2] - Центральная точка (вершина угла, например, Колено)
  /// [p3] - Конечная точка (например, Лодыжка)
  static double getAngle(PoseLandmark p1, PoseLandmark p2, PoseLandmark p3) {
    final r1 = math.atan2(p3.y - p2.y, p3.x - p2.x);
    final r2 = math.atan2(p1.y - p2.y, p1.x - p2.x);

    double angle = (r1 - r2) * (180.0 / math.pi); // Перевод в градусы
    
    angle = angle.abs(); // Угол не может быть отрицательным

    if (angle > 180.0) {
      angle = 360.0 - angle; // Берем меньший угол
    }

    return angle;
  }
}