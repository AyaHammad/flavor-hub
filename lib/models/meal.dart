import 'package:flavor_hub/extensions.dart';

import 'ingredient.dart';

class Meal {
  final String id;
  final String name;
  final String thumb;
  final String category;
  final String area;
  final String instructions;
  final List<Ingredient> ingredients;
  final List<String> tags;
  final String? youtubeUrl;
  final String? sourceUrl;

  const Meal({
    required this.id,
    required this.name,
    required this.thumb,
    required this.category,
    required this.area,
    required this.instructions,
    required this.ingredients,
    required this.tags,
    this.youtubeUrl,
    this.sourceUrl,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <Ingredient>[];

    for (var i = 1; i <= 20; i++) {
      final name = json['strIngredient$i'] as String?;
      final measure = json['strMeasure$i'] as String?;

      if (name == null || name.isBlank) {
        continue;
      }

      ingredients.add(
        Ingredient(name: name.trimmed, measure: measure?.trimmed ?? ''),
      );
    }

    final rawTags = json['strTags'] as String?;

    final tags = rawTags == null || rawTags.isBlank
        ? <String>[]
        : rawTags
              .split(',')
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toList();

    return Meal(
      id: json['idMeal']?.toString() ?? '',
      name: json['strMeal']?.toString() ?? '',
      thumb: json['strMealThumb']?.toString() ?? '',
      category: json['strCategory']?.toString() ?? '',
      area: json['strArea']?.toString() ?? '',
      instructions: (json['strInstructions'] as String? ?? '')
          .replaceAll('\r\n', '\n')
          .trim(),
      ingredients: List.unmodifiable(ingredients),
      tags: List.unmodifiable(tags),
      youtubeUrl: json['strYoutube'] as String?,
      sourceUrl: json['strSource'] as String?,
    );
  }
}
