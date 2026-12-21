import 'package:equatable/equatable.dart';

enum LessonLevel {
  basic('Basic'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const LessonLevel(this.label);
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

  @override
  List<Object?> get props => <Object?>[id, title, level, isTense];
}
