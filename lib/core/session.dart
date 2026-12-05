import 'content.dart';
import 'tiers.dart';

enum DiveMode {
  daily,
  archive,
  endless,
  theme,
}

class PromptOutcome {
  final PromptItem prompt;
  final String? userAnswer;
  final AnswerEntry? matchedEntry;
  final bool timedOut;

  const PromptOutcome({
    required this.prompt,
    this.userAnswer,
    this.matchedEntry,
    this.timedOut = false,
  });

  int get points => matchedEntry?.tier.points ?? 0;
  Tier? get tier => matchedEntry?.tier;
  bool get isHit => matchedEntry != null;
}

class DiveSummary {
  final DiveMode mode;
  final String setId;
  final String title;
  final int totalScore;
  final int maxScore;
  final List<PromptOutcome> outcomes;
  final DateTime completedAt;

  const DiveSummary({
    required this.mode,
    required this.setId,
    required this.title,
    required this.totalScore,
    required this.maxScore,
    required this.outcomes,
    required this.completedAt,
  });

  int get depthMeters => totalScore * 10;
  int get hitsCount => outcomes.where((o) => o.isHit).length;
  int get gemsCount => outcomes.where((o) => o.tier == Tier.gem).length;
}
