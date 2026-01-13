import 'dart:async';
import 'package:pedometer/pedometer.dart';
import '../db/database.dart';

class StepService {
  static int _startSteps = 0;
  static bool _initialized = false;

  static String get today => DateTime.now().toIso8601String().substring(0, 10);

  // ================= INIT =================
  static Future<void> init() async {
    if (_initialized) return;

    final db = await DatabaseHelper.getDatabase();

    final result = await db.query(
      'steps',
      where: 'date = ?',
      whereArgs: [today],
    );

    final currentTotalSteps = await _getCurrentSteps();

    if (result.isEmpty) {
      // Gün ilk kez açılıyor
      _startSteps = currentTotalSteps;

      await db.insert('steps', {
        'date': today,
        'steps': 0,
        'distance': 0.0,
        'calories': 0.0,
        'stairs': 0,
      });
    } else {
      // Gün devam ediyor
      _startSteps = currentTotalSteps - (result.first['steps'] as int);
    }

    _initialized = true;
  }

  // ================= STREAM =================
  static Stream<int> stepStream() {
    return Pedometer.stepCountStream.map((event) {
      final steps = event.steps - _startSteps;
      return steps < 0 ? 0 : steps;
    });
  }

  // ================= SENSOR READ =================
  static Future<int> _getCurrentSteps() async {
    final event = await Pedometer.stepCountStream.first;
    return event.steps;
  }
}
