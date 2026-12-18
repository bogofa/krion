import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/ad_service.dart';
import '../../app/subscription_service.dart';
import '../../data/arena_store.dart';
import '../../data/question_bank.dart';
import '../../models/quiz_models.dart';
import '../arena_theme.dart';
import '../widgets/sonar_backdrop.dart';

class BlitzScreen extends StatefulWidget {
  final ArenaStore store;
  final AdService ads;
  final SubscriptionService subscription;

  const BlitzScreen({
    super.key,
    required this.store,
    required this.ads,
    required this.subscription,
  });

  @override
  State<BlitzScreen> createState() => _BlitzScreenState();
}

class _BlitzScreenState extends State<BlitzScreen> {
  static const int _initialSeconds = 60;

  late final List<QuizQuestion> _queue;
  int _index = 0;
  int _secondsLeft = _initialSeconds;
  int _score = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  String? _bonusFlash;
  bool _finished = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _queue = List<QuizQuestion>.from(QuestionBank.allQuestions)
      ..shuffle(math.Random());
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        _finish();
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  QuizQuestion get _question => _queue[_index % _queue.length];

  Future<void> _finish() async {
    if (_finished) return;
    _timer?.cancel();
    await widget.store.recordBlitzResult(
      score: _score,
      correctCount: _correct,
      bestStreak: _bestStreak,
    );
    if (!widget.subscription.isPremium) {
      await widget.ads.showInterstitialIfReady();
    }
    if (mounted) {
      setState(() {
        _secondsLeft = 0;
        _finished = true;
      });
    }
  }

  void _answer(int idx) {
    if (_finished) return;
    final isRight = idx == _question.correctIndex;
    setState(() {
      if (isRight) {
        _correct += 1;
        _streak += 1;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _score += 100 + (_streak - 1) * 30;
        if (_streak % 3 == 0) {
          _secondsLeft += 3;
          _bonusFlash = '+3s Streak Bonus!';
        } else {
          _bonusFlash = null;
        }
      } else {
        _streak = 0;
        _bonusFlash = null;
      }
      _index += 1;
    });
    if (widget.store.hapticsEnabled) {
      isRight ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SonarBackdrop(
        accent: ArenaTheme.coral,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _finished ? _buildSummary(context) : _buildActive(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActive(BuildContext context) {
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
              ),
              Text('60s Blitz', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: (_secondsLeft <= 10 ? ArenaTheme.coral : ArenaTheme.sky)
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_secondsLeft}s',
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _secondsLeft <= 10 ? ArenaTheme.coral : ArenaTheme.sky,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Score: $_score',
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 18,
                  color: ArenaTheme.amber,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                'Streak: ${_streak}x',
                style: const TextStyle(
                  color: ArenaTheme.teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (_bonusFlash != null)
                Text(
                  _bonusFlash!,
                  style: const TextStyle(
                    color: ArenaTheme.mint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _question.prompt,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.32),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                for (var i = 0; i < _question.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => _answer(i),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: ArenaTheme.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ArenaTheme.borderSubtle),
                        ),
                        child: Text(
                          _question.options[i],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bolt_rounded, size: 64, color: ArenaTheme.coral),
          const SizedBox(height: 12),
          Text('Blitz Complete!', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MiniStat(label: 'Score', value: '$_score'),
                  _MiniStat(label: 'Correct', value: '$_correct'),
                  _MiniStat(label: 'Best Streak', value: '${_bestStreak}x'),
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
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => BlitzScreen(
                          store: widget.store,
                          ads: widget.ads,
                          subscription: widget.subscription,
                        ),
                      ),
                    );
                  },
                  child: const Text('Run Again'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 22,
            color: ArenaTheme.amber,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: ArenaTheme.textSecondary)),
      ],
    );
  }
}
