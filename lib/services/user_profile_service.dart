import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  // Keys
  static const _kPrivacyAccepted = 'privacy_accepted';
  static const _kPrivacyAcceptedAt = 'privacy_accepted_at';
  static const _kFirstLaunch = 'is_first_launch';
  static const _kProfileSet = 'is_profile_set';
  static const _kName = 'profile_name';
  static const _kAge = 'profile_age';
  static const _kGender = 'profile_gender';
  static const _kHeightCm = 'profile_height_cm';
  static const _kWeightKg = 'profile_weight_kg';
  static const _kActivity = 'profile_activity_level';
  static const _kPurpose = 'profile_keto_purpose';
  static const _kCalories = 'nutrition_calories';
  static const _kProtein = 'nutrition_protein';
  static const _kCarbs = 'nutrition_carbs';
  static const _kFat = 'nutrition_fat';
  static const _kFiber = 'nutrition_fiber';
  static const _kExplanation = 'nutrition_explanation';
  static const _kSourceUrl = 'nutrition_source_url';
  static const _kUnitSystem = 'unit_system';
  static const _kStorageRetentionDays = 'storage_retention_days';

  Future<int> getStorageRetentionDays() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kStorageRetentionDays) ?? 30;
  }

  Future<void> setStorageRetentionDays(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStorageRetentionDays, days);
  }

  Future<bool> hasAcceptedPrivacy() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPrivacyAccepted) ?? false;
  }

  Future<void> markPrivacyAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrivacyAccepted, true);
    await prefs.setString(
        _kPrivacyAcceptedAt, DateTime.now().toIso8601String());
  }

  /// Returns the ISO-8601 timestamp when the user accepted, or null if not yet
  /// accepted (e.g. existing installs that pre-date this field).
  Future<DateTime?> getPrivacyAcceptedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kPrivacyAcceptedAt);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    // Default true — flips to false after onboarding is completed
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

  Future<UserProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_kProfileSet) ?? false)) return null;

    return UserProfile(
      name: prefs.getString(_kName) ?? '',
      age: prefs.getInt(_kAge) ?? 25,
      gender: prefs.getString(_kGender) ?? 'Male',
      heightCm: prefs.getDouble(_kHeightCm) ?? 170,
      weightKg: prefs.getDouble(_kWeightKg) ?? 70,
      activityLevel: prefs.getString(_kActivity) ?? kActivityLevels[0],
      ketoPurpose: prefs.getString(_kPurpose) ?? kKetoPurposes[0],
      targets: NutritionTargets(
        calories: prefs.getDouble(_kCalories) ?? 2000,
        protein: prefs.getDouble(_kProtein) ?? 150,
        carbs: prefs.getDouble(_kCarbs) ?? 50,
        fat: prefs.getDouble(_kFat) ?? 150,
        fiber: prefs.getDouble(_kFiber) ?? 25,
      ),
      aiExplanation: prefs.getString(_kExplanation) ?? '',
      sourceUrl: prefs.getString(_kSourceUrl) ?? '',
      unitSystem: prefs.getString(_kUnitSystem) ?? 'metric',
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kProfileSet, true);
    await prefs.setString(_kName, profile.name);
    await prefs.setInt(_kAge, profile.age);
    await prefs.setString(_kGender, profile.gender);
    await prefs.setDouble(_kHeightCm, profile.heightCm);
    await prefs.setDouble(_kWeightKg, profile.weightKg);
    await prefs.setString(_kActivity, profile.activityLevel);
    await prefs.setString(_kPurpose, profile.ketoPurpose);
    await _saveTargets(profile.targets, prefs);
    await prefs.setString(_kExplanation, profile.aiExplanation);
    await prefs.setString(_kSourceUrl, profile.sourceUrl);
    await prefs.setString(_kUnitSystem, profile.unitSystem);
  }

  Future<NutritionTargets?> loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_kProfileSet) ?? false)) return null;
    return NutritionTargets(
      calories: prefs.getDouble(_kCalories) ?? 2000,
      protein: prefs.getDouble(_kProtein) ?? 150,
      carbs: prefs.getDouble(_kCarbs) ?? 50,
      fat: prefs.getDouble(_kFat) ?? 150,
      fiber: prefs.getDouble(_kFiber) ?? 25,
    );
  }

  Future<void> saveTargets(NutritionTargets targets) async {
    final prefs = await SharedPreferences.getInstance();
    await _saveTargets(targets, prefs);
  }

  Future<void> _saveTargets(
      NutritionTargets t, SharedPreferences prefs) async {
    await prefs.setDouble(_kCalories, t.calories);
    await prefs.setDouble(_kProtein, t.protein);
    await prefs.setDouble(_kCarbs, t.carbs);
    await prefs.setDouble(_kFat, t.fat);
    await prefs.setDouble(_kFiber, t.fiber);
  }
}
