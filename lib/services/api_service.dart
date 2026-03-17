import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/meal.dart';

class ApiService {
  static const _baseUrl =
      'https://keto-diary-api-992434720520.asia-southeast1.run.app';

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // ── Describe meal from photo ──────────────────────────────────────────────

  /// Sends a JPEG file to the backend and returns a one-paragraph description.
  Future<String> describeImage(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final response = await http
        .post(
          Uri.parse('$_baseUrl/describe'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'image_base64': base64Image}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception('Description failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['description'] as String;
  }

  // ── Get nutrition from description ───────────────────────────────────────

  /// Sends a meal description and returns estimated nutrition values.
  Future<Nutrition> getNutrition(String description) async {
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
