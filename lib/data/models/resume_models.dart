import 'package:equatable/equatable.dart';

import 'mistake_record.dart';

/// Structured information extracted from an uploaded PDF/TXT or pasted resume.
class ParsedResume extends Equatable {
  const ParsedResume({
    required this.fileName,
    required this.rawText,
    required this.candidateName,
    required this.detectedRole,
    required this.experienceSummary,
    required this.skills,
    required this.projects,
    required this.experienceHighlights,
    required this.education,
    required this.questions,
    this.questionBank = const <ResumeInterviewQuestion>[],
    required this.analyzedAt,
  });

  final String fileName;
  final String rawText;
  final String candidateName;
  final String detectedRole;
  final String experienceSummary;
  final List<String> skills;
  final List<String> projects;
  final List<String> experienceHighlights;
  final String education;

  /// The 30 shuffled questions for the active interview session (Q1 Self Intro).
  final List<ResumeInterviewQuestion> questions;

  /// The full 150-question resume-tailored bank generated for this resume.
  final List<ResumeInterviewQuestion> questionBank;
  final DateTime analyzedAt;

  @override
  List<Object?> get props => <Object?>[
    fileName,
    candidateName,
    detectedRole,
    experienceSummary,
    skills,
    projects,
    education,
    questions,
    questionBank,
  ];
}

/// A single tailored interview question generated from the uploaded resume.
/// Question 1 (`index == 0`) is ALWAYS Self-Introduction.
class ResumeInterviewQuestion extends Equatable {
  const ResumeInterviewQuestion({
    required this.index,
    required this.category,
    required this.question,
    required this.focusKeyword,
    required this.tip,
    required this.tamilTip,
    required this.modelAnswerHint,
  });

  final int index;
  final String category;
  final String question;
  final String focusKeyword;
  final String tip;
  final String tamilTip;
  final String modelAnswerHint;

  @override
  List<Object?> get props => <Object?>[index, category, question, focusKeyword];
}

/// Per-question evaluation inside the completed resume interview report.
class InterviewQuestionReview extends Equatable {
  const InterviewQuestionReview({
    required this.questionIndex,
    required this.category,
    required this.question,
    required this.userAnswer,
    required this.scoreOutOf10,
    required this.feedback,
    required this.betterWay,
    required this.tamilTip,
    required this.mistakes,
  });

  final int questionIndex;
  final String category;
  final String question;
  final String userAnswer;
  final int scoreOutOf10;
  final String feedback;
  final String betterWay;
  final String tamilTip;
  final List<MistakeRecord> mistakes;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'questionIndex': questionIndex,
    'category': category,
    'question': question,
    'userAnswer': userAnswer,
    'scoreOutOf10': scoreOutOf10,
    'feedback': feedback,
    'betterWay': betterWay,
    'tamilTip': tamilTip,
    'mistakes': mistakes.map((m) => m.toJson()).toList(),
  };

  factory InterviewQuestionReview.fromJson(Map<String, dynamic> json) {
    return InterviewQuestionReview(
      questionIndex: (json['questionIndex'] as num?)?.toInt() ?? 0,
      category: (json['category'] as String?) ?? 'Interview',
      question: (json['question'] as String?) ?? '',
      userAnswer: (json['userAnswer'] as String?) ?? '',
      scoreOutOf10: (json['scoreOutOf10'] as num?)?.toInt() ?? 0,
      feedback: (json['feedback'] as String?) ?? '',
      betterWay: (json['betterWay'] as String?) ?? '',
      tamilTip: (json['tamilTip'] as String?) ?? '',
      mistakes: ((json['mistakes'] as List<dynamic>?) ?? const <dynamic>[])
          .map((item) => MistakeRecord.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    questionIndex,
    category,
    question,
    userAnswer,
    scoreOutOf10,
    feedback,
    mistakes,
  ];
}

/// A ready-to-speak upgraded line suggested at the end of an interview to
/// replace a mistake or strengthen a short/weak answer.
class ImproveLineSuggestion extends Equatable {
  const ImproveLineSuggestion({
    required this.questionLabel,
    required this.originalLine,
    required this.improvedLine,
    required this.reason,
    required this.tamilTip,
    required this.isGrammarFix,
  });

  final String questionLabel;
  final String originalLine;
  final String improvedLine;
  final String reason;
  final String tamilTip;
  final bool isGrammarFix;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'questionLabel': questionLabel,
    'originalLine': originalLine,
    'improvedLine': improvedLine,
    'reason': reason,
    'tamilTip': tamilTip,
    'isGrammarFix': isGrammarFix,
  };

  factory ImproveLineSuggestion.fromJson(Map<String, dynamic> json) {
    return ImproveLineSuggestion(
      questionLabel: (json['questionLabel'] as String?) ?? '',
      originalLine: (json['originalLine'] as String?) ?? '',
      improvedLine: (json['improvedLine'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      tamilTip: (json['tamilTip'] as String?) ?? '',
      isGrammarFix: (json['isGrammarFix'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    questionLabel,
    originalLine,
    improvedLine,
    reason,
    tamilTip,
    isGrammarFix,
  ];
}

/// Complete post-interview score report calculated when a resume interview ends.
class ResumeInterviewReport extends Equatable {
  const ResumeInterviewReport({
    required this.reportId,
    required this.resumeFileName,
    required this.detectedRole,
    required this.overallScore,
    required this.grammarScore,
    required this.clarityScore,
    required this.relevanceScore,
    required this.confidenceScore,
    required this.gradeLabel,
    required this.summaryVerdict,
    required this.strengths,
    required this.improvements,
    required this.questionReviews,
    required this.allMistakes,
    this.improveLines = const <ImproveLineSuggestion>[],
    required this.completedAt,
  });

  final String reportId;
  final String resumeFileName;
  final String detectedRole;
  final int overallScore;
  final int grammarScore;
  final int clarityScore;
  final int relevanceScore;
  final int confidenceScore;
  final String gradeLabel;
  final String summaryVerdict;
  final List<String> strengths;
  final List<String> improvements;
  final List<InterviewQuestionReview> questionReviews;
  final List<MistakeRecord> allMistakes;
  final List<ImproveLineSuggestion> improveLines;
  final DateTime completedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'reportId': reportId,
    'resumeFileName': resumeFileName,
    'detectedRole': detectedRole,
    'overallScore': overallScore,
    'grammarScore': grammarScore,
    'clarityScore': clarityScore,
    'relevanceScore': relevanceScore,
    'confidenceScore': confidenceScore,
    'gradeLabel': gradeLabel,
    'summaryVerdict': summaryVerdict,
    'strengths': strengths,
    'improvements': improvements,
    'questionReviews': questionReviews.map((q) => q.toJson()).toList(),
    'allMistakes': allMistakes.map((m) => m.toJson()).toList(),
    'improveLines': improveLines.map((l) => l.toJson()).toList(),
    'completedAt': completedAt.toIso8601String(),
  };

  factory ResumeInterviewReport.fromJson(Map<String, dynamic> json) {
    return ResumeInterviewReport(
      reportId: (json['reportId'] as String?) ?? '',
      resumeFileName: (json['resumeFileName'] as String?) ?? 'Resume',
      detectedRole: (json['detectedRole'] as String?) ?? 'Candidate',
      overallScore: (json['overallScore'] as num?)?.toInt() ?? 0,
      grammarScore: (json['grammarScore'] as num?)?.toInt() ?? 0,
      clarityScore: (json['clarityScore'] as num?)?.toInt() ?? 0,
      relevanceScore: (json['relevanceScore'] as num?)?.toInt() ?? 0,
      confidenceScore: (json['confidenceScore'] as num?)?.toInt() ?? 0,
      gradeLabel: (json['gradeLabel'] as String?) ?? 'Needs Practice',
      summaryVerdict: (json['summaryVerdict'] as String?) ?? '',
      strengths: ((json['strengths'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      improvements:
          ((json['improvements'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => e.toString())
              .toList(),
      questionReviews:
          ((json['questionReviews'] as List<dynamic>?) ?? const <dynamic>[])
              .map(
                (item) => InterviewQuestionReview.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
      allMistakes:
          ((json['allMistakes'] as List<dynamic>?) ?? const <dynamic>[])
              .map((item) => MistakeRecord.fromJson(item as Map<String, dynamic>))
              .toList(),
      improveLines:
          ((json['improveLines'] as List<dynamic>?) ?? const <dynamic>[])
              .map(
                (item) => ImproveLineSuggestion.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
      completedAt:
          DateTime.tryParse((json['completedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    reportId,
    resumeFileName,
    detectedRole,
    overallScore,
    questionReviews,
    allMistakes,
    improveLines,
    completedAt,
  ];
}
