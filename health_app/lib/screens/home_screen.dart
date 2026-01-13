import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';

import 'period_screen.dart';
import 'water_screen.dart';
import 'today_drink_screen.dart';
import 'mood_screen.dart';
import 'sleep_screen.dart';
import 'skin_screen.dart';
import 'step_screen.dart';
import 'stress_screen.dart';
import 'medicine_screen.dart';
import 'health_map_screen.dart';
import 'blood_pressure_screen.dart';
import 'blood_sugar_screen.dart';
import 'body_temperature_screen.dart';
import 'breathing_screen.dart';
import 'pms_journal_screen.dart';
import 'pregnancy_screen.dart';
import 'doctor_appointments_screen.dart';
import 'anxiety_test_screen.dart';
import 'calorie_tracking_screen.dart';
import 'kegel_exercise_screen.dart';
import 'hair_care_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic> summaryData = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSummaryData();
  }

  Future<void> _loadSummaryData() async {
    setState(() => isLoading = true);

    try {
      final db = await DatabaseHelper.getDatabase();
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final results = await Future.wait([
        _getPeriodData(db),
        _getPmsData(db, today),
        _getWaterData(db, today),
        _getMoodData(db, today),
        _getSleepData(db, today),
        _getStepData(db, today),
        _getStressData(db, today),
        _getBloodPressureData(db),
        _getBloodSugarData(db),
        _getTemperatureData(db),
      ]);

      setState(() {
        summaryData = {
          'period': results[0],
          'pms': results[1],
          'water': results[2],
          'mood': results[3],
          'sleep': results[4],
          'steps': results[5],
          'stress': results[6],
          'bloodPressure': results[7],
          'bloodSugar': results[8],
          'temperature': results[9],
        };
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Veri yükleme hatası: $e');
      setState(() => isLoading = false);
    }
  }

  Future<Map<String, dynamic>> _getPeriodData(dynamic db) async {
    try {
      final result = await db.query(
        'periods',
        orderBy: 'startDate DESC',
        limit: 1,
      );
      if (result.isEmpty)
        return {'day': '-', 'next': 'Veri yok', 'isOnPeriod': false};

      final startDate = DateTime.parse(result.first['startDate'] as String);
      final cycleLength = result.first['cycleLength'] as int;
      final periodLength = result.first['periodLength'] as int;
      final daysSinceStart = DateTime.now().difference(startDate).inDays;
      final currentDay = (daysSinceStart % cycleLength) + 1;
      final daysUntilNext = cycleLength - currentDay;

      return {
        'day': '$currentDay. Gün',
        'next': daysUntilNext <= 0 ? 'Bugün' : '$daysUntilNext gün',
        'isOnPeriod': currentDay <= periodLength,
      };
    } catch (e) {
      return {'day': '-', 'next': 'Hata', 'isOnPeriod': false};
    }
  }

  Future<Map<String, dynamic>> _getPmsData(dynamic db, String today) async {
    try {
      final result = await db.query(
        'pms_journal',
        where: 'date = ?',
        whereArgs: [today],
      );
      if (result.isEmpty) return {'severity': '-', 'mood': 'Kayıt yok'};

      final severity = result.first['severity'] as int;
      final mood = result.first['mood'] as String;
      final severityText = [
        '',
        'Çok Hafif',
        'Hafif',
        'Orta',
        'Şiddetli',
        'Çok Şiddetli',
      ][severity.clamp(0, 5)];

      return {'severity': severityText, 'mood': mood};
    } catch (e) {
      return {'severity': '-', 'mood': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getWaterData(dynamic db, String today) async {
    try {
      final result = await db.rawQuery(
        'SELECT SUM(hydration) as total FROM water WHERE date = ?',
        [today],
      );
      final total = result.isNotEmpty && result.first['total'] != null
          ? (result.first['total'] as num).toDouble()
          : 0.0;

      final profile = await db.query('profile', limit: 1);
      double target = 2200;
      if (profile.isNotEmpty) {
        final weight = profile.first['weight'] as int? ?? 70;
        final birthYear = profile.first['birthYear'] as int? ?? 1990;
        final age = DateTime.now().year - birthYear;
        target = (weight * 30) + (age < 30 ? 300 : 0);
      }

      return {
        'amount': '${(total / 1000).toStringAsFixed(1)} L',
        'target': 'Hedef: ${(target / 1000).toStringAsFixed(1)}L',
        'percent': ((total / target) * 100).clamp(0, 100).toInt(),
      };
    } catch (e) {
      return {'amount': '0.0 L', 'target': 'Hedef: 2.2L', 'percent': 0};
    }
  }

  Future<Map<String, dynamic>> _getMoodData(dynamic db, String today) async {
    try {
      final result = await db.query(
        'mood',
        where: 'date = ?',
        whereArgs: [today],
      );
      if (result.isEmpty)
        return {'mood': '-', 'emoji': '😐', 'text': 'Kayıt yok'};

      final mood = result.first['mood'] as String;
      final emojis = {
        'Mutlu': '😊',
        'Huzurlu': '😌',
        'Normal': '😐',
        'Yorgun': '😴',
        'Endişeli': '😟',
        'Sinirli': '😠',
        'Üzgün': '😔',
      };

      return {'mood': mood, 'emoji': emojis[mood] ?? '😐', 'text': 'Bugün'};
    } catch (e) {
      return {'mood': '-', 'emoji': '😐', 'text': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getSleepData(dynamic db, String today) async {
    try {
      final yesterday = DateFormat(
        'yyyy-MM-dd',
      ).format(DateTime.now().subtract(const Duration(days: 1)));
      var result = await db.query(
        'sleep',
        where: 'date = ?',
        whereArgs: [yesterday],
      );
      if (result.isEmpty)
        result = await db.query('sleep', where: 'date = ?', whereArgs: [today]);
      if (result.isEmpty) return {'hours': '-', 'quality': 'Kayıt yok'};

      final hours = (result.first['hours'] as num).toDouble();
      String quality = result.first['quality'] as String? ?? '';
      if (quality.isEmpty) {
        if (hours >= 7 && hours <= 9)
          quality = 'İyi';
        else if (hours >= 6)
          quality = 'Orta';
        else
          quality = 'Yetersiz';
      }

      return {'hours': '${hours.toStringAsFixed(1)} sa', 'quality': quality};
    } catch (e) {
      return {'hours': '-', 'quality': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getStepData(dynamic db, String today) async {
    try {
      final result = await db.query(
        'steps',
        where: 'date = ?',
        whereArgs: [today],
      );
      if (result.isEmpty) return {'steps': '0', 'subtitle': 'Bugün'};

      final steps = result.first['steps'] as int? ?? 0;
      return {
        'steps': steps >= 1000
            ? '${(steps / 1000).toStringAsFixed(1)}K'
            : '$steps',
        'subtitle': 'Bugün',
      };
    } catch (e) {
      return {'steps': '0', 'subtitle': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getStressData(dynamic db, String today) async {
    try {
      final result = await db.query(
        'stress_logs',
        where: 'date = ?',
        whereArgs: [today],
      );
      if (result.isEmpty) return {'level': '-', 'text': 'Kayıt yok'};

      final level = result.first['level'] as int;
      final texts = {
        0: 'Rahat',
        1: 'Rahat',
        2: 'Rahat',
        3: 'İyi',
        4: 'İyi',
        5: 'Normal',
        6: 'Normal',
        7: 'Stresli',
        8: 'Stresli',
        9: 'Çok Stresli',
        10: 'Çok Stresli',
      };

      return {'level': texts[level] ?? 'Normal', 'text': '$level/10'};
    } catch (e) {
      return {'level': '-', 'text': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getBloodPressureData(dynamic db) async {
    try {
      final result = await db.query(
        'blood_pressure',
        orderBy: 'date DESC',
        limit: 1,
      );
      if (result.isEmpty) return {'value': '-/-', 'status': 'Kayıt yok'};

      final sys = result.first['systolic'] as int;
      final dia = result.first['diastolic'] as int;

      String status;
      if (sys < 90 || dia < 60)
        status = 'Düşük';
      else if (sys <= 120 && dia <= 80)
        status = 'Normal';
      else if (sys <= 130 && dia <= 85)
        status = 'Yüksek Normal';
      else if (sys <= 140 && dia <= 90)
        status = 'Yüksek';
      else
        status = 'Çok Yüksek';

      return {'value': '$sys/$dia', 'status': status};
    } catch (e) {
      return {'value': '-/-', 'status': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getBloodSugarData(dynamic db) async {
    try {
      final result = await db.query(
        'blood_sugar',
        orderBy: 'date DESC',
        limit: 1,
      );
      if (result.isEmpty) return {'value': '-', 'status': 'Kayıt yok'};

      final value = result.first['value'] as int;
      String status;
      if (value < 70)
        status = 'Düşük';
      else if (value <= 100)
        status = 'Normal';
      else if (value <= 125)
        status = 'Yüksek Normal';
      else
        status = 'Yüksek';

      return {'value': '$value', 'status': status};
    } catch (e) {
      return {'value': '-', 'status': 'Hata'};
    }
  }

  Future<Map<String, dynamic>> _getTemperatureData(dynamic db) async {
    try {
      final result = await db.query(
        'body_temperature',
        orderBy: 'date DESC',
        limit: 1,
      );
      if (result.isEmpty) return {'value': '-', 'status': 'Kayıt yok'};

      final value = (result.first['value'] as num).toDouble();
      String status;
      if (value < 36.0)
        status = 'Düşük';
      else if (value <= 37.2)
        status = 'Normal';
      else if (value <= 38.0)
        status = 'Hafif Ateş';
      else if (value <= 39.0)
        status = 'Ateş';
      else
        status = 'Yüksek Ateş';

      return {'value': '${value.toStringAsFixed(1)}°C', 'status': status};
    } catch (e) {
      return {'value': '-', 'status': 'Hata'};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadSummaryData,
                color: const Color(0xFF7C4DFF),
                child: ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  children: [
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 180,
                      child: isLoading
                          ? _buildLoadingCards()
                          : _buildSummaryCards(),
                    ),
                    const SizedBox(height: 28),
                    _buildModuleHeader(),
                    const SizedBox(height: 12),
                    _buildModuleList(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getGreeting(),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                "Ana Sayfa",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: _loadSummaryData,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                isLoading ? Icons.sync : Icons.refresh_rounded,
                color: const Color(0xFF2D2D2D),
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Günaydın ☀️";
    if (hour < 18) return "İyi günler 🌤️";
    return "İyi akşamlar 🌙";
  }

  Widget _buildLoadingCards() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: 5,
      itemBuilder: (_, __) => Container(
        width: 145,
        margin: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return ListView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        _summaryCard(
          PeriodScreen(),
          "Regl Takibi",
          summaryData['period']?['day'] ?? '-',
          "Sonraki: ${summaryData['period']?['next'] ?? '-'}",
          Icons.water_drop_rounded,
          const Color(0xFFFFB5B5),
          const Color(0xFFFF8A8A),
          isHighlighted: summaryData['period']?['isOnPeriod'] ?? false,
        ),
        _summaryCard(
          PMSJournalScreen(),
          "PMS",
          summaryData['pms']?['severity'] ?? '-',
          summaryData['pms']?['mood'] ?? 'Kayıt yok',
          Icons.book_rounded,
          const Color(0xFFF8BBD0),
          const Color(0xFFEC407A),
        ),
        _summaryCard(
          WaterScreen(),
          "Su Tüketimi",
          summaryData['water']?['amount'] ?? '0.0 L',
          summaryData['water']?['target'] ?? 'Hedef: 2.2L',
          Icons.water_drop_outlined,
          const Color(0xFFB3E5FC),
          const Color(0xFF03A9F4),
        ),
        _summaryCard(
          MoodScreen(),
          "Ruh Hali",
          summaryData['mood']?['emoji'] ?? '😐',
          summaryData['mood']?['mood'] ?? 'Kayıt yok',
          Icons.mood_rounded,
          const Color(0xFFE1BEE7),
          const Color(0xFF9C27B0),
          isEmoji: true,
        ),
        _summaryCard(
          const SleepScreen(),
          "Uyku",
          summaryData['sleep']?['hours'] ?? '-',
          summaryData['sleep']?['quality'] ?? 'Kayıt yok',
          Icons.bedtime_rounded,
          const Color(0xFFC5CAE9),
          const Color(0xFF3F51B5),
        ),
        _summaryCard(
          StepScreen(),
          "Adım",
          summaryData['steps']?['steps'] ?? '0',
          summaryData['steps']?['subtitle'] ?? 'Bugün',
          Icons.directions_walk_rounded,
          const Color(0xFFC8E6C9),
          const Color(0xFF4CAF50),
        ),
        _summaryCard(
          StressScreen(),
          "Stres",
          summaryData['stress']?['level'] ?? '-',
          summaryData['stress']?['text'] ?? 'Kayıt yok',
          Icons.favorite_rounded,
          const Color(0xFFD1C4E9),
          const Color(0xFF673AB7),
        ),
        _summaryCard(
          BloodPressureScreen(),
          "Tansiyon",
          summaryData['bloodPressure']?['value'] ?? '-/-',
          summaryData['bloodPressure']?['status'] ?? 'Kayıt yok',
          Icons.monitor_heart_rounded,
          const Color(0xFFFFCDD2),
          const Color(0xFFE53935),
        ),
        _summaryCard(
          BloodSugarScreen(),
          "Şeker",
          summaryData['bloodSugar']?['value'] ?? '-',
          summaryData['bloodSugar']?['status'] ?? 'Kayıt yok',
          Icons.bloodtype_rounded,
          const Color(0xFFFFCCBC),
          const Color(0xFFFF5722),
        ),
        _summaryCard(
          BodyTemperatureScreen(),
          "Sıcaklık",
          summaryData['temperature']?['value'] ?? '-',
          summaryData['temperature']?['status'] ?? 'Kayıt yok',
          Icons.thermostat_rounded,
          const Color(0xFFFFE0B2),
          const Color(0xFFFF9800),
        ),
        _summaryCard(
          BreathingScreen(),
          "Nefes",
          "🧘",
          "Rahatlama",
          Icons.air_rounded,
          const Color(0xFFB2EBF2),
          const Color(0xFF00BCD4),
          isEmoji: true,
        ),
      ],
    );
  }

  Widget _summaryCard(
    Widget screen,
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color bgColor,
    Color iconColor, {
    bool isEmoji = false,
    bool isHighlighted = false,
  }) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => screen),
        );
        _loadSummaryData();
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [bgColor.withOpacity(0.9), bgColor],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: bgColor.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: isHighlighted ? Border.all(color: iconColor, width: 2) : null,
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.15),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: iconColor, size: 22),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  isEmoji
                      ? Text(value, style: const TextStyle(fontSize: 28))
                      : Text(
                          value,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D2D2D),
                          ),
                        ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Sağlık Modülleri",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          TextButton(
            onPressed: () {},
            child: Text(
              "Tümünü Gör",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _navItem(
            const PregnancyScreen(),
            Icons.pregnant_woman_rounded,
            const Color(0xFFE91E63),
            "Hamilelik Takibi",
            "Hafta hafta bebek gelişimi",
          ),
          _navItem(
            const DoctorAppointmentsScreen(),
            Icons.calendar_month_rounded,
            const Color(0xFF1E88E5),
            "Doktor Randevuları",
            "Randevularınızı takip edin",
          ),
          _navItem(
            const AnxietyTestScreen(),
            Icons.psychology_rounded,
            const Color(0xFF5E35B1),
            "Anksiyete Testi",
            "Mental sağlık değerlendirmesi",
          ),
          _navItem(
            const CalorieTrackingScreen(),
            Icons.restaurant_rounded,
            const Color(0xFF43A047),
            "Kalori Takibi",
            "Günlük beslenme kaydı",
          ),
          _navItem(
            const KegelExerciseScreen(),
            Icons.fitness_center_rounded,
            const Color(0xFFE91E63),
            "Kegel Egzersizi",
            "Pelvik taban güçlendirme",
          ),
          _navItem(
            const HairCareScreen(),
            Icons.face_retouching_natural_rounded,
            const Color(0xFFFB8C00),
            "Saç Bakım Takvimi",
            "Boyama, kesim hatırlatıcı",
          ),
          _navItem(
            PeriodScreen(),
            Icons.water_drop_rounded,
            const Color(0xFFE53935),
            "Regl Takibi",
            "Döngünüzü takip edin",
          ),
          _navItem(
            PMSJournalScreen(),
            Icons.book_rounded,
            const Color(0xFFEC407A),
            "PMS Günlüğü",
            "PMS belirtilerini kaydedin",
          ),
          _navItem(
            WaterScreen(),
            Icons.water_drop_outlined,
            const Color(0xFF1E88E5),
            "Su Takibi",
            "Günlük su tüketimi",
          ),
          _navItem(
            TodayDrinkScreen(),
            Icons.local_drink_rounded,
            const Color(0xFF00897B),
            "Günün İçeceği",
            "Önerilen içecek",
          ),
          _navItem(
            MoodScreen(),
            Icons.mood_rounded,
            const Color(0xFF8E24AA),
            "Nasıl Hissediyorum?",
            "Ruh halinizi kaydedin",
          ),
          _navItem(
            const SleepScreen(),
            Icons.bedtime_rounded,
            const Color(0xFF3949AB),
            "Uyku Kalitesi",
            "Uykunuzu takip edin",
          ),
          _navItem(
            SkinScreen(),
            Icons.face_rounded,
            const Color(0xFF26A69A),
            "Cilt Analizi",
            "AI destekli cilt analizi",
          ),
          _navItem(
            StepScreen(),
            Icons.directions_walk_rounded,
            const Color(0xFF43A047),
            "Adım Sayar",
            "Günlük adımlar",
          ),
          _navItem(
            StressScreen(),
            Icons.favorite_rounded,
            const Color(0xFF5E35B1),
            "Stres Ölçer",
            "Stres seviyenizi takip edin",
          ),
          _navItem(
            MedicineScreen(),
            Icons.medication_rounded,
            const Color(0xFFD81B60),
            "İlaç Hatırlatıcı",
            "İlaçlarınızı asla kaçırmayın",
          ),
          _navItem(
            HealthMapScreen(),
            Icons.map_rounded,
            const Color(0xFF6D4C41),
            "Sağlık Haritası",
            "Yakındaki hastaneler",
          ),
          _navItem(
            BloodPressureScreen(),
            Icons.monitor_heart_rounded,
            const Color(0xFFE53935),
            "Tansiyon Takibi",
            "Kan basıncınızı takip edin",
          ),
          _navItem(
            BloodSugarScreen(),
            Icons.bloodtype_rounded,
            const Color(0xFFFF5722),
            "Kan Şekeri",
            "Glikoz takibi",
          ),
          _navItem(
            BodyTemperatureScreen(),
            Icons.thermostat_rounded,
            const Color(0xFFFFB300),
            "Vücut Sıcaklığı",
            "Sıcaklığı takip edin",
          ),
          _navItem(
            BreathingScreen(),
            Icons.air_rounded,
            const Color(0xFF00ACC1),
            "Nefes Egzersizleri",
            "Rahatlayın ve nefes alın",
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    Widget screen,
    IconData icon,
    Color color,
    String title,
    String subtitle,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => screen),
            );
            _loadSummaryData();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        color.withOpacity(0.15),
                        color.withOpacity(0.25),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
