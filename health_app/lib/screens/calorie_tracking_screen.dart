import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';
import '../services/ai_service.dart';

class CalorieTrackingScreen extends StatefulWidget {
  const CalorieTrackingScreen({super.key});

  @override
  State<CalorieTrackingScreen> createState() => _CalorieTrackingScreenState();
}

class _CalorieTrackingScreenState extends State<CalorieTrackingScreen> {
  DateTime selectedDate = DateTime.now();
  List<Map<String, dynamic>> meals = [];
  bool isLoading = true;
  bool isAnalyzing = false;
  int dailyGoal = 2000;
  Map<String, dynamic>? userProfile;
  Map<String, dynamic>? aiAnalysis;

  final List<Map<String, dynamic>> mealTypes = [
    {
      'type': 'breakfast',
      'label': 'Kahvaltı',
      'icon': Icons.wb_sunny_rounded,
      'color': const Color(0xFFFB8C00),
      'emoji': '🌅',
    },
    {
      'type': 'lunch',
      'label': 'Öğle Yemeği',
      'icon': Icons.wb_cloudy_rounded,
      'color': const Color(0xFF43A047),
      'emoji': '☀️',
    },
    {
      'type': 'dinner',
      'label': 'Akşam Yemeği',
      'icon': Icons.nights_stay_rounded,
      'color': const Color(0xFF5E35B1),
      'emoji': '🌙',
    },
    {
      'type': 'snack',
      'label': 'Atıştırmalık',
      'icon': Icons.cookie_rounded,
      'color': const Color(0xFFE91E63),
      'emoji': '🍪',
    },
  ];

  // Aktivite seviyeleri
  final List<Map<String, dynamic>> activityLevels = [
    {
      'level': 'sedentary',
      'label': 'Hareketsiz',
      'multiplier': 1.2,
      'desc': 'Masa başı iş, az hareket',
    },
    {
      'level': 'light',
      'label': 'Hafif Aktif',
      'multiplier': 1.375,
      'desc': 'Haftada 1-3 gün egzersiz',
    },
    {
      'level': 'moderate',
      'label': 'Orta Aktif',
      'multiplier': 1.55,
      'desc': 'Haftada 3-5 gün egzersiz',
    },
    {
      'level': 'active',
      'label': 'Aktif',
      'multiplier': 1.725,
      'desc': 'Haftada 6-7 gün egzersiz',
    },
    {
      'level': 'veryActive',
      'label': 'Çok Aktif',
      'multiplier': 1.9,
      'desc': 'Günde 2 kez egzersiz / fiziksel iş',
    },
  ];

  // Hedef türleri
  final List<Map<String, dynamic>> goalTypes = [
    {'type': 'lose', 'label': 'Kilo Ver', 'emoji': '📉', 'adjustment': -500},
    {'type': 'maintain', 'label': 'Kilo Koru', 'emoji': '⚖️', 'adjustment': 0},
    {'type': 'gain', 'label': 'Kilo Al', 'emoji': '📈', 'adjustment': 500},
  ];

  // Yaygın yiyecekler - genişletilmiş
  final List<Map<String, dynamic>> commonFoods = [
    {
      'name': 'Yumurta (1 adet)',
      'calories': 78,
      'emoji': '🥚',
      'protein': 6,
      'carbs': 1,
      'fat': 5,
    },
    {
      'name': 'Ekmek (1 dilim)',
      'calories': 80,
      'emoji': '🍞',
      'protein': 3,
      'carbs': 15,
      'fat': 1,
    },
    {
      'name': 'Pilav (1 porsiyon)',
      'calories': 200,
      'emoji': '🍚',
      'protein': 4,
      'carbs': 45,
      'fat': 1,
    },
    {
      'name': 'Tavuk göğsü (100g)',
      'calories': 165,
      'emoji': '🍗',
      'protein': 31,
      'carbs': 0,
      'fat': 4,
    },
    {
      'name': 'Salata',
      'calories': 50,
      'emoji': '🥗',
      'protein': 2,
      'carbs': 10,
      'fat': 0,
    },
    {
      'name': 'Makarna (1 porsiyon)',
      'calories': 220,
      'emoji': '🍝',
      'protein': 8,
      'carbs': 43,
      'fat': 1,
    },
    {
      'name': 'Çorba (1 kase)',
      'calories': 100,
      'emoji': '🍲',
      'protein': 5,
      'carbs': 15,
      'fat': 2,
    },
    {
      'name': 'Elma',
      'calories': 95,
      'emoji': '🍎',
      'protein': 0,
      'carbs': 25,
      'fat': 0,
    },
    {
      'name': 'Muz',
      'calories': 105,
      'emoji': '🍌',
      'protein': 1,
      'carbs': 27,
      'fat': 0,
    },
    {
      'name': 'Yoğurt (1 kase)',
      'calories': 150,
      'emoji': '🥛',
      'protein': 8,
      'carbs': 12,
      'fat': 8,
    },
    {
      'name': 'Peynir (30g)',
      'calories': 110,
      'emoji': '🧀',
      'protein': 7,
      'carbs': 0,
      'fat': 9,
    },
    {
      'name': 'Çay (şekersiz)',
      'calories': 2,
      'emoji': '🍵',
      'protein': 0,
      'carbs': 0,
      'fat': 0,
    },
    {
      'name': 'Kahve (sade)',
      'calories': 5,
      'emoji': '☕',
      'protein': 0,
      'carbs': 0,
      'fat': 0,
    },
    {
      'name': 'Süt (1 bardak)',
      'calories': 120,
      'emoji': '🥛',
      'protein': 8,
      'carbs': 12,
      'fat': 5,
    },
    {
      'name': 'Portakal suyu',
      'calories': 110,
      'emoji': '🍊',
      'protein': 2,
      'carbs': 26,
      'fat': 0,
    },
    {
      'name': 'Hamburger',
      'calories': 350,
      'emoji': '🍔',
      'protein': 17,
      'carbs': 33,
      'fat': 17,
    },
    {
      'name': 'Pizza (1 dilim)',
      'calories': 285,
      'emoji': '🍕',
      'protein': 12,
      'carbs': 36,
      'fat': 10,
    },
    {
      'name': 'Kek (1 dilim)',
      'calories': 250,
      'emoji': '🍰',
      'protein': 3,
      'carbs': 38,
      'fat': 10,
    },
    {
      'name': 'Çikolata (1 bar)',
      'calories': 230,
      'emoji': '🍫',
      'protein': 3,
      'carbs': 25,
      'fat': 13,
    },
    {
      'name': 'Ceviz (30g)',
      'calories': 185,
      'emoji': '🥜',
      'protein': 4,
      'carbs': 4,
      'fat': 18,
    },
    {
      'name': 'Balık (100g)',
      'calories': 120,
      'emoji': '🐟',
      'protein': 22,
      'carbs': 0,
      'fat': 3,
    },
    {
      'name': 'Kırmızı et (100g)',
      'calories': 250,
      'emoji': '🥩',
      'protein': 26,
      'carbs': 0,
      'fat': 15,
    },
    {
      'name': 'Mercimek çorbası',
      'calories': 180,
      'emoji': '🥣',
      'protein': 12,
      'carbs': 30,
      'fat': 2,
    },
    {
      'name': 'Ayran (1 bardak)',
      'calories': 60,
      'emoji': '🥛',
      'protein': 3,
      'carbs': 4,
      'fat': 3,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      // Profili yükle
      final profiles = await db.query('profile', limit: 1);
      if (profiles.isNotEmpty) {
        userProfile = profiles.first;
        _calculateDailyGoal();
      }

      // Yemekleri yükle
      final dateStr = selectedDate.toIso8601String().substring(0, 10);
      meals = await db.query(
        'calorie_logs',
        where: 'date = ?',
        whereArgs: [dateStr],
        orderBy: 'time ASC',
      );
    } catch (e) {}
    if (mounted) setState(() => isLoading = false);
  }

  void _calculateDailyGoal() {
    if (userProfile == null) return;

    final weight = userProfile!['weight'] as num? ?? 60;
    final height = userProfile!['height'] as num? ?? 165;
    final birthDate = userProfile!['birthDate'] as String?;
    final activityLevel = userProfile!['activityLevel'] as String? ?? 'light';
    final calorieGoalType =
        userProfile!['calorieGoalType'] as String? ?? 'maintain';

    // Yaş hesapla
    int age = 25;
    if (birthDate != null) {
      final birth = DateTime.parse(birthDate);
      age = DateTime.now().difference(birth).inDays ~/ 365;
    }

    // BMR hesapla (Mifflin-St Jeor formülü - kadınlar için)
    double bmr = (10 * weight) + (6.25 * height) - (5 * age) - 161;

    // Aktivite çarpanı
    final activity = activityLevels.firstWhere(
      (a) => a['level'] == activityLevel,
      orElse: () => activityLevels[1],
    );
    double tdee = bmr * (activity['multiplier'] as double);

    // Hedef ayarlaması
    final goal = goalTypes.firstWhere(
      (g) => g['type'] == calorieGoalType,
      orElse: () => goalTypes[1],
    );
    tdee += goal['adjustment'] as int;

    setState(() {
      dailyGoal = tdee.round().clamp(1200, 4000);
    });
  }

  int get totalCalories =>
      meals.fold(0, (sum, meal) => sum + (meal['calories'] as int));
  int get totalProtein =>
      meals.fold(0, (sum, meal) => sum + ((meal['protein'] as int?) ?? 0));
  int get totalCarbs =>
      meals.fold(0, (sum, meal) => sum + ((meal['carbs'] as int?) ?? 0));
  int get totalFat =>
      meals.fold(0, (sum, meal) => sum + ((meal['fat'] as int?) ?? 0));
  double get progress => (totalCalories / dailyGoal).clamp(0.0, 1.5);

  int _getMealTypeCalories(String type) {
    return meals
        .where((m) => m['mealType'] == type)
        .fold(0, (sum, m) => sum + (m['calories'] as int));
  }

  Future<void> _analyzeWithAI() async {
    if (meals.isEmpty) {
      _showSnackBar('Analiz için önce yemek ekleyin', isError: true);
      return;
    }

    setState(() => isAnalyzing = true);

    try {
      // Yemek listesini oluştur
      final mealList = meals
          .map((m) => "${m['name']} (${m['calories']} kcal)")
          .join(', ');

      final analysis = await AIService.analyzeDailyNutrition(
        meals: mealList,
        totalCalories: totalCalories,
        dailyGoal: dailyGoal,
        protein: totalProtein,
        carbs: totalCarbs,
        fat: totalFat,
      );

      setState(() {
        aiAnalysis = analysis;
        isAnalyzing = false;
      });

      _showAIAnalysisDialog();
    } catch (e) {
      setState(() => isAnalyzing = false);
      _showSnackBar('AI analizi başarısız: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Colors.red.shade400
            : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F5),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // AI Analiz butonu
          if (meals.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: FloatingActionButton(
                heroTag: 'ai',
                onPressed: isAnalyzing ? null : _analyzeWithAI,
                backgroundColor: const Color(0xFF5E35B1),
                child: isAnalyzing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
              ),
            ),
          // Yemek ekle butonu
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF43A047).withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              heroTag: 'add',
              onPressed: () => _showAddMealDialog(),
              backgroundColor: const Color(0xFF43A047),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                "Yemek Ekle",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF43A047),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.all(20),
                        children: [
                          _buildDateSelector(),
                          const SizedBox(height: 20),
                          _buildCalorieCard(),
                          const SizedBox(height: 16),
                          _buildMacrosCard(),
                          const SizedBox(height: 20),
                          _buildMealTypeCards(),
                          const SizedBox(height: 24),
                          _buildMealsList(),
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
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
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
                  "Beslenme",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const Text(
                  "Kalori Takibi",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showSettingsDialog,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF43A047).withOpacity(0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.tune_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    final today = DateTime.now();
    final dates = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    return SizedBox(
      height: 85,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: dates.length,
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected =
              date.day == selectedDate.day && date.month == selectedDate.month;
          final isToday = date.day == today.day && date.month == today.month;

          return GestureDetector(
            onTap: () {
              setState(() => selectedDate = date);
              _loadData();
            },
            child: Container(
              width: 60,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                      )
                    : null,
                color: isSelected ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? const Color(0xFF43A047).withOpacity(0.3)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: isSelected ? 12 : 8,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE', 'tr').format(date).toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white.withOpacity(0.8)
                          : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "${date.day}",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF2D2D2D),
                    ),
                  ),
                  if (isToday)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF43A047),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalorieCard() {
    final remaining = dailyGoal - totalCalories;
    final isOver = remaining < 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isOver
              ? [const Color(0xFFE53935), const Color(0xFFEF5350)]
              : [const Color(0xFF43A047), const Color(0xFF66BB6A)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: (isOver ? const Color(0xFFE53935) : const Color(0xFF43A047))
                .withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Bugünkü Kalori",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "$totalCalories",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 4),
                        child: Text(
                          "/ $dailyGoal kcal",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      isOver ? "Aşım" : "Kalan",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${isOver ? -remaining : remaining}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "kcal",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? Colors.red.shade300 : Colors.white,
              ),
              minHeight: 12,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "${(progress * 100).toInt()}% tamamlandı",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Makro Besinler",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildMacroItem(
                "Protein",
                totalProtein,
                "g",
                const Color(0xFFE53935),
              ),
              _buildMacroItem(
                "Karbonhidrat",
                totalCarbs,
                "g",
                const Color(0xFFFB8C00),
              ),
              _buildMacroItem("Yağ", totalFat, "g", const Color(0xFF5E35B1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem(String label, int value, String unit, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                "$value",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          Text(
            unit,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Widget _buildMealTypeCards() {
    return Row(
      children: mealTypes.map((meal) {
        final calories = _getMealTypeCalories(meal['type']);
        return Expanded(
          child: GestureDetector(
            onTap: () => _showAddMealDialog(mealType: meal['type']),
            child: Container(
              margin: EdgeInsets.only(right: meal != mealTypes.last ? 10 : 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(meal['emoji'], style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 6),
                  Text(
                    "$calories",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: meal['color'] as Color,
                    ),
                  ),
                  Text(
                    "kcal",
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMealsList() {
    if (meals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text("🍽️", style: TextStyle(fontSize: 50)),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Henüz yemek eklenmedi",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Yediklerinizi kaydetmeye başlayın",
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Bugünkü Yemekler",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              "${meals.length} kayıt",
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...meals.map((meal) => _buildMealItem(meal)),
      ],
    );
  }

  Widget _buildMealItem(Map<String, dynamic> meal) {
    final mealType = mealTypes.firstWhere(
      (m) => m['type'] == meal['mealType'],
      orElse: () => mealTypes.last,
    );

    return Dismissible(
      key: Key(meal['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        final db = await DatabaseHelper.getDatabase();
        await db.delete(
          'calorie_logs',
          where: 'id = ?',
          whereArgs: [meal['id']],
        );
        _loadData();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: (mealType['color'] as Color).withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  meal['emoji'] ?? mealType['emoji'],
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (mealType['color'] as Color).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          mealType['label'],
                          style: TextStyle(
                            fontSize: 11,
                            color: mealType['color'] as Color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        meal['time'],
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Text(
                      "${meal['calories']}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF43A047),
                      ),
                    ),
                    Text(
                      " kcal",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
                if (meal['protein'] != null)
                  Text(
                    "P:${meal['protein']}g K:${meal['carbs']}g Y:${meal['fat']}g",
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsDialog() {
    String selectedActivity = userProfile?['activityLevel'] ?? 'light';
    String selectedGoal = userProfile?['calorieGoalType'] ?? 'maintain';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  "Kalori Hedefi Ayarları",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    // Aktivite seviyesi
                    const Text(
                      "Aktivite Seviyesi",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...activityLevels.map((activity) {
                      final isSelected = selectedActivity == activity['level'];
                      return GestureDetector(
                        onTap: () => setModalState(
                          () => selectedActivity = activity['level'],
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF43A047).withOpacity(0.1)
                                : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF43A047)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                color: isSelected
                                    ? const Color(0xFF43A047)
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activity['label'],
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? const Color(0xFF43A047)
                                            : Colors.black,
                                      ),
                                    ),
                                    Text(
                                      activity['desc'],
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 20),

                    // Hedef
                    const Text(
                      "Hedefiniz",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: goalTypes.map((goal) {
                        final isSelected = selectedGoal == goal['type'];
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setModalState(
                              () => selectedGoal = goal['type'],
                            ),
                            child: Container(
                              margin: EdgeInsets.only(
                                right: goal != goalTypes.last ? 10 : 0,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF43A047).withOpacity(0.1)
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF43A047)
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    goal['emoji'],
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    goal['label'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: isSelected
                                          ? const Color(0xFF43A047)
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(24),
                child: GestureDetector(
                  behavior:
                      HitTestBehavior.opaque, // dokunmayı garanti algılasın
                  onTap: () async {
                    try {
                      final db = await DatabaseHelper.getDatabase();

                      if (userProfile == null) {
                        _showSnackBar("Profil bulunamadı", isError: true);
                        return;
                      }

                      await db.update(
                        'profile',
                        {
                          'activityLevel': selectedActivity,
                          'calorieGoalType': selectedGoal,
                        },
                        where: 'id = ?',
                        whereArgs: [userProfile!['id']],
                      );

                      setState(() {
                        userProfile!['activityLevel'] = selectedActivity;
                        userProfile!['calorieGoalType'] = selectedGoal;
                      });

                      _calculateDailyGoal();

                      if (mounted) {
                        Navigator.pop(context);
                        _showSnackBar('Ayarlar kaydedildi ✓', isError: false);
                      }
                    } catch (e) {
                      _showSnackBar("Hata oluştu: $e", isError: true);
                    }
                  },
                  child: Container(
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Center(
                      child: Text(
                        "Kaydet",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAIAnalysisDialog() {
    if (aiAnalysis == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    "AI Beslenme Analizi",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  // Skor
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getScoreColor(aiAnalysis!['score'] ?? 5),
                          _getScoreColor(
                            aiAnalysis!['score'] ?? 5,
                          ).withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Text(
                          "${aiAnalysis!['score'] ?? 5}/10",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          aiAnalysis!['rating'] ?? 'Değerlendirme',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Özet
                  _buildAnalysisSection(
                    "📊 Özet",
                    aiAnalysis!['summary'] ?? '',
                  ),

                  // İyi yönler
                  if (aiAnalysis!['positives'] != null)
                    _buildAnalysisSection(
                      "✅ İyi Yönler",
                      (aiAnalysis!['positives'] as List).join('\n• '),
                    ),

                  // Geliştirme alanları
                  if (aiAnalysis!['improvements'] != null)
                    _buildAnalysisSection(
                      "💡 Öneriler",
                      (aiAnalysis!['improvements'] as List).join('\n• '),
                    ),

                  // Önerilen yiyecekler
                  if (aiAnalysis!['suggestions'] != null)
                    _buildAnalysisSection(
                      "🥗 Önerilen Yiyecekler",
                      (aiAnalysis!['suggestions'] as List).join(', '),
                    ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisSection(String title, String content) {
    if (content.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Text(
            content.startsWith('• ') ? content : '• $content',
            style: TextStyle(color: Colors.grey.shade700, height: 1.6),
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 8) return const Color(0xFF43A047);
    if (score >= 6) return const Color(0xFFFB8C00);
    if (score >= 4) return const Color(0xFFFDD835);
    return const Color(0xFFE53935);
  }

  void _showAddMealDialog({String? mealType}) {
    final nameCtrl = TextEditingController();
    final calorieCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatCtrl = TextEditingController();
    String selectedMealType = mealType ?? 'breakfast';
    String selectedEmoji = '🍽️';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.close_rounded),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        "Yemek Ekle",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    // Öğün seçimi
                    const Text(
                      "Öğün",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: mealTypes.map((meal) {
                        final isSelected = selectedMealType == meal['type'];
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setModalState(
                              () => selectedMealType = meal['type'],
                            ),
                            child: Container(
                              margin: EdgeInsets.only(
                                right: meal != mealTypes.last ? 8 : 0,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (meal['color'] as Color).withOpacity(0.15)
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? meal['color'] as Color
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    meal['emoji'],
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    meal['label'],
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? meal['color'] as Color
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Hızlı seçim
                    const Text(
                      "Hızlı Seçim",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 45,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: commonFoods.length,
                        itemBuilder: (context, index) {
                          final food = commonFoods[index];
                          return GestureDetector(
                            onTap: () {
                              nameCtrl.text = food['name'];
                              calorieCtrl.text = food['calories'].toString();
                              proteinCtrl.text = (food['protein'] ?? 0)
                                  .toString();
                              carbsCtrl.text = (food['carbs'] ?? 0).toString();
                              fatCtrl.text = (food['fat'] ?? 0).toString();
                              setModalState(
                                () => selectedEmoji = food['emoji'],
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    food['emoji'],
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    food['name'].toString().split(' ').first,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Manuel giriş
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: "Yemek Adı",
                        prefixIcon: const Icon(
                          Icons.restaurant_rounded,
                          color: Color(0xFF43A047),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: calorieCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Kalori (kcal) *",
                        prefixIcon: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Color(0xFFFB8C00),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Makrolar
                    const Text(
                      "Makro Besinler (Opsiyonel)",
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: proteinCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Protein (g)",
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: carbsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Karb (g)",
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: fatCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Yağ (g)",
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      _showSnackBar('Yemek adı gerekli', isError: true);
                      return;
                    }
                    final calories = int.tryParse(calorieCtrl.text);
                    if (calories == null || calories <= 0) {
                      _showSnackBar(
                        'Geçerli kalori değeri girin',
                        isError: true,
                      );
                      return;
                    }
                    final db = await DatabaseHelper.getDatabase();
                    await db.insert('calorie_logs', {
                      'date': selectedDate.toIso8601String().substring(0, 10),
                      'time': DateFormat('HH:mm').format(DateTime.now()),
                      'name': nameCtrl.text.trim(),
                      'calories': calories,
                      'protein': int.tryParse(proteinCtrl.text) ?? 0,
                      'carbs': int.tryParse(carbsCtrl.text) ?? 0,
                      'fat': int.tryParse(fatCtrl.text) ?? 0,
                      'mealType': selectedMealType,
                      'emoji': selectedEmoji,
                    });
                    Navigator.pop(context);
                    _loadData();
                    _showSnackBar('Yemek eklendi ✓', isError: false);
                  },
                  child: Container(
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF43A047).withOpacity(0.4),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: Colors.white),
                          SizedBox(width: 10),
                          Text(
                            "Yemek Ekle",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
