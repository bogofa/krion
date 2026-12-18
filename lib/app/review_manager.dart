import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewManager {
  static const String appStoreId = '6843434215';
  static const String _kLastReviewPromptMs = 'krakio_last_review_prompt_ms_v2';
  static const Duration _cooldown = Duration(days: 30);

  final SharedPreferences _prefs;
  final InAppReview _inAppReview = InAppReview.instance;

  ReviewManager(this._prefs);

  bool get _isSupported => !kIsWeb && (Platform.isIOS || Platform.isMacOS || Platform.isAndroid);

  /// Requests Apple's native SKStoreReviewController prompt only after a
  /// positive milestone (at least 2 completed dives and a non-zero score),
  /// respecting a 30-day local cooldown and OS-enforced quotas.
  Future<void> maybeRequestReview({
    required int totalDivesCompleted,
    required int lastScore,
  }) async {
    if (!_isSupported) return;
    if (totalDivesCompleted < 2 || lastScore <= 0) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastMs = _prefs.getInt(_kLastReviewPromptMs) ?? 0;
    if (nowMs - lastMs < _cooldown.inMilliseconds) return;

    if (await _inAppReview.isAvailable()) {
      await _prefs.setInt(_kLastReviewPromptMs, nowMs);
      await _inAppReview.requestReview();
    }
  }

  /// Opens the App Store listing directly when tapped by the user in Settings.
  Future<void> openStoreListing() async {
    if (!_isSupported) return;
    await _inAppReview.openStoreListing(appStoreId: appStoreId);
  }
}
