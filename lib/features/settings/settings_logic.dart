import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsLogic extends ChangeNotifier {
  bool enableVoice = true;
  bool enableVibration = true;
  bool showSkeleton = true;

  SettingsLogic() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    enableVoice = prefs.getBool('enableVoice') ?? true;
    enableVibration = prefs.getBool('enableVibration') ?? true;
    showSkeleton = prefs.getBool('showSkeleton') ?? true;
    notifyListeners();
  }

  Future<void> toggleVoice(bool value) async {
    enableVoice = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableVoice', value);
    notifyListeners();
  }

  Future<void> toggleVibration(bool value) async {
    enableVibration = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enableVibration', value);
    notifyListeners();
  }

  Future<void> toggleSkeleton(bool value) async {
    showSkeleton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showSkeleton', value);
    notifyListeners();
  }
}