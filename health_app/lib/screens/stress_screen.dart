import 'package:flutter/material.dart';
import '../db/database.dart';
import 'package:health_app/models/StressLevel.dart';

class StressScreen extends StatefulWidget {
  const StressScreen({super.key});

  @override
  State<StressScreen> createState() => _StressScreenState();
}

class _StressScreenState extends State<StressScreen>
    with SingleTickerProviderStateMixin {
  double stressLevel = 5;
  List<Map<String, dynamic>> stressHistory = [];
  bool isLoading = true;
  bool isSaving = false;

  late AnimationController _animationController;
  late Animation<double> _animation;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  final List<StressLevel> stressLevels = [
    StressLevel(
      minLevel: 0,
      maxLevel: 2,
      label: "Rahat",
      emoji: "😌",
      description: "Sakin ve huzurluyum",
      color: const Color(0xFF43A047),
      gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
    ),
    StressLevel(
      minLevel: 3,
      maxLevel: 4,
      label: "İyi",
      emoji: "🙂",
      description: "Her şey yolunda",
      color: const Color(0xFF00ACC1),
      gradient: const [Color(0xFF00ACC1), Color(0xFF26C6DA)],
    ),
    StressLevel(
      minLevel: 5,
      maxLevel: 6,
      label: "Normal",
      emoji: "😐",
      description: "Biraz gerginim",
      color: const Color(0xFFFF9800),
      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
    ),
    StressLevel(
      minLevel: 7,
      maxLevel: 8,
      label: "Stresli",
      emoji: "😣",
      description: "Oldukça stres altındayım",
      color: const Color(0xFFFF5722),
      gradient: const [Color(0xFFFF5722), Color(0xFFFF8A65)],
    ),
    StressLevel(
      minLevel: 9,
      maxLevel: 10,
      label: "Çok Stresli",
      emoji: "😖",
      description: "Çok yüksek stres seviyesi",
      color: const Color(0xFFE53935),
      gradient: const [Color(0xFFE53935), Color(0xFFEF5350)],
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
    _animationController.dispose();
    super.dispose();
  }

  StressLevel getCurrentLevel() {
    return stressLevels.firstWhere(
      (level) => stressLevel >= level.minLevel && stressLevel <= level.maxLevel,
      orElse: () => stressLevels[2],
    );
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      // Bugünkü kayıt
      final todayResult = await db.query(
        'stress',
        where: 'date = ?',
        whereArgs: [today],
        limit: 1,
      );

      if (todayResult.isNotEmpty) {
        stressLevel = (todayResult.first['level'] as num).toDouble();
      }

      // Geçmiş kayıtlar
      final historyResult = await db.query(
        'stress',
        orderBy: 'date DESC',
        limit: 7,
      );

      stressHistory = historyResult;
      _animationController.forward();
    } catch (e) {
      // Tablo yoksa oluştur
      debugPrint("Stress veri yükleme hatası: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> saveStress() async {
    setState(() => isSaving = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      // Bugünkü kaydı sil ve yenisini ekle
      await db.delete('stress', where: 'date = ?', whereArgs: [today]);
      await db.insert('stress', {'date': today, 'level': stressLevel.toInt()});

      await loadData();
      _showSnackBar("Stres seviyesi kaydedildi ✓", isError: false);
    } catch (e) {
      _showSnackBar("Kaydetme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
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

  String _formatDateTurkish(DateTime date) {
    const monthsTR = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];

    final now = DateTime.now();
    if (DateUtils.isSameDay(date, now)) {
      return "Bugün";
    } else if (DateUtils.isSameDay(
      date,
      now.subtract(const Duration(days: 1)),
    )) {
      return "Dün";
    } else {
      return "${date.day} ${monthsTR[date.month - 1]}";
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLevel = getCurrentLevel();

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
                          "Stres Seviyesi",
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
                      gradient: LinearGradient(colors: currentLevel.gradient),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: currentLevel.color.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.psychology_rounded,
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
                  ? Center(
                      child: CircularProgressIndicator(
                        color: currentLevel.color,
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Ana gösterge kartı
                        _buildMainCard(currentLevel),
                        const SizedBox(height: 20),

                        // Slider kartı
                        _buildSliderCard(currentLevel),
                        const SizedBox(height: 20),

                        // Seviye açıklamaları
                        _buildLevelsCard(),
                        const SizedBox(height: 20),

                        // Kaydet butonu
                        _buildSaveButton(currentLevel),

                        // Geçmiş
                        if (stressHistory.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          _buildHistorySection(),
                        ],

                        const SizedBox(height: 20),

                        // Bilgi kutusu
                        _buildInfoBox(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ANA KART =================
  Widget _buildMainCard(StressLevel level) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: level.gradient,
            ),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: level.color.withOpacity(0.4),
                blurRadius: 25,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              // Emoji container
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    level.emoji,
                    style: const TextStyle(fontSize: 56),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                level.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  level.description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.95),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Seviye göstergesi
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "${stressLevel.toInt()}",
                      style: TextStyle(
                        color: level.color,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      " / 10",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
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
  }

  // ================= SLIDER KARTI =================
  Widget _buildSliderCard(StressLevel level) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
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
                  color: level.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.tune_rounded, color: level.color, size: 22),
              ),
              const SizedBox(width: 12),
              const Text(
                "Stres Seviyeni Ayarla",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Custom slider
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: level.color,
              inactiveTrackColor: level.color.withOpacity(0.2),
              thumbColor: level.color,
              overlayColor: level.color.withOpacity(0.15),
              trackHeight: 12,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 16,
                elevation: 4,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 28),
            ),
            child: Slider(
              value: stressLevel,
              min: 0,
              max: 10,
              divisions: 10,
              onChanged: (value) => setState(() => stressLevel = value),
            ),
          ),
          const SizedBox(height: 12),

          // Seviye numaraları
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(11, (index) {
                final isSelected = stressLevel.toInt() == index;
                return Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? level.color : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      "$index",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? Colors.white : Colors.grey.shade500,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // ================= SEVİYE AÇIKLAMALARI =================
  Widget _buildLevelsCard() {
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
                "Seviye Açıklamaları",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...stressLevels.map((level) {
            final isCurrentLevel =
                stressLevel >= level.minLevel && stressLevel <= level.maxLevel;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isCurrentLevel
                    ? level.color.withOpacity(0.1)
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isCurrentLevel ? level.color : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Text(level.emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${level.label} (${level.minLevel}-${level.maxLevel})",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: isCurrentLevel
                                ? level.color
                                : Colors.grey.shade700,
                          ),
                        ),
                        Text(
                          level.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrentLevel)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: level.color,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // ================= KAYDET BUTONU =================
  Widget _buildSaveButton(StressLevel level) {
    return GestureDetector(
      onTap: isSaving ? null : saveStress,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: level.gradient),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: level.color.withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 8),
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
                    Icon(Icons.save_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 10),
                    Text(
                      "Kaydet",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ================= GEÇMİŞ =================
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
                "Geçmiş Kayıtlar",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bar chart görünümü
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: stressHistory.reversed.map((entry) {
                final date = DateTime.parse(entry['date'] as String);
                final level = (entry['level'] as num).toDouble();
                final levelData = stressLevels.firstWhere(
                  (l) => level >= l.minLevel && level <= l.maxLevel,
                  orElse: () => stressLevels[2],
                );
                final isToday = entry['date'] == today;
                final barHeight = (level / 10) * 100;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          levelData.emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          height: barHeight,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: levelData.gradient,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: isToday
                                ? [
                                    BoxShadow(
                                      color: levelData.color.withOpacity(0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatDateTurkish(date),
                          style: TextStyle(
                            fontSize: 10,
                            color: isToday
                                ? levelData.color
                                : Colors.grey.shade500,
                            fontWeight: isToday
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ================= BİLGİ KUTUSU =================
  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF5E35B1).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5E35B1).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF5E35B1).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFF5E35B1),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              "Stres seviyenizi düzenli takip etmek, sağlığınızı yönetmenize yardımcı olur.",
              style: TextStyle(
                color: Colors.purple.shade800,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
