import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AttService {
  static const MethodChannel _channel = MethodChannel('krakio/att');

  bool _requested = false;
  String _lastStatus = 'notDetermined';

  String get lastStatus => _lastStatus;

  /// Requests iOS App Tracking Transparency authorization once the app is active.
  /// Must be called after runApp() and strictly before initializing ad SDKs.
  Future<String> requestAuthorizationIfNeeded() async {
    if (_requested || kIsWeb || !Platform.isIOS) {
      return _lastStatus;
    }
    _requested = true;
    try {
      final result = await _channel.invokeMethod<String>(
        'requestTrackingAuthorization',
      );
      _lastStatus = result ?? 'unknown';
    } catch (_) {
      _lastStatus = 'unavailable';
    }
    return _lastStatus;
  }
}
