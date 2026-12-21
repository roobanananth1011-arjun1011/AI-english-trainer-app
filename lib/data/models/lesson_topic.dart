import 'package:equatable/equatable.dart';

enum LessonLevel {
  basic('Basic'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const LessonLevel(this.label);
  final String label;
}

enum TenseTimeGroup {
  present('Present'),
  past('Past'),
  future('Future');

  const TenseTimeGroup(this.label);
  final String label;
}

/// One English example pair inside a lesson topic.
class LessonExample extends Equatable {
  const LessonExample({
    required this.sentence,
    required this.tamilMeaning,
    this.note,
  });

  final String sentence;
  final String tamilMeaning;
  final String? note;

  @override
  List<Object?> get props => <Object?>[sentence, tamilMeaning, note];
}

/// One sentence structure row (+, −, ?, ?−) inside a tense deep-dive.
class TenseFormRow extends Equatable {
  const TenseFormRow({
    required this.label,
    required this.symbol,
    required this.formula,
    required this.example,
    required this.tamilMeaning,
  });

  final String label;
  final String symbol;
  final String formula;
  final String example;
  final String tamilMeaning;

  @override
  List<Object?> get props => <Object?>[label, symbol, formula, example];
}

/// Multiple-choice quiz question embedded inside every tense lesson.
class TenseQuizQuestion extends Equatable {
  const TenseQuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.tamilExplanation,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String tamilExplanation;

  @override
  List<Object?> get props => <Object?>[prompt, options, correctIndex];
}

/// Deep-dive learning data attached to each of the 12 English tenses.
class TenseDetails extends Equatable {
  const TenseDetails({
    required this.timeGroup,
    required this.aspectLabel,
    required this.shortFormula,
    required this.tamilEndingClue,
    required this.timelinePosition,
    required this.timelineCaption,
    required this.whenToUse,
    required this.forms,
    required this.quiz,
  });

  final TenseTimeGroup timeGroup;
  final String aspectLabel;
  final String shortFormula;
  final String tamilEndingClue;

  /// Normalized position on a Past (0.0) → Now (0.5) → Future (1.0) bar.
  final double timelinePosition;
  final String timelineCaption;
  final List<String> whenToUse;
  final List<TenseFormRow> forms;
  final List<TenseQuizQuestion> quiz;

  @override
  List<Object?> get props => <Object?>[
    timeGroup,
    aspectLabel,
    shortFormula,
    tamilEndingClue,
    forms,
    quiz,
  ];
}

/// A structured lesson covering Basic → Advanced English & all 12 Tenses.
class LessonTopic extends Equatable {
  const LessonTopic({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.formula,
    required this.summary,
    required this.tamilExplanation,
    required this.signalWords,
    required this.commonMistake,
    required this.correctVersion,
    required this.examples,
    required this.practicePrompt,
    this.isTense = false,
    this.tenseDetails,
  });

  final String id;
  final String title;
  final String category;
  final LessonLevel level;
  final String formula;
  final String summary;
  final String tamilExplanation;
  final List<String> signalWords;
  final String commonMistake;
  final String correctVersion;
  final List<LessonExample> examples;
  final String practicePrompt;
  final bool isTense;
  final TenseDetails? tenseDetails;

  @override
  List<Object?> get props => <Object?>[id, title, level, isTense];
}
