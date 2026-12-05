import 'package:flutter_test/flutter_test.dart';
import 'package:glimmer_deep/core/content.dart';
import 'package:glimmer_deep/core/matcher.dart';
import 'package:glimmer_deep/core/normalize.dart';
import 'package:glimmer_deep/core/tiers.dart';
import 'package:glimmer_deep/data/content_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizeAnswer strips articles, diacritics, and punctuation', () {
    expect(normalizeAnswer('  The Kākāpō! '), 'kakapo');
    expect(normalizeAnswer("Pallas's Cat"), 'pallass cat');
  });

  test('AnswerMatcher matches exact, alias, plural, and typo', () {
    final prompt = PromptItem.fromJson({
      'id': 'n-wild-cats',
      'theme': 'nature',
      'text': 'Name a species of wild cat.',
      'gem': "Pallas's cat|Pallas cat|manul",
      'fact': 'Test fact',
      'tiers': {
        'bubble': 'Tiger; Lion',
        'shoal': 'Cheetah',
      },
    });
    const matcher = AnswerMatcher();

    final gemHit = matcher.match(prompt, 'manul');
    expect(gemHit, isA<MatchHit>());
    expect((gemHit as MatchHit).entry.tier, Tier.gem);

    final pluralHit = matcher.match(prompt, 'tigers');
    expect(pluralHit, isA<MatchHit>());
    expect((pluralHit as MatchHit).entry.tier, Tier.bubble);

    final fuzzyHit = matcher.match(prompt, 'cheetahs');
    expect(fuzzyHit, isA<MatchHit>());
    expect((fuzzyHit as MatchHit).entry.tier, Tier.shoal);

    final miss = matcher.match(prompt, 'elephant');
    expect(miss, isA<MatchMiss>());
  });

  test('ContentLibrary loads bundled sets and prompts cleanly', () async {
    final library = await ContentLibrary.load();
    expect(library.manifest.daily.length, 115);
    expect(library.manifest.endless.length, 23);
    expect(library.manifest.themes.length, 7);
    expect(library.dailyPromptsForIndex(0).length, 7);
    expect(library.endlessPromptsForIndex(0).length, 7);
  });
}
