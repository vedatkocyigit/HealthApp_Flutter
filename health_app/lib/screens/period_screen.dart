import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';
import '../services/ai_service.dart';

class PeriodScreen extends StatefulWidget {
  const PeriodScreen({super.key});

  @override
  State<PeriodScreen> createState() => _PeriodScreenState();
}

class _PeriodScreenState extends State<PeriodScreen> {
  DateTime? startDate;
  int cycleLength = 28;
  int periodLength = 5;

  DateTime? nextDate;
  DateTime? ovulationDate;

  DateTime focusedMonth = DateTime.now();

  String? aiResult;
  bool aiLoading = false;
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadPeriod();
  }

  // ================= TÜRKÇE TARİH =================
  String formatDateTurkish(DateTime date, String format) {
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

    if (format == 'dd MMM') {
      return '${date.day} ${monthsTR[date.month - 1].substring(0, 3)}';
    } else if (format == 'dd MMMM yyyy') {
      return '${date.day} ${monthsTR[date.month - 1]} ${date.year}';
    } else if (format == 'MMMM yyyy') {
      return '${monthsTR[date.month - 1]} ${date.year}';
    }
    return DateFormat(format).format(date);
  }

  // ================= LOAD =================
  Future<void> loadPeriod() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      final result = await db.query(
        'periods',
        orderBy: 'cycleMonth DESC',
        limit: 1,
      );

      if (result.isNotEmpty) {
        startDate = DateTime.parse(result.first['startDate'] as String);
        cycleLength = result.first['cycleLength'] as int;
        periodLength = result.first['periodLength'] as int;
        _calculateDates();
      }
    } catch (e) {
      _showSnackBar("Yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ================= CALCULATIONS =================
  void _calculateDates() {
    if (startDate == null) return;
    nextDate = startDate!.add(Duration(days: cycleLength));
    ovulationDate = startDate!.add(Duration(days: cycleLength - 14));
  }

  int get currentCycleDay {
    if (startDate == null) return 0;
    final diff = DateTime.now().difference(startDate!).inDays + 1;
    if (diff > cycleLength) return 0;
    return diff < 1 ? 1 : diff;
  }

  int get daysUntilNext {
    if (nextDate == null) return 0;
    final diff = nextDate!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  String _getCyclePhase() {
    if (startDate == null) return "Bilinmiyor";
    final day = currentCycleDay;
    if (day == 0) return "Yeni döngü bekleniyor";
    if (day <= periodLength) return "Regl Dönemi";
    if (day <= cycleLength - 16) return "Foliküler Faz";
    if (day <= cycleLength - 12) return "Yumurtlama Dönemi";
    return "Luteal Faz";
  }

  Color _getPhaseColor() {
    final phase = _getCyclePhase();
    switch (phase) {
      case "Regl Dönemi":
        return const Color(0xFFE53935);
      case "Foliküler Faz":
        return const Color(0xFF43A047);
      case "Yumurtlama Dönemi":
        return const Color(0xFF7C4DFF);
      case "Luteal Faz":
        return const Color(0xFFFF9800);
      default:
        return Colors.grey;
    }
  }

  // ================= SAVE =================
  Future<void> savePeriod() async {
    if (startDate == null) {
      _showSnackBar("Lütfen önce tarih seçin", isError: true);
      return;
    }

    setState(() => isSaving = true);

    try {
      final db = await DatabaseHelper.getDatabase();
      final cycleMonth = DateFormat("yyyy-MM").format(startDate!);

      final existing = await db.query(
        'periods',
        where: 'cycleMonth = ?',
        whereArgs: [cycleMonth],
      );

      if (existing.isNotEmpty) {
        await db.update(
          'periods',
          {
            'startDate': startDate!.toIso8601String(),
            'cycleLength': cycleLength,
            'periodLength': periodLength,
          },
          where: 'cycleMonth = ?',
          whereArgs: [cycleMonth],
        );
      } else {
        await db.insert('periods', {
          'startDate': startDate!.toIso8601String(),
          'cycleLength': cycleLength,
          'periodLength': periodLength,
          'cycleMonth': cycleMonth,
        });
      }

      _calculateDates();
      _showSnackBar("Regl bilgisi kaydedildi ✓", isError: false);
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

  // ================= AI ANALYSIS =================
  Future<void> runAIAnalysis() async {
    if (startDate == null || ovulationDate == null || nextDate == null) {
      _showSnackBar("Önce regl bilgilerinizi kaydedin", isError: true);
      return;
    }

    setState(() {
      aiLoading = true;
      aiResult = null;
    });

    final prompt =
        """
Kullanıcının adet döngüsü bilgileri:

- Son adet başlangıcı: ${formatDateTurkish(startDate!, 'dd MMMM yyyy')}
- Adet süresi: $periodLength gün
- Döngü uzunluğu: $cycleLength gün
- Tahmini yumurtlama günü: ${formatDateTurkish(ovulationDate!, 'dd MMMM yyyy')}
- Tahmini sonraki adet: ${formatDateTurkish(nextDate!, 'dd MMMM yyyy')}
- Döngünün şu anki günü: Gün $currentCycleDay

Bu bilgilere göre TÜRKÇE olarak şunları yap:
1. Döngünün genel düzeni hakkında yorum (normal/düzensiz)
2. Adet süresinin normal aralıkta olup olmadığını belirt (normal: 3-7 gün)
3. Yumurtlama zamanlaması hakkında kısa bilgi
4. Bu döngü fazındaki öneriler (beslenme, aktivite vb.)

KURALLAR:
- Tıbbi teşhis koyma
- Bilgilendirici ve destekleyici dil kullan
- Kısa ve öz yaz (maksimum 200 kelime)
- Metnin sonunda mutlaka şunu yaz: "⚠️ Bu bir ön değerlendirmedir, tıbbi teşhis değildir."
""";

    try {
      final result = await AIService.analyzeText(prompt);
      if (mounted) setState(() => aiResult = result);
    } catch (e) {
      if (mounted) {
        setState(
          () => aiResult =
              "❌ AI analizi şu anda yapılamıyor. Lütfen daha sonra tekrar deneyin.",
        );
      }
    }

    if (mounted) setState(() => aiLoading = false);
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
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
                          "Regl Takvimi",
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
                        colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE91E63).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.water_drop_rounded,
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
                        color: Color(0xFFE91E63),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildSummaryCard(),
                        const SizedBox(height: 20),
                        _buildPhaseCard(),
                        const SizedBox(height: 20),
                        _buildCalendarHeader(),
                        const SizedBox(height: 12),
                        _buildCalendarCard(),
                        const SizedBox(height: 16),
                        _buildLegendCard(),
                        const SizedBox(height: 24),
                        _buildInputsSection(),
                        const SizedBox(height: 20),
                        _buildAIButton(),
                        if (aiResult != null) _buildAIResultCard(),
                        const SizedBox(height: 20),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ÖZET KARTI =================
  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE91E63).withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Döngü Durumu",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    startDate == null
                        ? "Henüz kayıt yok"
                        : currentCycleDay > 0
                        ? "Gün $currentCycleDay"
                        : "Yeni döngü",
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -1,
                    ),
                  ),
                  if (currentCycleDay > 0)
                    Text(
                      "/ $cycleLength gün",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                ],
              ),
              // Dairesel ilerleme
              if (startDate != null && currentCycleDay > 0)
                SizedBox(
                  width: 80,
                  height: 80,
                  child: Stack(
                    children: [
                      CircularProgressIndicator(
                        value: currentCycleDay / cycleLength,
                        strokeWidth: 8,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                      Center(
                        child: Text(
                          "%${((currentCycleDay / cycleLength) * 100).toInt()}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          // Mini bilgiler
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMiniInfo(
                  Icons.calendar_today_rounded,
                  "Son Regl",
                  startDate == null
                      ? "-"
                      : formatDateTurkish(startDate!, 'dd MMM'),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: Colors.white.withOpacity(0.3),
                ),
                _buildMiniInfo(
                  Icons.egg_rounded,
                  "Yumurtlama",
                  ovulationDate == null
                      ? "-"
                      : formatDateTurkish(ovulationDate!, 'dd MMM'),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: Colors.white.withOpacity(0.3),
                ),
                _buildMiniInfo(
                  Icons.event_rounded,
                  "Sonraki",
                  nextDate == null ? "-" : "$daysUntilNext gün",
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniInfo(IconData icon, String title, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // ================= FAZ KARTI =================
  Widget _buildPhaseCard() {
    final phase = _getCyclePhase();
    final color = _getPhaseColor();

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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              phase == "Regl Dönemi"
                  ? Icons.water_drop_rounded
                  : phase == "Yumurtlama Dönemi"
                  ? Icons.egg_rounded
                  : Icons.autorenew_rounded,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Mevcut Faz",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  phase,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              currentCycleDay > 0 ? "Gün $currentCycleDay" : "-",
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= TAKVİM BAŞLIĞI =================
  Widget _buildCalendarHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chevron_left_rounded, size: 20),
            ),
            onPressed: () {
              setState(() {
                focusedMonth = DateTime(
                  focusedMonth.year,
                  focusedMonth.month - 1,
                );
              });
            },
          ),
          Text(
            formatDateTurkish(focusedMonth, 'MMMM yyyy'),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chevron_right_rounded, size: 20),
            ),
            onPressed: () {
              setState(() {
                focusedMonth = DateTime(
                  focusedMonth.year,
                  focusedMonth.month + 1,
                );
              });
            },
          ),
        ],
      ),
    );
  }

  // ================= TAKVİM =================
  Widget _buildCalendarCard() {
    final daysInMonth = DateUtils.getDaysInMonth(
      focusedMonth.year,
      focusedMonth.month,
    );
    final firstWeekday = DateTime(
      focusedMonth.year,
      focusedMonth.month,
      1,
    ).weekday;

    const weekDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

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
        children: [
          // Hafta günleri
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDays
                .map(
                  (day) => SizedBox(
                    width: 40,
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          // Günler
          Wrap(
            spacing: 4,
            runSpacing: 10,
            children: List.generate(daysInMonth + firstWeekday - 1, (index) {
              if (index < firstWeekday - 1) {
                return const SizedBox(width: 40, height: 40);
              }

              final day = index - firstWeekday + 2;
              final date = DateTime(focusedMonth.year, focusedMonth.month, day);

              final isPeriod =
                  startDate != null &&
                  date.isAfter(startDate!.subtract(const Duration(days: 1))) &&
                  date.isBefore(startDate!.add(Duration(days: periodLength)));

              final isOvulation =
                  ovulationDate != null &&
                  DateUtils.isSameDay(date, ovulationDate);
              final isNext =
                  nextDate != null && DateUtils.isSameDay(date, nextDate);
              final isToday = DateUtils.isSameDay(date, DateTime.now());

              Color? bg;
              Color textColor = const Color(0xFF2D2D2D);

              if (isPeriod) {
                bg = const Color(0xFFE91E63);
                textColor = Colors.white;
              } else if (isOvulation) {
                bg = const Color(0xFF7C4DFF);
                textColor = Colors.white;
              } else if (isNext) {
                bg = const Color(0xFF1E88E5);
                textColor = Colors.white;
              }

              return Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: isToday && bg == null
                      ? Border.all(color: const Color(0xFFE91E63), width: 2)
                      : null,
                  boxShadow: bg != null
                      ? [
                          BoxShadow(
                            color: bg.withOpacity(0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    "$day",
                    style: TextStyle(
                      color: textColor,
                      fontWeight: bg != null || isToday
                          ? FontWeight.bold
                          : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ================= LEGEND =================
  Widget _buildLegendCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildLegendItem(const Color(0xFFE91E63), "Regl"),
          _buildLegendItem(const Color(0xFF7C4DFF), "Yumurtlama"),
          _buildLegendItem(const Color(0xFF1E88E5), "Sonraki"),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ================= GİRİŞ ALANLARI =================
  Widget _buildInputsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Döngü Bilgileri",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 16),
        // Son Regl Tarihi
        _buildInputCard(
          icon: Icons.calendar_today_rounded,
          color: const Color(0xFFE91E63),
          title: "Son Regl Tarihi",
          value: startDate == null
              ? "Tarih seçilmedi"
              : formatDateTurkish(startDate!, 'dd MMMM yyyy'),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: startDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: Color(0xFFE91E63),
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() => startDate = picked);
              _calculateDates();
            }
          },
        ),
        const SizedBox(height: 12),
        // Regl Süresi
        _buildDropdownCard(
          icon: Icons.hourglass_bottom_rounded,
          color: const Color(0xFF7C4DFF),
          title: "Regl Süresi",
          value: periodLength,
          items: [3, 4, 5, 6, 7, 8],
          suffix: "gün",
          onChanged: (v) {
            if (v != null) {
              setState(() => periodLength = v);
              _calculateDates();
            }
          },
        ),
        const SizedBox(height: 12),
        // Döngü Uzunluğu
        _buildDropdownCard(
          icon: Icons.loop_rounded,
          color: const Color(0xFF1E88E5),
          title: "Döngü Uzunluğu",
          value: cycleLength,
          items: [21, 24, 26, 28, 30, 32, 35],
          suffix: "gün",
          onChanged: (v) {
            if (v != null) {
              setState(() => cycleLength = v);
              _calculateDates();
            }
          },
        ),
        const SizedBox(height: 20),
        // Kaydet butonu
        GestureDetector(
          onTap: isSaving ? null : savePeriod,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63).withOpacity(0.35),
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
                        Icon(Icons.save_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 10),
                        Text(
                          "Kaydet",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputCard({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownCard({
    required IconData icon,
    required Color color,
    required String title,
    required int value,
    required List<int> items,
    required String suffix,
    required ValueChanged<int?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D2D2D),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<int>(
              value: value,
              underline: const SizedBox(),
              icon: Icon(Icons.expand_more_rounded, color: color, size: 20),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              items: items
                  .map(
                    (e) =>
                        DropdownMenuItem(value: e, child: Text("$e $suffix")),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  // ================= AI BUTONU =================
  Widget _buildAIButton() {
    return GestureDetector(
      onTap: aiLoading ? null : runAIAnalysis,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: aiLoading
              ? LinearGradient(
                  colors: [Colors.grey.shade300, Colors.grey.shade400],
                )
              : const LinearGradient(
                  colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
                ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: aiLoading
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF7C4DFF).withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: aiLoading
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Analiz ediliyor...",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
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
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "AI Döngü Analizi",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ================= AI SONUÇ =================
  Widget _buildAIResultCard() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF7C4DFF).withOpacity(0.2),
          width: 2,
        ),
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
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF7C4DFF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "AI Döngü Analizi",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            aiResult!,
            style: TextStyle(
              fontSize: 14,
              height: 1.7,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
