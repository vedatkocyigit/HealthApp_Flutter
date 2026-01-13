import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../db/database.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final birthController = TextEditingController();
  final heightController = TextEditingController();
  final weightController = TextEditingController();

  int? age;
  double? bmi;
  bool isLoading = true;
  bool isSaving = false;

  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadProfile();
    _loadProfileImage();
  }

  @override
  void dispose() {
    birthController.dispose();
    heightController.dispose();
    weightController.dispose();
    super.dispose();
  }

  // ================= PROFİL RESMİ YÜKLEME =================
  Future<void> _loadProfileImage() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = path.join(directory.path, 'profile_image.png');
      final imageFile = File(imagePath);

      if (await imageFile.exists()) {
        setState(() => _profileImage = imageFile);
      }
    } catch (e) {
      debugPrint("Profil resmi yüklenemedi: $e");
    }
  }

  // ================= PROFİL RESMİ KAYDETME =================
  Future<void> _saveProfileImage(File image) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = path.join(directory.path, 'profile_image.png');

      // Resmi önbelleğe kopyala
      await image.copy(imagePath);

      setState(() => _profileImage = File(imagePath));
      _showSnackBar("Profil resmi kaydedildi ✓", isError: false);
    } catch (e) {
      _showSnackBar("Resim kaydedilemedi: $e", isError: true);
    }
  }

  // ================= PROFİL RESMİ SİLME =================
  Future<void> _deleteProfileImage() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = path.join(directory.path, 'profile_image.png');
      final imageFile = File(imagePath);

      if (await imageFile.exists()) {
        await imageFile.delete();
      }

      setState(() => _profileImage = null);
      _showSnackBar("Profil resmi kaldırıldı", isError: false);
    } catch (e) {
      _showSnackBar("Resim silinemedi: $e", isError: true);
    }
  }

  // ================= RESİM SEÇME DİYALOGU =================
  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sürükleme çubuğu
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              "Profil Resmi",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 24),

            // Kamera
            _buildImageOption(
              icon: Icons.camera_alt_rounded,
              color: const Color(0xFF1E88E5),
              title: "Fotoğraf Çek",
              subtitle: "Kamerayı kullan",
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 12),

            // Galeri
            _buildImageOption(
              icon: Icons.photo_library_rounded,
              color: const Color(0xFF43A047),
              title: "Galeriden Seç",
              subtitle: "Mevcut fotoğraflardan seç",
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),

            // Resim varsa silme seçeneği
            if (_profileImage != null) ...[
              const SizedBox(height: 12),
              _buildImageOption(
                icon: Icons.delete_rounded,
                color: Colors.red.shade400,
                title: "Resmi Kaldır",
                subtitle: "Profil resmini sil",
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmation();
                },
              ),
            ],

            const SizedBox(height: 16),

            // İptal butonu
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "İptal",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ================= RESİM SEÇME =================
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        await _saveProfileImage(File(pickedFile.path));
      }
    } catch (e) {
      _showSnackBar("Resim seçilemedi: $e", isError: true);
    }
  }

  // ================= SİLME ONAYI =================
  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Profil Resmini Sil"),
        content: const Text(
          "Profil resminizi silmek istediğinize emin misiniz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("İptal", style: TextStyle(color: Colors.grey.shade600)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteProfileImage();
            },
            child: Text("Sil", style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
  }

  // ================= RESİM SEÇENEĞİ WİDGET =================
  Widget _buildImageOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> loadProfile() async {
    setState(() => isLoading = true);
    try {
      final db = await DatabaseHelper.getDatabase();
      final result = await db.rawQuery('SELECT * FROM profile WHERE id = 1');

      if (result.isNotEmpty) {
        final data = result.first;
        birthController.text = data['birthYear'].toString();
        heightController.text = data['height'].toString();
        weightController.text = data['weight'].toString();
        calculate();
      }
    } catch (e) {
      _showSnackBar("Profil yüklenirken hata oluştu", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void calculate() {
    final birthYear = int.tryParse(birthController.text);
    final height = int.tryParse(heightController.text);
    final weight = int.tryParse(weightController.text);

    if (birthYear != null &&
        birthYear > 1900 &&
        birthYear <= DateTime.now().year) {
      age = DateTime.now().year - birthYear;
    } else {
      age = null;
    }

    if (height != null && weight != null && height > 0) {
      final h = height / 100;
      bmi = weight / (h * h);
    } else {
      bmi = null;
    }

    setState(() {});
  }

  Future<void> saveProfile() async {
    final birthYear = int.tryParse(birthController.text);
    final height = int.tryParse(heightController.text);
    final weight = int.tryParse(weightController.text);

    if (birthYear == null || height == null || weight == null) {
      _showSnackBar("Lütfen tüm alanları doldurun", isError: true);
      return;
    }

    setState(() => isSaving = true);

    try {
      final db = await DatabaseHelper.getDatabase();
      await db.insert('profile', {
        'id': 1,
        'birthYear': birthYear,
        'height': height,
        'weight': weight,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      calculate();
      _showSnackBar("Profil başarıyla kaydedildi ✓", isError: false);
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

  String _getBmiCategory() {
    if (bmi == null) return "";
    if (bmi! < 18.5) return "Zayıf";
    if (bmi! < 25) return "Normal";
    if (bmi! < 30) return "Fazla Kilolu";
    return "Obez";
  }

  Color _getBmiColor() {
    if (bmi == null) return Colors.grey;
    if (bmi! < 18.5) return Colors.orange;
    if (bmi! < 25) return const Color(0xFF43A047);
    if (bmi! < 30) return Colors.orange;
    return Colors.red;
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Kişisel Bilgiler",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Profilim",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2D2D),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF2D2D2D),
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
                        color: Color(0xFF5E35B1),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Profil Avatarı
                        _buildProfileAvatar(),
                        const SizedBox(height: 24),

                        // Giriş Alanları
                        _buildInputCard(
                          "Doğum Yılı",
                          birthController,
                          Icons.cake_rounded,
                          const Color(0xFFEC407A),
                          "örn: 1995",
                        ),
                        _buildInputCard(
                          "Boy",
                          heightController,
                          Icons.height_rounded,
                          const Color(0xFF5E35B1),
                          "cm cinsinden",
                        ),
                        _buildInputCard(
                          "Kilo",
                          weightController,
                          Icons.monitor_weight_rounded,
                          const Color(0xFF1E88E5),
                          "kg cinsinden",
                        ),

                        const SizedBox(height: 20),

                        // Kaydet Butonu
                        _buildSaveButton(),

                        const SizedBox(height: 24),

                        // Sonuç Kartları
                        if (age != null || bmi != null) _buildResultsSection(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= PROFİL AVATARI =================
  Widget _buildProfileAvatar() {
    return Center(
      child: GestureDetector(
        onTap: _showImagePickerDialog,
        child: Stack(
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: _profileImage == null
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
                      )
                    : null,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5E35B1).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
                image: _profileImage != null
                    ? DecorationImage(
                        image: FileImage(_profileImage!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _profileImage == null
                  ? const Icon(
                      Icons.person_rounded,
                      size: 60,
                      color: Colors.white,
                    )
                  : null,
            ),
            // Düzenle ikonu
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= GİRİŞ KARTI =================
  Widget _buildInputCard(
    String label,
    TextEditingController controller,
    IconData icon,
    Color color,
    String hint,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                onChanged: (_) => calculate(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.normal,
                  ),
                  labelStyle: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= KAYDET BUTONU =================
  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: isSaving ? null : saveProfile,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5E35B1), Color(0xFF7E57C2)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5E35B1).withOpacity(0.35),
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
    );
  }

  // ================= SONUÇLAR BÖLÜMÜ =================
  Widget _buildResultsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Hesaplanan Değerler",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D2D2D),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (age != null)
              Expanded(
                child: _buildResultCard(
                  "Yaş",
                  "$age",
                  "yıl",
                  Icons.cake_rounded,
                  const Color(0xFFEC407A),
                ),
              ),
            if (age != null && bmi != null) const SizedBox(width: 12),
            if (bmi != null)
              Expanded(
                child: _buildResultCard(
                  "BMI",
                  bmi!.toStringAsFixed(1),
                  _getBmiCategory(),
                  Icons.monitor_weight_rounded,
                  _getBmiColor(),
                ),
              ),
          ],
        ),
        if (bmi != null) ...[const SizedBox(height: 16), _buildBmiIndicator()],
      ],
    );
  }

  // ================= SONUÇ KARTI =================
  Widget _buildResultCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.1), color.withOpacity(0.2)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ================= BMI GÖSTERGESİ =================
  Widget _buildBmiIndicator() {
    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "BMI Skalası",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getBmiColor().withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getBmiCategory(),
                  style: TextStyle(
                    color: _getBmiColor(),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // BMI Barı
          LayoutBuilder(
            builder: (context, constraints) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  children: [
                    // Arka plan gradyanı
                    Container(
                      height: 12,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFFFB74D), // Zayıf
                            Color(0xFF81C784), // Normal
                            Color(0xFFFFB74D), // Fazla kilolu
                            Color(0xFFE57373), // Obez
                          ],
                          stops: [0.0, 0.35, 0.65, 1.0],
                        ),
                      ),
                    ),
                    // İşaretçi
                    if (bmi != null)
                      Positioned(
                        left: _getBmiPosition() * constraints.maxWidth - 10,
                        top: -4,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: _getBmiColor(), width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          // Etiketler
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "15",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              Text(
                "18.5",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              Text(
                "25",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              Text(
                "30",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
              Text(
                "40",
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _getBmiPosition() {
    if (bmi == null) return 0;
    final normalized = ((bmi! - 15) / 25).clamp(0.0, 1.0);
    return normalized;
  }
}
