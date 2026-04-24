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

  /// Parse the nutrition cloud function response (new format).
  factory NutritionTargets.fromApiResponse(Map<String, dynamic> json) {
    final macros = json['macros'] as Map<String, dynamic>?;
    double grams(String key) {
      final m = macros?[key] as Map<String, dynamic>?;
      return (m?['grams'] as num? ?? 0).toDouble();
    }
    return NutritionTargets(
      calories: (json['dailyCalories'] as num? ?? 2000).toDouble(),
      protein: grams('protein'),
      carbs:   grams('carbohydrates'),
      fat:     grams('fat'),
      fiber:   (json['fiberGrams'] as num? ?? 25).toDouble(),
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
      protein:  protein  ?? this.protein,
      carbs:    carbs    ?? this.carbs,
      fat:      fat      ?? this.fat,
      fiber:    fiber    ?? this.fiber,
    );
  }
}

class UserProfile {
  final String name;
  final int age;                 // exact age in years
  final double heightCm;         // exact height in centimetres
  final double weightKg;         // exact weight in kilograms
  final String activityLevel;    // e.g. 'moderately_active'
  final String dietChoice;       // e.g. 'keto'
  final String dietGoal;         // diet-specific goal value
  final String lifestyleHabits;  // only used when dietChoice == 'not_sure'
  final List<String> healthGoals;
  final List<String> healthConditions;
  final List<String> foodRestrictions;
  final String mealFrequency;
  final NutritionTargets targets;
  final String aiExplanation;
  final String unitSystem;         // 'metric' | 'imperial'
  final List<String> sourceUrls;   // citation URLs for nutrition calculation method

  const UserProfile({
    required this.name,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.dietChoice,
    required this.dietGoal,
    this.lifestyleHabits = '',
    this.healthGoals = const [],
    this.healthConditions = const [],
    this.foodRestrictions = const [],
    this.mealFrequency = 'three_meals',
    required this.targets,
    this.aiExplanation = '',
    this.unitSystem = 'metric',
    this.sourceUrls = const [],
  });

  // ── Computed display helpers ────────────────────────────────────────────────

  String get activityLabel => const <String, String>{
    'sedentary':         'Sedentary (little or no exercise)',
    'lightly_active':    'Lightly Active (1–3 days/week)',
    'moderately_active': 'Moderately Active (3–5 days/week)',
    'very_active':       'Very Active (6–7 days/week)',
    'extremely_active':  'Extremely Active (hard exercise + physical job)',
  }[activityLevel] ?? activityLevel;

  String get dietChoiceLabel => const <String, String>{
    'intermittent_fasting': 'Intermittent Fasting',
    'high_protein':         'High Protein Diet',
    'keto':                 'Ketogenic (Keto)',
    'mediterranean':        'Mediterranean Diet',
    'anti_inflammatory':    'Anti-Inflammatory Diet',
    'carnivore':            'Carnivore / Animal-Based',
    'plant_based':          'Plant-Based / Vegan',
    'not_sure':             'Personalised Plan',
  }[dietChoice] ?? dietChoice;

  UserProfile copyWith({
    String? name,
    int? age,
    double? heightCm,
    double? weightKg,
    String? activityLevel,
    String? dietChoice,
    String? dietGoal,
    String? lifestyleHabits,
    List<String>? healthGoals,
    List<String>? healthConditions,
    List<String>? foodRestrictions,
    String? mealFrequency,
    NutritionTargets? targets,
    String? aiExplanation,
    String? unitSystem,
    List<String>? sourceUrls,
  }) {
    return UserProfile(
      name:             name             ?? this.name,
      age:              age              ?? this.age,
      heightCm:         heightCm         ?? this.heightCm,
      weightKg:         weightKg         ?? this.weightKg,
      activityLevel:    activityLevel    ?? this.activityLevel,
      dietChoice:       dietChoice       ?? this.dietChoice,
      dietGoal:         dietGoal         ?? this.dietGoal,
      lifestyleHabits:  lifestyleHabits  ?? this.lifestyleHabits,
      healthGoals:      healthGoals      ?? this.healthGoals,
      healthConditions: healthConditions ?? this.healthConditions,
      foodRestrictions: foodRestrictions ?? this.foodRestrictions,
      mealFrequency:    mealFrequency    ?? this.mealFrequency,
      targets:          targets          ?? this.targets,
      aiExplanation:    aiExplanation    ?? this.aiExplanation,
      unitSystem:       unitSystem       ?? this.unitSystem,
      sourceUrls:       sourceUrls       ?? this.sourceUrls,
    );
  }
}
