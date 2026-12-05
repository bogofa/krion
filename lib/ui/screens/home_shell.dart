import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/audio_service.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../core/content.dart';
import '../../core/session.dart';
import '../../data/content_loader.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import 'game_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';
import 'wardrobe_screen.dart';

class HomeShell extends StatefulWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final SettingsStore settings;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;
  final SubscriptionService subscription;

  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final Set<String> _sessionUnlockedSets = {};

  bool _isSetUnlocked(DiveMode mode, String setId, int index) {
    if (widget.subscription.isPremium) return true;
    if (mode != DiveMode.endless && mode != DiveMode.theme) return true;
    return index == 0 || _sessionUnlockedSets.contains(setId);
  }

  void _openPaywall() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaywallScreen(subscription: widget.subscription),
      ),
    );
  }

  Future<void> _launchDive({
    required DiveMode mode,
    required String setId,
    required String title,
    required List<PromptItem> prompts,
    int setIndex = 0,
    int? dailyIndex,
    bool countsForStreak = false,
  }) async {
    if (prompts.isEmpty) return;
    widget.audio.play('audio/tap.wav');

    if (!_isSetUnlocked(mode, setId, setIndex)) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Unlock $title?'),
          content: Text(
            'Watch 1 short video ad for this session, or subscribe (${widget.subscription.weeklyPriceLabel}) to unlock everything ad-free.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'premium'),
              child: const Text('Go Premium'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'ad'),
              child: const Text('Watch Ad'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (choice == 'premium') {
        _openPaywall();
        return;
      }
      if (choice != 'ad') return;
      final earned = await widget.ads.watchOptInRewarded(
        context,
        actionLabel: title,
      );
      if (!earned || !mounted) return;
      setState(() => _sessionUnlockedSets.add(setId));
    }

    if (!widget.subscription.isPremium &&
        (mode == DiveMode.endless || mode == DiveMode.theme)) {
      await widget.ads.showInterstitialIfReady();
      if (!mounted) return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: mode,
          setId: setId,
          title: title,
          prompts: prompts,
          progress: widget.progress,
          audio: widget.audio,
          ads: widget.ads,
          reviews: widget.reviews,
          subscription: widget.subscription,
          dailyIndex: dailyIndex,
          countsForStreak: countsForStreak,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.progress, widget.subscription]),
      builder: (context, _) {
        return Scaffold(
          body: OceanScene(
            depthMeters: _tab * 900,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/icon.png',
                            width: 34,
                            height: 34,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Krakio',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const Spacer(),
                        _StreakPill(streak: widget.progress.currentStreak),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: widget.subscription.isPremium
                              ? 'Premium Active'
                              : 'Go Premium',
                          onPressed: _openPaywall,
                          icon: Icon(
                            Icons.workspace_premium_rounded,
                            color: widget.subscription.isPremium
                                ? GlimmerColors.gold
                                : GlimmerColors.foam,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Wardrobe',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WardrobeScreen(
                                  progress: widget.progress,
                                  audio: widget.audio,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.checkroom_rounded),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Settings',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SettingsScreen(
                                  settings: widget.settings,
                                  progress: widget.progress,
                                  reviews: widget.reviews,
                                  subscription: widget.subscription,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.settings_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        _DiveHomeTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchDive,
                        ),
                        _ThemesTab(
                          library: widget.library,
                          progress: widget.progress,
                          isUnlocked: _isSetUnlocked,
                          onLaunch: _launchDive,
                        ),
                        _ArchiveTab(
                          library: widget.library,
                          progress: widget.progress,
                          onLaunch: _launchDive,
                        ),
                        _StatsTab(progress: widget.progress),
                      ],
                    ),
                  ),
                  if (!widget.subscription.isPremium) ?widget.ads.buildBanner(),
                ],
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: GlimmerColors.abyss,
            indicatorColor: GlimmerColors.oceanBlue,
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              widget.audio.play('audio/tap.wav');
              setState(() => _tab = i);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.scuba_diving_rounded),
                label: 'Dive',
              ),
              NavigationDestination(
                icon: Icon(Icons.category_rounded),
                label: 'Themes',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_rounded),
                label: 'Archive',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_rounded),
                label: 'Stats',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StreakPill extends StatelessWidget {
  final int streak;
  const _StreakPill({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: GlimmerColors.trench,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: GlimmerColors.gold.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: GlimmerColors.gold,
          ),
          const SizedBox(width: 4),
          Text(
            '$streak',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: GlimmerColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _LaunchCallback = void Function({
  required DiveMode mode,
  required String setId,
  required String title,
  required List<PromptItem> prompts,
  int setIndex,
  int? dailyIndex,
  bool countsForStreak,
});

typedef _UnlockCheck = bool Function(DiveMode mode, String setId, int index);

class _DiveHomeTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;

  const _DiveHomeTab({
    required this.library,
    required this.progress,
    required this.isUnlocked,
    required this.onLaunch,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayIdx = library.dayIndexForDate(now);
    final todayRecord = progress.recordForDate(now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Image.asset(
                  progress.selectedLook.idleGifAsset,
                  width: 96,
                  height: 96,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(height: 10),
                Text(
                  'Daily Dive #${dayIdx + 1}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  todayRecord != null
                      ? 'Completed today: ${todayRecord.score * 10} m (${todayRecord.score} pts)'
                      : 'Everyone gets the same prompts today. The rarer your answer, the deeper Pip sinks.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: GlimmerColors.sky),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      onLaunch(
                        mode: DiveMode.daily,
                        setId: 'daily_$dayIdx',
                        title: 'Daily Dive #${dayIdx + 1}',
                        prompts: library.dailyPromptsForIndex(dayIdx),
                        dailyIndex: dayIdx,
                        countsForStreak: todayRecord == null,
                      );
                    },
                    child: Text(
                      todayRecord != null
                          ? 'Replay Daily Dive'
                          : 'Start Daily Dive',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Endless Dives (${library.manifest.endless.length} Sets Open)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < library.manifest.endless.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: GlimmerColors.oceanBlue,
                  child: Icon(Icons.waves_rounded, color: GlimmerColors.ice),
                ),
                title: Text('Endless Set ${i + 1}'),
                subtitle: Text(
                  progress.bestScoreForSet('endless_$i') != null
                      ? 'Best: ${progress.bestScoreForSet('endless_$i')! * 10} m (${progress.bestScoreForSet('endless_$i')} pts)'
                      : '7 prompts • Not played yet',
                ),
                trailing: Icon(
                  isUnlocked(DiveMode.endless, 'endless_$i', i)
                      ? Icons.play_arrow_rounded
                      : Icons.lock_outline_rounded,
                ),
                onTap: () {
                  onLaunch(
                    mode: DiveMode.endless,
                    setId: 'endless_$i',
                    title: 'Endless Set ${i + 1}',
                    prompts: library.endlessPromptsForIndex(i),
                    setIndex: i,
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _ThemesTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _UnlockCheck isUnlocked;
  final _LaunchCallback onLaunch;

  const _ThemesTab({
    required this.library,
    required this.progress,
    required this.isUnlocked,
    required this.onLaunch,
  });

  @override
  Widget build(BuildContext context) {
    final themes = library.manifest.themes.entries.toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final entry in themes) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              '${entry.key[0].toUpperCase()}${entry.key.substring(1)} (${entry.value.length} sets)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: GlimmerColors.cyanBright,
                  ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < entry.value.length; i++)
                ActionChip(
                  avatar: isUnlocked(
                          DiveMode.theme, 'theme_${entry.key}_$i', i)
                      ? null
                      : const Icon(Icons.lock_outline_rounded, size: 16),
                  backgroundColor: GlimmerColors.trench,
                  side: BorderSide(
                    color: progress.bestScoreForSet('theme_${entry.key}_$i') !=
                            null
                        ? GlimmerColors.gold
                        : GlimmerColors.cyanBright.withValues(alpha: 0.3),
                  ),
                  label: Text(
                    progress.bestScoreForSet('theme_${entry.key}_$i') != null
                        ? 'Set ${i + 1} (${progress.bestScoreForSet('theme_${entry.key}_$i')} pts)'
                        : 'Set ${i + 1}',
                  ),
                  onPressed: () {
                    onLaunch(
                      mode: DiveMode.theme,
                      setId: 'theme_${entry.key}_$i',
                      title:
                          '${entry.key[0].toUpperCase()}${entry.key.substring(1)} • Set ${i + 1}',
                      prompts: library.themePromptsForIndex(entry.key, i),
                      setIndex: i,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ArchiveTab extends StatelessWidget {
  final ContentLibrary library;
  final ProgressStore progress;
  final _LaunchCallback onLaunch;

  const _ArchiveTab({
    required this.library,
    required this.progress,
    required this.onLaunch,
  });

  @override
  Widget build(BuildContext context) {
    final total = library.manifest.daily.length;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: total,
      itemBuilder: (context, i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: GlimmerColors.oceanDeep,
                child: Icon(Icons.anchor_rounded, color: GlimmerColors.foam),
              ),
              title: Text('Daily Dive #${i + 1}'),
              subtitle: const Text('7 prompts • Archive replay'),
              trailing: const Icon(Icons.play_arrow_rounded),
              onTap: () {
                onLaunch(
                  mode: DiveMode.archive,
                  setId: 'archive_$i',
                  title: 'Archive Daily #${i + 1}',
                  prompts: library.dailyPromptsForIndex(i),
                  dailyIndex: i,
                  countsForStreak: false,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _StatsTab extends StatelessWidget {
  final ProgressStore progress;
  const _StatsTab({required this.progress});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _StatTile(
          icon: Icons.scuba_diving_rounded,
          label: 'Dives Completed',
          value: '${progress.totalDivesCompleted}',
        ),
        _StatTile(
          icon: Icons.arrow_downward_rounded,
          label: 'Deepest Dive',
          value: '${progress.deepestMeters} m',
        ),
        _StatTile(
          icon: Icons.diamond_rounded,
          label: 'Daily Gems Found',
          value: '${progress.totalGemsFound}',
        ),
        _StatTile(
          icon: Icons.local_fire_department_rounded,
          label: 'Current Streak',
          value: '${progress.currentStreak} days',
        ),
        _StatTile(
          icon: Icons.emoji_events_rounded,
          label: 'Best Streak',
          value: '${progress.bestStreak} days',
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          leading: Icon(icon, color: GlimmerColors.gold),
          title: Text(label),
          trailing: Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: GlimmerColors.cyanBright,
                ),
          ),
        ),
      ),
    );
  }
}
