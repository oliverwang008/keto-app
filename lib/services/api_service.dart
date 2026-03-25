import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/meal.dart';
import '../models/user_profile.dart';
import 'subscription_service.dart';

class ApiService {
  static const _baseUrl =
      'https://keto-diary-api-992434720520.asia-southeast1.run.app';

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // ── Describe meal from photo ──────────────────────────────────────────────

  Future<void> _checkRateLimit() async {
    final allowed = await SubscriptionService().checkAndRecordRequest();
    if (!allowed) throw RateLimitException();
  }

  /// Sends a JPEG file to the backend and returns a one-paragraph description.
  Future<String> describeImage(String imagePath, {String unitSystem = 'metric'}) async {
    await _checkRateLimit();
    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final response = await http
        .post(
          Uri.parse('$_baseUrl/describe'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'image_base64': base64Image, 'unit_system': unitSystem}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception('Description failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['description'] as String;
  }

  // ── Calculate personalised nutrition targets ─────────────────────────────

  /// Sends the user profile to the Cloud Run function and returns AI-calculated
  /// daily keto nutrition targets.
  Future<Map<String, dynamic>> calculateNutrition({
    required String name,
    required int age,
    required String gender,
    required double heightCm,
    required double weightKg,
    required String activityLevel,
    required String ketoPurpose,
  }) async {
    await _checkRateLimit();
    final response = await http
        .post(
          Uri.parse('$_baseUrl/calculate-nutrition'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'age': age,
            'gender': gender,
            'height_cm': heightCm,
            'weight_kg': weightKg,
            'activity_level': activityLevel,
            'keto_purpose': ketoPurpose,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception(
          'Nutrition calculation failed (${response.statusCode}): ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ── Suggest meal / recipe based on remaining nutrition ───────────────────

  /// Sends today's consumed and target nutrition to the backend and returns
  /// a personalised keto meal or recipe recommendation.
  Future<String> getMealSuggestion({
    required Nutrition consumed,
    required NutritionTargets targets,
    String unitSystem = 'metric',
  }) async {
    await _checkRateLimit();
    final response = await http
        .post(
          Uri.parse('$_baseUrl/meal-suggestion'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'consumed': {
              'calories': consumed.calories,
              'protein': consumed.protein,
              'carbs': consumed.carbs,
              'fat': consumed.fat,
              'fiber': consumed.fiber,
            },
            'targets': {
              'calories': targets.calories,
              'protein': targets.protein,
              'carbs': targets.carbs,
              'fat': targets.fat,
              'fiber': targets.fiber,
            },
            'unit_system': unitSystem,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception(
          'Meal suggestion failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['suggestion'] as String;
  }

  // ── Get nutrition from description ───────────────────────────────────────

  /// Sends a meal description and returns estimated nutrition values.
  Future<Nutrition> getNutrition(String description) async {
    await _checkRateLimit();
    final response = await http
        .post(
          Uri.parse('$_baseUrl/nutrition'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'description': description}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception('Nutrition fetch failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return Nutrition.fromJson(data);
  }
}

/// Thrown when the 200-requests-per-24h rate limit is exceeded.
class RateLimitException implements Exception {
  const RateLimitException();
}
