import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Класс управления настройками приложения.
/// Хранит состояние (голос, вибрация, таймер) и сохраняет его в SharedPreferences.
class SettingsLogic extends ChangeNotifier {
  bool enableVoice = true;
  bool enableVibration = true;
  bool showSkeleton = false;
  int enduranceDuration = 60; 
  String version = "";

  SettingsLogic() {
    _loadSettings();
  }

  /// Загрузка сохраненных настроек и версии приложения.
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    enableVoice = prefs.getBool('enableVoice') ?? true;
    enableVibration = prefs.getBool('enableVibration') ?? true;
    showSkeleton = prefs.getBool('showSkeleton') ?? false;
    enduranceDuration = prefs.getInt('enduranceDuration') ?? 60;

    final packageInfo = await PackageInfo.fromPlatform();
    version = packageInfo.version; 
    
    notifyListeners();
  }

  /// Переключение голосового помощника.
  Future<void> toggleVoice(bool value) async {
    enableVoice = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableVoice', value);
    notifyListeners();
  }

  /// Переключение вибрации.
  Future<void> toggleVibration(bool value) async {
    enableVibration = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableVibration', value);
    notifyListeners();
  }

  /// Переключение отображения скелета.
  Future<void> toggleSkeleton(bool value) async {
    showSkeleton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showSkeleton', value);
    notifyListeners();
  }

  /// Установка времени таймера выносливости.
  Future<void> setEnduranceDuration(int value) async {
    enduranceDuration = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('enduranceDuration', value);
    notifyListeners();
  }
}