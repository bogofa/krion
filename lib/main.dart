import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/ad_service.dart';
import 'app/att_service.dart';
import 'app/review_manager.dart';
import 'app/subscription_service.dart';
import 'data/arena_store.dart';
import 'ui/arena_theme.dart';
import 'ui/screens/arena_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = ArenaStore(prefs);
  final att = AttService();
  final ads = AdService();
  final reviews = ReviewManager(prefs);
  final subscription = SubscriptionService(prefs);
  await subscription.initialize();

  runApp(
    KrakioApp(
      store: store,
      att: att,
      ads: ads,
      reviews: reviews,
      subscription: subscription,
    ),
  );
}

class KrakioApp extends StatefulWidget {
  final ArenaStore store;
  final AttService att;
  final AdService ads;
  final ReviewManager reviews;
  final SubscriptionService subscription;

  const KrakioApp({
    super.key,
    required this.store,
    required this.att,
    required this.ads,
    required this.reviews,
    required this.subscription,
  });

  @override
  State<KrakioApp> createState() => _KrakioAppState();
}

class _KrakioAppState extends State<KrakioApp> {
  @override
  void initState() {
    super.initState();
    // Request ATT authorization ONLY after the first frame renders and the app
    // is active, strictly BEFORE initializing ad SDKs (Apple Guideline 2.1).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeTrackingAndAds();
    });
  }

  Future<void> _initializeTrackingAndAds() async {
    await widget.att.requestAuthorizationIfNeeded();
    if (!widget.subscription.isPremium) {
      await widget.ads.initialize();
    }
  }

  @override
  void dispose() {
    widget.ads.dispose();
    widget.subscription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Krakio: Quiz & Duel Arena',
      debugShowCheckedModeBanner: false,
      theme: ArenaTheme.build(),
      home: ArenaHomeScreen(
        store: widget.store,
        ads: widget.ads,
        subscription: widget.subscription,
        reviews: widget.reviews,
      ),
    );
  }
}
