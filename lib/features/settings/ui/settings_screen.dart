import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/settings_logic.dart';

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
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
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
                  subtitle: "Показывать линии тела на экране",
                  value: settings.showSkeleton,
                  onChanged: settings.toggleSkeleton,
                  icon: Icons.accessibility,
                ),
                // Можно добавить настройку показа скелета, если прокинем её в Painter
              ],
            );
          },
        ),
      ),
    );
  }
}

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
        // ignore: deprecated_member_use
        activeColor: Colors.greenAccent,
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: TextStyle(color: Colors.grey[500])),
        secondary: Icon(icon, color: Colors.white70),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}