import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  // ── Storage keys ────────────────────────────────────────────────────────────
  static const _kPrivacyAccepted    = 'privacy_accepted';
  static const _kPrivacyAcceptedAt  = 'privacy_accepted_at';
  static const _kFirstLaunch        = 'is_first_launch';
  static const _kProfileSet         = 'is_profile_set';
  // Core identity
  static const _kName               = 'profile_name';
  // Exact values (new format)
  static const _kAge                = 'profile_age_exact';      // int
  static const _kHeightCm           = 'profile_height_cm';      // double
  static const _kWeightKg           = 'profile_weight_kg';      // double
  // Legacy range keys (read-only for backward compat)
  static const _kAgeRange           = 'profile_age_range';
  static const _kHeightRange        = 'profile_height_range';
  static const _kWeightRange        = 'profile_weight_range';
  // Activity & diet
  static const _kActivity           = 'profile_activity_level';
  static const _kDietChoice         = 'profile_diet_choice';
  static const _kDietGoal           = 'profile_diet_goal';
  static const _kLifestyleHabits    = 'profile_lifestyle_habits';
  // Multi-select (stored as comma-separated strings)
  static const _kHealthGoals        = 'profile_health_goals';
  static const _kHealthConditions   = 'profile_health_conditions';
  static const _kFoodRestrictions   = 'profile_food_restrictions';
  static const _kMealFrequency      = 'profile_meal_frequency';
  // Nutrition targets
  static const _kCalories           = 'nutrition_calories';
  static const _kProtein            = 'nutrition_protein';
  static const _kCarbs              = 'nutrition_carbs';
  static const _kFat                = 'nutrition_fat';
  static const _kFiber              = 'nutrition_fiber';
  static const _kExplanation        = 'nutrition_explanation';
  static const _kSourceUrls         = 'nutrition_source_urls';   // comma-separated list
  // Legacy single-URL key (backward compat)
  static const _kSourceUrl          = 'nutrition_source_url';
  // Preferences
  static const _kUnitSystem         = 'unit_system';
  static const _kStorageRetentionDays = 'storage_retention_days';

  // ── Source URL helpers ───────────────────────────────────────────────────────

  /// Loads the list of citation URLs, migrating from the old single-URL key.
  static List<String> _loadSourceUrls(SharedPreferences prefs) {
    final raw = prefs.getString(_kSourceUrls);
    if (raw != null && raw.isNotEmpty) {
      return raw.split(',').where((u) => u.isNotEmpty).toList();
    }
    // Backward compat: migrate single legacy URL if present
    final legacy = prefs.getString(_kSourceUrl) ?? '';
    return legacy.isNotEmpty ? [legacy] : [];
  }

  // ── Backward-compat midpoint helpers ────────────────────────────────────────

  static int _midpointAge(String range) {
    const m = <String, int>{
      'under_18': 16, '18_24': 21, '25_34': 30, '35_44': 40,
      '45_54': 50, '55_64': 60, '65_plus': 70,
    };
    return m[range] ?? 30;
  }

  static double _midpointHeight(String range) {
    const m = <String, double>{
      'under_152': 148.0, '152_160': 156.0, '163_168': 165.0,
      '170_175': 172.0,   '178_183': 180.0, 'over_183': 188.0,
    };
    return m[range] ?? 170.0;
  }

  static double _midpointWeight(String range) {
    const m = <String, double>{
      'under_50kg': 48.0, '50_59kg': 54.0,  '60_68kg': 64.0,
      '69_77kg':   73.0,  '78_86kg': 82.0,  '87_95kg': 91.0,
      '96_104kg': 100.0,  'over_105kg': 112.0,
    };
    return m[range] ?? 70.0;
  }

  // ── Storage retention ────────────────────────────────────────────────────────

  Future<int> getStorageRetentionDays() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kStorageRetentionDays) ?? 30;
  }

  Future<void> setStorageRetentionDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStorageRetentionDays, days);
  }

  // ── Privacy ──────────────────────────────────────────────────────────────────

  Future<bool> hasAcceptedPrivacy() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPrivacyAccepted) ?? false;
  }

  Future<void> markPrivacyAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrivacyAccepted, true);
    await prefs.setString(_kPrivacyAcceptedAt, DateTime.now().toIso8601String());
  }

  Future<DateTime?> getPrivacyAcceptedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPrivacyAcceptedAt);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  // ── Onboarding state ─────────────────────────────────────────────────────────

  Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kFirstLaunch) ?? true;
  }

  Future<bool> isProfileSet() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kProfileSet) ?? false;
  }

  Future<void> markOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFirstLaunch, false);
  }

  // ── Profile ──────────────────────────────────────────────────────────────────

  Future<UserProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_kProfileSet) ?? false)) return null;

    List<String> loadList(String key) {
      final raw = prefs.getString(key) ?? '';
      return raw.isEmpty ? [] : raw.split(',');
    }

    // Age: try exact value first, fall back to range midpoint for older installs
    final age = prefs.getInt(_kAge)
        ?? _midpointAge(prefs.getString(_kAgeRange) ?? '25_34');

    // Height: try exact value first, fall back to range midpoint
    final heightCm = prefs.getDouble(_kHeightCm)
        ?? _midpointHeight(prefs.getString(_kHeightRange) ?? '163_168');

    // Weight: try exact value first, fall back to range midpoint
    final weightKg = prefs.getDouble(_kWeightKg)
        ?? _midpointWeight(prefs.getString(_kWeightRange) ?? '69_77kg');

    return UserProfile(
      name:             prefs.getString(_kName)          ?? '',
      age:              age,
      heightCm:         heightCm,
      weightKg:         weightKg,
      activityLevel:    prefs.getString(_kActivity)      ?? 'moderately_active',
      dietChoice:       prefs.getString(_kDietChoice)    ?? 'keto',
      dietGoal:         prefs.getString(_kDietGoal)      ?? '',
      lifestyleHabits:  prefs.getString(_kLifestyleHabits) ?? '',
      healthGoals:      loadList(_kHealthGoals),
      healthConditions: loadList(_kHealthConditions),
      foodRestrictions: loadList(_kFoodRestrictions),
      mealFrequency:    prefs.getString(_kMealFrequency) ?? 'three_meals',
      targets: NutritionTargets(
        calories: prefs.getDouble(_kCalories) ?? 2000,
        protein:  prefs.getDouble(_kProtein)  ?? 150,
        carbs:    prefs.getDouble(_kCarbs)    ?? 50,
        fat:      prefs.getDouble(_kFat)      ?? 150,
        fiber:    prefs.getDouble(_kFiber)    ?? 25,
      ),
      aiExplanation: prefs.getString(_kExplanation) ?? '',
      unitSystem:    prefs.getString(_kUnitSystem)  ?? 'metric',
      sourceUrls:    _loadSourceUrls(prefs),
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kProfileSet, true);
    await prefs.setString(_kName,            profile.name);
    await prefs.setInt(_kAge,                profile.age);
    await prefs.setDouble(_kHeightCm,        profile.heightCm);
    await prefs.setDouble(_kWeightKg,        profile.weightKg);
    await prefs.setString(_kActivity,        profile.activityLevel);
    await prefs.setString(_kDietChoice,      profile.dietChoice);
    await prefs.setString(_kDietGoal,        profile.dietGoal);
    await prefs.setString(_kLifestyleHabits, profile.lifestyleHabits);
    await prefs.setString(_kHealthGoals,      profile.healthGoals.join(','));
    await prefs.setString(_kHealthConditions, profile.healthConditions.join(','));
    await prefs.setString(_kFoodRestrictions, profile.foodRestrictions.join(','));
    await prefs.setString(_kMealFrequency,   profile.mealFrequency);
    await _saveTargets(profile.targets, prefs);
    await prefs.setString(_kExplanation,     profile.aiExplanation);
    await prefs.setString(_kUnitSystem,      profile.unitSystem);
    await prefs.setString(_kSourceUrls,      profile.sourceUrls.join(','));
  }

  Future<NutritionTargets?> loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_kProfileSet) ?? false)) return null;
    return NutritionTargets(
      calories: prefs.getDouble(_kCalories) ?? 2000,
      protein:  prefs.getDouble(_kProtein)  ?? 150,
      carbs:    prefs.getDouble(_kCarbs)    ?? 50,
      fat:      prefs.getDouble(_kFat)      ?? 150,
      fiber:    prefs.getDouble(_kFiber)    ?? 25,
    );
  }

  Future<void> saveTargets(NutritionTargets targets) async {
    final prefs = await SharedPreferences.getInstance();
    await _saveTargets(targets, prefs);
  }

  Future<void> _saveTargets(NutritionTargets t, SharedPreferences prefs) async {
    await prefs.setDouble(_kCalories, t.calories);
    await prefs.setDouble(_kProtein,  t.protein);
    await prefs.setDouble(_kCarbs,    t.carbs);
    await prefs.setDouble(_kFat,      t.fat);
    await prefs.setDouble(_kFiber,    t.fiber);
  }

  /// Persists citation URLs immediately (e.g. right after an API response),
  /// without requiring a full profile save.
  Future<void> saveSourceUrls(List<String> urls) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSourceUrls, urls.join(','));
  }

  Future<List<String>> loadSourceUrls() async {
    final prefs = await SharedPreferences.getInstance();
    return _loadSourceUrls(prefs);
  }
}
