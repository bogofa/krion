import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/ad_service.dart';
import '../../app/audio_service.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../core/content.dart';
import '../../core/matcher.dart';
import '../../core/session.dart';
import '../../core/tiers.dart';
import '../../data/progress.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import 'results_screen.dart';

enum _PromptPhase {
  reading,
  answering,
  revealed,
}

class GameScreen extends StatefulWidget {
  final DiveMode mode;
  final String setId;
  final String title;
  final List<PromptItem> prompts;
  final ProgressStore progress;
  final AudioService audio;
  final AdService ads;
  final ReviewManager reviews;
  final SubscriptionService subscription;
  final int? dailyIndex;
  final bool countsForStreak;

  const GameScreen({
    super.key,
    required this.mode,
    required this.setId,
    required this.title,
    required this.prompts,
    required this.progress,
    required this.audio,
    required this.ads,
    required this.reviews,
    required this.subscription,
    this.dailyIndex,
    this.countsForStreak = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _readSeconds = 3;
  static const int _answerSeconds = 25;

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _matcher = const AnswerMatcher();

  int _index = 0;
  int _totalScore = 0;
  int _secondsLeft = _readSeconds;
  _PromptPhase _phase = _PromptPhase.reading;
  Timer? _timer;

  String? _feedbackText;
  Color _feedbackColor = GlimmerColors.ice;
  PromptOutcome? _currentOutcome;
  bool _rewardUsedThisPrompt = false;
  bool _rewardAvailable = false;
  final List<PromptOutcome> _outcomes = [];

  @override
  void initState() {
    super.initState();
    widget.audio.play('audio/descend.wav');
    _startPrompt();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  PromptItem get _prompt => widget.prompts[_index];

  void _startPrompt() {
    _timer?.cancel();
    _controller.clear();
    setState(() {
      _phase = _PromptPhase.reading;
      _secondsLeft = _readSeconds;
      _feedbackText = null;
      _currentOutcome = null;
      _rewardUsedThisPrompt = false;
      _rewardAvailable = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft -= 1);
        if (_phase == _PromptPhase.answering && _secondsLeft <= 5) {
          widget.audio.play('audio/tick.wav');
        }
      } else {
        if (_phase == _PromptPhase.reading) {
          setState(() {
            _phase = _PromptPhase.answering;
            _secondsLeft = _answerSeconds;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _focusNode.requestFocus();
          });
        } else if (_phase == _PromptPhase.answering) {
          _onTimeout();
        }
      }
    });
  }

  Future<void> _onTimeout() async {
    _timer?.cancel();
    widget.audio.play('audio/timeout.wav');
    widget.audio.hapticMedium();
    final outcome = PromptOutcome(
      prompt: _prompt,
      timedOut: true,
    );
    _outcomes.add(outcome);
    final rewardReady = !widget.subscription.isPremium &&
        !_rewardUsedThisPrompt &&
        await widget.ads.isRewardedReady();
    if (!mounted) return;
    setState(() {
      _phase = _PromptPhase.revealed;
      _currentOutcome = outcome;
      _rewardAvailable = rewardReady;
      _feedbackText = 'Out of air! +0 pts';
      _feedbackColor = GlimmerColors.coral;
    });
  }

  Future<void> _useExtraAirReward() async {
    await widget.ads.showRewarded(
      onRewardEarned: () {
        if (!mounted) return;
        if (_outcomes.isNotEmpty && _outcomes.last.timedOut) {
          _outcomes.removeLast();
        }
        _timer?.cancel();
        setState(() {
          _rewardUsedThisPrompt = true;
          _rewardAvailable = false;
          _currentOutcome = null;
          _phase = _PromptPhase.answering;
          _secondsLeft = 15;
          _feedbackText = '+15s Extra Air!';
          _feedbackColor = GlimmerColors.cyanBright;
        });
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return;
          if (_secondsLeft > 1) {
            setState(() => _secondsLeft -= 1);
            if (_secondsLeft <= 5) {
              widget.audio.play('audio/tick.wav');
            }
          } else {
            _onTimeout();
          }
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusNode.requestFocus();
        });
      },
    );
  }

  void _submit() {
    if (_phase != _PromptPhase.answering) return;
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    final result = _matcher.match(_prompt, raw);
    switch (result) {
      case MatchHit(:final entry, :final wasFuzzy):
        _timer?.cancel();
        widget.audio.play(entry.tier.audioAsset);
        if (entry.tier == Tier.gem) {
          widget.audio.play('audio/glimmer.wav');
        }
        widget.audio.hapticMedium();

        final outcome = PromptOutcome(
          prompt: _prompt,
          userAnswer: raw,
          matchedEntry: entry,
        );
        _outcomes.add(outcome);
        setState(() {
          _totalScore += entry.tier.points;
          _phase = _PromptPhase.revealed;
          _currentOutcome = outcome;
          _feedbackText = wasFuzzy
              ? 'Accepted "${entry.display}"! +${entry.tier.points} pts'
              : '${entry.tier.label}! +${entry.tier.points} pts';
          _feedbackColor = entry.tier.color;
        });

      case MatchTypoHint():
        widget.audio.play('audio/typo.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Close! Check your spelling and try again.';
          _feedbackColor = GlimmerColors.gold;
        });

      case MatchMiss():
        widget.audio.play('audio/reject.wav');
        widget.audio.hapticLight();
        setState(() {
          _feedbackText = 'Not on the list — try another answer!';
          _feedbackColor = GlimmerColors.coral;
        });
        _controller.clear();
    }
  }

  Future<void> _next() async {
    widget.audio.play('audio/tap.wav');
    if (_index + 1 < widget.prompts.length) {
      setState(() => _index += 1);
      _startPrompt();
      return;
    }

    widget.audio.play('audio/results.wav');
    final summary = DiveSummary(
      mode: widget.mode,
      setId: widget.setId,
      title: widget.title,
      totalScore: _totalScore,
      maxScore: widget.prompts.length * 100,
      outcomes: List.unmodifiable(_outcomes),
      completedAt: DateTime.now(),
    );

    if (widget.mode == DiveMode.daily || widget.mode == DiveMode.archive) {
      await widget.progress.recordDailyDive(
        date: DateTime.now(),
        dayIndex: widget.dailyIndex ?? 0,
        score: _totalScore,
        gems: summary.gemsCount,
        countsForStreak: widget.countsForStreak,
      );
    } else {
      await widget.progress.recordSetDive(
        setId: widget.setId,
        score: _totalScore,
      );
    }

    if (!mounted) return;
    if (!widget.subscription.isPremium) {
      await widget.ads.showInterstitialIfReady();
    }
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          summary: summary,
          totalDivesCompleted: widget.progress.totalDivesCompleted,
          reviews: widget.reviews,
        ),
      ),
    );
  }

  String _pipAsset() {
    if (_phase == _PromptPhase.reading) {
      return 'assets/art/characters/pip/anim/pip_thinking.gif';
    }
    if (_phase == _PromptPhase.answering) {
      return widget.progress.selectedLook.idleGifAsset;
    }
    final outcome = _currentOutcome;
    if (outcome == null || !outcome.isHit) {
      return 'assets/art/characters/pip/anim/pip_out_of_air.gif';
    }
    return 'assets/art/characters/pip/anim/pip_celebrate.gif';
  }

  @override
  Widget build(BuildContext context) {
    final depthMeters = _totalScore * 10;
    final zone = OceanZone.forDepth(depthMeters);
    final maxBarSeconds =
        _phase == _PromptPhase.reading ? _readSeconds : _answerSeconds;
    final fraction = (_secondsLeft / maxBarSeconds).clamp(0.0, 1.0);

    return Scaffold(
      body: OceanScene(
        depthMeters: depthMeters,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Prompt ${_index + 1} of ${widget.prompts.length}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '$depthMeters m • ${zone.name}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: GlimmerColors.sky,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: GlimmerColors.trench.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '$_totalScore pts',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: GlimmerColors.gold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_phase != _PromptPhase.revealed) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: fraction,
                              minHeight: 10,
                              backgroundColor:
                                  GlimmerColors.abyss.withValues(alpha: 0.6),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _phase == _PromptPhase.reading
                                    ? GlimmerColors.sky
                                    : (_secondsLeft <= 5
                                        ? GlimmerColors.coral
                                        : GlimmerColors.cyanBright),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _phase == _PromptPhase.reading
                                ? 'Read the prompt… $_secondsLeft s'
                                : '$_secondsLeft seconds left',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: GlimmerColors.foam,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Center(
                          child: Image.asset(
                            _pipAsset(),
                            width: 96,
                            height: 96,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                Text(
                                  _prompt.theme.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w800,
                                    color: GlimmerColors.cyanBright,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _prompt.text,
                                  textAlign: TextAlign.center,
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_feedbackText != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              _feedbackText!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _feedbackColor,
                              ),
                            ),
                          ),
                        if (_phase == _PromptPhase.answering) ...[
                          TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: 'Type your answer…',
                              filled: true,
                              fillColor:
                                  GlimmerColors.abyss.withValues(alpha: 0.75),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: GlimmerColors.cyanBright,
                                ),
                              ),
                              suffixIcon: IconButton(
                                onPressed: _submit,
                                icon: const Icon(Icons.send_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _submit,
                            child: const Text('Submit Answer'),
                          ),
                        ],
                        if (_phase == _PromptPhase.revealed &&
                            _currentOutcome != null)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  if (_currentOutcome!.tier != null) ...[
                                    Image.asset(
                                      _currentOutcome!.tier!.badgeAsset,
                                      width: 64,
                                      height: 64,
                                      filterQuality: FilterQuality.none,
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  const Text(
                                    'THE GEM OF THIS PROMPT',
                                    style: TextStyle(
                                      fontSize: 11,
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w800,
                                      color: GlimmerColors.gold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _prompt.gem.display,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(color: GlimmerColors.gold),
                                  ),
                                  if (_prompt.fact.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _prompt.fact,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: GlimmerColors.sky,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  if (_currentOutcome!.timedOut &&
                                      _rewardAvailable) ...[
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: _useExtraAirReward,
                                        icon: const Icon(
                                            Icons.play_circle_outline_rounded),
                                        label: const Text(
                                            'Watch Ad for +15s Extra Air'),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: _next,
                                      child: Text(
                                        _index + 1 < widget.prompts.length
                                            ? 'Next Prompt'
                                            : 'See Dive Results',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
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
