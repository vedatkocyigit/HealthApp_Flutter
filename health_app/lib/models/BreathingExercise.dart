import 'package:flutter/material.dart';


class BreathingExercise {
  final String name;
  final String description;
  final int inhale;
  final int hold1;
  final int exhale;
  final int hold2;
  final Color color;
  final List<Color> gradient;
  final IconData icon;
  final List<String> benefits;

  BreathingExercise({
    required this.name,
    required this.description,
    required this.inhale,
    required this.hold1,
    required this.exhale,
    required this.hold2,
    required this.color,
    required this.gradient,
    required this.icon,
    required this.benefits,
  });
}
