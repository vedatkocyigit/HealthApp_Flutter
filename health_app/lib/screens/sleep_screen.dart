import 'package:flutter/material.dart';
import '../db/database.dart';

class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key});

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  final hourController = TextEditingController();
  String quality = "İyi";

  Map<String, dynamic>? todaySleep;
  List<Map<String, dynamic>> recentSleep = [];
  bool isLoading = true;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    loadSleepData();
  }

  @override
  void dispose() {
    hourController.dispose();
    super.dispose();
  }

  Future<void> loadSleepData() async {
    setState(() => isLoading = true);

    final db = await DatabaseHelper.getDatabase();

    // Bugünkü uyku
    final todayResult = await db.query(
      'sleep',
      where: 'date = ?',
      whereArgs: [today],
      limit: 1,
    );

    if (todayResult.isNotEmpty) {
      todaySleep = todayResult.first;
      hourController.text = todaySleep!['hours'].toString();
      quality = todaySleep!['quality'] as String? ?? "İyi";
    }

    // Son 7 günlük uyku
    recentSleep = await db.query('sleep', orderBy: 'date DESC', limit: 7);

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveSleep() async {
    final hours = double.tryParse(hourController.text);

    if (hours == null || hours <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Geçerli saat girin (örn: 7.5)")),
      );
      return;
    }

    if (hours > 24) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ 24 saatten fazla uyku olamaz")),
      );
      return;
    }

    final db = await DatabaseHelper.getDatabase();

    // Bugün için kayıt varsa güncelle, yoksa ekle
    await db.delete('sleep', where: 'date = ?', whereArgs: [today]);
    await db.insert('sleep', {
      'date': today,
      'hours': hours,
      'quality': quality,
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Uyku kaydedildi"),
          backgroundColor: Colors.green,
        ),
      );
    }

    await loadSleepData();
  }

  double get averageSleep {
    if (recentSleep.isEmpty) return 0;
    final total = recentSleep.fold<double>(
      0,
      (sum, item) => sum + (item['hours'] as num).toDouble(),
    );
    return total / recentSleep.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6ECE6),
      body: SafeArea(
        child: Column(
          children: [
            // ================= BAŞLIK =================
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    "Uyku Takibi",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),

            // ================= İÇERİK =================
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Özet Kart
                        _summaryCard(),
                        const SizedBox(height: 16),

                        // Uyku Girişi
                        _inputCard(),
                        const SizedBox(height: 16),

                        // Kaydet Butonu
                        _saveButton(),
                        const SizedBox(height: 24),

                        // Son Kayıtlar
                        if (recentSleep.isNotEmpty) ...[
                          const Text(
                            "Son Kayıtlar",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...recentSleep.map(_recentItem),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard() {
    final monthsTR = [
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

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade400, Colors.indigo.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.shade200.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 6),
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
                child: const Icon(Icons.bedtime, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                "${now.day} ${monthsTR[now.month - 1]}",
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Ortalama Uyku",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${averageSleep.toStringAsFixed(1)} saat",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Son 7 Gün",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${recentSleep.length} kayıt",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inputCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hotel, color: Colors.indigo, size: 22),
              const SizedBox(width: 8),
              const Text(
                "Bugünkü Uyku",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Saat Girişi
          TextField(
            controller: hourController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: "Uyku Süresi",
              hintText: "Örn: 7.5",
              suffixText: "saat",
              prefixIcon: const Icon(Icons.access_time),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
          ),

          const SizedBox(height: 16),

          // Kalite Seçimi
          const Text(
            "Uyku Kalitesi",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _qualityChip("İyi", Colors.green),
              const SizedBox(width: 8),
              _qualityChip("Orta", Colors.orange),
              const SizedBox(width: 8),
              _qualityChip("Kötü", Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qualityChip(String label, Color color) {
    final isSelected = quality == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => quality = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade300,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey.shade700,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: saveSleep,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: Colors.indigo.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 22),
            SizedBox(width: 8),
            Text(
              "Uyku Kaydını Kaydet",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentItem(Map<String, dynamic> item) {
    final date = item['date'] as String;
    final hours = (item['hours'] as num).toDouble();
    final qual = item['quality'] as String;

    Color qualityColor;
    IconData qualityIcon;
    switch (qual) {
      case "İyi":
        qualityColor = Colors.green;
        qualityIcon = Icons.sentiment_satisfied_alt;
        break;
      case "Orta":
        qualityColor = Colors.orange;
        qualityIcon = Icons.sentiment_neutral;
        break;
      case "Kötü":
        qualityColor = Colors.red;
        qualityIcon = Icons.sentiment_dissatisfied;
        break;
      default:
        qualityColor = Colors.grey;
        qualityIcon = Icons.help_outline;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.bedtime, color: Colors.indigo, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(date),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "$hours saat",
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: qualityColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(qualityIcon, size: 16, color: qualityColor),
                const SizedBox(width: 4),
                Text(
                  qual,
                  style: TextStyle(
                    color: qualityColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();

      if (DateUtils.isSameDay(date, now)) {
        return "Bugün";
      } else if (DateUtils.isSameDay(
        date,
        now.subtract(const Duration(days: 1)),
      )) {
        return "Dün";
      } else {
        const monthsTR = [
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
        return "${date.day} ${monthsTR[date.month - 1]}";
      }
    } catch (e) {
      return dateStr;
    }
  }
}
