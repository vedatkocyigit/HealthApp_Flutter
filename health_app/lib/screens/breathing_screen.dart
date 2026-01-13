import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:health_app/models/BreathingExercise.dart';

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen>
    with TickerProviderStateMixin {
  // Egzersiz durumu
  bool isRunning = false;
  bool isPaused = false;
  int currentPhase =
      0; // 0: nefes al, 1: tut, 2: nefes ver, 3: tut (bazı egzersizlerde)
  int currentSecond = 0;
  int totalBreaths = 0;
  int completedCycles = 0;

  // Seçili egzersiz
  late BreathingExercise selectedExercise;

  // Timer
  Timer? breathTimer;
  Timer? countdownTimer;

  // Animasyonlar
  late AnimationController _circleController;
  late AnimationController _pulseController;
  late Animation<double> _circleAnimation;
  late Animation<double> _pulseAnimation;

  // Egzersiz listesi
  final List<BreathingExercise> exercises = [
    BreathingExercise(
      name: "4-7-8 Tekniği",
      description: "Uyku ve rahatlama için ideal",
      inhale: 4,
      hold1: 7,
      exhale: 8,
      hold2: 0,
      color: const Color(0xFF7C4DFF),
      gradient: const [Color(0xFF7C4DFF), Color(0xFF536DFE)],
      icon: Icons.nights_stay_rounded,
      benefits: ["Uyku kalitesi", "Stres azaltma", "Anksiyete kontrolü"],
    ),
    BreathingExercise(
      name: "Kutu Nefesi",
      description: "Odaklanma ve sakinlik için",
      inhale: 4,
      hold1: 4,
      exhale: 4,
      hold2: 4,
      color: const Color(0xFF1E88E5),
      gradient: const [Color(0xFF1E88E5), Color(0xFF42A5F5)],
      icon: Icons.crop_square_rounded,
      benefits: ["Konsantrasyon", "Zihinsel netlik", "Stres yönetimi"],
    ),
    BreathingExercise(
      name: "Derin Nefes",
      description: "Genel rahatlama için",
      inhale: 5,
      hold1: 2,
      exhale: 5,
      hold2: 0,
      color: const Color(0xFF43A047),
      gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
      icon: Icons.spa_rounded,
      benefits: ["Enerji artışı", "Kan oksijeni", "Sakinlik"],
    ),
    BreathingExercise(
      name: "Sakinleştirici",
      description: "Hızlı sakinleşme için",
      inhale: 4,
      hold1: 0,
      exhale: 6,
      hold2: 0,
      color: const Color(0xFF00ACC1),
      gradient: const [Color(0xFF00ACC1), Color(0xFF26C6DA)],
      icon: Icons.self_improvement_rounded,
      benefits: ["Kalp ritmi", "Sinir sistemi", "Anlık rahatlama"],
    ),
    BreathingExercise(
      name: "Enerjik Nefes",
      description: "Enerji ve canlılık için",
      inhale: 2,
      hold1: 0,
      exhale: 2,
      hold2: 0,
      color: const Color(0xFFFF9800),
      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
      icon: Icons.bolt_rounded,
      benefits: ["Uyanıklık", "Enerji patlaması", "Motivasyon"],
    ),
  ];

  @override
  void initState() {
    super.initState();
    selectedExercise = exercises[0];

    _circleController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _circleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _circleController, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    breathTimer?.cancel();
    countdownTimer?.cancel();
    _circleController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void startExercise() {
    setState(() {
      isRunning = true;
      isPaused = false;
      currentPhase = 0;
      currentSecond = selectedExercise.inhale;
      totalBreaths = 0;
      completedCycles = 0;
    });

    _startPhaseAnimation();
    _startCountdown();
  }

  void pauseExercise() {
    setState(() => isPaused = true);
    breathTimer?.cancel();
    countdownTimer?.cancel();
    _circleController.stop();
  }

  void resumeExercise() {
    setState(() => isPaused = false);
    _startPhaseAnimation();
    _startCountdown();
  }

  void stopExercise() {
    breathTimer?.cancel();
    countdownTimer?.cancel();
    _circleController.reset();
    setState(() {
      isRunning = false;
      isPaused = false;
      currentPhase = 0;
      currentSecond = 0;
    });
  }

  void _startPhaseAnimation() {
    final phaseDuration = _getCurrentPhaseDuration();
    _circleController.duration = Duration(seconds: phaseDuration);

    if (currentPhase == 0) {
      // Nefes al - büyü
      _circleController.forward(from: 0);
    } else if (currentPhase == 2) {
      // Nefes ver - küçül
      _circleController.reverse(from: 1);
    }
  }

  void _startCountdown() {
    countdownTimer?.cancel();
    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (currentSecond > 1) {
        setState(() => currentSecond--);
      } else {
        _nextPhase();
      }
    });
  }

  void _nextPhase() {
    countdownTimer?.cancel();

    // Sonraki faz
    int nextPhase = currentPhase + 1;
    if (nextPhase > 3) {
      nextPhase = 0;
      setState(() => completedCycles++);
    }

    // Boş fazları atla
    int nextDuration = _getPhaseDuration(nextPhase);
    while (nextDuration == 0 && nextPhase <= 3) {
      nextPhase++;
      if (nextPhase > 3) {
        nextPhase = 0;
        setState(() => completedCycles++);
      }
      nextDuration = _getPhaseDuration(nextPhase);
    }

    if (nextPhase == 0) {
      setState(() => totalBreaths++);
    }

    setState(() {
      currentPhase = nextPhase;
      currentSecond = nextDuration;
    });

    _startPhaseAnimation();
    _startCountdown();
  }

  int _getCurrentPhaseDuration() {
    return _getPhaseDuration(currentPhase);
  }

  int _getPhaseDuration(int phase) {
    switch (phase) {
      case 0:
        return selectedExercise.inhale;
      case 1:
        return selectedExercise.hold1;
      case 2:
        return selectedExercise.exhale;
      case 3:
        return selectedExercise.hold2;
      default:
        return 0;
    }
  }

  String _getPhaseText() {
    switch (currentPhase) {
      case 0:
        return "Nefes Al";
      case 1:
        return "Tut";
      case 2:
        return "Nefes Ver";
      case 3:
        return "Tut";
      default:
        return "";
    }
  }

  IconData _getPhaseIcon() {
    switch (currentPhase) {
      case 0:
        return Icons.arrow_downward_rounded;
      case 1:
        return Icons.pause_rounded;
      case 2:
        return Icons.arrow_upward_rounded;
      case 3:
        return Icons.pause_rounded;
      default:
        return Icons.air_rounded;
    }
  }

  Color _getPhaseColor() {
    switch (currentPhase) {
      case 0:
        return const Color(0xFF43A047);
      case 1:
        return const Color(0xFFFF9800);
      case 2:
        return const Color(0xFF1E88E5);
      case 3:
        return const Color(0xFF7C4DFF);
      default:
        return selectedExercise.color;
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
                    onTap: () {
                      stopExercise();
                      Navigator.pop(context);
                    },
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
                          "Rahatlama",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Nefes Egzersizi",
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
                        colors: selectedExercise.gradient,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: selectedExercise.color.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.air_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // ================= İÇERİK =================
            Expanded(
              child: isRunning ? _buildExerciseView() : _buildSelectionView(),
            ),
          ],
        ),
      ),
    );
  }

  // ================= EGZERSİZ SEÇİM GÖRÜNÜMÜ =================
  Widget _buildSelectionView() {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        // Açıklama kartı
        _buildInfoCard(),
        const SizedBox(height: 24),

        // Egzersiz listesi
        const Text(
          "Egzersiz Seç",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 16),
        ...exercises.map((exercise) => _buildExerciseCard(exercise)),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C4DFF).withOpacity(0.35),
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
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.self_improvement_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Nefes Egzersizleri",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Rahatlama ve odaklanma için",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _buildBenefitItem(Icons.favorite_rounded, "Kalp Sağlığı"),
                _buildBenefitItem(Icons.psychology_rounded, "Zihin Dinginliği"),
                _buildBenefitItem(Icons.bolt_rounded, "Enerji"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(BreathingExercise exercise) {
    final isSelected = selectedExercise.name == exercise.name;

    return GestureDetector(
      onTap: () => setState(() => selectedExercise = exercise),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? exercise.color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? exercise.color : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? exercise.color.withOpacity(0.2)
                  : Colors.black.withOpacity(0.04),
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
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: exercise.gradient),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(exercise.icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? exercise.color
                              : const Color(0xFF2D2D2D),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        exercise.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: exercise.color,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            // Süre bilgileri
            Row(
              children: [
                _buildTimeBadge(
                  "Nefes Al",
                  exercise.inhale,
                  const Color(0xFF43A047),
                ),
                if (exercise.hold1 > 0)
                  _buildTimeBadge(
                    "Tut",
                    exercise.hold1,
                    const Color(0xFFFF9800),
                  ),
                _buildTimeBadge(
                  "Nefes Ver",
                  exercise.exhale,
                  const Color(0xFF1E88E5),
                ),
                if (exercise.hold2 > 0)
                  _buildTimeBadge(
                    "Tut",
                    exercise.hold2,
                    const Color(0xFF7C4DFF),
                  ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: startExercise,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: exercise.gradient),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: exercise.color.withOpacity(0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "Başlat",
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
          ],
        ),
      ),
    );
  }

  Widget _buildTimeBadge(String label, int seconds, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "$seconds",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Text(
            "s",
            style: TextStyle(color: color.withOpacity(0.7), fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ================= EGZERSİZ GÖRÜNÜMÜ =================
  Widget _buildExerciseView() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Nefes animasyonu
                _buildBreathingCircle(),
                const SizedBox(height: 40),

                // Faz ve süre
                Text(
                  _getPhaseText(),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: _getPhaseColor(),
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _getPhaseColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "$currentSecond",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: _getPhaseColor(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Alt bilgi ve kontroller
        _buildBottomControls(),
      ],
    );
  }

  Widget _buildBreathingCircle() {
    return AnimatedBuilder(
      animation: Listenable.merge([_circleAnimation, _pulseAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: isPaused ? 1.0 : _pulseAnimation.value,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getPhaseColor().withOpacity(0.1),
            ),
            child: Center(
              child: AnimatedContainer(
                duration: Duration(seconds: _getCurrentPhaseDuration()),
                curve: Curves.easeInOut,
                width:
                    180 *
                    (currentPhase == 0
                        ? 1.0
                        : currentPhase == 2
                        ? 0.6
                        : _circleAnimation.value),
                height:
                    180 *
                    (currentPhase == 0
                        ? 1.0
                        : currentPhase == 2
                        ? 0.6
                        : _circleAnimation.value),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _getPhaseColor(),
                      _getPhaseColor().withOpacity(0.7),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _getPhaseColor().withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(_getPhaseIcon(), color: Colors.white, size: 48),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Egzersiz bilgisi
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: selectedExercise.gradient),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  selectedExercise.icon,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedExercise.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$completedCycles döngü tamamlandı",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selectedExercise.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.air_rounded,
                      color: selectedExercise.color,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "$totalBreaths",
                      style: TextStyle(
                        color: selectedExercise.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Kontrol butonları
          Row(
            children: [
              // Durdur
              Expanded(
                child: GestureDetector(
                  onTap: stopExercise,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.stop_rounded,
                            color: Colors.grey.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Bitir",
                            style: TextStyle(
                              color: Colors.grey.shade700,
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
              const SizedBox(width: 12),
              // Duraklat / Devam
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: isPaused ? resumeExercise : pauseExercise,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: selectedExercise.gradient,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: selectedExercise.color.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isPaused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isPaused ? "Devam Et" : "Duraklat",
                            style: const TextStyle(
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
              ),
            ],
          ),
        ],
      ),
    );
  }
}