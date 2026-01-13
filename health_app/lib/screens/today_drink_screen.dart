import 'package:flutter/material.dart';
import '../db/database.dart';
import '../services/ai_service.dart';

class TodayDrinkScreen extends StatefulWidget {
  const TodayDrinkScreen({super.key});

  @override
  State<TodayDrinkScreen> createState() => _TodayDrinkScreenState();
}

class _TodayDrinkScreenState extends State<TodayDrinkScreen> {
  int? weight;
  double? dailyWater;
  int todayHydration = 0;

  String mood = "Normal";

  bool isPeriod = false;
  bool hasPMS = false;
  int pmsSeverity = 1;

  String aiDrinkName = "";
  String drinkBenefit = "";
  bool aiLoading = false;
  bool isLoading = true;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  final Map<String, Map<String, dynamic>> moodData = {
    'Mutlu': {'emoji': '😊', 'color': const Color(0xFF43A047)},
    'Huzurlu': {'emoji': '😌', 'color': const Color(0xFF26A69A)},
    'Normal': {'emoji': '😐', 'color': const Color(0xFF1E88E5)},
    'Sinirli': {'emoji': '😠', 'color': const Color(0xFFE53935)},
    'Üzgün': {'emoji': '😔', 'color': const Color(0xFF5E35B1)},
    'Endişeli': {'emoji': '😟', 'color': const Color(0xFFFF9800)},
    'Yorgun': {'emoji': '😴', 'color': const Color(0xFF607D8B)},
  };

  final Map<String, Map<String, dynamic>> drinkInfo = {
    'Papatya Çayı': {'emoji': '🌼', 'benefit': 'Rahatlatıcı, kramp giderici'},
    'Zencefil Çayı': {'emoji': '🫚', 'benefit': 'Mide rahatsızlığı için ideal'},
    'Nane Limon': {'emoji': '🍋', 'benefit': 'Ferahlatıcı, sindirim dostu'},
    'Ayran': {'emoji': '🥛', 'benefit': 'Probiyotik, serinletici'},
    'Taze Portakal Suyu': {'emoji': '🍊', 'benefit': 'C vitamini deposu'},
    'Portakal Suyu': {'emoji': '🍊', 'benefit': 'C vitamini deposu'},
    'Yeşil Smoothie': {'emoji': '🥬', 'benefit': 'Vitamin ve mineral kaynağı'},
    'Smoothie': {'emoji': '🥤', 'benefit': 'Enerji ve vitamin kaynağı'},
    'Hindistan Cevizi Suyu': {'emoji': '🥥', 'benefit': 'Doğal elektrolit'},
    'Maden Suyu': {'emoji': '💧', 'benefit': 'Mineral takviyesi'},
    'Ihlamur': {'emoji': '🍵', 'benefit': 'Sakinleştirici, uyku için'},
    'Yeşil Çay': {'emoji': '🍵', 'benefit': 'Antioksidan, hafif enerji'},
    'Kefir': {'emoji': '🥛', 'benefit': 'Probiyotik, bağırsak dostu'},
    'Kuşburnu Çayı': {'emoji': '🫖', 'benefit': 'C vitamini, bağışıklık'},
    'Elma Suyu': {'emoji': '🍎', 'benefit': 'Doğal enerji kaynağı'},
    'Ballı Süt': {'emoji': '🍯', 'benefit': 'Rahatlatıcı, uyku için'},
    'Bitki Çayı': {'emoji': '🌿', 'benefit': 'Doğal rahatlama'},
    'Limonata': {'emoji': '🍋', 'benefit': 'Ferahlatıcı, C vitamini'},
  };

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      final profile = await db.query('profile', limit: 1);
      if (profile.isNotEmpty) {
        weight = profile.first['weight'] as int?;
        if (weight != null) {
          dailyWater = weight! * 0.035;
        }
      }

      final moodResult = await db.query(
        'mood',
        where: 'date = ?',
        whereArgs: [today],
        limit: 1,
      );
      if (moodResult.isNotEmpty) {
        mood = moodResult.first['mood'] as String? ?? "Normal";
      }

      final pmsResult = await db.query(
        'pms_journal',
        where: 'date = ?',
        whereArgs: [today],
        limit: 1,
      );
      if (pmsResult.isNotEmpty) {
        hasPMS = true;
        pmsSeverity = pmsResult.first['severity'] as int? ?? 1;
      }

      final periodResult = await db.query(
        'periods',
        orderBy: 'startDate DESC',
        limit: 1,
      );
      if (periodResult.isNotEmpty) {
        final startDateStr = periodResult.first['startDate'] as String;
        final periodLength = periodResult.first['periodLength'] as int;
        final startDate = DateTime.parse(startDateStr);
        final endDate = startDate.add(Duration(days: periodLength));
        final now = DateTime.now();
        isPeriod = now.isAfter(startDate) && now.isBefore(endDate);
      }

      final total = await db.rawQuery(
        'SELECT SUM(hydration) as total FROM water WHERE date = ?',
        [today],
      );
      todayHydration = ((total.first['total'] ?? 0) as num).round();
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> runAIDrinkSuggestion() async {
    final effectiveDailyWater = dailyWater ?? 2.2;

    setState(() {
      aiLoading = true;
      aiDrinkName = "";
      drinkBenefit = "";
    });

    final remainingMl = ((effectiveDailyWater * 1000).round() - todayHydration)
        .clamp(0, 5000);

    try {
      final drink = await AIService.suggestSmartDrink(
        mood: mood,
        isPeriod: isPeriod,
        hasPMS: hasPMS,
        pmsSeverity: pmsSeverity,
        hydrationLeftMl: remainingMl,
      );

      if (mounted) {
        setState(() {
          aiDrinkName = drink;
          drinkBenefit = _getDrinkBenefit(drink);
        });
      }
    } catch (e) {
      if (mounted) {
        final fallback = _getLocalFallback();
        setState(() {
          aiDrinkName = fallback;
          drinkBenefit = _getDrinkBenefit(fallback);
        });
      }
    }

    if (mounted) setState(() => aiLoading = false);
  }

  String _getLocalFallback() {
    if (isPeriod) return "Papatya Çayı";
    if (hasPMS && pmsSeverity >= 3) return "Ihlamur";
    if (hasPMS) return "Nane Limon";
    switch (mood) {
      case "Sinirli":
        return "Papatya Çayı";
      case "Endişeli":
        return "Ihlamur";
      case "Üzgün":
        return "Ballı Süt";
      case "Yorgun":
        return "Yeşil Çay";
      case "Mutlu":
        return "Yeşil Smoothie";
      case "Huzurlu":
        return "Nane Limon";
      default:
        return "Ayran";
    }
  }

  String _getDrinkEmoji(String drink) {
    if (drinkInfo.containsKey(drink)) return drinkInfo[drink]!['emoji'];
    for (var entry in drinkInfo.entries) {
      if (drink.toLowerCase().contains(entry.key.toLowerCase()))
        return entry.value['emoji'];
    }
    return '🥤';
  }

  String _getDrinkBenefit(String drink) {
    if (drinkInfo.containsKey(drink)) return drinkInfo[drink]!['benefit'];
    for (var entry in drinkInfo.entries) {
      if (drink.toLowerCase().contains(entry.key.toLowerCase()))
        return entry.value['benefit'];
    }
    return 'Sağlığınız için önerildi';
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
    final effectiveDailyWater = dailyWater ?? 2.2;
    final remainingWater =
        ((effectiveDailyWater * 1000).round() - todayHydration).clamp(0, 10000);

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF7C4DFF),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildWaterStatusCard(
                          remainingWater,
                          effectiveDailyWater,
                        ),
                        const SizedBox(height: 20),
                        _buildHealthDataCard(),
                        const SizedBox(height: 24),
                        _buildAIButton(),
                        if (aiDrinkName.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _buildAIResultCard(),
                        ],
                        const SizedBox(height: 20),
                        _buildInfoBox(),
                      ],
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
                  "Yapay Zeka",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "İçecek Önerisi",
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
                colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C4DFF).withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterStatusCard(int remainingWater, double effectiveDailyWater) {
    final progress = (todayHydration / (effectiveDailyWater * 1000)).clamp(
      0.0,
      1.0,
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E88E5).withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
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
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Bugünkü Su Durumu",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildWaterStat(
                    "Hedef",
                    "${effectiveDailyWater.toStringAsFixed(1)}L",
                    Icons.flag_rounded,
                  ),
                ),
                Container(
                  width: 1,
                  height: 45,
                  color: Colors.white.withOpacity(0.3),
                ),
                Expanded(
                  child: _buildWaterStat(
                    "İçilen",
                    "${(todayHydration / 1000).toStringAsFixed(1)}L",
                    Icons.local_drink_rounded,
                  ),
                ),
                Container(
                  width: 1,
                  height: 45,
                  color: Colors.white.withOpacity(0.3),
                ),
                Expanded(
                  child: _buildWaterStat(
                    "Kalan",
                    "${(remainingWater / 1000).toStringAsFixed(1)}L",
                    Icons.hourglass_bottom_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 12,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "%${(progress * 100).toInt()} tamamlandı",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildHealthDataCard() {
    final moodInfo = moodData[mood] ?? moodData['Normal']!;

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
                  color: const Color(0xFF7C4DFF).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: Color(0xFF7C4DFF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Sağlık Verileri",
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
                  color: const Color(0xFF7C4DFF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${1 + (isPeriod ? 1 : 0) + (hasPMS ? 1 : 0)} veri",
                  style: const TextStyle(
                    color: Color(0xFF7C4DFF),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildHealthItem(
            Icons.mood_rounded,
            "Ruh Hali",
            "${moodInfo['emoji']} $mood",
            moodInfo['color'] as Color,
          ),
          if (isPeriod) ...[
            const SizedBox(height: 14),
            _buildHealthItem(
              Icons.water_drop_rounded,
              "Regl Dönemi",
              "Aktif",
              const Color(0xFFE91E63),
              showBadge: true,
            ),
          ],
          if (hasPMS) ...[
            const SizedBox(height: 14),
            _buildHealthItem(
              Icons.analytics_rounded,
              "PMS Şiddeti",
              "$pmsSeverity/5",
              const Color(0xFFEC407A),
              showProgress: true,
              progressValue: pmsSeverity / 5,
            ),
          ],
          if (!isPeriod && !hasPMS) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.grey.shade500,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Regl veya PMS verisi yok",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHealthItem(
    IconData icon,
    String label,
    String value,
    Color color, {
    bool showBadge = false,
    bool showProgress = false,
    double progressValue = 0,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                if (showProgress) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressValue,
                      backgroundColor: color.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation(color),
                      minHeight: 6,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showBadge)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            )
          else
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAIButton() {
    return GestureDetector(
      onTap: aiLoading ? null : runAIDrinkSuggestion,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: aiLoading
              ? LinearGradient(
                  colors: [Colors.grey.shade300, Colors.grey.shade400],
                )
              : const LinearGradient(
                  colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
                ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: aiLoading
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF7C4DFF).withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: aiLoading
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 14),
                    Text(
                      "AI düşünüyor...",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                    SizedBox(width: 12),
                    Text(
                      "AI İçecek Önerisi Al",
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

  Widget _buildAIResultCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF7C4DFF).withOpacity(0.08),
            const Color(0xFF536DFE).withOpacity(0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFF7C4DFF).withOpacity(0.25),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7C4DFF).withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.local_drink_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "AI Önerisi",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Sizin için özel seçildi",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF43A047).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF43A047),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.all(24),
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
                Text(
                  _getDrinkEmoji(aiDrinkName),
                  style: const TextStyle(fontSize: 50),
                ),
                const SizedBox(height: 12),
                Text(
                  aiDrinkName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7C4DFF),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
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
                    drinkBenefit,
                    style: const TextStyle(
                      color: Color(0xFF43A047),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E88E5).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E88E5).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFF1E88E5),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              "AI, ruh haliniz, regl durumunuz ve su ihtiyacınıza göre kişiselleştirilmiş içecek önerir.",
              style: TextStyle(
                color: Colors.blue.shade800,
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
