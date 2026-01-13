import 'package:flutter/material.dart';

class TempCategory {
  final String label;
  final double minValue;
  final double maxValue;
  final Color color;
  final List<Color> gradient;
  final IconData icon;
  final String description;
  final String emoji;

  TempCategory({
    required this.label,
    required this.minValue,
    required this.maxValue,
    required this.color,
    required this.gradient,
    required this.icon,
    required this.description,
    required this.emoji,
  });
}
