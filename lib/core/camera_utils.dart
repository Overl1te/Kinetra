import 'dart:io';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class CameraUtils {
  // Перевод ориентации устройства в понятный ML Kit формат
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

  // Получение правильного формата байтов (NV21 для Android, BGRA для iOS)
  static InputImageFormat? platformFormat(InputImageFormat format) {
    if (Platform.isAndroid && format == InputImageFormat.nv21) return format;
    if (Platform.isIOS && format == InputImageFormat.bgra8888) return format;
    return null;
  }
}