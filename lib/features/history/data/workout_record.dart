import 'dart:convert';

class WorkoutRecord {
  final String type; // "squat", "pushUp", etc.
  final int count;
  final DateTime date;

  WorkoutRecord({required this.type, required this.count, required this.date});

  // Превращаем в строку для сохранения
  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'count': count,
      'date': date.toIso8601String(),
    };
  }

  factory WorkoutRecord.fromMap(Map<String, dynamic> map) {
    return WorkoutRecord(
      type: map['type'],
      count: map['count'],
      date: DateTime.parse(map['date']),
    );
  }

  static String encode(List<WorkoutRecord> list) => json.encode(
        list.map<Map<String, dynamic>>((item) => item.toMap()).toList(),
      );

  static List<WorkoutRecord> decode(String list) =>
      (json.decode(list) as List<dynamic>)
          .map<WorkoutRecord>((item) => WorkoutRecord.fromMap(item))
          .toList();
}