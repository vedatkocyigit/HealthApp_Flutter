import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import '../db/database.dart';
import 'package:health_app/models/DrinkType.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen>
    with SingleTickerProviderStateMixin {
  int dailyGoal = 2000;
  int todayHydration = 0;
  List<Map<String, dynamic>> todayLogs = [];
  bool isLoading = true;

  late AnimationController _animationController;
  late Animation<double> _animation;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  // İçecek kategorileri
  final Map<String, List<DrinkType>> drinkCategories = {
    'Su & Maden Suyu': [
      DrinkType(
        key: "water",
        name: "Su",
        icon: Icons.water_drop_rounded,
        hydrationFactor: 1.0,
        color: const Color(0xFF1E88E5),
      ),
      DrinkType(
        key: "sparkling",
        name: "Soda",
        icon: Icons.bubble_chart_rounded,
        hydrationFactor: 0.95,
        color: const Color(0xFF42A5F5),
      ),
      DrinkType(
        key: "mineral",
        name: "Maden Suyu",
        icon: Icons.water_rounded,
        hydrationFactor: 0.95,
        color: const Color(0xFF29B6F6),
      ),
    ],
    'Kahve': [
      DrinkType(
        key: "coffee",
        name: "Kahve",
        icon: Icons.coffee_rounded,
        hydrationFactor: 0.7,
        color: const Color(0xFF6D4C41),
      ),
      DrinkType(
        key: "espresso",
        name: "Espresso",
        icon: Icons.local_cafe_rounded,
        hydrationFactor: 0.6,
        color: const Color(0xFF5D4037),
      ),
      DrinkType(
        key: "latte",
        name: "Latte",
        icon: Icons.local_cafe_rounded,
        hydrationFactor: 0.75,
        color: const Color(0xFF8D6E63),
      ),
      DrinkType(
        key: "cappuccino",
        name: "Cappuccino",
        icon: Icons.local_cafe_rounded,
        hydrationFactor: 0.75,
        color: const Color(0xFFA1887F),
      ),
    ],
    'Çay': [
      DrinkType(
        key: "black_tea",
        name: "Siyah Çay",
        icon: Icons.emoji_food_beverage_rounded,
        hydrationFactor: 0.8,
        color: const Color(0xFFD84315),
      ),
      DrinkType(
        key: "green_tea",
        name: "Yeşil Çay",
        icon: Icons.emoji_food_beverage_rounded,
        hydrationFactor: 0.85,
        color: const Color(0xFF43A047),
      ),
      DrinkType(
        key: "herbal_tea",
        name: "Bitki Çayı",
        icon: Icons.local_florist_rounded,
        hydrationFactor: 0.9,
        color: const Color(0xFF66BB6A),
      ),
    ],
    'Meyve Suyu': [
      DrinkType(
        key: "orange",
        name: "Portakal Suyu",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.85,
        color: const Color(0xFFFF9800),
      ),
      DrinkType(
        key: "apple",
        name: "Elma Suyu",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.85,
        color: const Color(0xFF8BC34A),
      ),
      DrinkType(
        key: "mixed_juice",
        name: "Karışık Meyve",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.8,
        color: const Color(0xFFE91E63),
      ),
      DrinkType(
        key: "smoothie",
        name: "Smoothie",
        icon: Icons.blender_rounded,
        hydrationFactor: 0.75,
        color: const Color(0xFFAB47BC),
      ),
    ],
    'Süt Ürünleri': [
      DrinkType(
        key: "milk",
        name: "Süt",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.8,
        color: const Color(0xFFECEFF1),
      ),
      DrinkType(
        key: "yogurt",
        name: "Ayran",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.85,
        color: const Color(0xFFE0E0E0),
      ),
      DrinkType(
        key: "chocolate_milk",
        name: "Çikolatalı Süt",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.75,
        color: const Color(0xFF795548),
      ),
    ],
    'Gazlı İçecekler': [
      DrinkType(
        key: "cola",
        name: "Kola",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.6,
        color: const Color(0xFF37474F),
      ),
      DrinkType(
        key: "soda_drink",
        name: "Gazoz",
        icon: Icons.local_drink_rounded,
        hydrationFactor: 0.7,
        color: const Color(0xFF78909C),
      ),
      DrinkType(
        key: "energy",
        name: "Enerji İçeceği",
        icon: Icons.flash_on_rounded,
        hydrationFactor: 0.5,
        color: const Color(0xFFFFD600),
      ),
    ],
    'Spor İçecekleri': [
      DrinkType(
        key: "isotonic",
        name: "İzotonik",
        icon: Icons.directions_run_rounded,
        hydrationFactor: 0.9,
        color: const Color(0xFF00BCD4),
      ),
      DrinkType(
        key: "protein",
        name: "Protein Shake",
        icon: Icons.fitness_center_rounded,
        hydrationFactor: 0.75,
        color: const Color(0xFF7C4DFF),
      ),
      DrinkType(
        key: "electrolyte",
        name: "Elektrolit",
        icon: Icons.bolt_rounded,
        hydrationFactor: 0.95,
        color: const Color(0xFF00E676),
      ),
    ],
  };

  List<DrinkType> get allDrinks =>
      drinkCategories.values.expand((e) => e).toList();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    loadData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      final profile = await db.query(
        'profile',
        where: 'id = ?',
        whereArgs: [1],
      );
      if (profile.isNotEmpty) {
        final weight = (profile.first['weight'] ?? 70) as int;
        final birthYear =
            (profile.first['birthYear'] ?? DateTime.now().year - 25) as int;
        final age = DateTime.now().year - birthYear;
        dailyGoal = (weight * 30) + (age < 30 ? 300 : 0);
      }

      final total = await db.rawQuery(
        'SELECT SUM(hydration) as total FROM water WHERE date = ?',
        [today],
      );
      todayHydration = ((total.first['total'] ?? 0) as num).round();

      todayLogs = await db.query(
        'water',
        where: 'date = ?',
        whereArgs: [today],
        orderBy: 'id DESC',
      );

      _animationController.forward();
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> addDrink({
    required DrinkType drink,
    required int amountMl,
  }) async {
    try {
      final db = await DatabaseHelper.getDatabase();
      final now = DateTime.now();
      final hydration = (amountMl * drink.hydrationFactor).round();

      await db.insert('water', {
        'date': today,
        'time':
            "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}",
        'amount': amountMl,
        'type': drink.key,
        'hydration': hydration,
        'note': drink.name,
      });

      await loadData();
      _showSnackBar("${drink.name} eklendi ✓", isError: false);
    } catch (e) {
      _showSnackBar("Ekleme hatası: $e", isError: true);
    }
  }

  Future<void> deleteDrink(int id) async {
    try {
      final db = await DatabaseHelper.getDatabase();
      await db.delete('water', where: 'id = ?', whereArgs: [id]);
      await loadData();
      _showSnackBar("Kayıt silindi", isError: false);
    } catch (e) {
      _showSnackBar("Silme hatası: $e", isError: true);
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

  String _getMotivationText() {
    final percent = dailyGoal == 0 ? 0.0 : (todayHydration / dailyGoal);
    if (percent >= 1.0) return "🎉 Harika! Hedefe ulaştın!";
    if (percent >= 0.75) return "💧 Neredeyse tamam!";
    if (percent >= 0.5) return "👍 Yarıyı geçtin!";
    if (percent >= 0.25) return "🚰 İyi gidiyorsun!";
    return "💦 Su içmeye başla!";
  }

  @override
  Widget build(BuildContext context) {
    final progress = dailyGoal == 0
        ? 0.0
        : (todayHydration / dailyGoal).clamp(0.0, 1.0);
    final remaining = (dailyGoal - todayHydration).clamp(0, dailyGoal);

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
                          "Günlük Takip",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Su Takibi",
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
                  GestureDetector(
                    onTap: _openAddDrinkModal,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E88E5).withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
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
                        color: Color(0xFF1E88E5),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Motivasyon kartı
                        _buildMotivationCard(),
                        const SizedBox(height: 20),

                        // Progress kartı
                        _buildProgressCard(progress, remaining),
                        const SizedBox(height: 20),

                        // Hızlı ekleme
                        _buildQuickAddSection(),
                        const SizedBox(height: 24),

                        // Kayıtlar
                        if (todayLogs.isNotEmpty) ...[
                          _buildLogsHeader(),
                          const SizedBox(height: 12),
                          ...todayLogs.map(_buildLogItem),
                        ] else
                          _buildEmptyState(),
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
          colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E88E5).withOpacity(0.35),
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
                  "Bugün ${(todayHydration / 1000).toStringAsFixed(1)}L içtin",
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
              Icons.water_drop_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
        ],
      ),
    );
  }

  // ================= PROGRESS KARTI =================
  Widget _buildProgressCard(double progress, int remaining) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return CircularPercentIndicator(
                radius: 120,
                lineWidth: 16,
                percent: progress * _animation.value,
                backgroundColor: const Color(0xFF1E88E5).withOpacity(0.15),
                linearGradient: const LinearGradient(
                  colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                ),
                circularStrokeCap: CircularStrokeCap.round,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: Color(0xFF1E88E5),
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "${(todayHydration / 1000).toStringAsFixed(1)}L",
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2D2D),
                        letterSpacing: -1,
                      ),
                    ),
                    Text(
                      "/ ${(dailyGoal / 1000).toStringAsFixed(1)}L",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "%${(progress * 100).toInt()}",
                        style: const TextStyle(
                          color: Color(0xFF1E88E5),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildInfoItem(
                    icon: Icons.flag_rounded,
                    title: "Hedef",
                    value: "${dailyGoal}ml",
                    color: const Color(0xFF1E88E5),
                  ),
                ),
                Container(width: 1, height: 50, color: Colors.grey.shade300),
                Expanded(
                  child: _buildInfoItem(
                    icon: Icons.hourglass_bottom_rounded,
                    title: "Kalan",
                    value: "${remaining}ml",
                    color: const Color(0xFFFF9800),
                  ),
                ),
                Container(width: 1, height: 50, color: Colors.grey.shade300),
                Expanded(
                  child: _buildInfoItem(
                    icon: Icons.local_drink_rounded,
                    title: "Kayıt",
                    value: "${todayLogs.length}",
                    color: const Color(0xFF43A047),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  // ================= HIZLI EKLEME =================
  Widget _buildQuickAddSection() {
    final quickDrinks = [
      DrinkType(
        key: "water",
        name: "Su",
        icon: Icons.water_drop_rounded,
        hydrationFactor: 1.0,
        color: const Color(0xFF1E88E5),
      ),
      DrinkType(
        key: "black_tea",
        name: "Çay",
        icon: Icons.emoji_food_beverage_rounded,
        hydrationFactor: 0.8,
        color: const Color(0xFFD84315),
      ),
      DrinkType(
        key: "coffee",
        name: "Kahve",
        icon: Icons.coffee_rounded,
        hydrationFactor: 0.7,
        color: const Color(0xFF6D4C41),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Hızlı Ekle",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: quickDrinks.map((drink) {
            return Expanded(
              child: GestureDetector(
                onTap: () => _showQuickAddDialog(drink),
                child: Container(
                  margin: EdgeInsets.only(
                    right: drink != quickDrinks.last ? 12 : 0,
                  ),
                  padding: const EdgeInsets.all(16),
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
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: drink.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(drink.icon, color: drink.color, size: 26),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        drink.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  void _showQuickAddDialog(DrinkType drink) {
    final amounts = [100, 200, 250, 330, 500];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: drink.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(drink.icon, color: drink.color, size: 24),
                ),
                const SizedBox(width: 14),
                Text(
                  drink.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              "Miktar seçin",
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: amounts.map((ml) {
                return GestureDetector(
                  onTap: () {
                    addDrink(drink: drink, amountMl: ml);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: drink.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: drink.color.withOpacity(0.3)),
                    ),
                    child: Text(
                      "${ml}ml",
                      style: TextStyle(
                        color: drink.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ================= KAYITLAR BAŞLIĞI =================
  Widget _buildLogsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Bugünkü Kayıtlar",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E88E5).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            "${todayLogs.length} kayıt",
            style: const TextStyle(
              color: Color(0xFF1E88E5),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  // ================= KAYIT ÖĞESİ =================
  Widget _buildLogItem(Map<String, dynamic> item) {
    final drink = allDrinks.firstWhere(
      (d) => d.key == item['type'],
      orElse: () => allDrinks.first,
    );
    final amount = item['amount'] ?? 0;

    return Dismissible(
      key: Key(item['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 26),
      ),
      onDismissed: (_) => deleteDrink(item['id'] as int),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: drink.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(drink.icon, size: 22, color: drink.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    drink.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        (item['time'] ?? "--:--").toString(),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: drink.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "${amount}ml",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: drink.color,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= BOŞ DURUM =================
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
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
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1E88E5).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.water_drop_outlined,
              size: 50,
              color: Color(0xFF1E88E5),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Henüz kayıt yok",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Su içtiğinizde + butonuna basarak kaydedin",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // ================= TAM İÇECEK EKLEME MODALI =================
  void _openAddDrinkModal() {
    DrinkType? selected;
    final controller = TextEditingController();
    String selectedCategory = drinkCategories.keys.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Color(0xFFFDF8F5),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Handle
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 12, bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Başlık
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Text(
                          "İçecek Ekle",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D2D2D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Kategori seçici
                  SizedBox(
                    height: 44,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: drinkCategories.keys.length,
                      itemBuilder: (context, index) {
                        final category = drinkCategories.keys.elementAt(index);
                        final isSelected = selectedCategory == category;
                        return GestureDetector(
                          onTap: () =>
                              setModal(() => selectedCategory = category),
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF1E88E5)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                category,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade700,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // İçecek listesi
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.9,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: drinkCategories[selectedCategory]!.length,
                      itemBuilder: (context, index) {
                        final drink = drinkCategories[selectedCategory]![index];
                        final isSelected = selected?.key == drink.key;
                        return GestureDetector(
                          onTap: () => setModal(() => selected = drink),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? drink.color.withOpacity(0.15)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? drink.color
                                    : Colors.transparent,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(drink.icon, color: drink.color, size: 32),
                                const SizedBox(height: 8),
                                Text(
                                  drink.name,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? drink.color
                                        : Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: drink.color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    "%${(drink.hydrationFactor * 100).round()}",
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: drink.color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Miktar ve kaydet
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      MediaQuery.of(context).viewInsets.bottom + 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: TextField(
                            controller: controller,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: const InputDecoration(
                              labelText: "Miktar (ml)",
                              hintText: "Örn: 250",
                              border: InputBorder.none,
                              suffixText: "ml",
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () {
                            if (selected == null) {
                              _showSnackBar(
                                "Lütfen bir içecek seçin",
                                isError: true,
                              );
                              return;
                            }
                            final ml = int.tryParse(controller.text);
                            if (ml != null && ml > 0) {
                              addDrink(drink: selected!, amountMl: ml);
                              Navigator.pop(context);
                            } else {
                              _showSnackBar(
                                "Geçerli bir miktar girin",
                                isError: true,
                              );
                            }
                          },
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF1E88E5,
                                  ).withOpacity(0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    "Kaydet",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}