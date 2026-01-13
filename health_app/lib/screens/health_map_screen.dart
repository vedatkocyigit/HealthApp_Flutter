import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:health_app/models/PlaceData.dart';
import 'package:health_app/models/PlaceFilter.dart';


class HealthMapScreen extends StatefulWidget {
  const HealthMapScreen({super.key});

  @override
  State<HealthMapScreen> createState() => _HealthMapScreenState();
}

class _HealthMapScreenState extends State<HealthMapScreen> {
  GoogleMapController? mapController;
  LatLng? currentLocation;
  final Set<Marker> markers = {};

  bool isLoading = true;
  String? errorMessage;
  String selectedFilter = "all";

  // Yüklenen yer sayıları
  int hospitalCount = 0;
  int pharmacyCount = 0;
  int doctorCount = 0;

  final String googleApiKey = "AIzaSyDEyZiDFhmX2EzlkUadRWRj_gKHFqL8jzA";

  final List<PlaceFilter> filters = [
    PlaceFilter(
      key: "all",
      label: "Tümü",
      icon: Icons.map_rounded,
      color: const Color(0xFF1E88E5),
    ),
    PlaceFilter(
      key: "hospital",
      label: "Hastane",
      icon: Icons.local_hospital_rounded,
      color: const Color(0xFF7C4DFF),
    ),
    PlaceFilter(
      key: "pharmacy",
      label: "Eczane",
      icon: Icons.local_pharmacy_rounded,
      color: const Color(0xFF43A047),
    ),
    PlaceFilter(
      key: "doctor",
      label: "Doktor",
      icon: Icons.medical_services_rounded,
      color: const Color(0xFFE91E63),
    ),
  ];

  // Tüm yerler (filtreleme için)
  final List<PlaceData> allPlaces = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  // ================= INIT =================
  Future<void> _init() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final ok = await _getLocation();
    if (!ok) {
      setState(() {
        isLoading = false;
        errorMessage = "Konum alınamadı. Lütfen konum izni verin.";
      });
      return;
    }

    await Future.wait([
      _loadPlaces("hospital"),
      _loadPlaces("pharmacy"),
      _loadPlaces("doctor"),
    ]);

    _applyFilter(selectedFilter);

    setState(() => isLoading = false);
  }

  // ================= LOCATION =================
  Future<bool> _getLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint("❌ Konum izni yok");
        return false;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      currentLocation = LatLng(pos.latitude, pos.longitude);

      // Kullanıcı konumu
      allPlaces.add(
        PlaceData(
          id: "me",
          name: "Benim Konumum",
          address: "Şu anki konumunuz",
          position: currentLocation!,
          type: "me",
          hue: BitmapDescriptor.hueAzure,
        ),
      );

      return true;
    } catch (e) {
      debugPrint("Konum hatası: $e");
      return false;
    }
  }

  // ================= GOOGLE PLACES =================
  Future<void> _loadPlaces(String type) async {
    if (currentLocation == null) return;

    try {
      final url =
          "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
          "?location=${currentLocation!.latitude},${currentLocation!.longitude}"
          "&radius=4000"
          "&type=$type"
          "&key=$googleApiKey";

      final response = await http.get(Uri.parse(url));
      final data = json.decode(response.body);

      if (data["results"] == null || data["results"].isEmpty) {
        debugPrint("❌ $type için sonuç yok");
        return;
      }

      double hue;
      switch (type) {
        case "hospital":
          hue = BitmapDescriptor.hueViolet;
          break;
        case "doctor":
          hue = BitmapDescriptor.hueRose;
          break;
        default:
          hue = BitmapDescriptor.hueGreen;
      }

      for (var place in data["results"]) {
        final lat = place["geometry"]["location"]["lat"];
        final lng = place["geometry"]["location"]["lng"];

        allPlaces.add(
          PlaceData(
            id: place["place_id"],
            name: place["name"],
            address: place["vicinity"] ?? "",
            position: LatLng(lat, lng),
            type: type,
            hue: hue,
            rating: place["rating"]?.toDouble(),
            isOpen: place["opening_hours"]?["open_now"],
          ),
        );
      }

      // Sayıları güncelle
      switch (type) {
        case "hospital":
          hospitalCount = data["results"].length;
          break;
        case "pharmacy":
          pharmacyCount = data["results"].length;
          break;
        case "doctor":
          doctorCount = data["results"].length;
          break;
      }
    } catch (e) {
      debugPrint("Places API hatası ($type): $e");
    }
  }

  // ================= FİLTRELEME =================
  void _applyFilter(String filter) {
    markers.clear();

    for (var place in allPlaces) {
      if (filter == "all" || place.type == filter || place.type == "me") {
        markers.add(
          Marker(
            markerId: MarkerId(place.id),
            position: place.position,
            infoWindow: InfoWindow(title: place.name, snippet: place.address),
            icon: BitmapDescriptor.defaultMarkerWithHue(place.hue),
            onTap: () => _showPlaceDetails(place),
          ),
        );
      }
    }

    setState(() => selectedFilter = filter);
  }

  // ================= YER DETAYI =================
  void _showPlaceDetails(PlaceData place) {
    if (place.type == "me") return;

    final filterData = filters.firstWhere(
      (f) => f.key == place.type,
      orElse: () => filters[0],
    );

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Başlık
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: filterData.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    filterData.icon,
                    color: filterData.color,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: filterData.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          filterData.label,
                          style: TextStyle(
                            color: filterData.color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Adres
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    color: Colors.grey.shade600,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      place.address.isNotEmpty
                          ? place.address
                          : "Adres bilgisi yok",
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Rating ve Open
            Row(
              children: [
                if (place.rating != null)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF9800).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFF9800),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            place.rating!.toStringAsFixed(1),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFF9800),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (place.rating != null && place.isOpen != null)
                  const SizedBox(width: 12),
                if (place.isOpen != null)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:
                            (place.isOpen!
                                    ? const Color(0xFF43A047)
                                    : const Color(0xFFE53935))
                                .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            place.isOpen!
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: place.isOpen!
                                ? const Color(0xFF43A047)
                                : const Color(0xFFE53935),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            place.isOpen! ? "Açık" : "Kapalı",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: place.isOpen!
                                  ? const Color(0xFF43A047)
                                  : const Color(0xFFE53935),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            // Yol tarifi butonu
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                _openDirections(place);
              },
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      filterData.color,
                      filterData.color.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: filterData.color.withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.directions_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Text(
                        "Yol Tarifi Al",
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
      ),
    );
  }

  void _openDirections(PlaceData place) {
    // Google Maps yol tarifi açılabilir
    // url_launcher ile açılabilir
    _showSnackBar("Yol tarifi: ${place.name}");
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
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
                          "Yakınımdaki Yerler",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Sağlık Haritası",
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
                  GestureDetector(
                    onTap: _init,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E88E5).withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ================= FİLTRELER =================
            Container(
              height: 50,
              margin: const EdgeInsets.symmetric(vertical: 12),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filters.length,
                itemBuilder: (context, index) {
                  final filter = filters[index];
                  final isSelected = selectedFilter == filter.key;
                  int count = 0;
                  switch (filter.key) {
                    case "hospital":
                      count = hospitalCount;
                      break;
                    case "pharmacy":
                      count = pharmacyCount;
                      break;
                    case "doctor":
                      count = doctorCount;
                      break;
                    case "all":
                      count = hospitalCount + pharmacyCount + doctorCount;
                      break;
                  }

                  return GestureDetector(
                    onTap: () => _applyFilter(filter.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isSelected ? filter.color : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? filter.color.withOpacity(0.3)
                                : Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            filter.icon,
                            color: isSelected ? Colors.white : filter.color,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            filter.label,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          if (count > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withOpacity(0.2)
                                    : filter.color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "$count",
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : filter.color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // ================= İSTATİSTİKLER =================
            if (!isLoading && errorMessage == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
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
                      _buildStatItem(
                        Icons.local_hospital_rounded,
                        "$hospitalCount",
                        "Hastane",
                        const Color(0xFF7C4DFF),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.shade200,
                      ),
                      _buildStatItem(
                        Icons.local_pharmacy_rounded,
                        "$pharmacyCount",
                        "Eczane",
                        const Color(0xFF43A047),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.shade200,
                      ),
                      _buildStatItem(
                        Icons.medical_services_rounded,
                        "$doctorCount",
                        "Doktor",
                        const Color(0xFFE91E63),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ================= HARİTA =================
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: _buildMapContent(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildMapContent() {
    if (isLoading) {
      return Container(
        color: Colors.white,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Color(0xFF1E88E5),
                strokeWidth: 3,
              ),
              SizedBox(height: 20),
              Text(
                "Harita yükleniyor...",
                style: TextStyle(
                  color: Color(0xFF2D2D2D),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Yakındaki sağlık noktaları aranıyor",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return Container(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_off_rounded,
                    color: Color(0xFFE53935),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Konum Alınamadı",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _init,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      "Tekrar Dene",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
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

    return GoogleMap(
      initialCameraPosition: CameraPosition(target: currentLocation!, zoom: 14),
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      markers: markers,
      onMapCreated: (controller) {
        mapController = controller;
        controller.animateCamera(
          CameraUpdate.newLatLngZoom(currentLocation!, 14),
        );
      },
    );
  }
}