import 'dart:convert';
import 'package:http/http.dart' as http;

class MarketingService {
  // Firebase Web API Key for project "olitech-marketing"
  // Found in: Firebase Console → Project Settings → General → Web API Key
  static const _apiKey = 'AIzaSyAhBh1lXtOO8i1781JgSiUMYe--9-smfa8';

  static const _projectId = 'auracam-link';
  static const _databaseId = 'bitewise';
  static const _collection = 'emails';

  static final MarketingService _instance = MarketingService._internal();
  factory MarketingService() => _instance;
  MarketingService._internal();

  Future<void> saveEmail(String email) async {
    if (email.isEmpty) return;
    final url = Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId'
      '/databases/$_databaseId/documents/$_collection?key=$_apiKey',
    );
    try {
      await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fields': {
            'email': {'stringValue': email},
            'timestamp': {
              'timestampValue': DateTime.now().toUtc().toIso8601String(),
            },
            'source': {'stringValue': 'bitewise_ios'},
          },
        }),
      );
    } catch (_) {
      // Fire-and-forget: don't surface marketing errors to the user
    }
  }
}
