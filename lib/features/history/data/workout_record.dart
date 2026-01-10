import 'dart:convert';

/// Модель записи одной тренировки.
class WorkoutRecord {
  /// Тип упражнения (ключ из enum ExerciseType).
  final String type; 
  /// Количество повторений или секунд.
  final int count;
  /// Дата и время завершения тренировки.
  final DateTime date;

  WorkoutRecord({required this.type, required this.count, required this.date});

  /// Преобразует объект в Map для сохранения.
  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'count': count,
      'date': date.toIso8601String(),
    };
  }

  /// Создает объект из Map.
  factory WorkoutRecord.fromMap(Map<String, dynamic> map) {
    return WorkoutRecord(
      type: map['type'],
      count: map['count'],
      date: DateTime.parse(map['date']),
    );
  }

  /// Кодирует список записей в JSON строку.
  static String encode(List<WorkoutRecord> list) => json.encode(
        list.map<Map<String, dynamic>>((item) => item.toMap()).toList(),
      );

  /// Декодирует JSON строку в список записей.
  static List<WorkoutRecord> decode(String list) =>
      (json.decode(list) as List<dynamic>)
          .map<WorkoutRecord>((item) => WorkoutRecord.fromMap(item))
          .toList();
}