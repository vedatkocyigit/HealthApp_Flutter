import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';
import '../notifications/notification_service.dart';

class HairCareScreen extends StatefulWidget {
  const HairCareScreen({super.key});

  @override
  State<HairCareScreen> createState() => _HairCareScreenState();
}

class _HairCareScreenState extends State<HairCareScreen> {
  List<Map<String, dynamic>> hairCareItems = [];
  bool isLoading = true;

  final List<Map<String, dynamic>> careTypes = [
    {
      'type': 'dye',
      'label': 'Saç Boyama',
      'emoji': '🎨',
      'color': const Color(0xFFE91E63),
      'defaultInterval': 42,
    },
    {
      'type': 'cut',
      'label': 'Saç Kesimi',
      'emoji': '✂️',
      'color': const Color(0xFF5E35B1),
      'defaultInterval': 60,
    },
    {
      'type': 'treatment',
      'label': 'Bakım/Maske',
      'emoji': '✨',
      'color': const Color(0xFF00ACC1),
      'defaultInterval': 14,
    },
    {
      'type': 'keratin',
      'label': 'Keratin',
      'emoji': '💎',
      'color': const Color(0xFFFB8C00),
      'defaultInterval': 90,
    },
    {
      'type': 'highlight',
      'label': 'Röfle/Balyaj',
      'emoji': '🌟',
      'color': const Color(0xFF43A047),
      'defaultInterval': 84,
    },
    {
      'type': 'other',
      'label': 'Diğer',
      'emoji': '💇‍♀️',
      'color': const Color(0xFF78909C),
      'defaultInterval': 30,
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
      hairCareItems = await db.query('hair_care', orderBy: 'nextDate ASC');
    } catch (e) {}
    if (mounted) setState(() => isLoading = false);
  }

  Map<String, dynamic> _getCareType(String type) {
    return careTypes.firstWhere(
      (c) => c['type'] == type,
      orElse: () => careTypes.last,
    );
  }

  int _getDaysUntil(String dateStr) {
    final date = DateTime.parse(dateStr);
    return date
        .difference(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        )
        .inDays;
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
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE91E63).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _showAddCareDialog,
          backgroundColor: const Color(0xFFE91E63),
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            "Bakım Ekle",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFE91E63),
                      ),
                    )
                  : hairCareItems.isEmpty
                  ? _buildEmptyState()
                  : _buildContent(),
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
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Güzellik",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const Text(
                  "Saç Bakım Takvimi",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text("💇‍♀️", style: TextStyle(fontSize: 24)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(40),
      children: [
        const SizedBox(height: 60),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: const Color(0xFFE91E63).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text("💇‍♀️", style: TextStyle(fontSize: 60)),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          "Saç Bakım Takviminiz Boş",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          "Saç bakım rutinlerinizi takip edin",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
        ),
        const SizedBox(height: 32),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: careTypes
              .map(
                (care) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: (care['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(care['emoji'], style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Text(
                        care['label'],
                        style: TextStyle(
                          color: care['color'] as Color,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        _buildSummaryCards(),
        const SizedBox(height: 24),
        const Text(
          "Bakım Listem",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...hairCareItems.map((item) => _buildCareCard(item)),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildSummaryCards() {
    final overdue = hairCareItems
        .where((item) => _getDaysUntil(item['nextDate']) < 0)
        .length;
    final upcoming = hairCareItems.where((item) {
      final d = _getDaysUntil(item['nextDate']);
      return d >= 0 && d <= 7;
    }).length;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: overdue > 0
                  ? const LinearGradient(
                      colors: [Color(0xFFE53935), Color(0xFFEF5350)],
                    )
                  : const LinearGradient(
                      colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                    ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  overdue > 0 ? "⚠️" : "✅",
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(height: 8),
                Text(
                  "$overdue",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "Gecikmiş",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              children: [
                const Text("📅", style: TextStyle(fontSize: 28)),
                const SizedBox(height: 8),
                Text(
                  "$upcoming",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "Bu Hafta",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCareCard(Map<String, dynamic> item) {
    final careType = _getCareType(item['type']);
    final daysUntil = _getDaysUntil(item['nextDate']);
    final nextDate = DateTime.parse(item['nextDate']);
    final isOverdue = daysUntil < 0;

    String statusText = daysUntil < 0
        ? "${-daysUntil} gün gecikti"
        : daysUntil == 0
        ? "Bugün"
        : daysUntil == 1
        ? "Yarın"
        : "$daysUntil gün sonra";
    Color statusColor = daysUntil < 0
        ? Colors.red
        : daysUntil <= 1
        ? const Color(0xFFFB8C00)
        : const Color(0xFF43A047);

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
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        final db = await DatabaseHelper.getDatabase();
        await db.delete('hair_care', where: 'id = ?', whereArgs: [item['id']]);
        _loadData();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: isOverdue
              ? Border.all(color: Colors.red.shade300, width: 2)
              : null,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _showMarkDoneDialog(item),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (careType['color'] as Color).withOpacity(0.15),
                          (careType['color'] as Color).withOpacity(0.25),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        careType['emoji'],
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          careType['label'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 14,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('d MMMM yyyy', 'tr').format(nextDate),
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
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
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showMarkDoneDialog(Map<String, dynamic> item) {
    final careType = _getCareType(item['type']);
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
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(careType['emoji'], style: const TextStyle(fontSize: 50)),
            const SizedBox(height: 16),
            Text(
              careType['label'],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                final interval =
                    item['intervalDays'] as int? ?? careType['defaultInterval'];
                final newDate = DateTime.now().add(Duration(days: interval));
                final db = await DatabaseHelper.getDatabase();
                await db.update(
                  'hair_care',
                  {
                    'lastDate': DateTime.now().toIso8601String().substring(
                      0,
                      10,
                    ),
                    'nextDate': newDate.toIso8601String().substring(0, 10),
                  },
                  where: 'id = ?',
                  whereArgs: [item['id']],
                );
                await NotificationService.cancel(item['id'] + 20000);
                final reminderDate = newDate.subtract(const Duration(days: 1));
                if (reminderDate.isAfter(DateTime.now())) {
                  await NotificationService.showScheduledNotification(
                    id: item['id'] + 20000,
                    title: "💇‍♀️ Saç Bakım Hatırlatma",
                    body: "${careType['label']} zamanı yaklaşıyor!",
                    dateTime: DateTime(
                      reminderDate.year,
                      reminderDate.month,
                      reminderDate.day,
                      10,
                      0,
                    ),
                  );
                }
                Navigator.pop(context);
                _loadData();
                _showSnackBar(
                  'Tamamlandı! Sonraki: ${DateFormat('d MMMM', 'tr').format(newDate)}',
                  isError: false,
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      careType['color'] as Color,
                      (careType['color'] as Color).withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Center(
                  child: Text(
                    "✅ Tamamlandı",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                "İptal",
                style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCareDialog() {
    String selectedType = 'dye';
    DateTime selectedDate = DateTime.now();
    int intervalDays = 42;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final selectedCare = _getCareType(selectedType);
          return Container(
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
                          "Yeni Bakım",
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
                      const Text(
                        "Bakım Türü",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: careTypes.map((care) {
                          final isSelected = selectedType == care['type'];
                          return GestureDetector(
                            onTap: () => setModalState(() {
                              selectedType = care['type'];
                              intervalDays = care['defaultInterval'];
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (care['color'] as Color).withOpacity(0.15)
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? care['color'] as Color
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    care['emoji'],
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    care['label'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? care['color'] as Color
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Son Yapılan Tarih",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 365),
                            ),
                            lastDate: DateTime.now(),
                          );
                          if (d != null) setModalState(() => selectedDate = d);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                color: selectedCare['color'] as Color,
                              ),
                              const SizedBox(width: 14),
                              Text(
                                DateFormat(
                                  'd MMMM yyyy',
                                  'tr',
                                ).format(selectedDate),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                "Değiştir",
                                style: TextStyle(
                                  color: selectedCare['color'] as Color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Tekrar Süresi",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.repeat_rounded,
                              color: selectedCare['color'] as Color,
                            ),
                            const SizedBox(width: 14),
                            const Text("Her "),
                            Container(
                              width: 70,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: TextField(
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                controller: TextEditingController(
                                  text: '$intervalDays',
                                ),
                                onChanged: (v) => intervalDays =
                                    int.tryParse(v) ?? intervalDays,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const Text(" günde bir"),
                          ],
                        ),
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
                      final nextDate = selectedDate.add(
                        Duration(days: intervalDays),
                      );
                      final db = await DatabaseHelper.getDatabase();
                      final id = await db.insert('hair_care', {
                        'type': selectedType,
                        'lastDate': selectedDate.toIso8601String().substring(
                          0,
                          10,
                        ),
                        'nextDate': nextDate.toIso8601String().substring(0, 10),
                        'intervalDays': intervalDays,
                      });
                      final reminderDate = nextDate.subtract(
                        const Duration(days: 1),
                      );
                      if (reminderDate.isAfter(DateTime.now())) {
                        await NotificationService.showScheduledNotification(
                          id: id + 20000,
                          title: "💇‍♀️ Saç Bakım Hatırlatma",
                          body: "${selectedCare['label']} zamanı yaklaşıyor!",
                          dateTime: DateTime(
                            reminderDate.year,
                            reminderDate.month,
                            reminderDate.day,
                            10,
                            0,
                          ),
                        );
                      }
                      Navigator.pop(context);
                      _loadData();
                      _showSnackBar('Bakım eklendi ✓', isError: false);
                    },
                    child: Container(
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            selectedCare['color'] as Color,
                            (selectedCare['color'] as Color).withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: (selectedCare['color'] as Color).withOpacity(
                              0.4,
                            ),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "Bakım Ekle",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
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
}
