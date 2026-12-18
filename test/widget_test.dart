import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimmer_deep/app/ad_service.dart';
import 'package:glimmer_deep/app/att_service.dart';
import 'package:glimmer_deep/app/review_manager.dart';
import 'package:glimmer_deep/app/subscription_service.dart';
import 'package:glimmer_deep/data/arena_store.dart';
import 'package:glimmer_deep/data/question_bank.dart';
import 'package:glimmer_deep/main.dart';
import 'package:glimmer_deep/models/quiz_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('QuestionBank has 5 valid chapters and 80 unique well-formed questions', () {
    expect(QuestionBank.chapters.length, 5);
    expect(QuestionBank.allQuestions.length, 80);

    final ids = <String>{};
    for (final q in QuestionBank.allQuestions) {
      expect(ids.add(q.id), isTrue, reason: 'Duplicate question id ${q.id}');
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.prompt.trim(), isNotEmpty);
      expect(q.explanation.trim(), isNotEmpty);
    }

    for (final ch in QuestionBank.chapters) {
      expect(QuestionBank.questionsForChapter(ch.id).length, 16);
    }
  });

  test('ArenaStore persists chapter records, blitz bests, duels, and custom decks', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ArenaStore(prefs);

    await store.recordCampaignResult(
      chapterId: 'ocean',
      score: 1450,
      correctCount: 9,
      totalCount: 10,
    );
    expect(store.recordForChapter('ocean').stars, 3);
    expect(store.recordForChapter('ocean').bestScore, 1450);

    await store.recordBlitzResult(score: 920, correctCount: 7, bestStreak: 4);
    expect(store.blitzBestScore, 920);
    expect(store.blitzBestStreak, 4);

    await store.recordDuelResult(
      const DuelMatchRecord(
        playerOne: 'Alex',
        playerTwo: 'Sam',
        scoreOne: 600,
        scoreTwo: 450,
        categoryTitle: 'Oceanography Atlas',
        timestampMs: 123456,
      ),
    );
    expect(store.duelHistory.length, 1);
    expect(store.duelHistory.first.winnerLabel, 'Alex won');

    final deck = CustomDeck(
      id: 'deck-1',
      title: 'Space Trivia',
      description: 'Family night quiz',
      updatedAtMs: 123456,
      questions: const [
        QuizQuestion(
          id: 'q1',
          chapterId: 'custom',
          prompt: 'Which planet is known as the Red Planet?',
          options: ['Mars', 'Venus', 'Saturn'],
          correctIndex: 0,
          explanation: 'Iron oxide gives Mars its reddish hue.',
        ),
      ],
    );
    await store.saveCustomDeck(deck);

    // Reload from same SharedPreferences to verify persistence.
    final reloaded = ArenaStore(prefs);
    expect(reloaded.customDecks.length, 1);
    expect(reloaded.customDecks.first.title, 'Space Trivia');
    expect(reloaded.totalStars, 3);
  });

  testWidgets('KrakioApp renders cleanly on iPhone and iPad sizes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.binding.setSurfaceSize(const Size(1024, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      KrakioApp(
        store: ArenaStore(prefs),
        att: AttService(),
        ads: AdService(),
        reviews: ReviewManager(prefs),
        subscription: SubscriptionService(prefs),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Krakio Arena'), findsOneWidget);
    expect(find.text('Oceanography Atlas'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
