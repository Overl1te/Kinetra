import 'dart:io';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Вспомогательный класс для работы с камерой и ML Kit.
class CameraUtils {
  /// Переводит угол поворота устройства (в градусах) в enum [InputImageRotation],
  /// который понятен для ML Kit.
  static InputImageRotation rotationIntToImageRotation(int rotation) {
    switch (rotation) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  /// Возвращает правильный формат изображения в зависимости от платформы.
  /// [nv21] для Android, [bgra8888] для iOS.
  static InputImageFormat? platformFormat(InputImageFormat format) {
    if (Platform.isAndroid && format == InputImageFormat.nv21) return format;
    if (Platform.isIOS && format == InputImageFormat.bgra8888) return format;
    return null;
  }
}