import 'package:flutter/material.dart';

class DrinkType {
  final String key;
  final String name;
  final IconData icon;
  final double hydrationFactor;
  final Color color;

  const DrinkType({
    required this.key,
    required this.name,
    required this.icon,
    required this.hydrationFactor,
    required this.color,
  });
}
