import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';
import '../services/api_service.dart';
import '../services/image_service.dart';
import '../services/user_profile_service.dart';

class MealProvider extends ChangeNotifier {
  final _db = DatabaseService();
  final _api = ApiService();
  final _imageService = ImageService();
  final _profileService = UserProfileService();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  List<Meal> _meals = [];
  bool _isLoading = false;
  DateTime _selectedDate = DateTime.now();
  NutritionTargets _dailyTargets = NutritionTargets.defaultTargets;
  String _userName = '';

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  List<Meal> get meals => List.unmodifiable(_meals);
  bool get isLoading => _isLoading;
  DateTime get selectedDate => _selectedDate;
  NutritionTargets get dailyTargets => _dailyTargets;
  String get userName => _userName;

  MealProvider() {
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final profile = await _profileService.loadProfile();
    if (profile != null) {
      _dailyTargets = profile.targets;
      _userName = profile.name;
      notifyListeners();
    }
  }

  /// Delete image files and clear image paths for meals older than [days] days.
  Future<void> runStorageCleanup(int days) async {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final paths = await _db.getImagePathsOlderThan(cutoff);
    for (final path in paths) {
      await _imageService.deleteImage(path);
    }
    await _db.clearImagePathsOlderThan(cutoff);
    // Reload current view in case affected meals are on screen
    await loadMealsForDate(_selectedDate);
  }

  Future<void> refreshTargets() async {
    final profile = await _profileService.loadProfile();
    if (profile != null) {
      _dailyTargets = profile.targets;
      _userName = profile.name;
      notifyListeners();
    }
  }

  Nutrition get dailyTotals {
    var total = const Nutrition(
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      fiber: 0,
    );
    for (final meal in _meals) {
      if (meal.nutrition != null) {
        total = total + meal.nutrition!;
      }
    }
    return total;
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> setSelectedDate(DateTime date) async {
    _selectedDate = date;
    await loadMealsForDate(date);
  }

  Future<void> loadMealsForDate(DateTime date) async {
    _isLoading = true;
    notifyListeners();

    try {
      final rows = await _db.getMealsForDate(date);
      // Discard stale results if the selected date moved on while we were loading
      if (_isSameDay(date, _selectedDate)) {
        _meals = await _resolvePaths(rows);
      }
    } catch (e) {
      debugPrint('Error loading meals: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Resolve stored (possibly relative) image paths to absolute paths.
  Future<List<Meal>> _resolvePaths(List<Meal> meals) async {
    return Future.wait(meals.map((m) async {
      if (m.imagePath == null) return m;
      final abs = await _imageService.absolutePath(m.imagePath!);
      return m.copyWith(imagePath: abs);
    }));
  }

  /// Persist [meal] (without nutrition) then trigger a background nutrition
  /// fetch.  Returns the saved [Meal] with its db-assigned id.
  Future<Meal> addMeal(Meal meal) async {
    final id = await _db.insertMeal(meal);
    // Resolve to absolute path for in-memory use (DB keeps relative)
    final absPath = meal.imagePath != null
        ? await _imageService.absolutePath(meal.imagePath!)
        : null;
    final savedMeal = meal.copyWith(id: id, imagePath: absPath);

    if (_isSameDay(savedMeal.mealTime, _selectedDate)) {
      _meals = [..._meals, savedMeal]
        ..sort((a, b) => a.mealTime.compareTo(b.mealTime));
      notifyListeners();
    }

    // Fire and forget – nutrition fetch failure is silent
    unawaited(fetchNutrition(savedMeal));

    return savedMeal;
  }

  /// Fetch nutrition from OpenAI for [meal] and update the db + in-memory list.
  /// Throws on error so the caller can surface a snackbar.
  Future<void> fetchNutrition(Meal meal) async {
    if (meal.id == null) return;

    final nutrition = await _api.getNutrition(meal.description);
    await _db.updateMealNutrition(meal.id!, nutrition);

    _meals = _meals.map((m) {
      if (m.id == meal.id) return m.copyWith(nutrition: nutrition);
      return m;
    }).toList();
    notifyListeners();
  }

  /// Update time and description of an existing meal.
  Future<void> updateMeal(
      Meal meal, DateTime newTime, String newDescription) async {
    if (meal.id == null) return;
    await _db.updateMealDetails(meal.id!, newTime, newDescription);
    _meals = _meals.map((m) {
      if (m.id == meal.id) {
        return m.copyWith(mealTime: newTime, description: newDescription);
      }
      return m;
    }).toList()
      ..sort((a, b) => a.mealTime.compareTo(b.mealTime));
    notifyListeners();
  }

  /// Delete a meal, its image file, and its db row.
  Future<void> deleteMeal(Meal meal) async {
    if (meal.id == null) return;

    await _db.deleteMeal(meal.id!);
    if (meal.imagePath != null) {
      await _imageService.deleteImage(meal.imagePath!);
    }

    _meals = _meals.where((m) => m.id != meal.id).toList();
    notifyListeners();
  }
}

// ignore: avoid_void_async
void unawaited(Future<void> future) {
  future.catchError((dynamic e) {
    debugPrint('Background task error: $e');
  });
}
