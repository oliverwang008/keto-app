class NutritionTargets {
  final double calories;
  final double protein; // grams
  final double carbs;   // grams (net)
  final double fat;     // grams
  final double fiber;   // grams

  const NutritionTargets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  static const defaultTargets = NutritionTargets(
    calories: 2000,
    protein: 150,
    carbs: 50,
    fat: 150,
    fiber: 25,
  );

  factory NutritionTargets.fromJson(Map<String, dynamic> json) {
    return NutritionTargets(
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein_g'] as num).toDouble(),
      carbs: (json['carbs_g'] as num).toDouble(),
      fat: (json['fat_g'] as num).toDouble(),
      fiber: (json['fiber_g'] as num).toDouble(),
    );
  }

  NutritionTargets copyWith({
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
  }) {
    return NutritionTargets(
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
    );
  }
}

class UserProfile {
  final String name;
  final int age;
  final String gender;        // 'Male' | 'Female' | 'Other'
  final double heightCm;
  final double weightKg;
  final String activityLevel; // see kActivityLevels
  final String ketoPurpose;   // see kKetoPurposes
  final NutritionTargets targets;
  final String aiExplanation; // AI rationale for the targets

  const UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.ketoPurpose,
    required this.targets,
    this.aiExplanation = '',
  });

  UserProfile copyWith({
    String? name,
    int? age,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? activityLevel,
    String? ketoPurpose,
    NutritionTargets? targets,
    String? aiExplanation,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      ketoPurpose: ketoPurpose ?? this.ketoPurpose,
      targets: targets ?? this.targets,
      aiExplanation: aiExplanation ?? this.aiExplanation,
    );
  }
}

const kActivityLevels = [
  'Sedentary (little or no exercise)',
  'Lightly Active (1–3 days/week)',
  'Moderately Active (3–5 days/week)',
  'Very Active (6–7 days/week)',
  'Extremely Active (hard exercise + physical job)',
];

const kKetoPurposes = [
  'Weight Loss',
  'Weight Maintenance',
  'Muscle Building',
  'Mental Clarity & Focus',
  'Athletic Performance',
  'Blood Sugar Management',
  'Therapeutic (medical)',
];
