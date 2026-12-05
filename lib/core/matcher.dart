import 'content.dart';
import 'normalize.dart';

sealed class MatchResult {
  const MatchResult();
}

class MatchHit extends MatchResult {
  final AnswerEntry entry;
  final bool wasFuzzy;
  const MatchHit(this.entry, {this.wasFuzzy = false});
}

class MatchTypoHint extends MatchResult {
  final String suggestion;
  const MatchTypoHint(this.suggestion);
}

class MatchMiss extends MatchResult {
  const MatchMiss();
}

class AnswerMatcher {
  const AnswerMatcher();

  MatchResult match(PromptItem prompt, String input) {
    final norm = normalizeAnswer(input);
    if (norm.isEmpty) return const MatchMiss();

    // 1. Exact normalized match across all entries (preferring highest tier if duplicate)
    final entries = prompt.allEntries;
    for (final entry in entries) {
      for (final alias in entry.aliases) {
        if (normalizeAnswer(alias) == norm) {
          return MatchHit(entry);
        }
      }
    }

    // 2. Plural / singular tolerance ('s' / 'es')
    for (final entry in entries) {
      for (final alias in entry.aliases) {
        final target = normalizeAnswer(alias);
        if (_isPluralVariant(norm, target)) {
          return MatchHit(entry);
        }
      }
    }

    // 3. Close typo check (Levenshtein <= 1 for >= 4 chars, or <= 2 for >= 7 chars)
    AnswerEntry? closestEntry;
    int bestDist = 999;
    for (final entry in entries) {
      for (final alias in entry.aliases) {
        final target = normalizeAnswer(alias);
        if (target.length < 4) continue;
        final d = _levenshtein(norm, target);
        final maxAllowed = target.length >= 7 ? 2 : 1;
        if (d <= maxAllowed && d < bestDist) {
          bestDist = d;
          closestEntry = entry;
        }
      }
    }

    if (closestEntry != null) {
      if (bestDist == 1 && norm.length >= 5) {
        return MatchHit(closestEntry, wasFuzzy: true);
      }
      return MatchTypoHint(closestEntry.display);
    }

    return const MatchMiss();
  }

  bool _isPluralVariant(String a, String b) {
    if (a == '${b}s' || '${a}s' == b) return true;
    if (a == '${b}es' || '${a}es' == b) return true;
    return false;
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = [
          curr[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }
}
