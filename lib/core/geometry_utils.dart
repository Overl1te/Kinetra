import 'dart:math' as math;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Утилиты для геометрических расчетов скелета.
class GeometryUtils {
  /// Считает угол в градусах между тремя точками тела.
  /// [p1] - Первая крайняя точка (например, Бедро)
  /// [p2] - Центральная точка, вершина угла (например, Колено)
  /// [p3] - Вторая крайняя точка (например, Лодыжка)
  static double getAngle(PoseLandmark p1, PoseLandmark p2, PoseLandmark p3) {
    // Вычисляем арктангенс для двух векторов
    final r1 = math.atan2(p3.y - p2.y, p3.x - p2.x);
    final r2 = math.atan2(p1.y - p2.y, p1.x - p2.x);

    // Рассчитываем разницу и переводим радианы в градусы
    double angle = (r1 - r2) * (180.0 / math.pi); 
    
    angle = angle.abs(); // Угол всегда положительный

    // Если угол больше 180, берем внутренний угол
    if (angle > 180.0) {
      angle = 360.0 - angle; 
    }

    return angle;
  }
}