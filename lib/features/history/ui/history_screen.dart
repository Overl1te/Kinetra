import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/workout_record.dart';

/// Экран истории. Показывает список всех сохраненных сессий.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<WorkoutRecord> history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  /// Загрузка истории из памяти.
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? historyString = prefs.getString('history_list');
    if (historyString != null) {
      setState(() {
        history = WorkoutRecord.decode(historyString);
      });
    }
  }

  /// Полная очистка истории.
  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('history_list');
    setState(() {
      history = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("ИСТОРИЯ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _clearHistory,
          )
        ],
      ),
      body: history.isEmpty 
          ? const Center(child: Text("Пока пусто...", style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final record = history[index];
                return Card(
                  color: Colors.grey[900],
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: _getIcon(record.type),
                    title: Text(
                      _getName(record.type),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      "${record.date.year}-${record.date.month}-${record.date.day} ${record.date.hour}:${record.date.minute}",
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                    trailing: Text(
                      record.type.contains('plank') ? "${record.count} сек" : "${record.count} раз",
                      style: const TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
    );
  }

  /// Иконка для списка истории.
  Icon _getIcon(String type) {
    if (type.contains('squat')) return const Icon(Icons.accessibility_new, color: Colors.green);
    if (type.contains('pushUp')) return const Icon(Icons.fitness_center, color: Colors.orange);
    if (type.contains('plank')) return const Icon(Icons.timer, color: Colors.blue);
    if (type.contains('jumpingJack')) return const Icon(Icons.nordic_walking, color: Colors.purple);
    if (type.contains('lunge')) return const Icon(Icons.directions_walk, color: Colors.red);
    return const Icon(Icons.sports, color: Colors.white);
  }

  /// Человекочитаемое название.
  String _getName(String type) {
    if (type.contains('squat')) return "Приседания";
    if (type.contains('pushUp')) return "Отжимания";
    if (type.contains('plank')) return "Планка";
    if (type.contains('jumpingJack')) return "Прыжки";
    if (type.contains('lunge')) return "Выпады";
    if (type.contains('bicepCurl')) return "Бицепс";
    if (type.contains('sitUp')) return "Пресс";
    return type;
  }
}