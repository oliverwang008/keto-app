import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meal.dart';

class OpenAIService {
  static const _apiKeyPrefKey = 'openai_api_key';
  static const _model = 'gpt-5.4';
  static const _endpoint =
      'https://api.openai.com/v1/chat/completions';

  // ---------------------------------------------------------------------------
  // API key persistence
  // ---------------------------------------------------------------------------

  static Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_apiKeyPrefKey);
    return (key != null && key.isNotEmpty) ? key : null;
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyPrefKey, key.trim());
  }

  // ---------------------------------------------------------------------------
  // Nutrition fetch
  // ---------------------------------------------------------------------------

  /// Returns a [Nutrition] object parsed from the GPT response, or throws a
  /// descriptive [Exception] if something goes wrong.
  Future<Nutrition> fetchNutrition(String mealDescription) async {
    final apiKey = await getApiKey();
    if (apiKey == null) {
      throw Exception(
          'OpenAI API key not set. Please add it in Settings.');
    }

    final systemPrompt =
        'You are a nutrition expert. Analyze the meal description provided by '
        'the user and return ONLY a valid JSON object with these exact keys: '
        '"calories" (kcal), "protein" (grams), "carbs" (grams), "fat" (grams), '
        '"fiber" (grams). Do not include any explanation, markdown, or extra text. '
        'Be realistic with your estimates.';

    final userPrompt =
        'You are a nutrition expert. Analyze this meal description and return '
        'ONLY a JSON object with these exact keys: calories (kcal), protein '
        '(grams), carbs (grams), fat (grams), fiber (grams). Be realistic with '
        'estimates. Meal: $mealDescription';

    final body = jsonEncode({
      'model': _model,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ],
      'temperature': 0.2,
      'max_completion_tokens': 150,
      'response_format': {'type': 'json_object'},
    });

    final response = await http
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      final err = _parseErrorMessage(response.body);
      throw Exception('OpenAI API error (${response.statusCode}): $err');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final content =
        decoded['choices']?[0]?['message']?['content'] as String?;

    if (content == null || content.isEmpty) {
      throw Exception('Empty response from OpenAI.');
    }

    final nutritionJson = jsonDecode(content) as Map<String, dynamic>;
    return Nutrition.fromJson(nutritionJson);
  }

  String _parseErrorMessage(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
      return decoded['error']?['message'] as String? ?? responseBody;
    } catch (_) {
      return responseBody;
    }
  }
}
