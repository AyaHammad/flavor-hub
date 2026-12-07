import '../models/meal.dart';
import 'package:flutter/material.dart';

extension MealExtensions on Meal {
  String? get validYoutubeUrl {
    final url = youtubeUrl?.trim();

    if (url == null || url.isEmpty) {
      return null;
    }

    return url;
  }

  String? get validSourceUrl {
    final url = sourceUrl?.trim();

    if (url == null || url.isEmpty) {
      return null;
    }

    return url;
  }
}

extension StringExtensions on String {
  bool get isBlank => trim().isEmpty;

  String get trimmed => trim();

  String capitalizeFirst() {
    final value = trim();

    if (value.isEmpty) return value;

    return '${value[0].toUpperCase()}${value.substring(1)}';
  }
}

extension BuildContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => Theme.of(this).textTheme;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
