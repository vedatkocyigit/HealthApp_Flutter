import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';

class AnxietyTestScreen extends StatefulWidget {
  const AnxietyTestScreen({super.key});

  @override
  State<AnxietyTestScreen> createState() => _AnxietyTestScreenState();
}

class _AnxietyTestScreenState extends State<AnxietyTestScreen> {
  int currentQuestion = 0;
  List<int> answers = [];
  bool showResult = false;
  bool isLoading = true;
  List<Map<String, dynamic>> history = [];

  // GAD-7 bazlı sorular (Türkçe)
  final List<Map<String, dynamic>> questions = [
    {
      'question':
          'Son 2 hafta içinde kendinizi gergin, endişeli veya sinirleriniz gergin hissettiniz mi?',
      'emoji': '😰',
    },
    {
      'question':
          'Son 2 hafta içinde endişelenmeyi durduramadığınız veya kontrol edemediğiniz oldu mu?',
      'emoji': '🌀',
    },
    {
      'question':
          'Son 2 hafta içinde farklı şeyler hakkında çok fazla endişelendiniz mi?',
      'emoji': '💭',
    },
    {
      'question': 'Son 2 hafta içinde rahatlamakta zorlandığınız oldu mu?',
      'emoji': '😣',
    },
    {
      'question':
          'Son 2 hafta içinde o kadar huzursuz hissettiniz ki yerinizde oturamadınız mı?',
      'emoji': '🦶',
    },
    {
      'question':
          'Son 2 hafta içinde kolayca sinirlendiğiniz veya huysuzlaştığınız oldu mu?',
      'emoji': '😤',
    },
    {
      'question':
          'Son 2 hafta içinde sanki korkunç bir şey olacakmış gibi korku hissettiniz mi?',
      'emoji': '😨',
    },
  ];

  final List<Map<String, dynamic>> answerOptions = [
    {'label': 'Hiç', 'value': 0, 'color': const Color(0xFF43A047)},
    {'label': 'Birkaç gün', 'value': 1, 'color': const Color(0xFFFDD835)},
    {
      'label': 'Günlerin yarısından fazlası',
      'value': 2,
      'color': const Color(0xFFFB8C00),
    },
    {
      'label': 'Neredeyse her gün',
      'value': 3,
      'color': const Color(0xFFE53935),
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      history = await db.query(
        'anxiety_tests',
        orderBy: 'date DESC',
        limit: 10,
      );
    } catch (e) {
      // Tablo yoksa oluştur
    }
    if (mounted) setState(() => isLoading = false);
  }

  int get totalScore => answers.fold(0, (sum, val) => sum + val);

  Map<String, dynamic> get result {
    final score = totalScore;
    if (score <= 4) {
      return {
        'level': 'Minimal',
        'color': const Color(0xFF43A047),
        'emoji': '😊',
        'message':
            'Anksiyete belirtileriniz minimal düzeyde. Günlük yaşamınızı olumsuz etkileyecek bir durum görünmüyor.',
        'advice':
            'Sağlıklı yaşam alışkanlıklarınıza devam edin. Düzenli egzersiz ve kaliteli uyku önemli.',
      };
    } else if (score <= 9) {
      return {
        'level': 'Hafif',
        'color': const Color(0xFFFDD835),
        'emoji': '😐',
        'message':
            'Hafif düzeyde anksiyete belirtileri gösteriyorsunuz. Bu normal stres tepkisi olabilir.',
        'advice':
            'Nefes egzersizleri ve meditasyon faydalı olabilir. Kendinize zaman ayırın.',
      };
    } else if (score <= 14) {
      return {
        'level': 'Orta',
        'color': const Color(0xFFFB8C00),
        'emoji': '😟',
        'message':
            'Orta düzeyde anksiyete belirtileri gösteriyorsunuz. Günlük yaşamınızı etkileyebilir.',
        'advice':
            'Bir uzmana danışmanız faydalı olabilir. Stres yönetimi tekniklerini öğrenin.',
      };
    } else {
      return {
        'level': 'Şiddetli',
        'color': const Color(0xFFE53935),
        'emoji': '😰',
        'message':
            'Şiddetli anksiyete belirtileri gösteriyorsunuz. Bu durumun ele alınması önemli.',
        'advice':
            'Lütfen bir ruh sağlığı uzmanına başvurun. Profesyonel destek almanız önerilir.',
      };
    }
  }

  void _selectAnswer(int value) {
    setState(() {
      answers.add(value);
      if (currentQuestion < questions.length - 1) {
        currentQuestion++;
      } else {
        showResult = true;
        _saveResult();
      }
    });
  }

  Future<void> _saveResult() async {
    try {
      final db = await DatabaseHelper.getDatabase();
      await db.insert('anxiety_tests', {
        'date': DateTime.now().toIso8601String(),
        'score': totalScore,
        'level': result['level'],
        'answers': answers.join(','),
      });
      _loadHistory();
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }

  void _resetTest() {
    setState(() {
      currentQuestion = 0;
      answers = [];
      showResult = false;
    });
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
                        color: Color(0xFF5E35B1),
                      ),
                    )
                  : showResult
                  ? _buildResult()
                  : answers.isEmpty && history.isNotEmpty
                  ? _buildStartScreen()
                  : _buildQuestion(),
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
                  "Mental Sağlık",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const Text(
                  "Anksiyete Testi",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5E35B1).withOpacity(0.35),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartScreen() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        // Başlat kartı
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5E35B1).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text("😌", style: TextStyle(fontSize: 60)),
              const SizedBox(height: 16),
              const Text(
                "Anksiyete Değerlendirmesi",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                "GAD-7 ölçeğine dayalı 7 soru ile anksiyete düzeyinizi değerlendirin",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => setState(() {}),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF5E35B1),
                        size: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Teste Başla",
                        style: TextStyle(
                          color: Color(0xFF5E35B1),
                          fontSize: 16,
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

        const SizedBox(height: 28),

        // Geçmiş sonuçlar
        if (history.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Geçmiş Sonuçlar",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                "${history.length} test",
                style: TextStyle(color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...history.map((test) => _buildHistoryItem(test)),
        ],

        const SizedBox(height: 20),

        // Bilgi kutusu
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: Colors.amber.shade700,
                size: 24,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Önemli Not",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Bu test sadece bir ön değerlendirmedir ve kesin tanı koymaz. Endişeleriniz varsa mutlaka bir uzmana danışın.",
                      style: TextStyle(
                        color: Colors.amber.shade700,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> test) {
    final date = DateTime.parse(test['date']);
    final score = test['score'] as int;
    final level = test['level'] as String;

    Color levelColor;
    if (score <= 4)
      levelColor = const Color(0xFF43A047);
    else if (score <= 9)
      levelColor = const Color(0xFFFDD835);
    else if (score <= 14)
      levelColor = const Color(0xFFFB8C00);
    else
      levelColor = const Color(0xFFE53935);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: levelColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                "$score",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: levelColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: levelColor,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('d MMMM yyyy, HH:mm', 'tr').format(date),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: levelColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "$score/21",
              style: TextStyle(
                color: levelColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion() {
    final question = questions[currentQuestion];
    final progress = (currentQuestion + 1) / questions.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Progress
          Container(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Soru ${currentQuestion + 1}/${questions.length}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      "${(progress * 100).toInt()}%",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF5E35B1),
                    ),
                    minHeight: 10,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Soru
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF5E35B1).withOpacity(0.08),
                    const Color(0xFF7E57C2).withOpacity(0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(question['emoji'], style: const TextStyle(fontSize: 50)),
                  const SizedBox(height: 24),
                  Text(
                    question['question'],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D2D2D),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Cevaplar
          ...answerOptions.map(
            (option) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => _selectAnswer(option['value']),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: (option['color'] as Color).withOpacity(0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: (option['color'] as Color).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: option['color'] as Color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        option['label'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final res = result;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        // Sonuç kartı
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                (res['color'] as Color),
                (res['color'] as Color).withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: (res['color'] as Color).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(res['emoji'], style: const TextStyle(fontSize: 70)),
              const SizedBox(height: 16),
              Text(
                "Anksiyete Düzeyiniz",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                res['level'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "Toplam Puan: $totalScore / 21",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Değerlendirme
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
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
                      color: const Color(0xFF5E35B1).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.assessment_rounded,
                      color: Color(0xFF5E35B1),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    "Değerlendirme",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                res['message'],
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

        // Öneri
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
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
                      color: const Color(0xFF43A047).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFF43A047),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    "Öneriler",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                res['advice'],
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

        // Puan skalası
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Puan Skalası",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildScaleItem("0-4", "Minimal", const Color(0xFF43A047)),
              _buildScaleItem("5-9", "Hafif", const Color(0xFFFDD835)),
              _buildScaleItem("10-14", "Orta", const Color(0xFFFB8C00)),
              _buildScaleItem("15-21", "Şiddetli", const Color(0xFFE53935)),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Tekrar başlat
        GestureDetector(
          onTap: _resetTest,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5E35B1).withOpacity(0.4),
                  blurRadius: 16,
                ),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.refresh_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  "Testi Tekrarla",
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

        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildScaleItem(String range, String label, Color color) {
    final isActive = result['level'] == label;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isActive ? color.withOpacity(0.15) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: isActive ? Border.all(color: color, width: 2) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            range,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const Spacer(),
          Text(
            label,
            style: TextStyle(
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive ? color : Colors.grey.shade600,
            ),
          ),
          if (isActive) ...[
            const SizedBox(width: 8),
            Icon(Icons.check_circle_rounded, color: color, size: 20),
          ],
        ],
      ),
    );
  }
}
