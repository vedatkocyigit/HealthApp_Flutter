import 'package:google_maps_flutter/google_maps_flutter.dart';


class PlaceData {
  final String id;
  final String name;
  final String address;
  final LatLng position;
  final String type;
  final double hue;
  final double? rating;
  final bool? isOpen;

  PlaceData({
    required this.id,
    required this.name,
    required this.address,
    required this.position,
    required this.type,
    required this.hue,
    this.rating,
    this.isOpen,
  });
}
