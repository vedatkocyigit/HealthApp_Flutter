import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import '../db/database.dart';

class PMSJournalScreen extends StatefulWidget {
  const PMSJournalScreen({super.key});

  @override
  State<PMSJournalScreen> createState() => _PMSJournalScreenState();
}

class _PMSJournalScreenState extends State<PMSJournalScreen> {
  String mood = "Normal";
  int severity = 3;
  final symptomsController = TextEditingController();
  final noteController = TextEditingController();
  bool isLoading = true;
  bool isSaving = false;

  // Seçilen belirtiler
  List<String> selectedSymptoms = [];

  final List<Map<String, dynamic>> moodOptions = [
    {'value': 'Mutlu', 'emoji': '😊', 'color': const Color(0xFF43A047)},
    {'value': 'Normal', 'emoji': '😐', 'color': const Color(0xFF1E88E5)},
    {'value': 'Sinirli', 'emoji': '😠', 'color': const Color(0xFFE53935)},
    {'value': 'Üzgün', 'emoji': '😔', 'color': const Color(0xFF5E35B1)},
    {'value': 'Endişeli', 'emoji': '😟', 'color': const Color(0xFFFF9800)},
    {'value': 'Yorgun', 'emoji': '😴', 'color': const Color(0xFF607D8B)},
  ];

  final List<Map<String, dynamic>> symptomOptions = [
    {'label': 'Karın Ağrısı', 'icon': Icons.sick_rounded},
    {'label': 'Baş Ağrısı', 'icon': Icons.psychology_rounded},
    {'label': 'Şişkinlik', 'icon': Icons.bubble_chart_rounded},
    {'label': 'Kramp', 'icon': Icons.flash_on_rounded},
    {'label': 'Bel Ağrısı', 'icon': Icons.accessibility_new_rounded},
    {'label': 'Mide Bulantısı', 'icon': Icons.sick_outlined},
    {'label': 'Göğüs Hassasiyeti', 'icon': Icons.favorite_rounded},
    {'label': 'Akne', 'icon': Icons.face_rounded},
    {'label': 'Uykusuzluk', 'icon': Icons.bedtime_off_rounded},
    {'label': 'Aşırı İştah', 'icon': Icons.restaurant_rounded},
  ];

  String get today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadTodayEntry();
  }

  @override
  void dispose() {
    symptomsController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> _loadTodayEntry() async {
    setState(() => isLoading = true);

    try {
      final db = await DatabaseHelper.getDatabase();
      final result = await db.query(
        'pms_journal',
        where: 'date = ?',
        whereArgs: [today],
      );

      if (result.isNotEmpty) {
        final entry = result.first;
        setState(() {
          mood = entry['mood'] as String;
          severity = entry['severity'] as int;
          final symptomsStr = entry['symptoms'] as String? ?? '';
          if (symptomsStr.isNotEmpty) {
            selectedSymptoms = symptomsStr.split(', ');
          }
          noteController.text = entry['note'] as String? ?? '';
        });
      }
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> saveEntry() async {
    setState(() => isSaving = true);

    try {
      final db = await DatabaseHelper.getDatabase();
      await db.insert('pms_journal', {
        'date': today,
        'mood': mood,
        'severity': severity,
        'symptoms': selectedSymptoms.join(', '),
        'note': noteController.text.trim(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      _showSnackBar("PMS günlüğü kaydedildi ✓", isError: false);
    } catch (e) {
      _showSnackBar("Kayıt hatası: $e", isError: true);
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

  String _severityText() {
    switch (severity) {
      case 1:
        return "Çok Hafif";
      case 2:
        return "Hafif";
      case 3:
        return "Orta";
      case 4:
        return "Yüksek";
      case 5:
        return "Çok Şiddetli";
      default:
        return "";
    }
  }

  String _severityEmoji() {
    switch (severity) {
      case 1:
        return "😌";
      case 2:
        return "🙂";
      case 3:
        return "😐";
      case 4:
        return "😣";
      case 5:
        return "😰";
      default:
        return "😐";
    }
  }

  Color _severityColor() {
    switch (severity) {
      case 1:
        return const Color(0xFF43A047);
      case 2:
        return const Color(0xFF8BC34A);
      case 3:
        return const Color(0xFFFF9800);
      case 4:
        return const Color(0xFFFF5722);
      case 5:
        return const Color(0xFFE53935);
      default:
        return Colors.grey;
    }
  }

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
                          "PMS Günlüğü",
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
                        colors: [Color(0xFFEC407A), Color(0xFFF48FB1)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEC407A).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.book_rounded,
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
                        color: Color(0xFFEC407A),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Tarih kartı
                        _buildDateCard(),
                        const SizedBox(height: 20),

                        // Ruh hali
                        _buildMoodSection(),
                        const SizedBox(height: 20),

                        // Şiddet
                        _buildSeveritySection(),
                        const SizedBox(height: 20),

                        // Belirtiler
                        _buildSymptomsSection(),
                        const SizedBox(height: 20),

                        // Notlar
                        _buildNotesSection(),
                        const SizedBox(height: 24),

                        // Kaydet butonu
                        _buildSaveButton(),
                        const SizedBox(height: 16),

                        // Bilgi kutusu
                        _buildInfoBox(),
                        const SizedBox(height: 20),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= TARİH KARTI =================
  Widget _buildDateCard() {
    final now = DateTime.now();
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
    const daysTR = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEC407A), Color(0xFFF48FB1)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEC407A).withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "${now.day}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  monthsTR[now.month - 1].substring(0, 3),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  daysTR[now.weekday - 1],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${now.day} ${monthsTR[now.month - 1]} ${now.year}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "📝 Bugünün kaydı",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= RUH HALİ =================
  Widget _buildMoodSection() {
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
                  color: const Color(0xFFEC407A).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.mood_rounded,
                  color: Color(0xFFEC407A),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Nasıl Hissediyorsun?",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: moodOptions.map((option) {
              final isSelected = mood == option['value'];
              final color = option['color'] as Color;
              return GestureDetector(
                onTap: () => setState(() => mood = option['value']),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withOpacity(0.15)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? color : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        option['emoji'],
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        option['value'],
                        style: TextStyle(
                          color: isSelected ? color : Colors.grey.shade700,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ================= ŞİDDET =================
  Widget _buildSeveritySection() {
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
                  color: _severityColor().withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.analytics_rounded,
                  color: _severityColor(),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Şiddet Düzeyi",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _severityColor().withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      _severityEmoji(),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _severityText(),
                      style: TextStyle(
                        color: _severityColor(),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Slider
          Row(
            children: List.generate(5, (index) {
              final level = index + 1;
              final isSelected = severity == level;
              final isLower = level <= severity;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => severity = level),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 50 + (level * 8),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: isLower
                              ? _getSeverityColorForLevel(level)
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: _getSeverityColorForLevel(level),
                                  width: 3,
                                )
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: _getSeverityColorForLevel(
                                      level,
                                    ).withOpacity(0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "$level",
                        style: TextStyle(
                          color: isSelected
                              ? _severityColor()
                              : Colors.grey.shade500,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Çok Hafif",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              Text(
                "Çok Şiddetli",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getSeverityColorForLevel(int level) {
    switch (level) {
      case 1:
        return const Color(0xFF43A047);
      case 2:
        return const Color(0xFF8BC34A);
      case 3:
        return const Color(0xFFFF9800);
      case 4:
        return const Color(0xFFFF5722);
      case 5:
        return const Color(0xFFE53935);
      default:
        return Colors.grey;
    }
  }

  // ================= BELİRTİLER =================
  Widget _buildSymptomsSection() {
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
                  Icons.medical_services_rounded,
                  color: Color(0xFF5E35B1),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Belirtiler",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const Spacer(),
              if (selectedSymptoms.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5E35B1).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${selectedSymptoms.length} seçili",
                    style: const TextStyle(
                      color: Color(0xFF5E35B1),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: symptomOptions.map((symptom) {
              final isSelected = selectedSymptoms.contains(symptom['label']);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      selectedSymptoms.remove(symptom['label']);
                    } else {
                      selectedSymptoms.add(symptom['label']);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF5E35B1).withOpacity(0.12)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF5E35B1)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        symptom['icon'] as IconData,
                        size: 18,
                        color: isSelected
                            ? const Color(0xFF5E35B1)
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        symptom['label'],
                        style: TextStyle(
                          color: isSelected
                              ? const Color(0xFF5E35B1)
                              : Colors.grey.shade700,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ================= NOTLAR =================
  Widget _buildNotesSection() {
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
                  Icons.edit_note_rounded,
                  color: Color(0xFF1E88E5),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Günlük Notlar",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: TextField(
              controller: noteController,
              maxLines: 5,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF2D2D2D),
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText: "Bugün nasıl hissettiniz? Özel bir durum var mı?",
                hintStyle: TextStyle(color: Colors.grey.shade400),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= KAYDET BUTONU =================
  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: isSaving ? null : saveEntry,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEC407A), Color(0xFFF48FB1)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEC407A).withOpacity(0.35),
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
                      "Günlüğü Kaydet",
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

  // ================= BİLGİ KUTUSU =================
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
              "PMS günlüğünüz, döngünüz boyunca değişiklikleri takip etmenize yardımcı olur.",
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
