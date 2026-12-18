import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../data/arena_store.dart';
import '../../data/question_bank.dart';
import '../../models/quiz_models.dart';
import '../arena_theme.dart';
import '../widgets/sonar_backdrop.dart';
import 'blitz_screen.dart';
import 'campaign_play_screen.dart';
import 'deck_studio_screen.dart';
import 'duel_screen.dart';
import 'premium_sheet.dart';

class ArenaHomeScreen extends StatefulWidget {
  final ArenaStore store;
  final AdService ads;
  final SubscriptionService subscription;
  final ReviewManager reviews;

  const ArenaHomeScreen({
    super.key,
    required this.store,
    required this.ads,
    required this.subscription,
    required this.reviews,
  });

  @override
  State<ArenaHomeScreen> createState() => _ArenaHomeScreenState();
}

class _ArenaHomeScreenState extends State<ArenaHomeScreen> {
  int _tabIndex = 0;

  void _openPremium() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ArenaTheme.bgSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PremiumSheet(subscription: widget.subscription),
    );
  }

  Future<void> _openDuelSetup() async {
    final p1Ctrl = TextEditingController(text: 'Player 1');
    final p2Ctrl = TextEditingController(text: 'Player 2');
    var selectedCategoryId = 'all';

    final start = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: ArenaTheme.bgCard,
          title: const Text('Pass & Play Duel'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: p1Ctrl,
                  decoration: const InputDecoration(labelText: 'Player 1 Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: p2Ctrl,
                  decoration: const InputDecoration(labelText: 'Player 2 Name'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategoryId,
                  dropdownColor: ArenaTheme.bgSurface,
                  decoration: const InputDecoration(labelText: 'Topic Pool'),
                  items: [
                    const DropdownMenuItem(
                      value: 'all',
                      child: Text('All Chapters (Mixed)'),
                    ),
                    for (final c in QuestionBank.chapters)
                      DropdownMenuItem(value: c.id, child: Text(c.title)),
                    for (final d in widget.store.customDecks)
                      if (d.questions.length >= 2)
                        DropdownMenuItem(
                          value: 'deck:${d.id}',
                          child: Text('Deck: ${d.title}'),
                        ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedCategoryId = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Start Duel'),
            ),
          ],
        ),
      ),
    );

    if (start != true || !mounted) return;

    List<QuizQuestion> pool;
    String categoryTitle;
    if (selectedCategoryId == 'all') {
      pool = QuestionBank.allQuestions;
      categoryTitle = 'All Chapters';
    } else if (selectedCategoryId.startsWith('deck:')) {
      final deckId = selectedCategoryId.substring(5);
      final deck = widget.store.customDecks.firstWhere((d) => d.id == deckId);
      pool = deck.questions;
      categoryTitle = deck.title;
    } else {
      final ch = QuestionBank.chapterById(selectedCategoryId);
      pool = QuestionBank.questionsForChapter(ch.id);
      categoryTitle = ch.title;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuelScreen(
          playerOne: p1Ctrl.text.trim().isEmpty ? 'Player 1' : p1Ctrl.text.trim(),
          playerTwo: p2Ctrl.text.trim().isEmpty ? 'Player 2' : p2Ctrl.text.trim(),
          categoryTitle: categoryTitle,
          pool: pool,
          store: widget.store,
          ads: widget.ads,
          subscription: widget.subscription,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.subscription]),
      builder: (context, _) {
        final wide = MediaQuery.sizeOf(context).width >= 760;
        final body = _buildTabBody(wide);
        final banner =
            widget.subscription.isPremium ? null : widget.ads.buildBanner();

        return Scaffold(
          body: SonarBackdrop(
            child: SafeArea(
              child: Row(
                children: [
                  if (wide)
                    NavigationRail(
                      backgroundColor: ArenaTheme.bgSurface.withValues(alpha: 0.72),
                      selectedIndex: _tabIndex,
                      onDestinationSelected: (i) => setState(() => _tabIndex = i),
                      labelType: NavigationRailLabelType.all,
                      indicatorColor: ArenaTheme.teal.withValues(alpha: 0.2),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.explore_outlined),
                          selectedIcon: Icon(Icons.explore_rounded),
                          label: Text('Expedition'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.sports_esports_outlined),
                          selectedIcon: Icon(Icons.sports_esports_rounded),
                          label: Text('Arena'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.edit_note_outlined),
                          selectedIcon: Icon(Icons.edit_note_rounded),
                          label: Text('Decks'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.tune_outlined),
                          selectedIcon: Icon(Icons.tune_rounded),
                          label: Text('Settings'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 960),
                              child: body,
                            ),
                          ),
                        ),
                        if (banner != null)
                          Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.only(top: 4),
                            child: banner,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  backgroundColor: ArenaTheme.bgSurface,
                  indicatorColor: ArenaTheme.teal.withValues(alpha: 0.2),
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (i) => setState(() => _tabIndex = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore_rounded),
                      label: 'Expedition',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.sports_esports_outlined),
                      selectedIcon: Icon(Icons.sports_esports_rounded),
                      label: 'Arena',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.edit_note_outlined),
                      selectedIcon: Icon(Icons.edit_note_rounded),
                      label: 'Decks',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune_rounded),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildTabBody(bool wide) {
    return switch (_tabIndex) {
      0 => _buildExpeditionTab(wide),
      1 => _buildArenaTab(wide),
      2 => DeckStudioTab(
          store: widget.store,
          ads: widget.ads,
          subscription: widget.subscription,
          reviews: widget.reviews,
        ),
      _ => _buildSettingsTab(),
    };
  }

  Widget _buildExpeditionTab(bool wide) {
    final maxStars = QuestionBank.chapters.length * 3;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Krakio Arena',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose a chapter to test your speed, streaks, and lifelines.',
                    style: TextStyle(color: ArenaTheme.textSecondary),
                  ),
                ],
              ),
            ),
            if (!widget.subscription.isPremium)
              OutlinedButton.icon(
                onPressed: _openPremium,
                icon: const Icon(
                  Icons.workspace_premium_rounded,
                  color: ArenaTheme.amber,
                  size: 18,
                ),
                label: const Text('Ad-Free'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ArenaTheme.amber,
                  side: BorderSide(
                    color: ArenaTheme.amber.withValues(alpha: 0.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _HeaderMetric(
                  label: 'Chapter Stars',
                  value: '${widget.store.totalStars} / $maxStars',
                  color: ArenaTheme.amber,
                ),
                _HeaderMetric(
                  label: 'Blitz Best',
                  value: '${widget.store.blitzBestScore}',
                  color: ArenaTheme.coral,
                ),
                _HeaderMetric(
                  label: 'Correct',
                  value: '${widget.store.totalCorrectAnswers}',
                  color: ArenaTheme.teal,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: QuestionBank.chapters.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: wide ? 2 : 1,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 158,
          ),
          itemBuilder: (context, idx) {
            final ch = QuestionBank.chapters[idx];
            final rec = widget.store.recordForChapter(ch.id);
            final questions = QuestionBank.questionsForChapter(ch.id);
            return InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CampaignPlayScreen(
                      title: ch.title,
                      chapterId: ch.id,
                      accentColor: ch.accentColor,
                      questions: questions,
                      store: widget.store,
                      ads: widget.ads,
                      subscription: widget.subscription,
                      reviews: widget.reviews,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ch.accentColor.withValues(alpha: 0.2),
                      ArenaTheme.bgCard,
                    ],
                  ),
                  border: Border.all(
                    color: ch.accentColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ch.accentColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(ch.icon, color: ch.accentColor, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ch.badgeLabel,
                                style: TextStyle(
                                  color: ch.accentColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                ch.title,
                                style: Theme.of(context).textTheme.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (s) {
                            return Icon(
                              s < rec.stars
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 18,
                              color: s < rec.stars
                                  ? ArenaTheme.amber
                                  : ArenaTheme.borderSubtle,
                            );
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ch.subtitle,
                      style: const TextStyle(
                        color: ArenaTheme.textSecondary,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(
                          rec.bestScore > 0
                              ? 'Best: ${rec.bestScore} pts'
                              : '${questions.length} questions',
                          style: const TextStyle(
                            color: ArenaTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Start →',
                          style: TextStyle(
                            fontFamily: 'Fredoka',
                            color: ch.accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildArenaTab(bool wide) {
    final duels = widget.store.duelHistory;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text('Live Arena Modes', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        const Text(
          'Challenge a friend on the same device or race against the 60-second clock.',
          style: TextStyle(color: ArenaTheme.textSecondary),
        ),
        const SizedBox(height: 18),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: wide ? 2 : 1,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: wide ? 1.85 : 1.95,
          children: [
            _ModeCard(
              icon: Icons.groups_rounded,
              accent: ArenaTheme.teal,
              title: 'Pass & Play 2-Player Duel',
              subtitle:
                  'Head-to-head 5-round quiz battle on one iPhone or iPad with live tug-of-war scoring.',
              cta: 'Configure Duel',
              onTap: _openDuelSetup,
            ),
            _ModeCard(
              icon: Icons.bolt_rounded,
              accent: ArenaTheme.coral,
              title: '60-Second Timed Blitz',
              subtitle:
                  'Rapid-fire mixed trivia across all 5 chapters. Every 3x streak adds +3 bonus seconds.',
              cta: 'Start Blitz',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlitzScreen(
                      store: widget.store,
                      ads: widget.ads,
                      subscription: widget.subscription,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Recent Duel History', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        if (duels.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No duels completed yet. Start a Pass & Play Duel above to record matches here.',
                style: TextStyle(color: ArenaTheme.textSecondary),
              ),
            ),
          )
        else
          for (final d in duels.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.emoji_events_rounded,
                    color: ArenaTheme.amber,
                  ),
                  title: Text('${d.playerOne} (${d.scoreOne}) vs ${d.playerTwo} (${d.scoreTwo})'),
                  subtitle: Text('${d.winnerLabel} • ${d.categoryTitle}'),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Haptic Feedback'),
                subtitle: const Text('Tactile response on answers and streaks'),
                value: widget.store.hapticsEnabled,
                onChanged: (v) => widget.store.setHapticsEnabled(v),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.workspace_premium_rounded,
                  color: ArenaTheme.amber,
                ),
                title: Text(
                  widget.subscription.isPremium
                      ? 'Krakio Premium Active'
                      : 'Upgrade to Ad-Free Pass',
                ),
                subtitle: Text(widget.subscription.weeklyPriceLabel),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openPremium,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.restore_rounded, color: ArenaTheme.sky),
                title: const Text('Restore Purchases'),
                onTap: () => widget.subscription.restorePurchases(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.star_rate_rounded, color: ArenaTheme.teal),
                title: const Text('Rate Krakio on the App Store'),
                onTap: () => widget.reviews.openStoreListing(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.restart_alt_rounded,
                  color: ArenaTheme.coral,
                ),
                title: const Text('Reset Local Progress'),
                subtitle: const Text('Clears chapter stars, blitz bests, and duel logs'),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: ArenaTheme.bgCard,
                      title: const Text('Reset local progress?'),
                      content: const Text(
                        'Your chapter stars, blitz scores, and duel history will be cleared. Custom decks remain saved.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await widget.store.resetProgress();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HeaderMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: ArenaTheme.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent.withValues(alpha: 0.2), ArenaTheme.bgCard],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: Theme.of(context).textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(color: ArenaTheme.textSecondary, fontSize: 13),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(backgroundColor: accent),
            child: Text(cta),
          ),
        ],
      ),
    );
  }
}
