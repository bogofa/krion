import 'package:flutter/material.dart';

enum QuestionKind { multipleChoice, trueFalse }

enum QuestionDifficulty { easy, medium, hard }

class QuizQuestion {
  final String id;
  final String chapterId;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final QuestionKind kind;
  final QuestionDifficulty difficulty;

  const QuizQuestion({
    required this.id,
    required this.chapterId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.kind = QuestionKind.multipleChoice,
    this.difficulty = QuestionDifficulty.medium,
  });

  int get basePoints => switch (difficulty) {
    QuestionDifficulty.easy => 100,
    QuestionDifficulty.medium => 150,
    QuestionDifficulty.hard => 220,
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'chapterId': chapterId,
    'prompt': prompt,
    'options': options,
    'correctIndex': correctIndex,
    'explanation': explanation,
    'kind': kind.name,
    'difficulty': difficulty.name,
  };

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final options = (json['options'] as List<dynamic>).cast<String>();
    return QuizQuestion(
      id: json['id'] as String,
      chapterId: json['chapterId'] as String? ?? 'custom',
      prompt: json['prompt'] as String,
      options: options,
      correctIndex: (json['correctIndex'] as num).toInt(),
      explanation: json['explanation'] as String? ?? '',
      kind: QuestionKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => options.length == 2
            ? QuestionKind.trueFalse
            : QuestionKind.multipleChoice,
      ),
      difficulty: QuestionDifficulty.values.firstWhere(
        (d) => d.name == json['difficulty'],
        orElse: () => QuestionDifficulty.medium,
      ),
    );
  }
}

class QuizChapter {
  final String id;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final IconData icon;
  final Color accentColor;
  final Color secondaryColor;

  const QuizChapter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.icon,
    required this.accentColor,
    required this.secondaryColor,
  });
}

class CustomDeck {
  final String id;
  final String title;
  final String description;
  final List<QuizQuestion> questions;
  final int updatedAtMs;

  const CustomDeck({
    required this.id,
    required this.title,
    required this.description,
    required this.questions,
    required this.updatedAtMs,
  });

  CustomDeck copyWith({
    String? title,
    String? description,
    List<QuizQuestion>? questions,
    int? updatedAtMs,
  }) {
    return CustomDeck(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      questions: questions ?? this.questions,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'questions': questions.map((q) => q.toJson()).toList(),
    'updatedAtMs': updatedAtMs,
  };

  factory CustomDeck.fromJson(Map<String, dynamic> json) {
    final raw = (json['questions'] as List<dynamic>? ?? const []);
    return CustomDeck(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      questions: raw
          .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChapterRecord {
  final int bestScore;
  final int stars;
  final int plays;

  const ChapterRecord({
    this.bestScore = 0,
    this.stars = 0,
    this.plays = 0,
  });

  Map<String, dynamic> toJson() => {
    'bestScore': bestScore,
    'stars': stars,
    'plays': plays,
  };

  factory ChapterRecord.fromJson(Map<String, dynamic> json) => ChapterRecord(
    bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
    stars: (json['stars'] as num?)?.toInt() ?? 0,
    plays: (json['plays'] as num?)?.toInt() ?? 0,
  );
}

class DuelMatchRecord {
  final String playerOne;
  final String playerTwo;
  final int scoreOne;
  final int scoreTwo;
  final String categoryTitle;
  final int timestampMs;

  const DuelMatchRecord({
    required this.playerOne,
    required this.playerTwo,
    required this.scoreOne,
    required this.scoreTwo,
    required this.categoryTitle,
    required this.timestampMs,
  });

  String get winnerLabel {
    if (scoreOne > scoreTwo) return '$playerOne won';
    if (scoreTwo > scoreOne) return '$playerTwo won';
    return 'Draw';
  }

  Map<String, dynamic> toJson() => {
    'playerOne': playerOne,
    'playerTwo': playerTwo,
    'scoreOne': scoreOne,
    'scoreTwo': scoreTwo,
    'categoryTitle': categoryTitle,
    'timestampMs': timestampMs,
  };

  factory DuelMatchRecord.fromJson(Map<String, dynamic> json) =>
      DuelMatchRecord(
        playerOne: json['playerOne'] as String? ?? 'Player 1',
        playerTwo: json['playerTwo'] as String? ?? 'Player 2',
        scoreOne: (json['scoreOne'] as num?)?.toInt() ?? 0,
        scoreTwo: (json['scoreTwo'] as num?)?.toInt() ?? 0,
        categoryTitle: json['categoryTitle'] as String? ?? 'Mixed',
        timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
      );
}
