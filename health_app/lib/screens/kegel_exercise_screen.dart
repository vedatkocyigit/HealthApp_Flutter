import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import '../db/database.dart';

class KegelExerciseScreen extends StatefulWidget {
  const KegelExerciseScreen({super.key});

  @override
  State<KegelExerciseScreen> createState() => _KegelExerciseScreenState();
}

class _KegelExerciseScreenState extends State<KegelExerciseScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  bool isExercising = false;
  bool isSqueezing = true;
  int currentRep = 0;
  int totalReps = 10;
  int squeezeSeconds = 5;
  int relaxSeconds = 5;
  int countdown = 5;
  Timer? _timer;

  List<Map<String, dynamic>> history = [];
  bool isLoading = true;
  int todayCount = 0;
  int weeklyCount = 0;

  // Egzersiz programları
  final List<Map<String, dynamic>> programs = [
    {
      'name': 'Başlangıç',
      'reps': 5,
      'squeeze': 3,
      'relax': 3,
      'emoji': '🌱',
      'color': const Color(0xFF43A047),
    },
    {
      'name': 'Orta',
      'reps': 10,
      'squeeze': 5,
      'relax': 5,
      'emoji': '💪',
      'color': const Color(0xFFFB8C00),
    },
    {
      'name': 'İleri',
      'reps': 15,
      'squeeze': 7,
      'relax': 5,
      'emoji': '🔥',
      'color': const Color(0xFFE53935),
    },
    {
      'name': 'Hamilelik',
      'reps': 10,
      'squeeze': 5,
      'relax': 10,
      'emoji': '🤰',
      'color': const Color(0xFFE91E63),
    },
  ];
  int selectedProgram = 1;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: squeezeSeconds),
    );
    _loadHistory();
    _applyProgram(programs[selectedProgram]);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _applyProgram(Map<String, dynamic> program) {
    setState(() {
      totalReps = program['reps'];
      squeezeSeconds = program['squeeze'];
      relaxSeconds = program['relax'];
      countdown = squeezeSeconds;
    });
  }

  Future<void> _loadHistory() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      history = await db.query('kegel_logs', orderBy: 'date DESC', limit: 30);

      // Bugünkü sayı
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final todayLogs = history.where(
        (h) => h['date'].toString().startsWith(today),
      );
      todayCount = todayLogs.fold(0, (sum, h) => sum + (h['reps'] as int));

      // Haftalık sayı
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final weekLogs = history.where(
        (h) => DateTime.parse(h['date']).isAfter(weekAgo),
      );
      weeklyCount = weekLogs.fold(0, (sum, h) => sum + (h['reps'] as int));
    } catch (e) {
      // Tablo yoksa
    }
    if (mounted) setState(() => isLoading = false);
  }

  void _startExercise() {
    setState(() {
      isExercising = true;
      isSqueezing = true;
      currentRep = 0;
      countdown = squeezeSeconds;
    });
    _animationController.duration = Duration(seconds: squeezeSeconds);
    _animationController.forward();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        countdown--;
        if (countdown <= 0) {
          if (isSqueezing) {
            // Sıkma bitti, gevşemeye geç
            isSqueezing = false;
            countdown = relaxSeconds;
            _animationController.duration = Duration(seconds: relaxSeconds);
            _animationController.reverse();
          } else {
            // Gevşeme bitti, yeni rep
            currentRep++;
            if (currentRep >= totalReps) {
              // Egzersiz bitti
              _finishExercise();
            } else {
              isSqueezing = true;
              countdown = squeezeSeconds;
              _animationController.duration = Duration(seconds: squeezeSeconds);
              _animationController.forward();
            }
          }
        }
      });
    });
  }

  void _pauseExercise() {
    _timer?.cancel();
    _animationController.stop();
    setState(() => isExercising = false);
  }

  void _resumeExercise() {
    setState(() => isExercising = true);
    if (isSqueezing) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
    _startTimer();
  }

  void _stopExercise() {
    _timer?.cancel();
    _animationController.reset();
    setState(() {
      isExercising = false;
      currentRep = 0;
      countdown = squeezeSeconds;
      isSqueezing = true;
    });
  }

  Future<void> _finishExercise() async {
    _timer?.cancel();
    _animationController.reset();
    setState(() {
      isExercising = false;
      currentRep = 0;
      countdown = squeezeSeconds;
      isSqueezing = true;
    });

    // Kaydet
    try {
      final db = await DatabaseHelper.getDatabase();
      await db.insert('kegel_logs', {
        'date': DateTime.now().toIso8601String(),
        'reps': totalReps,
        'squeezeSeconds': squeezeSeconds,
        'relaxSeconds': relaxSeconds,
        'program': programs[selectedProgram]['name'],
      });
      _loadHistory();
      _showCompletionDialog();
    } catch (e) {
      // Hata
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text("🎉", style: TextStyle(fontSize: 60)),
            const SizedBox(height: 16),
            const Text(
              "Tebrikler!",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              "$totalReps tekrar tamamladınız",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    "Tamam",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildStatsCards(),
                        const SizedBox(height: 24),
                        _buildProgramSelector(),
                        const SizedBox(height: 24),
                        _buildExerciseArea(),
                        const SizedBox(height: 24),
                        _buildInfoSection(),
                        const SizedBox(height: 100),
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
                  "Fitness",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const Text(
                  "Kegel Egzersizi",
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
                colors: [Color(0xFFE91E63), Color(0xFFEC407A)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63).withOpacity(0.35),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards() {
    return Row(
      children: [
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE91E63).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.today_rounded,
                    color: Color(0xFFE91E63),
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "$todayCount",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Bugün",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5E35B1).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.date_range_rounded,
                    color: Color(0xFF5E35B1),
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "$weeklyCount",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 4),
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

  Widget _buildProgramSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Program Seç",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: programs.length,
            itemBuilder: (context, index) {
              final program = programs[index];
              final isSelected = index == selectedProgram;
              return GestureDetector(
                onTap: () {
                  if (!isExercising) {
                    setState(() => selectedProgram = index);
                    _applyProgram(program);
                  }
                },
                child: Container(
                  width: 110,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (program['color'] as Color).withOpacity(0.15)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? program['color'] as Color
                          : Colors.transparent,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        program['emoji'],
                        style: const TextStyle(fontSize: 30),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        program['name'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? program['color'] as Color
                              : Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${program['reps']}x${program['squeeze']}s",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildExerciseArea() {
    final program = programs[selectedProgram];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            program['color'] as Color,
            (program['color'] as Color).withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: (program['color'] as Color).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Animasyonlu daire
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.2),
                ),
                child: Center(
                  child: Container(
                    width: 120 + (_animationController.value * 40),
                    height: 120 + (_animationController.value * 40),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isExercising) ...[
                          Text(
                            "$countdown",
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: program['color'] as Color,
                            ),
                          ),
                          Text(
                            isSqueezing ? "SIK" : "GEVŞET",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isSqueezing
                                  ? const Color(0xFFE53935)
                                  : const Color(0xFF43A047),
                            ),
                          ),
                        ] else ...[
                          Icon(
                            Icons.play_arrow_rounded,
                            size: 60,
                            color: program['color'] as Color,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // İlerleme
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "$currentRep",
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                " / $totalReps",
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "tekrar",
                style: TextStyle(color: Colors.white.withOpacity(0.8)),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Kontrol butonları
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isExercising) ...[
                GestureDetector(
                  onTap: _stopExercise,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.stop_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: _pauseExercise,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.pause_rounded,
                          color: program['color'] as Color,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Duraklat",
                          style: TextStyle(
                            color: program['color'] as Color,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (currentRep > 0) ...[
                GestureDetector(
                  onTap: _stopExercise,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.stop_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                GestureDetector(
                  onTap: _resumeExercise,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: program['color'] as Color,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Devam Et",
                          style: TextStyle(
                            color: program['color'] as Color,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                GestureDetector(
                  onTap: _startExercise,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: program['color'] as Color,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Başla",
                          style: TextStyle(
                            color: program['color'] as Color,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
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
                  color: const Color(0xFF1E88E5).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF1E88E5),
                ),
              ),
              const SizedBox(width: 14),
              const Text(
                "Kegel Nedir?",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Kegel egzersizleri, pelvik taban kaslarını güçlendiren egzersizlerdir. Düzenli yapıldığında:",
            style: TextStyle(color: Colors.grey.shade600, height: 1.6),
          ),
          const SizedBox(height: 12),
          _buildBenefitItem("💪", "Mesane kontrolünü artırır"),
          _buildBenefitItem(
            "🤰",
            "Hamilelik ve doğum sonrası iyileşmeyi hızlandırır",
          ),
          _buildBenefitItem("❤️", "Cinsel sağlığı destekler"),
          _buildBenefitItem("🏃‍♀️", "Yaşlanmayla oluşan problemleri önler"),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: Colors.grey.shade700)),
          ),
        ],
      ),
    );
  }
}
