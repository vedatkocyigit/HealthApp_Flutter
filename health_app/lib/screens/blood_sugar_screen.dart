import 'package:flutter/material.dart';
import '../db/database.dart';
import 'package:health_app/models/MealTime.dart';
import 'package:health_app/models/SugarCategory.dart';

class BloodSugarScreen extends StatefulWidget {
  const BloodSugarScreen({super.key});

  @override
  State<BloodSugarScreen> createState() => _BloodSugarScreenState();
}

class _BloodSugarScreenState extends State<BloodSugarScreen>
    with SingleTickerProviderStateMixin {
  final sugarCtrl = TextEditingController();
  List<Map<String, dynamic>> records = [];
  bool isLoading = true;
  bool isSaving = false;
  String selectedMealTime =
      "fasting"; // fasting, before_meal, after_meal, bedtime

  late AnimationController _animationController;
  late Animation<double> _animation;

  // Ölçüm zamanları
  final List<MealTime> mealTimes = [
    MealTime(
      key: "fasting",
      label: "Açlık",
      icon: Icons.wb_sunny_rounded,
      color: const Color(0xFFFF9800),
    ),
    MealTime(
      key: "before_meal",
      label: "Yemek Öncesi",
      icon: Icons.restaurant_menu_rounded,
      color: const Color(0xFF1E88E5),
    ),
    MealTime(
      key: "after_meal",
      label: "Yemek Sonrası",
      icon: Icons.lunch_dining_rounded,
      color: const Color(0xFF43A047),
    ),
    MealTime(
      key: "bedtime",
      label: "Yatmadan Önce",
      icon: Icons.bedtime_rounded,
      color: const Color(0xFF5E35B1),
    ),
  ];

  // Kan şekeri kategorileri
  final List<SugarCategory> categories = [
    SugarCategory(
      label: "Düşük",
      minValue: 0,
      maxValue: 70,
      color: const Color(0xFF42A5F5),
      gradient: const [Color(0xFF42A5F5), Color(0xFF64B5F6)],
      icon: Icons.arrow_downward_rounded,
      description: "Hipoglisemi riski - Şeker alın",
      emoji: "⚠️",
    ),
    SugarCategory(
      label: "Normal",
      minValue: 70,
      maxValue: 100,
      color: const Color(0xFF43A047),
      gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
      icon: Icons.check_circle_rounded,
      description: "İdeal kan şekeri seviyesi",
      emoji: "✅",
    ),
    SugarCategory(
      label: "Yüksek Normal",
      minValue: 100,
      maxValue: 125,
      color: const Color(0xFFFF9800),
      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
      icon: Icons.warning_rounded,
      description: "Pre-diyabet riski",
      emoji: "⚡",
    ),
    SugarCategory(
      label: "Yüksek",
      minValue: 125,
      maxValue: 180,
      color: const Color(0xFFFF5722),
      gradient: const [Color(0xFFFF5722), Color(0xFFFF8A65)],
      icon: Icons.priority_high_rounded,
      description: "Diyabet belirtisi olabilir",
      emoji: "🔶",
    ),
    SugarCategory(
      label: "Çok Yüksek",
      minValue: 180,
      maxValue: 1000,
      color: const Color(0xFFE53935),
      gradient: const [Color(0xFFE53935), Color(0xFFEF5350)],
      icon: Icons.dangerous_rounded,
      description: "Acil - Doktora başvurun",
      emoji: "🚨",
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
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
    sugarCtrl.dispose();
    _animationController.dispose();
    super.dispose();
  }

  SugarCategory getCategory(int value) {
    for (var cat in categories) {
      if (value >= cat.minValue && value < cat.maxValue) {
        return cat;
      }
    }
    return categories.last;
  }

  MealTime getMealTime(String? key) {
    return mealTimes.firstWhere(
      (m) => m.key == key,
      orElse: () => mealTimes[0],
    );
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      records = await db.query('blood_sugar', orderBy: 'date DESC', limit: 30);
      _animationController.forward();
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> save() async {
    final value = int.tryParse(sugarCtrl.text);

    if (value == null) {
      _showSnackBar("Lütfen geçerli bir değer girin", isError: true);
      return;
    }

    if (value < 20 || value > 600) {
      _showSnackBar("Değer 20-600 mg/dL arasında olmalı", isError: true);
      return;
    }

    setState(() => isSaving = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      await db.insert('blood_sugar', {
        'value': value,
        'date': DateTime.now().toIso8601String(),
        'meal_time': selectedMealTime,
      });

      sugarCtrl.clear();
      await loadData();

      final category = getCategory(value);
      _showSnackBar(
        "${category.emoji} Kan şekeri kaydedildi: $value mg/dL",
        isError: false,
      );
    } catch (e) {
      _showSnackBar("Kaydetme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> deleteRecord(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Kaydı Sil"),
        content: const Text("Bu kaydı silmek istediğinizden emin misiniz?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("İptal", style: TextStyle(color: Colors.grey.shade600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Sil", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final db = await DatabaseHelper.getDatabase();
        await db.delete('blood_sugar', where: 'id = ?', whereArgs: [id]);
        await loadData();
        _showSnackBar("Kayıt silindi", isError: false);
      } catch (e) {
        _showSnackBar("Silme hatası: $e", isError: true);
      }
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

  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return "Az önce";
    if (diff.inHours < 1) return "${diff.inMinutes} dk önce";
    if (diff.inDays < 1) return "${diff.inHours} saat önce";
    if (diff.inDays == 1) return "Dün";
    if (diff.inDays < 7) return "${diff.inDays} gün önce";

    const months = [
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    return "${date.day} ${months[date.month - 1]}";
  }

  // Ortalama hesapla
  int? _calculateAverage() {
    if (records.isEmpty) return null;
    final sum = records.fold<int>(0, (sum, r) => sum + (r['value'] as int));
    return (sum / records.length).round();
  }

  // Min-Max hesapla
  Map<String, int>? _calculateMinMax() {
    if (records.isEmpty) return null;
    final values = records.map((r) => r['value'] as int).toList();
    return {
      'min': values.reduce((a, b) => a < b ? a : b),
      'max': values.reduce((a, b) => a > b ? a : b),
    };
  }

  @override
  Widget build(BuildContext context) {
    SugarCategory? lastCategory;
    if (records.isNotEmpty) {
      lastCategory = getCategory(records.first['value'] as int);
    }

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
                          "Sağlık Takibi",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Kan Şekeri",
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
                      gradient: LinearGradient(
                        colors:
                            lastCategory?.gradient ??
                            const [Color(0xFFFF9800), Color(0xFFFFB74D)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (lastCategory?.color ?? const Color(0xFFFF9800))
                                  .withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.bloodtype_rounded,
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
                        color: Color(0xFFFF9800),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Son kayıt kartı
                        if (records.isNotEmpty) ...[
                          _buildLastRecordCard(records.first, lastCategory!),
                          const SizedBox(height: 20),
                        ],

                        // İstatistik kartı
                        if (records.length >= 3) ...[
                          _buildStatsCard(),
                          const SizedBox(height: 20),
                        ],

                        // Giriş kartı
                        _buildInputCard(),
                        const SizedBox(height: 20),

                        // Kategori bilgisi
                        _buildCategoriesCard(),
                        const SizedBox(height: 20),

                        // Geçmiş kayıtlar
                        if (records.isNotEmpty)
                          _buildHistorySection()
                        else
                          _buildEmptyState(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= SON KAYIT KARTI =================
  Widget _buildLastRecordCard(
    Map<String, dynamic> record,
    SugarCategory category,
  ) {
    final value = record['value'] as int;
    final mealTime = getMealTime(record['meal_time'] as String?);

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * _animation.value),
          child: Opacity(
            opacity: _animation.value,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: category.gradient,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: category.color.withOpacity(0.4),
                    blurRadius: 25,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          category.icon,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Son Ölçüm",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              category.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(mealTime.icon, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              mealTime.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Değer
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "$value",
                          style: TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.bold,
                            color: category.color,
                            letterSpacing: -2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "mg/dL",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(record['date']),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          category.emoji,
                          style: const TextStyle(fontSize: 18),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          category.description,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.95),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ================= İSTATİSTİK KARTI =================
  Widget _buildStatsCard() {
    final avg = _calculateAverage();
    final minMax = _calculateMinMax();
    final avgCategory = avg != null ? getCategory(avg) : categories[1];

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  color: Color(0xFF1E88E5),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "İstatistikler",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const Spacer(),
              Text(
                "Son ${records.length} ölçüm",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  "Ortalama",
                  "${avg ?? '-'}",
                  "mg/dL",
                  avgCategory.color,
                  Icons.show_chart_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  "En Düşük",
                  "${minMax?['min'] ?? '-'}",
                  "mg/dL",
                  const Color(0xFF42A5F5),
                  Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatItem(
                  "En Yüksek",
                  "${minMax?['max'] ?? '-'}",
                  "mg/dL",
                  const Color(0xFFE53935),
                  Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    String unit,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            unit,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ================= GİRİŞ KARTI =================
  Widget _buildInputCard() {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9800).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_circle_rounded,
                  color: Color(0xFFFF9800),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Yeni Ölçüm Ekle",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Ölçüm zamanı seçici
          const Text(
            "Ölçüm Zamanı",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: mealTimes.map((meal) {
              final isSelected = selectedMealTime == meal.key;
              return GestureDetector(
                onTap: () => setState(() => selectedMealTime = meal.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? meal.color.withOpacity(0.15)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? meal.color : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        meal.icon,
                        size: 18,
                        color: isSelected ? meal.color : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        meal.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isSelected ? meal.color : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Değer girişi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.bloodtype_rounded,
                    color: Color(0xFFFF9800),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: sugarCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: "100",
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    "mg/dL",
                    style: TextStyle(
                      color: Color(0xFFFF9800),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Kaydet butonu
          GestureDetector(
            onTap: isSaving ? null : save,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF9800).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.save_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          SizedBox(width: 10),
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
    );
  }

  // ================= KATEGORİLER KARTI =================
  Widget _buildCategoriesCard() {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF5E35B1).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF5E35B1),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Referans Değerleri",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...categories
              .map(
                (cat) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cat.color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(cat.emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          cat.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cat.color,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cat.color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${cat.minValue}-${cat.maxValue == 1000 ? '∞' : cat.maxValue}",
                          style: TextStyle(
                            fontSize: 12,
                            color: cat.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ],
      ),
    );
  }

  // ================= GEÇMİŞ KAYITLAR =================
  Widget _buildHistorySection() {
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  color: Color(0xFF1E88E5),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Geçmiş Ölçümler",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${records.length} kayıt",
                  style: const TextStyle(
                    color: Color(0xFF1E88E5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...records.skip(1).take(10).map((record) {
            final value = record['value'] as int;
            final category = getCategory(value);
            final mealTime = getMealTime(record['meal_time'] as String?);

            return Dismissible(
              key: Key(record['id'].toString()),
              direction: DismissDirection.endToStart,
              background: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Colors.red.shade400,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.centerRight,
                child: const Icon(Icons.delete_rounded, color: Colors.white),
              ),
              onDismissed: (_) => deleteRecord(record['id'] as int),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: category.color.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: category.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        category.emoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                "$value",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: category.color,
                                ),
                              ),
                              Text(
                                " mg/dL",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                mealTime.icon,
                                size: 12,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                mealTime.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "• ${_formatDate(record['date'])}",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: category.color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        category.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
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
              color: const Color(0xFFFF9800).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bloodtype_outlined,
              size: 50,
              color: Color(0xFFFF9800),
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
            "İlk kan şekeri ölçümünüzü kaydedin",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
