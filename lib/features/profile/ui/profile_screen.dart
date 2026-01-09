import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int totalReps = 0;
  // Рекорды
  int squatRecord = 0;
  int pushUpRecord = 0;
  int plankRecord = 0;
  int jumpingJackRecord = 0;
  int lungeRecord = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      totalReps = prefs.getInt('total_reps') ?? 0;
      
      squatRecord = prefs.getInt('best_squat') ?? 0;
      pushUpRecord = prefs.getInt('best_pushUp') ?? 0;
      plankRecord = prefs.getInt('best_plank') ?? 0;
      jumpingJackRecord = prefs.getInt('best_jumpingJack') ?? 0;
      lungeRecord = prefs.getInt('best_lunge') ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("ПРОФИЛЬ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView( // Добавили скролл, так как элементов много
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 50,
              backgroundColor: Colors.grey,
              child: Icon(Icons.person, size: 50, color: Colors.white),
            ),
            const SizedBox(height: 20),
            const Text("Атлет", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            
            _StatCard(title: "ВСЕГО АКТИВНОСТИ", value: "$totalReps", color: Colors.blueAccent),
            const SizedBox(height: 25),
            
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("РЕКОРДЫ", style: TextStyle(color: Colors.white54, fontSize: 14, letterSpacing: 1.5)),
            ),
            const SizedBox(height: 10),

            _StatCard(title: "ПРИСЕДАНИЯ", value: "$squatRecord", color: Colors.greenAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ОТЖИМАНИЯ", value: "$pushUpRecord", color: Colors.orangeAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ПЛАНКА (сек)", value: "$plankRecord", color: Colors.cyanAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ПРЫЖКИ", value: "$jumpingJackRecord", color: Colors.purpleAccent),
            const SizedBox(height: 10),
            _StatCard(title: "ВЫПАДЫ", value: "$lungeRecord", color: Colors.redAccent),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold)),
          Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}