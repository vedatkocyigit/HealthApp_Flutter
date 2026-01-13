import 'package:flutter/material.dart';
import '../db/database.dart';
import 'package:health_app/models/MeasureLocation.dart';
import 'package:health_app/models/TempCategory.dart';


class BodyTemperatureScreen extends StatefulWidget {
  const BodyTemperatureScreen({super.key});

  @override
  State<BodyTemperatureScreen> createState() => _BodyTemperatureScreenState();
}

class _BodyTemperatureScreenState extends State<BodyTemperatureScreen>
    with SingleTickerProviderStateMixin {
  final tempCtrl = TextEditingController();
  List<Map<String, dynamic>> records = [];
  bool isLoading = true;
  bool isSaving = false;
  String selectedLocation = "mouth"; // mouth, armpit, ear, forehead

  late AnimationController _animationController;
  late Animation<double> _animation;

  // Ölçüm yerleri
  final List<MeasureLocation> locations = [
    MeasureLocation(
      key: "mouth",
      label: "Ağız",
      icon: Icons.sentiment_satisfied_rounded,
      color: const Color(0xFFE91E63),
      offset: 0.0, // Referans
    ),
    MeasureLocation(
      key: "armpit",
      label: "Koltuk Altı",
      icon: Icons.accessibility_new_rounded,
      color: const Color(0xFF1E88E5),
      offset: 0.5, // +0.5°C ekle
    ),
    MeasureLocation(
      key: "ear",
      label: "Kulak",
      icon: Icons.hearing_rounded,
      color: const Color(0xFF43A047),
      offset: 0.0,
    ),
    MeasureLocation(
      key: "forehead",
      label: "Alın",
      icon: Icons.face_rounded,
      color: const Color(0xFF7C4DFF),
      offset: 0.3, // +0.3°C ekle
    ),
  ];

  // Ateş kategorileri
  final List<TempCategory> categories = [
    TempCategory(
      label: "Düşük",
      minValue: 30.0,
      maxValue: 36.0,
      color: const Color(0xFF42A5F5),
      gradient: const [Color(0xFF42A5F5), Color(0xFF64B5F6)],
      icon: Icons.ac_unit_rounded,
      description: "Hipotermi riski - Isının",
      emoji: "🥶",
    ),
    TempCategory(
      label: "Normal",
      minValue: 36.0,
      maxValue: 37.2,
      color: const Color(0xFF43A047),
      gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
      icon: Icons.check_circle_rounded,
      description: "Vücut sıcaklığı normal",
      emoji: "😊",
    ),
    TempCategory(
      label: "Hafif Ateş",
      minValue: 37.2,
      maxValue: 38.0,
      color: const Color(0xFFFF9800),
      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
      icon: Icons.warning_rounded,
      description: "Hafif ateşiniz var",
      emoji: "🤒",
    ),
    TempCategory(
      label: "Ateş",
      minValue: 38.0,
      maxValue: 39.0,
      color: const Color(0xFFFF5722),
      gradient: const [Color(0xFFFF5722), Color(0xFFFF8A65)],
      icon: Icons.local_fire_department_rounded,
      description: "Ateşiniz yüksek",
      emoji: "🔥",
    ),
    TempCategory(
      label: "Yüksek Ateş",
      minValue: 39.0,
      maxValue: 45.0,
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
    tempCtrl.dispose();
    _animationController.dispose();
    super.dispose();
  }

  TempCategory getCategory(double value) {
    for (var cat in categories) {
      if (value >= cat.minValue && value < cat.maxValue) {
        return cat;
      }
    }
    return categories.last;
  }

  MeasureLocation getLocation(String? key) {
    return locations.firstWhere(
      (l) => l.key == key,
      orElse: () => locations[0],
    );
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      records = await db.query(
        'body_temperature',
        orderBy: 'date DESC',
        limit: 30,
      );
      _animationController.forward();
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> save() async {
    final value = double.tryParse(tempCtrl.text.replaceAll(',', '.'));

    if (value == null) {
      _showSnackBar("Lütfen geçerli bir değer girin", isError: true);
      return;
    }

    if (value < 30.0 || value > 45.0) {
      _showSnackBar("Değer 30-45°C arasında olmalı", isError: true);
      return;
    }

    setState(() => isSaving = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      await db.insert('body_temperature', {
        'value': value,
        'date': DateTime.now().toIso8601String(),
        'location': selectedLocation,
      });

      tempCtrl.clear();
      await loadData();

      final category = getCategory(value);
      _showSnackBar(
        "${category.emoji} Sıcaklık kaydedildi: $value°C",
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
        await db.delete('body_temperature', where: 'id = ?', whereArgs: [id]);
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
  double? _calculateAverage() {
    if (records.isEmpty) return null;
    final sum = records.fold<double>(
      0,
      (sum, r) => sum + (r['value'] as num).toDouble(),
    );
    return double.parse((sum / records.length).toStringAsFixed(1));
  }

  @override
  Widget build(BuildContext context) {
    TempCategory? lastCategory;
    if (records.isNotEmpty) {
      lastCategory = getCategory((records.first['value'] as num).toDouble());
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
                          "Vücut Sıcaklığı",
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
                            const [Color(0xFFFF5722), Color(0xFFFF8A65)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (lastCategory?.color ?? const Color(0xFFFF5722))
                                  .withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.thermostat_rounded,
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
                        color: Color(0xFFFF5722),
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

                        // Termometre görselleştirme
                        _buildThermometerCard(),
                        const SizedBox(height: 20),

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
    TempCategory category,
  ) {
    final value = (record['value'] as num).toDouble();
    final location = getLocation(record['location'] as String?);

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
                            Icon(location.icon, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              location.label,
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
                          category.emoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          value.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                            color: category.color,
                            letterSpacing: -2,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "°C",
                              style: TextStyle(
                                fontSize: 24,
                                color: category.color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _formatDate(record['date']),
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
                    child: Text(
                      category.description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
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

  // ================= TERMOMETRE KARTI =================
  Widget _buildThermometerCard() {
    final avg = _calculateAverage();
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
                "Sıcaklık Skalası",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Termometre bar
          Container(
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF42A5F5), // Düşük
                  Color(0xFF43A047), // Normal
                  Color(0xFFFF9800), // Hafif
                  Color(0xFFFF5722), // Ateş
                  Color(0xFFE53935), // Yüksek
                ],
              ),
            ),
            child: Stack(
              children: [
                // Değerler
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTempLabel("35°", Colors.white),
                        _buildTempLabel("36°", Colors.white),
                        _buildTempLabel("37°", Colors.white),
                        _buildTempLabel("38°", Colors.white),
                        _buildTempLabel("39°", Colors.white),
                        _buildTempLabel("40°", Colors.white),
                      ],
                    ),
                  ),
                ),
                // Ortalama işareti
                if (avg != null)
                  Positioned(
                    left: _calculatePosition(
                      avg,
                      MediaQuery.of(context).size.width - 80,
                    ),
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Ortalama bilgisi
          if (avg != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: avgCategory.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: avgCategory.color.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Text(avgCategory.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Ortalama Sıcaklık",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          "$avg°C - ${avgCategory.label}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: avgCategory.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    "${records.length} ölçüm",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTempLabel(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 2)],
      ),
    );
  }

  double _calculatePosition(double value, double width) {
    // 35-40°C aralığını map et
    final normalized = ((value - 35) / 5).clamp(0.0, 1.0);
    return normalized * width + 20;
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
                  color: const Color(0xFFFF5722).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_circle_rounded,
                  color: Color(0xFFFF5722),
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

          // Ölçüm yeri seçici
          const Text(
            "Ölçüm Yeri",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: locations.map((loc) {
              final isSelected = selectedLocation == loc.key;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedLocation = loc.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.only(
                      right: loc != locations.last ? 8 : 0,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? loc.color.withOpacity(0.15)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? loc.color : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          loc.icon,
                          size: 24,
                          color: isSelected ? loc.color : Colors.grey.shade500,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          loc.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? loc.color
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
                    color: const Color(0xFFFF5722).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.thermostat_rounded,
                    color: Color(0xFFFF5722),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: tempCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: "36.5",
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF5722).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    "°C",
                    style: TextStyle(
                      color: Color(0xFFFF5722),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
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
                  colors: [Color(0xFFFF5722), Color(0xFFFF8A65)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF5722).withOpacity(0.35),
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
                      Text(cat.emoji, style: const TextStyle(fontSize: 20)),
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
                          "${cat.minValue.toStringAsFixed(0)}-${cat.maxValue.toStringAsFixed(0)}°C",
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
            final value = (record['value'] as num).toDouble();
            final category = getCategory(value);
            final location = getLocation(record['location'] as String?);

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
                        style: const TextStyle(fontSize: 20),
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
                                value.toStringAsFixed(1),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: category.color,
                                ),
                              ),
                              Text(
                                "°C",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: category.color,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                location.icon,
                                size: 12,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                location.label,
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
              color: const Color(0xFFFF5722).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.thermostat_outlined,
              size: 50,
              color: Color(0xFFFF5722),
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
            "İlk vücut sıcaklığı ölçümünüzü kaydedin",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
