import 'package:flutter/material.dart';
import '../../data/settings.dart';
import '../ocean_scene.dart';
import '../theme.dart';

class OnboardingScreen extends StatefulWidget {
  final SettingsStore settings;
  final VoidCallback onDone;

  const OnboardingScreen({
    super.key,
    required this.settings,
    required this.onDone,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  static const _pages = [
    (
      'Welcome to Glimmer Deep',
      'Seven prompts wait below the surface. Name any accepted answer to dive deeper.',
      'assets/art/characters/pip/anim/pip_hero_idle.gif',
    ),
    (
      'Rarer Answers Sink Deeper',
      'Every answer has a fixed rarity from Bubble (+10 pts) to Gem (+100 pts). Each point takes Pip 10 m deeper, up to 7,000 m.',
      'assets/art/tiers/badge_t6_100.png',
    ),
    (
      '3 Seconds to Read, 25 to Answer',
      'Beat the oxygen bar on each prompt. Daily, Endless, and Theme dives are all ready to play.',
      'assets/art/characters/pip/anim/pip_dive.gif',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: _page * 1200,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final item = _pages[i];
                    return Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            item.$3,
                            width: 140,
                            height: 140,
                            filterQuality: FilterQuality.none,
                          ),
                          const SizedBox(height: 28),
                          Text(
                            item.$1,
                            style: Theme.of(context).textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontSize: 16,
                              color: GlimmerColors.sky,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (_page + 1 < _pages.length) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      } else {
                        await widget.settings.markOnboardingSeen();
                        widget.onDone();
                      }
                    },
                    child: Text(
                      _page + 1 < _pages.length ? 'Next' : 'Start Diving',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
