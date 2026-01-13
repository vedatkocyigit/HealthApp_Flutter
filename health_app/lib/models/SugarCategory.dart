import 'package:flutter/material.dart';

class SugarCategory {
  final String label;
  final int minValue;
  final int maxValue;
  final Color color;
  final List<Color> gradient;
  final IconData icon;
  final String description;
  final String emoji;

  SugarCategory({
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
