import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class AIService {
  static const String _apiKey = "AIzaSyDEyZiDFhmX2EzlkUadRWRj_gKHFqL8jzA";
  static const String _model = "gemini-2.0-flash";

  // =====================================================
  // IMAGE ANALYSIS - SKIN
  // =====================================================
  static Future<Map<String, dynamic>> analyzeSkinImage(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);

    final url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent",
    );

    final prompt = """
Sen bir dermatoloji uzmanısın. Bu cilt görüntüsünü detaylı analiz et.

ANALİZ KRİTERLERİ:
1. Genel Cilt Durumu (1-10 puan)
2. Nem Seviyesi (Kuru/Normal/Yağlı)
3. Gözenek Durumu (Sıkı/Normal/Geniş)
4. Cilt Tonu (Eşit/Düzensiz)
5. Tespit Edilen Sorunlar (varsa)
6. Öneriler

CEVAP FORMATI (JSON):
{
  "score": 7,
  "moisture": "Normal",
  "pores": "Normal", 
  "tone": "Eşit",
  "issues": ["Hafif kuruluk", "Göz altı morluk"],
  "recommendations": ["Günlük nemlendirici kullanın", "Güneş koruyucu sürün"],
  "summary": "Genel olarak sağlıklı bir cilt. Hafif kuruluk belirtileri var."
}

Sadece JSON döndür, başka bir şey yazma.
""";

    try {
      final response = await http.post(
        url,
        headers: {
          "x-goog-api-key": _apiKey,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "contents": [
            {
              "role": "user",
              "parts": [
                {
                  "inline_data": {
                    "mime_type": "image/jpeg",
                    "data": base64Image,
                  },
                },
                {"text": prompt},
              ],
            },
          ],
          "generationConfig": {"temperature": 0.2, "maxOutputTokens": 500},
        }),
      );

      if (response.statusCode != 200) {
        return _getDefaultSkinAnalysis();
      }

      final data = jsonDecode(response.body);
      final text = data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"];

      if (text == null || text.toString().trim().isEmpty) {
        return _getDefaultSkinAnalysis();
      }

      // JSON parse
      try {
        String cleanText = text.toString().trim();
        cleanText = cleanText.replaceAll(RegExp(r'```json|```'), '').trim();
        final result = jsonDecode(cleanText);
        return {
          "score": result["score"] ?? 7,
          "moisture": result["moisture"] ?? "Normal",
          "pores": result["pores"] ?? "Normal",
          "tone": result["tone"] ?? "Eşit",
          "issues": List<String>.from(result["issues"] ?? []),
          "recommendations": List<String>.from(result["recommendations"] ?? []),
          "summary": result["summary"] ?? "Analiz tamamlandı.",
        };
      } catch (_) {
        // JSON parse başarısız, metin olarak dön
        return {
          "score": 7,
          "moisture": "Normal",
          "pores": "Normal",
          "tone": "Eşit",
          "issues": <String>[],
          "recommendations": <String>[],
          "summary": text.toString().trim(),
        };
      }
    } catch (e) {
      return _getDefaultSkinAnalysis();
    }
  }

  static Map<String, dynamic> _getDefaultSkinAnalysis() {
    return {
      "score": 7,
      "moisture": "Normal",
      "pores": "Normal",
      "tone": "Eşit",
      "issues": <String>["Analiz yapılamadı"],
      "recommendations": <String>["Lütfen tekrar deneyin"],
      "summary":
          "AI analizi şu anda kullanılamıyor. Lütfen daha sonra tekrar deneyin.",
    };
  }

  // =====================================================
  // TEXT ANALYSIS
  // =====================================================
  static Future<String> analyzeText(String prompt) async {
    final url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent",
    );

    final payload = {
      "contents": [
        {
          "role": "user",
          "parts": [
            {"text": prompt},
          ],
        },
      ],
      "generationConfig": {"temperature": 0.25, "maxOutputTokens": 350},
    };

    final response = await http.post(
      url,
      headers: {"x-goog-api-key": _apiKey, "Content-Type": "application/json"},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception("AI error: ${response.body}");
    }

    final data = jsonDecode(response.body);
    final text = data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"];

    if (text == null || text.toString().trim().isEmpty) {
      throw Exception("AI boş cevap döndü");
    }

    return text.toString().trim();
  }

  // =====================================================
  // SMART DRINK SUGGESTION
  // =====================================================
  static Future<String> suggestSmartDrink({
    required String mood,
    required bool isPeriod,
    required bool hasPMS,
    required int pmsSeverity,
    required int hydrationLeftMl,
  }) async {
    final url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent",
    );

    // Duruma göre öncelikli içecekleri belirle
    List<String> priorityDrinks = _getPriorityDrinks(
      mood,
      isPeriod,
      hasPMS,
      pmsSeverity,
      hydrationLeftMl,
    );

    final prompt =
        """
Sen bir sağlıklı yaşam uzmanısın. Kullanıcının durumuna göre EN UYGUN içeceği önereceksin.

KULLANICI DURUMU:
- Ruh hali: $mood
- Regl dönemi: ${isPeriod ? "EVET (aktif regl)" : "Hayır"}
- PMS durumu: ${hasPMS ? "EVET (şiddet: $pmsSeverity/5)" : "Hayır"}
- Kalan günlük su ihtiyacı: $hydrationLeftMl ml

İÇECEK SEÇENEKLERİ:
1. Papatya Çayı - Rahatlatıcı, kramp giderici
2. Zencefil Çayı - Mide rahatsızlığı, bulantı için
3. Nane Limon - Ferahlatıcı, sindirim için
4. Ayran - Probiyotik, serinletici
5. Taze Portakal Suyu - C vitamini, enerji
6. Yeşil Smoothie - Vitamin, mineral deposu
7. Hindistan Cevizi Suyu - Doğal elektrolit
8. Maden Suyu - Mineral takviyesi
9. Ihlamur - Sakinleştirici, uyku için
10. Yeşil Çay - Antioksidan, hafif kafein
11. Kefir - Probiyotik, sindirim için
12. Kuşburnu Çayı - C vitamini, bağışıklık
13. Elma Suyu - Doğal enerji
14. Ballı Süt - Rahatlatıcı, uyku için

ÖNCELİK KURALLARI:
${isPeriod ? "- REGL DÖNEMİ: Papatya Çayı, Zencefil Çayı, Hindistan Cevizi Suyu tercih et (kramp ve yorgunluk için)" : ""}
${hasPMS ? "- PMS VARLIĞI: Papatya Çayı, Nane Limon, Ihlamur tercih et (gerginlik ve şişkinlik için)" : ""}
${mood == "Sinirli" || mood == "Endişeli" ? "- STRES/KAYGI: Papatya Çayı, Ihlamur, Nane Limon tercih et" : ""}
${mood == "Üzgün" ? "- ÜZGÜN: Yeşil Smoothie, Portakal Suyu, Ballı Süt tercih et (ruh halini iyileştirmek için)" : ""}
${mood == "Yorgun" ? "- YORGUNLUK: Yeşil Çay, Portakal Suyu, Yeşil Smoothie tercih et (enerji için)" : ""}
${hydrationLeftMl > 1500 ? "- YÜKSEK SU İHTİYACI: Maden Suyu, Hindistan Cevizi Suyu, Ayran tercih et" : ""}

ÖNERİLEN İÇECEKLER (duruma göre): ${priorityDrinks.join(", ")}

CEVAP FORMATI:
Sadece içecek adını yaz, başka hiçbir şey yazma.
Örnek: Papatya Çayı

İçecek önerini yaz:""";

    try {
      final response = await http.post(
        url,
        headers: {
          "x-goog-api-key": _apiKey,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "contents": [
            {
              "role": "user",
              "parts": [
                {"text": prompt},
              ],
            },
          ],
          "generationConfig": {"temperature": 0.3, "maxOutputTokens": 30},
        }),
      );

      if (response.statusCode != 200) {
        return _smartFallbackDrink(
          mood,
          isPeriod,
          hasPMS,
          pmsSeverity,
          hydrationLeftMl,
        );
      }

      final data = jsonDecode(response.body);
      final parts = data["candidates"]?[0]?["content"]?["parts"];

      String rawText = "";
      if (parts is List && parts.isNotEmpty) {
        rawText = parts[0]["text"]?.toString().trim() ?? "";
      }

      if (rawText.isEmpty) {
        return _smartFallbackDrink(
          mood,
          isPeriod,
          hasPMS,
          pmsSeverity,
          hydrationLeftMl,
        );
      }

      // Temizle - sadece içecek adını al
      String drink = _cleanDrinkName(rawText);

      // Geçerli içecek mi kontrol et
      if (_isValidDrink(drink)) {
        return drink;
      }

      return _smartFallbackDrink(
        mood,
        isPeriod,
        hasPMS,
        pmsSeverity,
        hydrationLeftMl,
      );
    } catch (e) {
      return _smartFallbackDrink(
        mood,
        isPeriod,
        hasPMS,
        pmsSeverity,
        hydrationLeftMl,
      );
    }
  }

  static List<String> _getPriorityDrinks(
    String mood,
    bool isPeriod,
    bool hasPMS,
    int pmsSeverity,
    int hydrationLeftMl,
  ) {
    List<String> drinks = [];

    // Regl durumu - en yüksek öncelik
    if (isPeriod) {
      drinks.addAll(["Papatya Çayı", "Zencefil Çayı", "Hindistan Cevizi Suyu"]);
    }

    // PMS durumu
    if (hasPMS) {
      if (pmsSeverity >= 4) {
        drinks.addAll(["Papatya Çayı", "Ihlamur", "Nane Limon"]);
      } else {
        drinks.addAll(["Nane Limon", "Papatya Çayı"]);
      }
    }

    // Ruh haline göre
    switch (mood) {
      case "Sinirli":
      case "Endişeli":
        drinks.addAll(["Papatya Çayı", "Ihlamur", "Nane Limon"]);
        break;
      case "Üzgün":
        drinks.addAll(["Yeşil Smoothie", "Taze Portakal Suyu", "Ballı Süt"]);
        break;
      case "Yorgun":
        drinks.addAll(["Yeşil Çay", "Taze Portakal Suyu", "Yeşil Smoothie"]);
        break;
      case "Mutlu":
        drinks.addAll(["Yeşil Smoothie", "Taze Portakal Suyu", "Ayran"]);
        break;
      case "Huzurlu":
        drinks.addAll(["Yeşil Çay", "Nane Limon", "Kuşburnu Çayı"]);
        break;
      default:
        drinks.addAll(["Ayran", "Nane Limon", "Yeşil Çay"]);
    }

    // Su ihtiyacına göre
    if (hydrationLeftMl > 1500) {
      drinks.insertAll(0, ["Hindistan Cevizi Suyu", "Maden Suyu", "Ayran"]);
    } else if (hydrationLeftMl > 1000) {
      drinks.add("Maden Suyu");
    }

    // Tekrarları kaldır
    return drinks.toSet().toList();
  }

  // İçecek adını temizle
  static String _cleanDrinkName(String raw) {
    // Satır sonlarını ve fazla boşlukları temizle
    String cleaned = raw.replaceAll(RegExp(r'[\n\r]'), ' ').trim();

    // Noktalama işaretlerini kaldır
    cleaned = cleaned.replaceAll(RegExp(r'[.!?,;:]'), '').trim();

    // "İçecek:" gibi prefixleri kaldır
    cleaned = cleaned
        .replaceAll(
          RegExp(r'^(İçecek|Öneri|Tavsiye)\s*:\s*', caseSensitive: false),
          '',
        )
        .trim();

    // İlk satırı al (eğer birden fazla satır varsa)
    if (cleaned.contains(' ')) {
      // Bilinen içecek adlarını kontrol et
      for (String drink in _validDrinks) {
        if (cleaned.toLowerCase().contains(drink.toLowerCase())) {
          return drink;
        }
      }
    }

    return cleaned;
  }

  // Geçerli içecek listesi
  static final List<String> _validDrinks = [
    "Papatya Çayı",
    "Zencefil Çayı",
    "Nane Limon",
    "Ayran",
    "Taze Portakal Suyu",
    "Portakal Suyu",
    "Yeşil Smoothie",
    "Smoothie",
    "Hindistan Cevizi Suyu",
    "Maden Suyu",
    "Ihlamur",
    "Yeşil Çay",
    "Kefir",
    "Kuşburnu Çayı",
    "Elma Suyu",
    "Ballı Süt",
    "Bitki Çayı",
    "Limonata",
    "Süt",
  ];

  // Geçerli içecek mi?
  static bool _isValidDrink(String drink) {
    if (drink.isEmpty || drink.length < 2) return false;
    if (drink.toLowerCase() == "su") return false;

    // Tam eşleşme veya benzer içecek var mı?
    for (String valid in _validDrinks) {
      if (drink.toLowerCase() == valid.toLowerCase()) return true;
      if (valid.toLowerCase().contains(drink.toLowerCase())) return true;
      if (drink.toLowerCase().contains(valid.toLowerCase())) return true;
    }

    // En az 3 karakter ve Türkçe harf içeriyorsa kabul et
    if (drink.length >= 3 && RegExp(r'[a-zA-ZğüşıöçĞÜŞİÖÇ]').hasMatch(drink)) {
      return true;
    }

    return false;
  }

  // Akıllı fallback
  static String _smartFallbackDrink(
    String mood,
    bool isPeriod,
    bool hasPMS,
    int pmsSeverity,
    int hydrationLeftMl,
  ) {
    // Regl - en yüksek öncelik
    if (isPeriod) {
      return "Papatya Çayı";
    }

    // PMS
    if (hasPMS) {
      if (pmsSeverity >= 4) return "Ihlamur";
      if (pmsSeverity >= 3) return "Papatya Çayı";
      return "Nane Limon";
    }

    // Ruh haline göre
    switch (mood) {
      case "Sinirli":
        return "Papatya Çayı";
      case "Endişeli":
        return "Ihlamur";
      case "Üzgün":
        return "Ballı Süt";
      case "Yorgun":
        return "Yeşil Çay";
      case "Mutlu":
        return "Yeşil Smoothie";
      case "Huzurlu":
        return "Nane Limon";
    }

    // Su ihtiyacına göre
    if (hydrationLeftMl > 1500) return "Hindistan Cevizi Suyu";
    if (hydrationLeftMl > 1000) return "Maden Suyu";

    // Varsayılan
    return "Ayran";
  }

  // =====================================================
  // NUTRITION ANALYSIS - DAILY MEAL ANALYSIS
  // =====================================================
  static Future<Map<String, dynamic>> analyzeDailyNutrition({
    required String meals,
    required int totalCalories,
    required int dailyGoal,
    required int protein,
    required int carbs,
    required int fat,
  }) async {
    final url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent",
    );

    final prompt =
        """
Sen bir beslenme uzmanısın. Kullanıcının günlük beslenme verilerini analiz et.

GÜNLÜK VERİLER:
- Yenen yemekler: $meals
- Toplam kalori: $totalCalories kcal (Hedef: $dailyGoal kcal)
- Protein: ${protein}g
- Karbonhidrat: ${carbs}g
- Yağ: ${fat}g

ANALİZ KRİTERLERİ:
1. Kalori dengesi (hedefle karşılaştır)
2. Makro besin dengesi (protein/karb/yağ oranı)
3. Öğün dağılımı
4. Besin çeşitliliği
5. Genel sağlık değerlendirmesi

CEVAP FORMATI (JSON):
{
  "score": 7,
  "rating": "İyi",
  "summary": "Dengeli bir beslenme günü geçirmişsiniz...",
  "positives": ["Protein alımı yeterli", "Öğün saatleri düzenli"],
  "improvements": ["Sebze tüketimi artırılabilir", "Şeker oranı azaltılabilir"],
  "suggestions": ["Ispanak", "Brokoli", "Yoğurt", "Ceviz"]
}

Score değerlendirmesi:
- 8-10: Mükemmel
- 6-7: İyi  
- 4-5: Orta
- 1-3: Dikkat Edilmeli

Sadece JSON döndür, başka bir şey yazma.
""";

    try {
      final response = await http.post(
        url,
        headers: {
          "x-goog-api-key": _apiKey,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": prompt},
              ],
            },
          ],
          "generationConfig": {"temperature": 0.7, "maxOutputTokens": 1000},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text =
            data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"] ?? "";

        // JSON parse
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
        if (jsonMatch != null) {
          final result = jsonDecode(jsonMatch.group(0)!);
          return result;
        }
      }

      // Fallback
      return _getDefaultNutritionAnalysis(
        totalCalories,
        dailyGoal,
        protein,
        carbs,
        fat,
      );
    } catch (e) {
      return _getDefaultNutritionAnalysis(
        totalCalories,
        dailyGoal,
        protein,
        carbs,
        fat,
      );
    }
  }

  static Map<String, dynamic> _getDefaultNutritionAnalysis(
    int calories,
    int goal,
    int protein,
    int carbs,
    int fat,
  ) {
    final percentage = (calories / goal * 100).round();
    int score;
    String rating;

    if (percentage >= 85 && percentage <= 110) {
      score = 8;
      rating = "İyi";
    } else if (percentage >= 70 && percentage <= 130) {
      score = 6;
      rating = "Orta";
    } else {
      score = 4;
      rating = "Dikkat";
    }

    return {
      "score": score,
      "rating": rating,
      "summary": "Günlük kalori hedefinizin %$percentage'ine ulaştınız.",
      "positives": ["Düzenli öğün takibi yapıyorsunuz"],
      "improvements": percentage < 85
          ? ["Kalori alımını artırabilirsiniz"]
          : percentage > 110
          ? ["Kalori alımını azaltabilirsiniz"]
          : ["Dengeyi korumaya devam edin"],
      "suggestions": ["Meyve", "Sebze", "Tam tahıl", "Yoğurt"],
    };
  }
}
