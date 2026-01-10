// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/settings_logic.dart';
import 'about_screen.dart';

/// Экран настроек приложения.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("НАСТРОЙКИ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ChangeNotifierProvider(
        create: (_) => SettingsLogic(),
        child: Consumer<SettingsLogic>(
          builder: (context, settings, _) {
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Переключатели
                      _SwitchTile(
                        title: "Голосовой тренер",
                        subtitle: "Озвучивать счет и команды",
                        value: settings.enableVoice,
                        onChanged: settings.toggleVoice,
                        icon: Icons.record_voice_over,
                      ),
                      _SwitchTile(
                        title: "Вибрация",
                        subtitle: "Тактильный отклик при счете",
                        value: settings.enableVibration,
                        onChanged: settings.toggleVibration,
                        icon: Icons.vibration,
                      ),
                      _SwitchTile(
                        title: "Скелет",
                        subtitle: "Показывать линии тела",
                        value: settings.showSkeleton,
                        onChanged: settings.toggleSkeleton,
                        icon: Icons.accessibility,
                      ),
                      
                      const SizedBox(height: 10),
                      
                      // Настройка таймера для режима выносливости
                      Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.timer, color: Colors.white70),
                                SizedBox(width: 15),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Таймер выносливости", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text("Длительность раунда", style: TextStyle(color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                            DropdownButton<int>(
                              value: settings.enduranceDuration,
                              dropdownColor: Colors.grey[850],
                              underline: Container(),
                              icon: const Icon(Icons.arrow_drop_down, color: Colors.greenAccent),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              items: const [
                                DropdownMenuItem(value: 30, child: Text("30 сек")),
                                DropdownMenuItem(value: 60, child: Text("60 сек")),
                                DropdownMenuItem(value: 90, child: Text("90 сек")),
                              ],
                              onChanged: (val) {
                                if (val != null) settings.setEnduranceDuration(val);
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      
                      // Кнопка "О приложении"
                      _ActionTile(
                        title: "О приложении",
                        icon: Icons.info_outline,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
                      ),
                    ],
                  ),
                ),
                
                // Версия
                Padding(
                  padding: const EdgeInsets.only(bottom: 30.0, top: 10),
                  child: Text(
                    "Версия ${settings.version}",
                    style: TextStyle(color: Colors.grey[700], fontSize: 14),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Виджет элемента списка с переключателем.
class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final Function(bool) onChanged;
  final IconData icon;

  const _SwitchTile({
    required this.title, required this.subtitle, required this.value, 
    required this.onChanged, required this.icon
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
      ),
      child: SwitchListTile(
        activeColor: Colors.greenAccent,
        tileColor: Colors.transparent,
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey[500])),
        secondary: Icon(icon, color: Colors.white70),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

/// Виджет элемента списка с кнопкой-стрелкой.
class _ActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionTile({required this.title, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: Colors.white70),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white30),
      ),
    );
  }
}