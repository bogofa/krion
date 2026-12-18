import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/ad_service.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../data/arena_store.dart';
import '../../models/quiz_models.dart';
import '../arena_theme.dart';
import '../widgets/sonar_backdrop.dart';

class CampaignPlayScreen extends StatefulWidget {
  final String title;
  final String chapterId;
  final Color accentColor;
  final List<QuizQuestion> questions;
  final ArenaStore store;
  final AdService ads;
  final SubscriptionService subscription;
  final ReviewManager reviews;
  final bool recordChapterProgress;

  const CampaignPlayScreen({
    super.key,
    required this.title,
    required this.chapterId,
    required this.accentColor,
    required this.questions,
    required this.store,
    required this.ads,
    required this.subscription,
    required this.reviews,
    this.recordChapterProgress = true,
  });

  @override
  State<CampaignPlayScreen> createState() => _CampaignPlayScreenState();
}

class _CampaignPlayScreenState extends State<CampaignPlayScreen> {
  static const int _secondsPerQuestion = 18;

  late final List<QuizQuestion> _deck;
  int _index = 0;
  int _score = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int? _selectedIndex;
  bool _timedOut = false;
  bool _finished = false;

  int _remainingSeconds = _secondsPerQuestion;
  Timer? _timer;

  bool _usedFiftyFifty = false;
  bool _usedFreeze = false;
  bool _usedSkip = false;
  bool _frozenThisQuestion = false;
  Set<int> _eliminatedOptions = {};

  @override
  void initState() {
    super.initState();
    final shuffled = List<QuizQuestion>.from(widget.questions)..shuffle(math.Random());
    _deck = shuffled.take(math.min(10, shuffled.length)).toList();
    _startQuestionTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  QuizQuestion get _current => _deck[_index];

  void _startQuestionTimer() {
    _timer?.cancel();
    _remainingSeconds = _secondsPerQuestion;
    _frozenThisQuestion = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_frozenThisQuestion || _selectedIndex != null || _timedOut) return;
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _timedOut = true;
          _streak = 0;
        });
        if (widget.store.hapticsEnabled) HapticFeedback.mediumImpact();
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _selectOption(int optionIndex) {
    if (_selectedIndex != null || _timedOut) return;
    _timer?.cancel();
    final isRight = optionIndex == _current.correctIndex;
    setState(() {
      _selectedIndex = optionIndex;
      if (isRight) {
        _correct += 1;
        _streak += 1;
        if (_streak > _bestStreak) _bestStreak = _streak;
        final speedBonus = _remainingSeconds * 8;
        final streakBonus = (_streak - 1) * 25;
        _score += _current.basePoints + speedBonus + streakBonus;
      } else {
        _streak = 0;
      }
    });
    if (widget.store.hapticsEnabled) {
      if (isRight) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
  }

  void _useFiftyFifty() {
    if (_usedFiftyFifty || _selectedIndex != null || _timedOut) return;
    if (_current.options.length <= 2) return;
    final wrongIndices = <int>[
      for (var i = 0; i < _current.options.length; i++)
        if (i != _current.correctIndex) i,
    ]..shuffle();
    setState(() {
      _usedFiftyFifty = true;
      _eliminatedOptions = wrongIndices.take(2).toSet();
    });
    if (widget.store.hapticsEnabled) HapticFeedback.selectionClick();
  }

  void _useFreeze() {
    if (_usedFreeze || _selectedIndex != null || _timedOut) return;
    setState(() {
      _usedFreeze = true;
      _frozenThisQuestion = true;
    });
    if (widget.store.hapticsEnabled) HapticFeedback.selectionClick();
  }

  void _useSkip() {
    if (_usedSkip || _selectedIndex != null || _timedOut) return;
    setState(() => _usedSkip = true);
    if (widget.store.hapticsEnabled) HapticFeedback.selectionClick();
    _advance();
  }

  Future<void> _advance() async {
    if (_index + 1 >= _deck.length) {
      _timer?.cancel();
      if (widget.recordChapterProgress) {
        await widget.store.recordCampaignResult(
          chapterId: widget.chapterId,
          score: _score,
          correctCount: _correct,
          totalCount: _deck.length,
        );
      }
      if (!widget.subscription.isPremium) {
        await widget.ads.showInterstitialIfReady();
      }
      await widget.reviews.maybeRequestReview(
        totalDivesCompleted: widget.store.totalGamesPlayed,
        lastScore: _score,
      );
      if (mounted) {
        setState(() => _finished = true);
      }
      return;
    }

    setState(() {
      _index += 1;
      _selectedIndex = null;
      _timedOut = false;
      _eliminatedOptions = {};
    });
    _startQuestionTimer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SonarBackdrop(
        accent: widget.accentColor,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _finished ? _buildSummary(context) : _buildPlayView(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayView(BuildContext context) {
    final answered = _selectedIndex != null || _timedOut;
    final progress = (_index + 1) / _deck.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Exit round',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: ArenaTheme.borderSubtle,
                        color: widget.accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _ScorePill(label: '$_score pts', color: ArenaTheme.amber),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Question ${_index + 1} / ${_deck.length}',
                style: const TextStyle(
                  color: ArenaTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (_streak >= 2)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _ScorePill(
                    label: '${_streak}x Streak',
                    color: ArenaTheme.coral,
                  ),
                ),
              _ScorePill(
                label: _frozenThisQuestion ? 'FROZEN' : '${_remainingSeconds}s',
                color: _remainingSeconds <= 5 && !_frozenThisQuestion
                    ? ArenaTheme.coral
                    : widget.accentColor,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _current.kind == QuestionKind.trueFalse
                              ? 'TRUE / FALSE'
                              : _current.difficulty.name.toUpperCase(),
                          style: TextStyle(
                            color: widget.accentColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _current.prompt,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      height: 1.32,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                for (var i = 0; i < _current.options.length; i++)
                  if (!_eliminatedOptions.contains(i))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _OptionTile(
                        letter: String.fromCharCode(65 + i),
                        label: _current.options[i],
                        state: _optionStateFor(i),
                        onTap: answered ? null : () => _selectOption(i),
                      ),
                    ),
                if (answered && _current.explanation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ArenaTheme.bgSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (_selectedIndex == _current.correctIndex
                                ? ArenaTheme.mint
                                : ArenaTheme.coral)
                            .withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _timedOut
                              ? 'Time’s up!'
                              : _selectedIndex == _current.correctIndex
                                  ? 'Correct!'
                                  : 'Not quite',
                          style: TextStyle(
                            fontFamily: 'Fredoka',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _selectedIndex == _current.correctIndex
                                ? ArenaTheme.mint
                                : ArenaTheme.coral,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _current.explanation,
                          style: const TextStyle(
                            color: ArenaTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (!answered)
            Row(
              children: [
                Expanded(
                  child: _LifelineButton(
                    icon: Icons.filter_2_rounded,
                    label: '50 / 50',
                    enabled: !_usedFiftyFifty && _current.options.length > 2,
                    onTap: _useFiftyFifty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LifelineButton(
                    icon: Icons.ac_unit_rounded,
                    label: 'Freeze',
                    enabled: !_usedFreeze,
                    onTap: _useFreeze,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LifelineButton(
                    icon: Icons.skip_next_rounded,
                    label: 'Skip',
                    enabled: !_usedSkip,
                    onTap: _useSkip,
                  ),
                ),
              ],
            )
          else
            FilledButton.icon(
              onPressed: _advance,
              icon: Icon(
                _index + 1 >= _deck.length
                    ? Icons.emoji_events_rounded
                    : Icons.arrow_forward_rounded,
              ),
              label: Text(
                _index + 1 >= _deck.length ? 'Finish Expedition' : 'Next Question',
              ),
            ),
        ],
      ),
    );
  }

  _OptionState _optionStateFor(int i) {
    if (_selectedIndex == null && !_timedOut) return _OptionState.idle;
    if (i == _current.correctIndex) return _OptionState.correct;
    if (i == _selectedIndex) return _OptionState.wrong;
    return _OptionState.dimmed;
  }

  Widget _buildSummary(BuildContext context) {
    final ratio = _deck.isEmpty ? 0.0 : _correct / _deck.length;
    final stars = ratio >= 0.9
        ? 3
        : ratio >= 0.65
            ? 2
            : ratio >= 0.4
                ? 1
                : 0;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final earned = i < stars;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  earned ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 48,
                  color: earned ? ArenaTheme.amber : ArenaTheme.borderSubtle,
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            stars == 3
                ? 'Mastery Achieved!'
                : stars >= 1
                    ? 'Expedition Complete'
                    : 'Keep Exploring',
            style: Theme.of(context).textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            widget.title,
            style: const TextStyle(color: ArenaTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatCol(label: 'Score', value: '$_score'),
                  _StatCol(label: 'Accuracy', value: '$_correct / ${_deck.length}'),
                  _StatCol(label: 'Best Streak', value: '${_bestStreak}x'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: ArenaTheme.borderSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Back to Map'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => CampaignPlayScreen(
                          title: widget.title,
                          chapterId: widget.chapterId,
                          accentColor: widget.accentColor,
                          questions: widget.questions,
                          store: widget.store,
                          ads: widget.ads,
                          subscription: widget.subscription,
                          reviews: widget.reviews,
                          recordChapterProgress: widget.recordChapterProgress,
                        ),
                      ),
                    );
                  },
                  child: const Text('Play Again'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  final String letter;
  final String label;
  final _OptionState state;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.letter,
    required this.label,
    required this.state,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = switch (state) {
      _OptionState.idle => ArenaTheme.borderSubtle,
      _OptionState.correct => ArenaTheme.mint,
      _OptionState.wrong => ArenaTheme.coral,
      _OptionState.dimmed => ArenaTheme.borderSubtle.withValues(alpha: 0.4),
    };
    final bgColor = switch (state) {
      _OptionState.idle => ArenaTheme.bgCard,
      _OptionState.correct => ArenaTheme.mint.withValues(alpha: 0.16),
      _OptionState.wrong => ArenaTheme.coral.withValues(alpha: 0.16),
      _OptionState.dimmed => ArenaTheme.bgSurface.withValues(alpha: 0.5),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.4),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: borderColor.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  fontWeight: FontWeight.w600,
                  color: state == _OptionState.idle
                      ? ArenaTheme.textPrimary
                      : borderColor,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: state == _OptionState.dimmed
                      ? ArenaTheme.textSecondary
                      : ArenaTheme.textPrimary,
                ),
              ),
            ),
            if (state == _OptionState.correct)
              const Icon(Icons.check_circle_rounded, color: ArenaTheme.mint),
            if (state == _OptionState.wrong)
              const Icon(Icons.cancel_rounded, color: ArenaTheme.coral),
          ],
        ),
      ),
    );
  }
}

class _LifelineButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _LifelineButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: ArenaTheme.textPrimary,
        disabledForegroundColor: ArenaTheme.textSecondary.withValues(alpha: 0.4),
        side: BorderSide(
          color: enabled
              ? ArenaTheme.borderSubtle
              : ArenaTheme.borderSubtle.withValues(alpha: 0.35),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  final String label;
  final Color color;

  const _ScorePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Fredoka',
          fontWeight: FontWeight.w600,
          color: color,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;

  const _StatCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ArenaTheme.teal,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: ArenaTheme.textSecondary,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
