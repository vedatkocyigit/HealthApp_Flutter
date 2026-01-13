import 'package:flutter/material.dart';
import '../db/database.dart';
import 'package:health_app/models/BPCategory.dart';

class BloodPressureScreen extends StatefulWidget {
  const BloodPressureScreen({super.key});

  @override
  State<BloodPressureScreen> createState() => _BloodPressureScreenState();
}

class _BloodPressureScreenState extends State<BloodPressureScreen>
    with SingleTickerProviderStateMixin {
  final systolicCtrl = TextEditingController();
  final diastolicCtrl = TextEditingController();
  final pulseCtrl = TextEditingController();

  List<Map<String, dynamic>> records = [];
  bool isLoading = true;
  bool isSaving = false;

  late AnimationController _animationController;
  late Animation<double> _animation;

  // Tansiyon kategorileri
  final List<BPCategory> categories = [
    BPCategory(
      label: "Düşük",
      systolicMin: 0,
      systolicMax: 90,
      diastolicMin: 0,
      diastolicMax: 60,
      color: const Color(0xFF42A5F5),
      gradient: const [Color(0xFF42A5F5), Color(0xFF64B5F6)],
      icon: Icons.arrow_downward_rounded,
      description: "Tansiyonunuz düşük",
    ),
    BPCategory(
      label: "Normal",
      systolicMin: 90,
      systolicMax: 120,
      diastolicMin: 60,
      diastolicMax: 80,
      color: const Color(0xFF43A047),
      gradient: const [Color(0xFF43A047), Color(0xFF66BB6A)],
      icon: Icons.check_circle_rounded,
      description: "Tansiyonunuz ideal",
    ),
    BPCategory(
      label: "Yüksek Normal",
      systolicMin: 120,
      systolicMax: 130,
      diastolicMin: 80,
      diastolicMax: 85,
      color: const Color(0xFFFF9800),
      gradient: const [Color(0xFFFF9800), Color(0xFFFFB74D)],
      icon: Icons.warning_rounded,
      description: "Dikkatli olun",
    ),
    BPCategory(
      label: "Yüksek (Evre 1)",
      systolicMin: 130,
      systolicMax: 140,
      diastolicMin: 85,
      diastolicMax: 90,
      color: const Color(0xFFFF5722),
      gradient: const [Color(0xFFFF5722), Color(0xFFFF8A65)],
      icon: Icons.priority_high_rounded,
      description: "Hipertansiyon başlangıcı",
    ),
    BPCategory(
      label: "Yüksek (Evre 2)",
      systolicMin: 140,
      systolicMax: 300,
      diastolicMin: 90,
      diastolicMax: 200,
      color: const Color(0xFFE53935),
      gradient: const [Color(0xFFE53935), Color(0xFFEF5350)],
      icon: Icons.dangerous_rounded,
      description: "Doktora danışın",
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
    systolicCtrl.dispose();
    diastolicCtrl.dispose();
    pulseCtrl.dispose();
    _animationController.dispose();
    super.dispose();
  }

  BPCategory getCategory(int systolic, int diastolic) {
    // Önce sistolice göre, sonra diastolice göre kontrol
    for (var cat in categories.reversed) {
      if (systolic >= cat.systolicMin || diastolic >= cat.diastolicMin) {
        return cat;
      }
    }
    return categories[1]; // Normal
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      records = await db.query(
        'blood_pressure',
        orderBy: 'date DESC',
        limit: 20,
      );
      _animationController.forward();
    } catch (e) {
      _showSnackBar("Veri yükleme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> save() async {
    final systolic = int.tryParse(systolicCtrl.text);
    final diastolic = int.tryParse(diastolicCtrl.text);
    final pulse = int.tryParse(pulseCtrl.text);

    if (systolic == null || diastolic == null) {
      _showSnackBar("Lütfen geçerli değerler girin", isError: true);
      return;
    }

    if (systolic < 50 || systolic > 250 || diastolic < 30 || diastolic > 150) {
      _showSnackBar("Değerler normal aralıkta değil", isError: true);
      return;
    }

    setState(() => isSaving = true);
    try {
      final db = await DatabaseHelper.getDatabase();

      await db.insert('blood_pressure', {
        'date': DateTime.now().toIso8601String(),
        'systolic': systolic,
        'diastolic': diastolic,
        'pulse': pulse,
      });

      systolicCtrl.clear();
      diastolicCtrl.clear();
      pulseCtrl.clear();

      await loadData();
      _showSnackBar("Tansiyon kaydedildi ✓", isError: false);
    } catch (e) {
      _showSnackBar("Kaydetme hatası: $e", isError: true);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> deleteRecord(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Kaydı Sil"),
        content: const Text(
          "Bu tansiyon kaydını silmek istediğinizden emin misiniz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("İptal", style: TextStyle(color: Colors.grey.shade600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Sil", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final db = await DatabaseHelper.getDatabase();
        await db.delete('blood_pressure', where: 'id = ?', whereArgs: [id]);
        await loadData();
        _showSnackBar("Kayıt silindi", isError: false);
      } catch (e) {
        _showSnackBar("Silme hatası: $e", isError: true);
      }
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

  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return "Az önce";
    if (diff.inHours < 1) return "${diff.inMinutes} dk önce";
    if (diff.inDays < 1) return "${diff.inHours} saat önce";
    if (diff.inDays == 1) return "Dün";
    if (diff.inDays < 7) return "${diff.inDays} gün önce";

    const months = [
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
    return "${date.day} ${months[date.month - 1]}";
  }

  @override
  Widget build(BuildContext context) {
    // Son kaydın kategorisi
    BPCategory? lastCategory;
    if (records.isNotEmpty) {
      final last = records.first;
      lastCategory = getCategory(
        last['systolic'] as int,
        last['diastolic'] as int,
      );
    }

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
                          "Tansiyon",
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
                        colors:
                            lastCategory?.gradient ??
                            const [Color(0xFFE53935), Color(0xFFEF5350)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (lastCategory?.color ?? const Color(0xFFE53935))
                                  .withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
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
                        color: Color(0xFFE53935),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Son kayıt kartı
                        if (records.isNotEmpty) ...[
                          _buildLastRecordCard(records.first, lastCategory!),
                          const SizedBox(height: 20),
                        ],

                        // Giriş kartı
                        _buildInputCard(),
                        const SizedBox(height: 20),

                        // Kategori bilgisi
                        _buildCategoriesCard(),
                        const SizedBox(height: 20),

                        // Geçmiş kayıtlar
                        if (records.isNotEmpty) ...[
                          _buildHistorySection(),
                        ] else
                          _buildEmptyState(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= SON KAYIT KARTI =================
  Widget _buildLastRecordCard(
    Map<String, dynamic> record,
    BPCategory category,
  ) {
    final systolic = record['systolic'] as int;
    final diastolic = record['diastolic'] as int;
    final pulse = record['pulse'] as int?;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * _animation.value),
          child: Opacity(
            opacity: _animation.value,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: category.gradient,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: category.color.withOpacity(0.4),
                    blurRadius: 25,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          category.icon,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Son Ölçüm",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              category.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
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
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _formatDate(record['date']),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Değerler
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildValueItem(
                          "$systolic",
                          "Sistolik",
                          category.color,
                          "mmHg",
                        ),
                        Container(
                          width: 1,
                          height: 50,
                          color: Colors.grey.shade200,
                        ),
                        _buildValueItem(
                          "$diastolic",
                          "Diastolik",
                          category.color,
                          "mmHg",
                        ),
                        if (pulse != null) ...[
                          Container(
                            width: 1,
                            height: 50,
                            color: Colors.grey.shade200,
                          ),
                          _buildValueItem(
                            "$pulse",
                            "Nabız",
                            const Color(0xFFE91E63),
                            "bpm",
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    category.description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildValueItem(String value, String label, Color color, String unit) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                unit,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  // ================= GİRİŞ KARTI =================
  Widget _buildInputCard() {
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
                  color: const Color(0xFFE53935).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_circle_rounded,
                  color: Color(0xFFE53935),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                "Yeni Ölçüm Ekle",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Sistolik
          _buildInputField(
            controller: systolicCtrl,
            label: "Sistolik (Büyük)",
            hint: "120",
            icon: Icons.arrow_upward_rounded,
            color: const Color(0xFFE53935),
          ),
          const SizedBox(height: 12),

          // Diastolik
          _buildInputField(
            controller: diastolicCtrl,
            label: "Diastolik (Küçük)",
            hint: "80",
            icon: Icons.arrow_downward_rounded,
            color: const Color(0xFF1E88E5),
          ),
          const SizedBox(height: 12),

          // Nabız (opsiyonel)
          _buildInputField(
            controller: pulseCtrl,
            label: "Nabız (Opsiyonel)",
            hint: "72",
            icon: Icons.favorite_rounded,
            color: const Color(0xFFE91E63),
          ),
          const SizedBox(height: 20),

          // Kaydet butonu
          GestureDetector(
            onTap: isSaving ? null : save,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE53935), Color(0xFFEF5350)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE53935).withOpacity(0.35),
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
                          Icon(
                            Icons.save_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          SizedBox(width: 10),
                          Text(
                            "Kaydet",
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
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                border: InputBorder.none,
                labelStyle: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          ),
          Text(
            "mmHg",
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ================= KATEGORİLER KARTI =================
  Widget _buildCategoriesCard() {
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
                "Tansiyon Değerleri",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...categories
              .map(
                (cat) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cat.color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cat.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: cat.color,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              "${cat.systolicMin}-${cat.systolicMax} / ${cat.diastolicMin}-${cat.diastolicMax}",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(cat.icon, color: cat.color, size: 20),
                    ],
                  ),
                ),
              )
              .toList(),
        ],
      ),
    );
  }

  // ================= GEÇMİŞ KAYITLAR =================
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
                "Geçmiş Ölçümler",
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
                  color: const Color(0xFF1E88E5).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${records.length} kayıt",
                  style: const TextStyle(
                    color: Color(0xFF1E88E5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...records.skip(1).take(10).map((record) {
            final systolic = record['systolic'] as int;
            final diastolic = record['diastolic'] as int;
            final category = getCategory(systolic, diastolic);

            return Dismissible(
              key: Key(record['id'].toString()),
              direction: DismissDirection.endToStart,
              background: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Colors.red.shade400,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.centerRight,
                child: const Icon(Icons.delete_rounded, color: Colors.white),
              ),
              onDismissed: (_) => deleteRecord(record['id'] as int),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: category.color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: category.color.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: category.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        category.icon,
                        color: category.color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "$systolic / $diastolic mmHg",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF2D2D2D),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(record['date']),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: category.color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        category.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // ================= BOŞ DURUM =================
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFE53935).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_border_rounded,
              size: 50,
              color: Color(0xFFE53935),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Henüz kayıt yok",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "İlk tansiyon ölçümünüzü kaydedin",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
