import 'dart:convert';

class Nutrition {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  const Nutrition({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  factory Nutrition.fromJson(Map<String, dynamic> json) {
    double _parse(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return Nutrition(
      calories: _parse(json['calories']),
      protein: _parse(json['protein']),
      carbs: _parse(json['carbs']),
      fat: _parse(json['fat']),
      fiber: _parse(json['fiber']),
    );
  }

  Map<String, dynamic> toMap() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
      };

  factory Nutrition.fromMap(Map<String, dynamic> map) {
    double _parse(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    return Nutrition(
      calories: _parse(map['calories']),
      protein: _parse(map['protein']),
      carbs: _parse(map['carbs']),
      fat: _parse(map['fat']),
      fiber: _parse(map['fiber']),
    );
  }

  String toJsonString() => jsonEncode(toMap());

  Nutrition operator +(Nutrition other) => Nutrition(
        calories: calories + other.calories,
        protein: protein + other.protein,
        carbs: carbs + other.carbs,
        fat: fat + other.fat,
        fiber: fiber + other.fiber,
      );
}

class Meal {
  final int? id;
  final String? imagePath; // null = no photo attached
  final DateTime mealTime;
  final String description;
  final Nutrition? nutrition;

  const Meal({
    this.id,
    this.imagePath,
    required this.mealTime,
    required this.description,
    this.nutrition,
  });

  Meal copyWith({
    int? id,
    String? imagePath,
    DateTime? mealTime,
    String? description,
    Nutrition? nutrition,
  }) {
    return Meal(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      mealTime: mealTime ?? this.mealTime,
      description: description ?? this.description,
      nutrition: nutrition ?? this.nutrition,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'image_path': imagePath,
      'meal_time': mealTime.toIso8601String(),
      'description': description,
      'calories': nutrition?.calories,
      'protein': nutrition?.protein,
      'carbs': nutrition?.carbs,
      'fat': nutrition?.fat,
      'fiber': nutrition?.fiber,
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory Meal.fromMap(Map<String, dynamic> map) {
    Nutrition? nutrition;
    if (map['calories'] != null) {
      nutrition = Nutrition.fromMap(map);
    }
    return Meal(
      id: map['id'] as int?,
      imagePath: map['image_path'] as String?,
      mealTime: DateTime.parse(map['meal_time'] as String),
      description: map['description'] as String,
      nutrition: nutrition,
    );
  }
}
