import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';

class PregnancyScreen extends StatefulWidget {
  const PregnancyScreen({super.key});

  @override
  State<PregnancyScreen> createState() => _PregnancyScreenState();
}

class _PregnancyScreenState extends State<PregnancyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  Map<String, dynamic>? pregnancy;
  List<Map<String, dynamic>> weightRecords = [];
  List<Map<String, dynamic>> notes = [];

  bool isLoading = true;
  bool hasActivePregnancy = false;

  int currentWeek = 0;
  int currentDay = 0;
  int daysLeft = 0;
  double progress = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      final result = await db.query(
        'pregnancy',
        where: 'isActive = ?',
        whereArgs: [1],
        limit: 1,
      );

      if (result.isNotEmpty) {
        pregnancy = result.first;
        hasActivePregnancy = true;
        _calculateProgress();

        // Kilo kayıtları
        weightRecords = await db.query(
          'pregnancy_weight',
          where: 'pregnancyId = ?',
          whereArgs: [pregnancy!['id']],
          orderBy: 'date DESC',
        );

        // Notlar
        notes = await db.query(
          'pregnancy_notes',
          where: 'pregnancyId = ?',
          whereArgs: [pregnancy!['id']],
          orderBy: 'date DESC',
        );
      }
    } catch (e) {
      _showSnackBar('Veri yükleme hatası: $e', isError: true);
    }
    if (mounted) setState(() => isLoading = false);
  }

  void _calculateProgress() {
    if (pregnancy == null) return;

    final lastPeriod = DateTime.parse(pregnancy!['lastPeriodDate']);
    final dueDate = DateTime.parse(pregnancy!['dueDate']);
    final now = DateTime.now();

    final totalDays = dueDate.difference(lastPeriod).inDays;
    final passedDays = now.difference(lastPeriod).inDays;

    currentWeek = (passedDays / 7).floor();
    currentDay = passedDays % 7;
    daysLeft = dueDate.difference(now).inDays;
    progress = (passedDays / totalDays).clamp(0.0, 1.0);

    if (currentWeek > 42) currentWeek = 42;
    if (currentWeek < 0) currentWeek = 0;
  }

  // Hafta hafta bebek gelişimi verileri
  Map<int, Map<String, dynamic>> get weeklyData => {
    1: {
      'size': 'Nokta',
      'length': '0.1 mm',
      'weight': '-',
      'fruit': '🔵',
      'dev': 'Döllenme gerçekleşti',
    },
    2: {
      'size': 'Haşhaş tohumu',
      'length': '0.2 mm',
      'weight': '-',
      'fruit': '🔵',
      'dev': 'Hücre bölünmesi başladı',
    },
    3: {
      'size': 'Haşhaş tohumu',
      'length': '0.3 mm',
      'weight': '-',
      'fruit': '🔵',
      'dev': 'Embriyo rahme yerleşiyor',
    },
    4: {
      'size': 'Haşhaş tohumu',
      'length': '1 mm',
      'weight': '-',
      'fruit': '🌰',
      'dev': 'Kalp tüpü oluşuyor',
    },
    5: {
      'size': 'Susam tohumu',
      'length': '2 mm',
      'weight': '-',
      'fruit': '🌱',
      'dev': 'Kalp atmaya başlıyor',
    },
    6: {
      'size': 'Mercimek',
      'length': '4 mm',
      'weight': '-',
      'fruit': '🫘',
      'dev': 'Kol ve bacak tomurcukları',
    },
    7: {
      'size': 'Yaban mersini',
      'length': '1 cm',
      'weight': '-',
      'fruit': '🫐',
      'dev': 'Beyin hızla gelişiyor',
    },
    8: {
      'size': 'Ahududu',
      'length': '1.6 cm',
      'weight': '1 g',
      'fruit': '🍇',
      'dev': 'Parmaklar oluşuyor',
    },
    9: {
      'size': 'Kiraz',
      'length': '2.3 cm',
      'weight': '2 g',
      'fruit': '🍒',
      'dev': 'Tüm organlar yerinde',
    },
    10: {
      'size': 'Çilek',
      'length': '3.1 cm',
      'weight': '4 g',
      'fruit': '🍓',
      'dev': 'Fetüs dönemine geçiş',
    },
    11: {
      'size': 'İncir',
      'length': '4.1 cm',
      'weight': '7 g',
      'fruit': '🫒',
      'dev': 'Kemikler sertleşiyor',
    },
    12: {
      'size': 'Limon',
      'length': '5.4 cm',
      'weight': '14 g',
      'fruit': '🍋',
      'dev': 'Refleksler başlıyor',
    },
    13: {
      'size': 'Şeftali',
      'length': '7.4 cm',
      'weight': '23 g',
      'fruit': '🍑',
      'dev': 'Parmak izleri oluşuyor',
    },
    14: {
      'size': 'Elma',
      'length': '8.7 cm',
      'weight': '43 g',
      'fruit': '🍎',
      'dev': 'Cinsiyet belirlenebilir',
    },
    15: {
      'size': 'Portakal',
      'length': '10 cm',
      'weight': '70 g',
      'fruit': '🍊',
      'dev': 'Saçlar çıkıyor',
    },
    16: {
      'size': 'Avokado',
      'length': '11.6 cm',
      'weight': '100 g',
      'fruit': '🥑',
      'dev': 'Hareketler hissedilebilir',
    },
    17: {
      'size': 'Armut',
      'length': '13 cm',
      'weight': '140 g',
      'fruit': '🍐',
      'dev': 'İskelet güçleniyor',
    },
    18: {
      'size': 'Patates',
      'length': '14.2 cm',
      'weight': '190 g',
      'fruit': '🥔',
      'dev': 'Bebek sesleri duyuyor',
    },
    19: {
      'size': 'Mango',
      'length': '15.3 cm',
      'weight': '240 g',
      'fruit': '🥭',
      'dev': 'Verniks tabakası',
    },
    20: {
      'size': 'Muz',
      'length': '16.4 cm',
      'weight': '300 g',
      'fruit': '🍌',
      'dev': 'Yarı yoldasınız!',
    },
    21: {
      'size': 'Havuç',
      'length': '26.7 cm',
      'weight': '360 g',
      'fruit': '🥕',
      'dev': 'Kaşlar ve kirpikler',
    },
    22: {
      'size': 'Papaya',
      'length': '27.8 cm',
      'weight': '430 g',
      'fruit': '🍈',
      'dev': 'Uyku döngüsü başlıyor',
    },
    23: {
      'size': 'Greyfurt',
      'length': '28.9 cm',
      'weight': '500 g',
      'fruit': '🍊',
      'dev': 'Akciğerler gelişiyor',
    },
    24: {
      'size': 'Mısır koçanı',
      'length': '30 cm',
      'weight': '600 g',
      'fruit': '🌽',
      'dev': 'Yaşayabilirlik başlangıcı',
    },
    25: {
      'size': 'Rutabaga',
      'length': '34.6 cm',
      'weight': '660 g',
      'fruit': '🥬',
      'dev': 'Deri kalınlaşıyor',
    },
    26: {
      'size': 'Kabak',
      'length': '35.6 cm',
      'weight': '760 g',
      'fruit': '🎃',
      'dev': 'Gözler açılıyor',
    },
    27: {
      'size': 'Karnabahar',
      'length': '36.6 cm',
      'weight': '875 g',
      'fruit': '🥦',
      'dev': 'Beyin dalgaları aktif',
    },
    28: {
      'size': 'Patlıcan',
      'length': '37.6 cm',
      'weight': '1 kg',
      'fruit': '🍆',
      'dev': '3. trimester başlıyor',
    },
    29: {
      'size': 'Balkabağı',
      'length': '38.6 cm',
      'weight': '1.15 kg',
      'fruit': '🎃',
      'dev': 'Kemikler sertleşiyor',
    },
    30: {
      'size': 'Lahana',
      'length': '39.9 cm',
      'weight': '1.3 kg',
      'fruit': '🥬',
      'dev': 'Rüya görmeye başlıyor',
    },
    31: {
      'size': 'Hindistan cevizi',
      'length': '41.1 cm',
      'weight': '1.5 kg',
      'fruit': '🥥',
      'dev': 'Hızlı kilo alımı',
    },
    32: {
      'size': 'Ananas',
      'length': '42.4 cm',
      'weight': '1.7 kg',
      'fruit': '🍍',
      'dev': 'Tırnaklar uzuyor',
    },
    33: {
      'size': 'Kereviz',
      'length': '43.7 cm',
      'weight': '1.9 kg',
      'fruit': '🥬',
      'dev': 'Bağışıklık güçleniyor',
    },
    34: {
      'size': 'Kavun',
      'length': '45 cm',
      'weight': '2.1 kg',
      'fruit': '🍈',
      'dev': 'Akciğerler olgunlaşıyor',
    },
    35: {
      'size': 'Bal kabağı',
      'length': '46.2 cm',
      'weight': '2.4 kg',
      'fruit': '🎃',
      'dev': 'Böbrekler tam gelişti',
    },
    36: {
      'size': 'Karpuz',
      'length': '47.4 cm',
      'weight': '2.6 kg',
      'fruit': '🍉',
      'dev': 'Baş aşağı dönüyor',
    },
    37: {
      'size': 'Kış kabağı',
      'length': '48.6 cm',
      'weight': '2.9 kg',
      'fruit': '🎃',
      'dev': 'Tam dönem başlangıcı',
    },
    38: {
      'size': 'Pırasa',
      'length': '49.8 cm',
      'weight': '3.1 kg',
      'fruit': '🥬',
      'dev': 'Doğuma hazır',
    },
    39: {
      'size': 'Mini karpuz',
      'length': '50.7 cm',
      'weight': '3.3 kg',
      'fruit': '🍉',
      'dev': 'Göbek bağı kalınlaşıyor',
    },
    40: {
      'size': 'Karpuz',
      'length': '51.2 cm',
      'weight': '3.5 kg',
      'fruit': '🍉',
      'dev': 'Doğum bekleniyor!',
    },
    41: {
      'size': 'Karpuz',
      'length': '51.5 cm',
      'weight': '3.6 kg',
      'fruit': '🍉',
      'dev': 'Geç doğum, takip önemli',
    },
    42: {
      'size': 'Karpuz',
      'length': '51.7 cm',
      'weight': '3.7 kg',
      'fruit': '🍉',
      'dev': 'Doktorunuza danışın',
    },
  };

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
                  : hasActivePregnancy
                  ? _buildPregnancyContent()
                  : _buildStartPregnancy(),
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
                  "Anne Adayı",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Hamilelik Takibi",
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
              Icons.pregnant_woman_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartPregnancy() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFE91E63).withOpacity(0.1),
                    const Color(0xFFEC407A).withOpacity(0.2),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pregnant_woman_rounded,
                size: 60,
                color: Color(0xFFE91E63),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              "Hamilelik Takibine Başla",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Bebeğinizin gelişimini hafta hafta takip edin",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 40),
            GestureDetector(
              onTap: _showStartPregnancyDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE91E63).withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 12),
                    Text(
                      "Başla",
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
          ],
        ),
      ),
    );
  }

  void _showStartPregnancyDialog() {
    DateTime selectedDate = DateTime.now().subtract(const Duration(days: 28));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "Hamilelik Başlangıcı",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Son adet tarihinizi girin",
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),

              GestureDetector(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 280),
                    ),
                    lastDate: DateTime.now(),
                    builder: (context, child) => Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: Color(0xFFE91E63),
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (date != null) {
                    setModalState(() => selectedDate = date);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE91E63).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE91E63).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE91E63).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: Color(0xFFE91E63),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Son Adet Tarihi",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat(
                                'd MMMM yyyy',
                                'tr',
                              ).format(selectedDate),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D2D2D),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.edit_rounded, color: Colors.grey.shade400),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.blue.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Tahmini doğum tarihi: ${DateFormat('d MMMM yyyy', 'tr').format(selectedDate.add(const Duration(days: 280)))}",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              GestureDetector(
                onTap: () async {
                  final dueDate = selectedDate.add(const Duration(days: 280));
                  final db = await DatabaseHelper.getDatabase();
                  await db.insert('pregnancy', {
                    'lastPeriodDate': selectedDate.toIso8601String().substring(
                      0,
                      10,
                    ),
                    'dueDate': dueDate.toIso8601String().substring(0, 10),
                    'startDate': DateTime.now().toIso8601String().substring(
                      0,
                      10,
                    ),
                    'isActive': 1,
                  });
                  Navigator.pop(context);
                  _loadData();
                  _showSnackBar(
                    'Hamilelik takibi başlatıldı! 🎉',
                    isError: false,
                  );
                },
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE91E63).withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      "Takibi Başlat",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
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

  Widget _buildPregnancyContent() {
    return Column(
      children: [
        // Progress Card
        _buildProgressCard(),

        // Tab Bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: const Color(0xFFE91E63),
              borderRadius: BorderRadius.circular(14),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorPadding: const EdgeInsets.all(4),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey.shade600,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: "Gelişim"),
              Tab(text: "Kilo"),
              Tab(text: "Notlar"),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildDevelopmentTab(),
              _buildWeightTab(),
              _buildNotesTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard() {
    final weekData = weeklyData[currentWeek.clamp(1, 42)] ?? weeklyData[1]!;

    return Container(
      margin: const EdgeInsets.all(20),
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
            color: const Color(0xFFE91E63).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Bebek ikonu
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text(
                    weekData['fruit'],
                    style: const TextStyle(fontSize: 40),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$currentWeek. Hafta, $currentDay. Gün",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Doğuma $daysLeft gün kaldı",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "%${(progress * 100).toInt()} tamamlandı",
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
          // Bebek bilgileri
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildBabyInfo("📏", "Boy", weekData['length']),
                Container(
                  width: 1,
                  height: 40,
                  color: Colors.white.withOpacity(0.3),
                ),
                _buildBabyInfo("⚖️", "Kilo", weekData['weight']),
                Container(
                  width: 1,
                  height: 40,
                  color: Colors.white.withOpacity(0.3),
                ),
                _buildBabyInfo("🍎", "Boyut", weekData['size']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBabyInfo(String emoji, String label, String value) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildDevelopmentTab() {
    final weekData = weeklyData[currentWeek.clamp(1, 42)] ?? weeklyData[1]!;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Bu hafta
        Container(
          padding: const EdgeInsets.all(20),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E63).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.child_care_rounded,
                      color: Color(0xFFE91E63),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Bu Hafta Bebeğiniz",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                weekData['dev'],
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade700,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Hafta seçici
        const Text(
          "Hafta Hafta Gelişim",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 12),

        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: 42,
            itemBuilder: (context, index) {
              final week = index + 1;
              final isCurrentWeek = week == currentWeek;
              final data = weeklyData[week]!;

              return GestureDetector(
                onTap: () => _showWeekDetail(week),
                child: Container(
                  width: 75,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: isCurrentWeek
                        ? const Color(0xFFE91E63)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isCurrentWeek
                        ? null
                        : Border.all(color: Colors.grey.shade200),
                    boxShadow: isCurrentWeek
                        ? [
                            BoxShadow(
                              color: const Color(0xFFE91E63).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(data['fruit'], style: const TextStyle(fontSize: 24)),
                      const SizedBox(height: 6),
                      Text(
                        "$week. Hafta",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isCurrentWeek
                              ? Colors.white
                              : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 100),
      ],
    );
  }

  void _showWeekDetail(int week) {
    final data = weeklyData[week]!;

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
            Text(data['fruit'], style: const TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            Text(
              "$week. Hafta",
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Bebeğiniz bir ${data['size']} büyüklüğünde",
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildDetailChip("📏 Boy", data['length']),
                _buildDetailChip("⚖️ Kilo", data['weight']),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE91E63).withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.child_care_rounded,
                    color: Color(0xFFE91E63),
                    size: 28,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data['dev'],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade700,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightTab() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Kilo ekle butonu
        GestureDetector(
          onTap: _showAddWeightDialog,
          child: Container(
            padding: const EdgeInsets.all(20),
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
                    gradient: const LinearGradient(
                      colors: [Color(0xFF43A047), Color(0xFF66BB6A)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Kilo Kaydı Ekle",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Haftalık kilo takibinizi yapın",
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (weightRecords.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(
                    Icons.monitor_weight_outlined,
                    size: 60,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Henüz kilo kaydı yok",
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          )
        else
          ...weightRecords.map((record) => _buildWeightItem(record)),

        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildWeightItem(Map<String, dynamic> record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF43A047).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.monitor_weight_rounded,
              color: Color(0xFF43A047),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${record['weight']} kg",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                Text(
                  DateFormat(
                    'd MMMM yyyy',
                    'tr',
                  ).format(DateTime.parse(record['date'])),
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddWeightDialog() {
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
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
            const Text(
              "Kilo Kaydı",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: "Kilonuz (kg)",
                hintText: "örn: 65.5",
                prefixIcon: const Icon(
                  Icons.monitor_weight_rounded,
                  color: Color(0xFF43A047),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                final weight = double.tryParse(
                  controller.text.replaceAll(',', '.'),
                );
                if (weight == null || weight < 30 || weight > 200) {
                  _showSnackBar(
                    'Geçerli bir kilo girin (30-200 kg)',
                    isError: true,
                  );
                  return;
                }
                final db = await DatabaseHelper.getDatabase();
                await db.insert('pregnancy_weight', {
                  'pregnancyId': pregnancy!['id'],
                  'date': DateTime.now().toIso8601String().substring(0, 10),
                  'weight': weight,
                });
                Navigator.pop(context);
                _loadData();
                _showSnackBar('Kilo kaydedildi ✓', isError: false);
              },
              child: Container(
                height: 56,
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
          ],
        ),
      ),
    );
  }

  Widget _buildNotesTab() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Not ekle
        GestureDetector(
          onTap: _showAddNoteDialog,
          child: Container(
            padding: const EdgeInsets.all(20),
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
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Not Ekle",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Anılarınızı ve hislerinizi kaydedin",
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (notes.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(
                    Icons.note_alt_outlined,
                    size: 60,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Henüz not yok",
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          )
        else
          ...notes.map((note) => _buildNoteItem(note)),

        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildNoteItem(Map<String, dynamic> note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF5E35B1).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${note['week']}. Hafta",
                  style: const TextStyle(
                    color: Color(0xFF5E35B1),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                DateFormat('d MMM', 'tr').format(DateTime.parse(note['date'])),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
          if (note['title'] != null && note['title'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              note['title'],
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            note['content'],
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddNoteDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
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
            const Text(
              "Yeni Not",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: "Başlık (opsiyonel)",
                hintText: "örn: İlk tekme!",
                prefixIcon: const Icon(
                  Icons.title_rounded,
                  color: Color(0xFF5E35B1),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: contentController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: "Notunuz",
                hintText: "Bugün nasıl hissediyorsunuz?",
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                if (contentController.text.trim().isEmpty) {
                  _showSnackBar('Not içeriği boş olamaz', isError: true);
                  return;
                }
                final db = await DatabaseHelper.getDatabase();
                await db.insert('pregnancy_notes', {
                  'pregnancyId': pregnancy!['id'],
                  'date': DateTime.now().toIso8601String().substring(0, 10),
                  'week': currentWeek,
                  'title': titleController.text.trim(),
                  'content': contentController.text.trim(),
                });
                Navigator.pop(context);
                _loadData();
                _showSnackBar('Not kaydedildi ✓', isError: false);
              },
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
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
          ],
        ),
      ),
    );
  }
}
