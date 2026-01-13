import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static Database? _db;

  static Future<Database> getDatabase() async {
    if (_db != null) return _db!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'health.db');

    _db = await openDatabase(
      path,
      version: 4,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );

    return _db!;
  }

  // ---------------- CREATE TABLES ----------------
  static Future<void> _createTables(Database db, int version) async {
    await _createProfileTable(db);
    await _createWaterTable(db);
    await _createMoodTable(db);
    await _createStepsTable(db);
    await _createSkinTable(db);
    await _createPeriodTable(db);
    await _createSleepTable(db);
    await _createStressTable(db);
    await _createMedicineTable(db);
    await _createBloodPressureTable(db);
    await _createBloodSugarTable(db);
    await _createBodyTemperatureTable(db);
    await _createPmsTable(db);
    await _createPregnancyTable(db);
    await _createPregnancyWeightTable(db);
    await _createPregnancyNotesTable(db);
    await _createPregnancySymptomsTable(db);
    await _createDoctorAppointmentsTable(db);
    await _createAnxietyTestsTable(db);
    await _createCalorieLogsTable(db);
    await _createKegelLogsTable(db);
    await _createHairCareTable(db);
  }

  // ---------------- ON UPGRADE ----------------
  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _safeAddColumn(db, 'blood_pressure', 'pulse', 'INTEGER');
      await _safeAddColumn(db, 'blood_sugar', 'meal_time', 'TEXT');
      await _safeAddColumn(db, 'body_temperature', 'location', 'TEXT');
    }
    if (oldVersion < 3) {
      await _createPregnancyTable(db);
      await _createPregnancyWeightTable(db);
      await _createPregnancyNotesTable(db);
      await _createPregnancySymptomsTable(db);
      await _createDoctorAppointmentsTable(db);
    }
    if (oldVersion < 4) {
      await _createAnxietyTestsTable(db);
      await _createCalorieLogsTable(db);
      await _createKegelLogsTable(db);
      await _createHairCareTable(db);
    }
  }

  // ---------------- ON OPEN (SAFE) ----------------
  static Future<void> _onOpen(Database db) async {
    await _createProfileTable(db);
    await _createWaterTable(db);
    await _createMoodTable(db);
    await _createStepsTable(db);
    await _createSkinTable(db);
    await _createPeriodTable(db);
    await _createSleepTable(db);
    await _createStressTable(db);
    await _createMedicineTable(db);
    await _createBloodPressureTable(db);
    await _createBloodSugarTable(db);
    await _createBodyTemperatureTable(db);
    await _createPmsTable(db);
    await _createPregnancyTable(db);
    await _createPregnancyWeightTable(db);
    await _createPregnancyNotesTable(db);
    await _createPregnancySymptomsTable(db);
    await _createDoctorAppointmentsTable(db);
    await _createAnxietyTestsTable(db);
    await _createCalorieLogsTable(db);
    await _createKegelLogsTable(db);
    await _createHairCareTable(db);

    await _safeAddColumn(db, 'blood_pressure', 'pulse', 'INTEGER');
    await _safeAddColumn(db, 'blood_sugar', 'meal_time', 'TEXT');
    await _safeAddColumn(db, 'body_temperature', 'location', 'TEXT');
    await _safeAddColumn(db, 'profile', 'birthDate', 'TEXT');
    await _safeAddColumn(db, 'profile', 'activityLevel', 'TEXT');
    await _safeAddColumn(db, 'profile', 'calorieGoalType', 'TEXT');
  }

  // ---------------- HELPER ----------------
  static Future<void> _safeAddColumn(
    Database db,
    String table,
    String column,
    String type,
  ) async {
    try {
      final result = await db.rawQuery('PRAGMA table_info($table)');
      final exists = result.any((row) => row['name'] == column);
      if (!exists) {
        await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
      }
    } catch (_) {}
  }

  // ================== MEVCUT TABLOLAR ==================

  static Future<void> _createProfileTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile (
        id INTEGER PRIMARY KEY,
        birthYear INTEGER,
        birthDate TEXT,
        height INTEGER,
        weight INTEGER,
        activityLevel TEXT DEFAULT 'light',
        calorieGoalType TEXT DEFAULT 'maintain'
      )
    ''');
  }

  static Future<void> _createWaterTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS water (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        amount INTEGER NOT NULL,
        type TEXT NOT NULL,
        hydration REAL NOT NULL,
        note TEXT
      )
    ''');
  }

  static Future<void> _createMoodTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS mood (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        mood TEXT
      )
    ''');
  }

  static Future<void> _createStepsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS steps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        steps INTEGER,
        distance REAL,
        calories REAL,
        stairs INTEGER
      )
    ''');
  }

  static Future<void> _createSkinTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS skin_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        imagePath TEXT,
        date TEXT
      )
    ''');
  }

  static Future<void> _createPeriodTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS periods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        startDate TEXT NOT NULL,
        periodLength INTEGER NOT NULL,
        cycleLength INTEGER NOT NULL,
        cycleMonth TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createSleepTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        hours REAL,
        quality TEXT
      )
    ''');
  }

  static Future<void> _createStressTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stress_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        level INTEGER,
        date TEXT
      )
    ''');
  }

  static Future<void> _createMedicineTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS medicine_reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        hour INTEGER,
        minute INTEGER,
        type INTEGER DEFAULT 0,
        dose TEXT DEFAULT ''
      )
    ''');
  }

  static Future<void> _createBloodPressureTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS blood_pressure (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        systolic INTEGER,
        diastolic INTEGER,
        pulse INTEGER
      )
    ''');
  }

  static Future<void> _createBloodSugarTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS blood_sugar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        value INTEGER,
        meal_time TEXT
      )
    ''');
  }

  static Future<void> _createBodyTemperatureTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS body_temperature (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        value REAL,
        location TEXT
      )
    ''');
  }

  static Future<void> _createPmsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pms_journal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        mood TEXT NOT NULL,
        severity INTEGER NOT NULL,
        symptoms TEXT,
        note TEXT
      )
    ''');
  }

  // ================== HAMİLELİK TABLOLARI ==================

  static Future<void> _createPregnancyTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pregnancy (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lastPeriodDate TEXT NOT NULL,
        dueDate TEXT NOT NULL,
        startDate TEXT NOT NULL,
        isActive INTEGER DEFAULT 1,
        babyName TEXT,
        doctorName TEXT,
        hospitalName TEXT,
        notes TEXT
      )
    ''');
  }

  static Future<void> _createPregnancyWeightTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pregnancy_weight (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pregnancyId INTEGER NOT NULL,
        date TEXT NOT NULL,
        weight REAL NOT NULL,
        note TEXT,
        FOREIGN KEY (pregnancyId) REFERENCES pregnancy(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createPregnancyNotesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pregnancy_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pregnancyId INTEGER NOT NULL,
        date TEXT NOT NULL,
        week INTEGER NOT NULL,
        title TEXT,
        content TEXT NOT NULL,
        mood TEXT,
        FOREIGN KEY (pregnancyId) REFERENCES pregnancy(id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createPregnancySymptomsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pregnancy_symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pregnancyId INTEGER NOT NULL,
        date TEXT NOT NULL,
        symptoms TEXT NOT NULL,
        severity INTEGER DEFAULT 1,
        note TEXT,
        FOREIGN KEY (pregnancyId) REFERENCES pregnancy(id) ON DELETE CASCADE
      )
    ''');
  }

  // ================== DOKTOR RANDEVULARI ==================

  static Future<void> _createDoctorAppointmentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS doctor_appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        doctorName TEXT,
        hospitalName TEXT,
        address TEXT,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        type TEXT NOT NULL,
        notes TEXT,
        reminderMinutes INTEGER DEFAULT 60,
        isCompleted INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  // ================== ANKSİYETE TESTİ ==================

  static Future<void> _createAnxietyTestsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS anxiety_tests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        score INTEGER NOT NULL,
        level TEXT NOT NULL,
        answers TEXT
      )
    ''');
  }

  // ================== KALORİ TAKİBİ ==================

  static Future<void> _createCalorieLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS calorie_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        name TEXT NOT NULL,
        calories INTEGER NOT NULL,
        protein INTEGER DEFAULT 0,
        carbs INTEGER DEFAULT 0,
        fat INTEGER DEFAULT 0,
        mealType TEXT NOT NULL,
        emoji TEXT
      )
    ''');
  }

  // ================== KEGEL EGZERSİZİ ==================

  static Future<void> _createKegelLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kegel_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        reps INTEGER NOT NULL,
        squeezeSeconds INTEGER,
        relaxSeconds INTEGER,
        program TEXT
      )
    ''');
  }

  // ================== SAÇ BAKIM TAKVİMİ ==================

  static Future<void> _createHairCareTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS hair_care (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        lastDate TEXT NOT NULL,
        nextDate TEXT NOT NULL,
        intervalDays INTEGER NOT NULL,
        note TEXT
      )
    ''');
  }
}
