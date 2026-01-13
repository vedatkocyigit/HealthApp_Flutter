import 'package:flutter/material.dart';


class MoodOption {
  final String emoji;
  final String label;
  final Color color;
  final List<Color> gradient;
  final String description;

  MoodOption({
    required this.emoji,
    required this.label,
    required this.color,
    required this.gradient,
    required this.description,
  });
}
