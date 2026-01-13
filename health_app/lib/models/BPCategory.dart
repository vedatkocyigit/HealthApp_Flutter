import 'package:flutter/material.dart';

class BPCategory {
  final String label;
  final int systolicMin;
  final int systolicMax;
  final int diastolicMin;
  final int diastolicMax;
  final Color color;
  final List<Color> gradient;
  final IconData icon;
  final String description;

  BPCategory({
    required this.label,
    required this.systolicMin,
    required this.systolicMax,
    required this.diastolicMin,
    required this.diastolicMax,
    required this.color,
    required this.gradient,
    required this.icon,
    required this.description,
  });
}
