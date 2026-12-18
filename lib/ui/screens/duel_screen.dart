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

class DuelScreen extends StatefulWidget {
  final String playerOne;
  final String playerTwo;
  final String categoryTitle;
  final List<QuizQuestion> pool;
  final ArenaStore store;
  final AdService ads;
  final SubscriptionService subscription;

  const DuelScreen({
    super.key,
    required this.playerOne,
    required this.playerTwo,
    required this.categoryTitle,
    required this.pool,
    required this.store,
    required this.ads,
    required this.subscription,
  });

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  static const int _questionsPerPlayer = 5;

  late final List<QuizQuestion> _deck;
  int _turn = 0; // 0..9 alternating P1, P2
  int _scoreOne = 0;
  int _scoreTwo = 0;
  bool _awaitingHandoff = true;
  int? _selectedOption;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final copy = List<QuizQuestion>.from(widget.pool)..shuffle(math.Random());
    _deck = copy.take(math.min(_questionsPerPlayer * 2, copy.length)).toList();
    if (_deck.isEmpty) {
      _deck.addAll(QuestionBank.allQuestions.take(10));
    }
  }

  bool get _isPlayerOneTurn => _turn.isEven;
  String get _activePlayer => _isPlayerOneTurn ? widget.playerOne : widget.playerTwo;
  Color get _activeColor => _isPlayerOneTurn ? ArenaTheme.teal : ArenaTheme.amber;
  QuizQuestion get _question => _deck[_turn];

  void _pick(int idx) {
    if (_selectedOption != null) return;
    final correct = idx == _question.correctIndex;
    setState(() {
      _selectedOption = idx;
      if (correct) {
        if (_isPlayerOneTurn) {
          _scoreOne += _question.basePoints;
        } else {
          _scoreTwo += _question.basePoints;
        }
      }
    });
    if (widget.store.hapticsEnabled) {
      correct ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
  }

  Future<void> _nextTurn() async {
    if (_turn + 1 >= _deck.length) {
      await widget.store.recordDuelResult(
        DuelMatchRecord(
          playerOne: widget.playerOne,
          playerTwo: widget.playerTwo,
          scoreOne: _scoreOne,
          scoreTwo: _scoreTwo,
          categoryTitle: widget.categoryTitle,
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      if (!widget.subscription.isPremium) {
        await widget.ads.showInterstitialIfReady();
      }
      if (mounted) setState(() => _finished = true);
      return;
    }

    setState(() {
      _turn += 1;
      _selectedOption = null;
      _awaitingHandoff = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SonarBackdrop(
        accent: _activeColor,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _finished
                  ? _buildResults(context)
                  : _awaitingHandoff
                      ? _buildHandoff(context)
                      : _buildTurn(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScoreBar() {
    final total = math.max(1, _scoreOne + _scoreTwo);
    final p1Flex = math.max(1, ((_scoreOne / total) * 100).round());
    final p2Flex = math.max(1, 100 - p1Flex);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.playerOne,
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          color: ArenaTheme.teal,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '$_scoreOne pts',
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Round ${(_turn ~/ 2) + 1}/${_deck.length ~/ 2}',
                  style: const TextStyle(
                    color: ArenaTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        widget.playerTwo,
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          color: ArenaTheme.amber,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '$_scoreTwo pts',
                        style: const TextStyle(
                          fontFamily: 'Fredoka',
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Expanded(
                    flex: p1Flex,
                    child: Container(height: 7, color: ArenaTheme.teal),
                  ),
                  Expanded(
                    flex: p2Flex,
                    child: Container(height: 7, color: ArenaTheme.amber),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHandoff(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
              Text(
                'Pass & Play Duel',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildScoreBar(),
          const Spacer(),
          Icon(Icons.swap_horiz_rounded, size: 64, color: _activeColor),
          const SizedBox(height: 16),
          Text(
            'Pass device to',
            style: const TextStyle(color: ArenaTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            _activePlayer,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: _activeColor,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => setState(() => _awaitingHandoff = false),
            style: FilledButton.styleFrom(backgroundColor: _activeColor),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text('I’m $_activePlayer — Reveal Question'),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildTurn(BuildContext context) {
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
              Text(
                '$_activePlayer’s Turn',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: _activeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildScoreBar(),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _question.prompt,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  height: 1.32,
                ),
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
                      onTap: _selectedOption == null ? () => _pick(i) : null,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: _optionBg(i),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _optionBorder(i), width: 1.4),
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
                if (_selectedOption != null && _question.explanation.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ArenaTheme.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _question.explanation,
                      style: const TextStyle(color: ArenaTheme.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          if (_selectedOption != null)
            FilledButton.icon(
              onPressed: _nextTurn,
              style: FilledButton.styleFrom(backgroundColor: _activeColor),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                _turn + 1 >= _deck.length ? 'See Winner' : 'Next Turn',
              ),
            ),
        ],
      ),
    );
  }

  Color _optionBorder(int i) {
    if (_selectedOption == null) return ArenaTheme.borderSubtle;
    if (i == _question.correctIndex) return ArenaTheme.mint;
    if (i == _selectedOption) return ArenaTheme.coral;
    return ArenaTheme.borderSubtle.withValues(alpha: 0.4);
  }

  Color _optionBg(int i) {
    if (_selectedOption == null) return ArenaTheme.bgCard;
    if (i == _question.correctIndex) return ArenaTheme.mint.withValues(alpha: 0.16);
    if (i == _selectedOption) return ArenaTheme.coral.withValues(alpha: 0.16);
    return ArenaTheme.bgSurface.withValues(alpha: 0.5);
  }

  Widget _buildResults(BuildContext context) {
    final headline = _scoreOne > _scoreTwo
        ? '${widget.playerOne} Wins!'
        : _scoreTwo > _scoreOne
            ? '${widget.playerTwo} Wins!'
            : 'It’s a Tie!';

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events_rounded, size: 68, color: ArenaTheme.amber),
          const SizedBox(height: 14),
          Text(headline, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          Text(
            widget.categoryTitle,
            style: const TextStyle(color: ArenaTheme.textSecondary),
          ),
          const SizedBox(height: 22),
          _buildScoreBar(),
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
                  child: const Text('Done'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => DuelScreen(
                          playerOne: widget.playerOne,
                          playerTwo: widget.playerTwo,
                          categoryTitle: widget.categoryTitle,
                          pool: widget.pool,
                          store: widget.store,
                          ads: widget.ads,
                          subscription: widget.subscription,
                        ),
                      ),
                    );
                  },
                  child: const Text('Rematch'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
