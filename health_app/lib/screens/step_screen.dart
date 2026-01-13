import 'dart:async';
import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import '../db/database.dart';
import '../services/step_service.dart';

class StepScreen extends StatefulWidget {
  const StepScreen({super.key});

  @override
  State<StepScreen> createState() => _StepScreenState();
}

class _StepScreenState extends State<StepScreen>
    with SingleTickerProviderStateMixin {
  int goal = 9600;
  int stepsToday = 0;

  int weight = 70;
  int height = 170;
  int birthYear = 1995;

  double distance = 0;
  double calories = 0;
  int stairs = 0;

  bool isLoading = true;
  StreamSubscription<int>? _stepSub;
  late AnimationController _animationController;
  late Animation<double> _animation;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _init();
  }

  @override
  void dispose() {
    _stepSub?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  // ================= INIT =================
  Future<void> _init() async {
    setState(() => isLoading = true);
    try {
      await _loadProfile();
      _recalcGoalFromProfile();
      await StepService.init();
      _listenSteps();
      _animationController.forward();
    } catch (e) {
      debugPrint("Step init hatası: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ================= PROFILE =================
  Future<void> _loadProfile() async {
    final db = await DatabaseHelper.getDatabase();
    final profile = await db.query('profile', where: 'id = 1');

    if (profile.isNotEmpty) {
      final row = profile.first;
      birthYear = (row['birthYear'] as int?) ?? birthYear;
      height = (row['height'] as int?) ?? height;
      weight = (row['weight'] as int?) ?? weight;
    }
  }

  void _recalcGoalFromProfile() {
    final nowYear = DateTime.now().year;
    final age = (nowYear - birthYear).clamp(5, 110);
    goal = _calculateDailyGoal(age: age, heightCm: height, weightKg: weight);
    setState(() {});
  }

  int _calculateDailyGoal({
    required int age,
    required int heightCm,
    required int weightKg,
  }) {
    int g = 8000;

    if (age < 25) {
      g += 2000;
    } else if (age < 40) {
      g += 1200;
    } else if (age < 55) {
      g += 600;
    } else {
      g -= 200;
    }

    if (heightCm >= 180) {
      g += 600;
    } else if (heightCm <= 160) {
      g -= 300;
    }

    if (weightKg >= 95) {
      g -= 600;
    } else if (weightKg <= 55) {
      g -= 200;
    }

    return g.clamp(6000, 14000);
  }

  // ================= STREAM =================
  void _listenSteps() {
    _stepSub = StepService.stepStream().listen((steps) async {
      stepsToday = steps;
      _calculate();
      await _saveToDbSmart();
      setState(() {});
    });
  }

  // ================= CALCULATE =================
  void _calculate() {
    final stepLengthMeters = (height * 0.415) / 100.0;
    distance = (stepsToday * stepLengthMeters) / 1000.0;
    calories = stepsToday * weight * 0.0005;
    stairs = (stepsToday / 400).floor();
  }

  // ================= SAVE =================
  Future<void> _saveToDbSmart() async {
    final db = await DatabaseHelper.getDatabase();

    final existing = await db.query(
      'steps',
      where: 'date = ?',
      whereArgs: [today],
      limit: 1,
    );

    final data = {
      'date': today,
      'steps': stepsToday,
      'distance': distance,
      'calories': calories,
      'stairs': stairs,
    };

    if (existing.isEmpty) {
      await db.insert('steps', data);
    } else {
      await db.update(
        'steps',
        {
          'steps': stepsToday,
          'distance': distance,
          'calories': calories,
          'stairs': stairs,
        },
        where: 'date = ?',
        whereArgs: [today],
      );
    }
  }

  String _getMotivationText() {
    final percent = goal <= 0 ? 0.0 : (stepsToday / goal);
    if (percent >= 1.0) return "🎉 Harika! Hedefini aştın!";
    if (percent >= 0.75) return "💪 Neredeyse tamam!";
    if (percent >= 0.5) return "👍 Yarıyı geçtin!";
    if (percent >= 0.25) return "🚶 İyi gidiyorsun!";
    return "🌟 Haydi başlayalım!";
  }

  @override
  Widget build(BuildContext context) {
    final percent = goal <= 0 ? 0.0 : (stepsToday / goal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F5),
      body: SafeArea(
        child: Column(
          children: [
            // ================= BAŞLIK =================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Color(0xFF2D2D2D),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Günlük Aktivite",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Adım Sayar",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D2D2D),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF43A047).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.directions_walk_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // ================= İÇERİK =================
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF43A047),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Motivasyon kartı
                        _buildMotivationCard(),
                        const SizedBox(height: 24),

                        // Ana gösterge
                        _buildMainIndicator(percent),
                        const SizedBox(height: 24),

                        // İstatistik kartları
                        _buildStatsGrid(),
                        const SizedBox(height: 16),

                        // Hedef bilgisi
                        _buildGoalInfo(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= MOTİVASYON KARTI =================
  Widget _buildMotivationCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF43A047).withOpacity(0.35),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getMotivationText(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Bugün ${stepsToday.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} adım attın",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
        ],
      ),
    );
  }

  // ================= ANA GÖSTERGE =================
  Widget _buildMainIndicator(double percent) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return CircularPercentIndicator(
            radius: 130,
            lineWidth: 16,
            percent: percent * _animation.value,
            circularStrokeCap: CircularStrokeCap.round,
            backgroundColor: Colors.grey.shade200,
            linearGradient: const LinearGradient(
              colors: [Color(0xFF43A047), Color(0xFF8BC34A)],
            ),
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Adım ikonu
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF43A047).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.directions_walk_rounded,
                    color: Color(0xFF43A047),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                // Adım sayısı
                Text(
                  stepsToday.toString().replaceAllMapped(
                    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                    (m) => '${m[1]}.',
                  ),
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  "/ ${goal.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} adım",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 12),
                // Yüzde
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF43A047).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "%${(percent * 100).toInt()}",
                    style: const TextStyle(
                      color: Color(0xFF43A047),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= İSTATİSTİK GRİD =================
  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        _buildStatCard(
          icon: Icons.straighten_rounded,
          title: "Mesafe",
          value: "${distance.toStringAsFixed(2)} km",
          color: const Color(0xFF1E88E5),
        ),
        _buildStatCard(
          icon: Icons.local_fire_department_rounded,
          title: "Kalori",
          value: "${calories.toStringAsFixed(0)} kcal",
          color: const Color(0xFFFF5722),
        ),
        _buildStatCard(
          icon: Icons.stairs_rounded,
          title: "Merdiven",
          value: "$stairs kat",
          color: const Color(0xFF5E35B1),
        ),
        _buildStatCard(
          icon: Icons.timer_rounded,
          title: "Aktif Süre",
          value: "${(stepsToday / 100).toStringAsFixed(0)} dk",
          color: const Color(0xFFEC407A),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const Spacer(),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
        ],
      ),
    );
  }

  // ================= HEDEF BİLGİSİ =================
  Widget _buildGoalInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Colors.amber.shade700,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Günlük hedef, profil bilgilerinize göre otomatik hesaplanır",
              style: TextStyle(fontSize: 13, color: Colors.amber.shade800),
            ),
          ),
        ],
      ),
    );
  }
}
