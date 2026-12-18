import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_models.dart';

class ArenaStore extends ChangeNotifier {
  static const String _kChapterRecords = 'krakio_chapter_records_v2';
  static const String _kBlitzBest = 'krakio_blitz_best_v2';
  static const String _kBlitzBestStreak = 'krakio_blitz_streak_v2';
  static const String _kTotalGames = 'krakio_total_games_v2';
  static const String _kTotalCorrect = 'krakio_total_correct_v2';
  static const String _kDuelHistory = 'krakio_duel_history_v2';
  static const String _kCustomDecks = 'krakio_custom_decks_v2';
  static const String _kHaptics = 'krakio_haptics_v2';

  final SharedPreferences _prefs;

  Map<String, ChapterRecord> _chapterRecords = {};
  List<DuelMatchRecord> _duelHistory = [];
  List<CustomDeck> _customDecks = [];
  int _blitzBestScore = 0;
  int _blitzBestStreak = 0;
  int _totalGamesPlayed = 0;
  int _totalCorrectAnswers = 0;
  bool _hapticsEnabled = true;

  ArenaStore(this._prefs) {
    _load();
  }

  Map<String, ChapterRecord> get chapterRecords =>
      Map.unmodifiable(_chapterRecords);
  List<DuelMatchRecord> get duelHistory => List.unmodifiable(_duelHistory);
  List<CustomDeck> get customDecks => List.unmodifiable(_customDecks);
  int get blitzBestScore => _blitzBestScore;
  int get blitzBestStreak => _blitzBestStreak;
  int get totalGamesPlayed => _totalGamesPlayed;
  int get totalCorrectAnswers => _totalCorrectAnswers;
  bool get hapticsEnabled => _hapticsEnabled;

  int get totalStars =>
      _chapterRecords.values.fold(0, (sum, r) => sum + r.stars);

  ChapterRecord recordForChapter(String chapterId) =>
      _chapterRecords[chapterId] ?? const ChapterRecord();

  void _load() {
    _blitzBestScore = _prefs.getInt(_kBlitzBest) ?? 0;
    _blitzBestStreak = _prefs.getInt(_kBlitzBestStreak) ?? 0;
    _totalGamesPlayed = _prefs.getInt(_kTotalGames) ?? 0;
    _totalCorrectAnswers = _prefs.getInt(_kTotalCorrect) ?? 0;
    _hapticsEnabled = _prefs.getBool(_kHaptics) ?? true;

    final rawRecords = _prefs.getString(_kChapterRecords);
    if (rawRecords != null) {
      try {
        final decoded = jsonDecode(rawRecords) as Map<String, dynamic>;
        _chapterRecords = decoded.map(
          (k, v) => MapEntry(k, ChapterRecord.fromJson(v as Map<String, dynamic>)),
        );
      } catch (_) {
        _chapterRecords = {};
      }
    }

    final rawDuels = _prefs.getString(_kDuelHistory);
    if (rawDuels != null) {
      try {
        final decoded = jsonDecode(rawDuels) as List<dynamic>;
        _duelHistory = decoded
            .map((e) => DuelMatchRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _duelHistory = [];
      }
    }

    final rawDecks = _prefs.getString(_kCustomDecks);
    if (rawDecks != null) {
      try {
        final decoded = jsonDecode(rawDecks) as List<dynamic>;
        _customDecks = decoded
            .map((e) => CustomDeck.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _customDecks = [];
      }
    }
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _prefs.setBool(_kHaptics, value);
    notifyListeners();
  }

  Future<void> recordCampaignResult({
    required String chapterId,
    required int score,
    required int correctCount,
    required int totalCount,
  }) async {
    final ratio = totalCount == 0 ? 0.0 : correctCount / totalCount;
    final earnedStars = ratio >= 0.9
        ? 3
        : ratio >= 0.65
            ? 2
            : ratio >= 0.4
                ? 1
                : 0;

    final prev = recordForChapter(chapterId);
    _chapterRecords[chapterId] = ChapterRecord(
      bestScore: score > prev.bestScore ? score : prev.bestScore,
      stars: earnedStars > prev.stars ? earnedStars : prev.stars,
      plays: prev.plays + 1,
    );
    _totalGamesPlayed += 1;
    _totalCorrectAnswers += correctCount;

    await _prefs.setString(
      _kChapterRecords,
      jsonEncode(_chapterRecords.map((k, v) => MapEntry(k, v.toJson()))),
    );
    await _prefs.setInt(_kTotalGames, _totalGamesPlayed);
    await _prefs.setInt(_kTotalCorrect, _totalCorrectAnswers);
    notifyListeners();
  }

  Future<void> recordBlitzResult({
    required int score,
    required int correctCount,
    required int bestStreak,
  }) async {
    if (score > _blitzBestScore) _blitzBestScore = score;
    if (bestStreak > _blitzBestStreak) _blitzBestStreak = bestStreak;
    _totalGamesPlayed += 1;
    _totalCorrectAnswers += correctCount;

    await _prefs.setInt(_kBlitzBest, _blitzBestScore);
    await _prefs.setInt(_kBlitzBestStreak, _blitzBestStreak);
    await _prefs.setInt(_kTotalGames, _totalGamesPlayed);
    await _prefs.setInt(_kTotalCorrect, _totalCorrectAnswers);
    notifyListeners();
  }

  Future<void> recordDuelResult(DuelMatchRecord record) async {
    _duelHistory = [record, ..._duelHistory].take(15).toList();
    _totalGamesPlayed += 1;
    await _prefs.setString(
      _kDuelHistory,
      jsonEncode(_duelHistory.map((e) => e.toJson()).toList()),
    );
    await _prefs.setInt(_kTotalGames, _totalGamesPlayed);
    notifyListeners();
  }

  Future<void> saveCustomDeck(CustomDeck deck) async {
    final idx = _customDecks.indexWhere((d) => d.id == deck.id);
    if (idx >= 0) {
      _customDecks[idx] = deck;
    } else {
      _customDecks = [deck, ..._customDecks];
    }
    await _prefs.setString(
      _kCustomDecks,
      jsonEncode(_customDecks.map((d) => d.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> deleteCustomDeck(String deckId) async {
    _customDecks.removeWhere((d) => d.id == deckId);
    await _prefs.setString(
      _kCustomDecks,
      jsonEncode(_customDecks.map((d) => d.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> resetProgress() async {
    _chapterRecords = {};
    _duelHistory = [];
    _blitzBestScore = 0;
    _blitzBestStreak = 0;
    _totalGamesPlayed = 0;
    _totalCorrectAnswers = 0;

    await _prefs.remove(_kChapterRecords);
    await _prefs.remove(_kDuelHistory);
    await _prefs.remove(_kBlitzBest);
    await _prefs.remove(_kBlitzBestStreak);
    await _prefs.remove(_kTotalGames);
    await _prefs.remove(_kTotalCorrect);
    notifyListeners();
  }
}
