import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages subscription state and API rate limiting.
///
/// Subscription model:
///   • 1 free meal upload, then a subscription is required.
///   • 3-day free trial on sign-up.
///   • Plans: 3-monthly ($17.99) or yearly ($60 = $5/mo).
///
/// Rate limiting:
///   • Max 200 cloud-function requests per rolling 24-hour window.
///   • Request timestamps older than 72 hours are purged from storage.
class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  static const _kIsPro = 'subscription_is_pro';
  static const _kTrialStart = 'subscription_trial_start';
  static const _kRequestLog = 'api_request_log'; // JSON list of ISO timestamps

  static const int trialDays = 3;
  static const int maxRequestsPer24h = 200;
  static const int _logRetentionHours = 72;

  // ── Subscription status ────────────────────────────────────────────────────

  /// Returns true if the user has an active paid subscription or a live trial.
  Future<bool> isPro() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kIsPro) ?? false) return true;
    final trialRaw = prefs.getString(_kTrialStart);
    if (trialRaw == null) return false;
    final trialStart = DateTime.tryParse(trialRaw);
    if (trialStart == null) return false;
    return DateTime.now().difference(trialStart).inDays < trialDays;
  }

  /// Mark the user as a paying subscriber.
  Future<void> markPro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsPro, true);
  }

  /// Start a free trial if one has not already been started.
  Future<void> startTrial() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kTrialStart) == null) {
      await prefs.setString(_kTrialStart, DateTime.now().toIso8601String());
    }
  }

  // ── Rate limiting ──────────────────────────────────────────────────────────

  /// Records an API request. Returns true if the request is allowed,
  /// false if the 200-per-24h limit is exceeded.
  ///
  /// Also purges log entries older than 72 hours to save storage.
  Future<bool> checkAndRecordRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRequestLog) ?? '[]';
    final List<dynamic> decoded = jsonDecode(raw);

    final now = DateTime.now();
    final cutoff72h = now.subtract(const Duration(hours: _logRetentionHours));
    final cutoff24h = now.subtract(const Duration(hours: 24));

    // Keep only entries within the 72-hour retention window.
    final retained = decoded
        .map((e) => DateTime.tryParse(e as String))
        .whereType<DateTime>()
        .where((dt) => dt.isAfter(cutoff72h))
        .toList();

    final countLast24h = retained.where((dt) => dt.isAfter(cutoff24h)).length;

    if (countLast24h >= maxRequestsPer24h) {
      // Persist the cleaned list even when rejecting.
      await prefs.setString(
        _kRequestLog,
        jsonEncode(retained.map((d) => d.toIso8601String()).toList()),
      );
      return false;
    }

    retained.add(now);
    await prefs.setString(
      _kRequestLog,
      jsonEncode(retained.map((d) => d.toIso8601String()).toList()),
    );
    return true;
  }

  /// Returns how many requests have been made in the last 24 hours.
  Future<int> getRequestsInLast24h() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRequestLog) ?? '[]';
    final List<dynamic> decoded = jsonDecode(raw);
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    return decoded
        .map((e) => DateTime.tryParse(e as String))
        .whereType<DateTime>()
        .where((dt) => dt.isAfter(cutoff))
        .length;
  }
}
