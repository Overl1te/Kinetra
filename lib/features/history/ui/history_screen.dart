import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Добавь intl в pubspec.yaml если хочешь красивые даты, или используй .toString()
import '../data/workout_record.dart';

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

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? historyString = prefs.getString('history_list');
    if (historyString != null) {
      setState(() {
        history = WorkoutRecord.decode(historyString);
      });
    }
  }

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
                      record.type == 'plank' ? "${record.count} сек" : "${record.count} раз",
                      style: const TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Icon _getIcon(String type) {
    switch (type) {
      case 'squat': return const Icon(Icons.accessibility_new, color: Colors.green);
      case 'pushUp': return const Icon(Icons.fitness_center, color: Colors.orange);
      case 'plank': return const Icon(Icons.timer, color: Colors.blue);
      case 'jumpingJack': return const Icon(Icons.nordic_walking, color: Colors.purple); // Иконка прыжка
      case 'lunge': return const Icon(Icons.directions_walk, color: Colors.red);
      default: return const Icon(Icons.sports, color: Colors.white);
    }
  }

  String _getName(String type) {
    switch (type) {
      case 'squat': return "Приседания";
      case 'pushUp': return "Отжимания";
      case 'plank': return "Планка";
      case 'jumpingJack': return "Прыжки (Jacks)";
      case 'lunge': return "Выпады";
      default: return type;
    }
  }
}