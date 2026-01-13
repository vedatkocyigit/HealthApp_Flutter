import 'package:flutter/material.dart';


class StressLevel {
  final int minLevel;
  final int maxLevel;
  final String label;
  final String emoji;
  final String description;
  final Color color;
  final List<Color> gradient;

  StressLevel({
    required this.minLevel,
    required this.maxLevel,
    required this.label,
    required this.emoji,
    required this.description,
    required this.color,
    required this.gradient,
  });
}
