import 'dart:async';
import 'dart:io' show Platform;
import 'package:clever_ads_solutions/clever_ads_solutions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AdService {
  static const String _casId = '6843434215';

  bool _initialized = false;
  CASInterstitial? _interstitial;
  CASRewarded? _rewarded;

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  Future<void> initialize() async {
    if (!isSupportedPlatform || _initialized) return;
    _initialized = true;

    if (kDebugMode) {
      await CASMobileAds.setDebugLoggingEnabled(true);
    }

    await CASMobileAds.initialize(
      casId: _casId,
      showConsentFormIfRequired: true,
      forceTestAds: kDebugMode || kProfileMode,
    );

    _interstitial = CASInterstitial.createAndLoad(
      autoReload: true,
      minInterval: 45,
    );

    _rewarded = CASRewarded.createAndLoad(
      autoReload: true,
    );
  }

  Future<void> showInterstitialIfReady() async {
    if (!isSupportedPlatform) return;
    final ad = _interstitial;
    if (ad == null) return;
    if (await ad.isLoaded()) {
      final completer = Completer<void>();
      ad.onAdDismissed = (_) {
        if (!completer.isCompleted) completer.complete();
      };
      ad.onAdFailedToShow = (_, _) {
        if (!completer.isCompleted) completer.complete();
      };
      await ad.show();
      await completer.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {},
      );
    }
  }

  Future<bool> isRewardedReady() async {
    if (!isSupportedPlatform) return false;
    final ad = _rewarded;
    if (ad == null) return false;
    return ad.isLoaded();
  }

  Future<void> showRewarded({required VoidCallback onRewardEarned}) async {
    if (!isSupportedPlatform) return;
    final ad = _rewarded;
    if (ad == null) return;
    if (await ad.isLoaded()) {
      ad.onUserEarnedReward = (_) => onRewardEarned();
      await ad.show();
    }
  }

  /// Plays a single opt-in rewarded video ad and returns true if the reward
  /// was earned. Returns true immediately on unsupported desktop/test targets.
  Future<bool> watchOptInRewarded(
    BuildContext context, {
    required String actionLabel,
  }) async {
    if (!isSupportedPlatform) return true;
    final ad = _rewarded;
    if (ad == null) return false;

    var ready = await ad.isLoaded();
    if (!ready) {
      await Future<void>.delayed(const Duration(seconds: 2));
      ready = await ad.isLoaded();
    }
    if (!ready) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rewarded video for "$actionLabel" is still loading. Please try again in a moment.',
            ),
          ),
        );
      }
      return false;
    }

    var earned = false;
    final completer = Completer<void>();
    ad.onUserEarnedReward = (_) => earned = true;
    ad.onAdDismissed = (_) {
      if (!completer.isCompleted) completer.complete();
    };
    ad.onAdFailedToShow = (_, _) {
      if (!completer.isCompleted) completer.complete();
    };
    await ad.show();
    await completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {},
    );
    return earned;
  }

  Widget? buildBanner() {
    if (!isSupportedPlatform) return null;
    return BannerWidget(
      size: AdSize.banner,
      isAutoloadEnabled: true,
    );
  }

  void dispose() {
    _interstitial?.dispose();
    _rewarded?.dispose();
  }
}
