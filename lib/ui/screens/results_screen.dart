import 'package:flutter/material.dart';
import '../../app/review_manager.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import 'answers_screen.dart';

class ResultsScreen extends StatefulWidget {
  final DiveSummary summary;
  final int totalDivesCompleted;
  final ReviewManager? reviews;

  const ResultsScreen({
    super.key,
    required this.summary,
    this.totalDivesCompleted = 0,
    this.reviews,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.reviews?.maybeRequestReview(
        totalDivesCompleted: widget.totalDivesCompleted,
        lastScore: widget.summary.totalScore,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final zone = OceanZone.forDepth(summary.depthMeters);
    final title = OceanZone.diveSummaryTitle(summary.totalScore);

    return Scaffold(
      body: OceanScene(
        depthMeters: summary.depthMeters,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Text(
                      summary.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: GlimmerColors.sky,
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Image.asset(
                              summary.totalScore > 0
                                  ? 'assets/art/characters/pip/anim/pip_hero_celebrate.gif'
                                  : 'assets/art/characters/pip/anim/pip_out_of_air.gif',
                              width: 112,
                              height: 112,
                              filterQuality: FilterQuality.none,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${summary.depthMeters} m • ${summary.totalScore} / ${summary.maxScore} pts',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: GlimmerColors.gold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${zone.name} — ${zone.description}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: GlimmerColors.sky,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Dive Breakdown',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < summary.outcomes.length; i++)
                      _OutcomeCard(
                        index: i + 1,
                        outcome: summary.outcomes[i],
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Back to Surface'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutcomeCard extends StatelessWidget {
  final int index;
  final PromptOutcome outcome;

  const _OutcomeCard({
    required this.index,
    required this.outcome,
  });

  @override
  Widget build(BuildContext context) {
    final tier = outcome.tier;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AnswersScreen(
                  prompt: outcome.prompt,
                  userAnswer: outcome.userAnswer,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: GlimmerColors.oceanBlue,
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: GlimmerColors.ice,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        outcome.prompt.text,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (tier != null) ...[
                      const SizedBox(width: 8),
                      Image.asset(
                        tier.chipAsset,
                        width: 26,
                        height: 26,
                        filterQuality: FilterQuality.none,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        outcome.isHit
                            ? '${outcome.matchedEntry!.display} (${tier!.label})'
                            : (outcome.timedOut ? 'Out of air' : 'No answer'),
                        style: TextStyle(
                          color: tier?.color ?? GlimmerColors.coral,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '+${outcome.points} pts',
                      style: TextStyle(
                        color: tier?.color ?? GlimmerColors.sky,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Gem: ${outcome.prompt.gem.display} — ${outcome.prompt.fact}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: GlimmerColors.sky,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
