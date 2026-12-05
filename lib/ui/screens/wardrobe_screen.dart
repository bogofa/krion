import 'package:flutter/material.dart';
import '../../app/audio_service.dart';
import '../../data/progress.dart';
import '../ocean_scene.dart';
import '../theme.dart';

class WardrobeScreen extends StatelessWidget {
  final ProgressStore progress;
  final AudioService audio;

  const WardrobeScreen({
    super.key,
    required this.progress,
    required this.audio,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 1200,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Wardrobe',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Spacer(),
                        Text(
                          'Best streak: ${progress.bestStreak}d',
                          style: const TextStyle(
                            color: GlimmerColors.gold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Play the Daily Dive each day to build a streak. Long streaks unlock new looks for Pip.',
                      style: TextStyle(color: GlimmerColors.sky),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: GridView.count(
                      padding: const EdgeInsets.all(16),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                      children: [
                        for (final look in PipLook.values)
                          _LookCard(
                            look: look,
                            unlocked: progress.isLookUnlocked(look),
                            selected: progress.selectedLook == look,
                            onTap: () {
                              if (!progress.isLookUnlocked(look)) return;
                              audio.play('audio/tap.wav');
                              progress.selectLook(look);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LookCard extends StatelessWidget {
  final PipLook look;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  const _LookCard({
    required this.look,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          width: selected ? 2.5 : 1,
          color: selected
              ? GlimmerColors.gold
              : GlimmerColors.cyanBright.withValues(alpha: 0.25),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: unlocked ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: unlocked ? 1.0 : 0.35,
                child: Image.asset(
                  look.previewAsset,
                  width: 80,
                  height: 80,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                look.label,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                selected
                    ? 'Equipped'
                    : unlocked
                        ? 'Tap to equip'
                        : '${look.requiredStreak}-day streak',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? GlimmerColors.gold
                      : unlocked
                          ? GlimmerColors.cyanBright
                          : GlimmerColors.sky,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
