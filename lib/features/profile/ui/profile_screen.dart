// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../history/data/workout_record.dart';

/// Экран профиля пользователя.
/// Отображает статистику, ранг, графики активности и рекорды.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int totalReps = 0;
  int currentStreak = 0;
  
  // Рекорды по упражнениям
  int squatRecord = 0;
  int pushUpRecord = 0;
  int plankRecord = 0;
  int jumpingJackRecord = 0;
  int lungeRecord = 0;
  int bicepCurlRecord = 0;
  int sitUpRecord = 0;

  // Данные для графика (активность за последние 7 дней)
  List<int> weeklyActivity = List.filled(7, 0);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Загрузка данных из SharedPreferences и обработка истории.
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Загрузка и декодирование истории
    final String? historyString = prefs.getString('history_list');
    List<WorkoutRecord> history = [];
    if (historyString != null) {
      try { history = WorkoutRecord.decode(historyString); } catch (_) {}
    }
    
    // Расчет активности за неделю
    List<int> activity = List.filled(7, 0);
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);

    for (var record in history) {
      DateTime recordDate = DateTime(record.date.year, record.date.month, record.date.day);
      final difference = today.difference(recordDate).inDays;
      
      // Если запись была в пределах последних 7 дней
      if (difference >= 0 && difference < 7) {
        activity[6 - difference] += record.count; 
      }
    }

    setState(() {
      totalReps = prefs.getInt('total_reps') ?? 0;
      currentStreak = prefs.getInt('current_streak') ?? 0;
      weeklyActivity = activity;
      
      squatRecord = prefs.getInt('best_squat') ?? 0;
      pushUpRecord = prefs.getInt('best_pushUp') ?? 0;
      plankRecord = prefs.getInt('best_plank') ?? 0;
      jumpingJackRecord = prefs.getInt('best_jumpingJack') ?? 0;
      lungeRecord = prefs.getInt('best_lunge') ?? 0;
      bicepCurlRecord = prefs.getInt('best_bicepCurl') ?? 0;
      sitUpRecord = prefs.getInt('best_sitUp') ?? 0;
    });
  }

  /// Определение звания пользователя на основе общего количества повторений.
  Map<String, dynamic> _getRank() {
    if (totalReps < 50) return {'title': "НОВИЧОК", 'icon': Icons.accessibility_new, 'color': Colors.grey};
    if (totalReps < 200) return {'title': "ЛЮБИТЕЛЬ", 'icon': Icons.directions_run, 'color': Colors.green};
    if (totalReps < 500) return {'title': "АТЛЕТ", 'icon': Icons.fitness_center, 'color': Colors.blue};
    if (totalReps < 1000) return {'title': "МАШИНА", 'icon': Icons.flash_on, 'color': Colors.orange};
    return {'title': "КИБОРГ", 'icon': Icons.android, 'color': Colors.redAccent};
  }

  @override
  Widget build(BuildContext context) {
    final rank = _getRank();

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("ПРОФИЛЬ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Аватар и Ранг
            CircleAvatar(
              radius: 60,
              backgroundColor: (rank['color'] as Color).withOpacity(0.2),
              child: Icon(rank['icon'], size: 60, color: rank['color']),
            ),
            const SizedBox(height: 20),
            
            Text(
              rank['title'], 
              style: TextStyle(
                color: rank['color'], 
                fontSize: 28, 
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                shadows: [Shadow(color: (rank['color'] as Color).withOpacity(0.5), blurRadius: 10)]
              )
            ),
            const SizedBox(height: 10),
            const Text("Ваш текущий уровень", style: TextStyle(color: Colors.white54, fontSize: 14)),
            
            const SizedBox(height: 20),

            // Плашка текущей серии (Streak)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.orangeAccent.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.orangeAccent, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    "$currentStreak ДНЕЙ ПОДРЯД",
                    style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            
            // График активности
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(bottom: 10, left: 5),
                child: Text("АКТИВНОСТЬ (7 ДНЕЙ)", style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            Container(
              height: 200,
              padding: const EdgeInsets.fromLTRB(10, 20, 10, 0),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(20),
              ),
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true, 
                        getTitlesWidget: _bottomTitles,
                        reservedSize: 30,
                      )
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: _generateBarGroups(),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBgColor: Colors.black87,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toInt()}',
                          const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
            
            _StatCard(title: "ВСЕГО АКТИВНОСТИ", value: "$totalReps", color: Colors.white),
            const SizedBox(height: 25),
            
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("РЕКОРДЫ", style: TextStyle(color: Colors.white54, fontSize: 14, letterSpacing: 1.5)),
            ),
            const SizedBox(height: 15),

            _StatCard(title: "ПРИСЕДАНИЯ", value: "$squatRecord", color: Colors.greenAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ОТЖИМАНИЯ", value: "$pushUpRecord", color: Colors.orangeAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ПЛАНКА (сек)", value: "$plankRecord", color: Colors.cyanAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ПРЫЖКИ", value: "$jumpingJackRecord", color: Colors.purpleAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ВЫПАДЫ", value: "$lungeRecord", color: Colors.redAccent),
            const SizedBox(height: 10),
            _StatCard(title: "БИЦЕПС", value: "$bicepCurlRecord", color: Colors.yellowAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ПРЕСС", value: "$sitUpRecord", color: Colors.pinkAccent),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  /// Создает данные для столбчатой диаграммы.
  List<BarChartGroupData> _generateBarGroups() {
    double maxVal = 10; 
    if (weeklyActivity.isNotEmpty) {
      int maxInList = weeklyActivity.reduce((curr, next) => curr > next ? curr : next);
      if (maxInList > maxVal) maxVal = maxInList.toDouble();
    }
    maxVal += 5;

    List<BarChartGroupData> groups = [];
    for (int i = 0; i < 7; i++) {
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: weeklyActivity[i].toDouble(),
              color: weeklyActivity[i] > 0 ? Colors.greenAccent : Colors.white10,
              width: 16,
              borderRadius: BorderRadius.circular(4),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxVal,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ],
        ),
      );
    }
    return groups;
  }

  /// Генерация подписей дней под графиком.
  Widget _bottomTitles(double value, TitleMeta meta) {
    const style = TextStyle(color: Colors.grey, fontSize: 10);
    Widget text;
    int index = value.toInt();
    
    if (index == 6) {
      text = const Text('СЕГ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10));
    } else {
      text = Text('${6 - index}д', style: style);
    }
    
    return SideTitleWidget(axisSide: meta.axisSide, child: text);
  }
}

/// Виджет для отображения статистики (карточка с названием и значением).
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 5, offset: const Offset(0, 4))
        ]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold, fontSize: 13)),
          Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}