import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/ad_service.dart';
import 'app/audio_service.dart';
import 'app/review_manager.dart';
import 'app/subscription_service.dart';
import 'data/content_loader.dart';
import 'data/progress.dart';
import 'data/settings.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsStore(prefs);
  final progress = ProgressStore(prefs);
  final audio = AudioService(settings);
  final ads = AdService();
  final reviews = ReviewManager(prefs);
  final subscription = SubscriptionService(prefs);
  await ads.initialize();
  await subscription.initialize();
  final library = await ContentLibrary.load();

  runApp(
    GlimmerDeepApp(
      library: library,
      progress: progress,
      settings: settings,
      audio: audio,
      ads: ads,
      reviews: reviews,
      subscription: subscription,
    ),
  );
}

class GlimmerDeepApp extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final SettingsStore settings;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;
  final SubscriptionService subscription;

  const GlimmerDeepApp({
    super.key,
    required this.library,
    required this.progress,
    required this.settings,
    required this.audio,
    required this.ads,
    required this.reviews,
    required this.subscription,
  });

  @override
  State<GlimmerDeepApp> createState() => _GlimmerDeepAppState();
}

class _GlimmerDeepAppState extends State<GlimmerDeepApp> {
  late bool _showOnboarding = !widget.settings.onboardingSeen;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Krakio: Rare Krill Trivia Dive',
      debugShowCheckedModeBanner: false,
      theme: buildGlimmerTheme(),
      home: _showOnboarding
          ? OnboardingScreen(
              settings: widget.settings,
              onDone: () => setState(() => _showOnboarding = false),
            )
          : HomeShell(
              library: widget.library,
              progress: widget.progress,
              settings: widget.settings,
              audio: widget.audio,
              ads: widget.ads,
              reviews: widget.reviews,
              subscription: widget.subscription,
            ),
    );
  }
}
