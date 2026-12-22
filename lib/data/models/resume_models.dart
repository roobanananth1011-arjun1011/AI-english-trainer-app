import 'package:equatable/equatable.dart';

import 'mistake_record.dart';

/// Interview run style chosen before launching the live voice screen.
enum InterviewSessionMode {
  mockInterview('Mock Interview', '8 Qs • Timed + Follow-Up Probes'),
  practice30('Practice 30 Qs', '30-question balanced drill');

  const InterviewSessionMode(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

/// Target interview depth tier auto-detected from resume years/title and
/// switchable manually inside the UI (`Basic` → `Mid` → `Senior 6+y` → `All`).
enum ResumeSeniority {
  basic('Basic (0–2y)'),
  mid('Mid (2–5y)'),
  senior('Senior (6+y)'),
  all('All (Basic→Adv)');

  const ResumeSeniority(this.label);
  final String label;
}

/// High-level interview question bucket so every uploaded resume generates
/// balanced questions across fundamentals, architecture, APIs/DB, functional
/// workflows, coding/debugging, real-time scenarios, projects, and HR.
enum ResumeQuestionType {
  introBehavioral('Intro & HR'),
  fundamentals('Fundamentals'),
  architecture('Architecture'),
  apisAndData('APIs & DB'),
  functional('Functional'),
  coding('Coding'),
  realTimeScenario('Real-Time'),
  projectDeepDive('Project');

  const ResumeQuestionType(this.label);
  final String label;
}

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
    this.detectedDomains = const <String>[],
    this.resumeClaims = const <String>[],
    this.detectedYears = 0,
    this.seniority = ResumeSeniority.mid,
    this.activeFocusType,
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

  /// Workflow/industry domains detected from the resume (e.g. SAP / Warehouse).
  final List<String> detectedDomains;

  /// Specific claims/metrics detected on the resume (e.g. 10,000+ downloads).
  final List<String> resumeClaims;

  /// Numeric years of experience extracted from the resume (`0` if unspecified).
  final double detectedYears;

  /// Interview depth tier (auto-detected from years/title or user-selected).
  final ResumeSeniority seniority;

  /// Optional focus filter used when shuffling the active 30-question session.
  final ResumeQuestionType? activeFocusType;
  final DateTime analyzedAt;

  /// Count of questions per [ResumeQuestionType] inside the full bank.
  Map<ResumeQuestionType, int> get bankCountsByType {
    final source = questionBank.isNotEmpty ? questionBank : questions;
    final counts = <ResumeQuestionType, int>{};
    for (final q in source) {
      counts[q.type] = (counts[q.type] ?? 0) + 1;
    }
    return counts;
  }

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
    detectedDomains,
    resumeClaims,
    detectedYears,
    seniority,
    activeFocusType,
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
    this.type = ResumeQuestionType.introBehavioral,
    this.codeSnippet = '',
    this.difficulty = 'Mid',
    this.followUpQuestion = '',
    this.isResumeGrounded = false,
  });

  final int index;
  final String category;
  final String question;
  final String focusKeyword;
  final String tip;
  final String tamilTip;
  final String modelAnswerHint;
  final ResumeQuestionType type;
  final String codeSnippet;
  final String difficulty;

  /// Sharp second question an interviewer asks right after the main answer.
  final String followUpQuestion;

  /// True when the prompt explicitly references a project, claim, skill pair,
  /// or experience highlight extracted from the uploaded resume PDF.
  final bool isResumeGrounded;

  @override
  List<Object?> get props => <Object?>[
    index,
    category,
    question,
    focusKeyword,
    type,
    codeSnippet,
    difficulty,
    followUpQuestion,
    isResumeGrounded,
  ];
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
    this.isFollowUp = false,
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
  final bool isFollowUp;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'questionIndex': questionIndex,
    'category': category,
    'question': question,
    'userAnswer': userAnswer,
    'scoreOutOf10': scoreOutOf10,
    'feedback': feedback,
    'betterWay': betterWay,
    'tamilTip': tamilTip,
    'isFollowUp': isFollowUp,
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
      isFollowUp: (json['isFollowUp'] as bool?) ?? false,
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
    this.sessionMode = InterviewSessionMode.practice30,
    this.hireDecision = '',
    this.durationSeconds = 0,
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
  final InterviewSessionMode sessionMode;
  final String hireDecision;
  final int durationSeconds;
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
    'sessionMode': sessionMode.name,
    'hireDecision': hireDecision,
    'durationSeconds': durationSeconds,
    'completedAt': completedAt.toIso8601String(),
  };

  factory ResumeInterviewReport.fromJson(Map<String, dynamic> json) {
    final modeName = (json['sessionMode'] as String?) ?? '';
    final parsedMode = InterviewSessionMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => InterviewSessionMode.practice30,
    );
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
      sessionMode: parsedMode,
      hireDecision: (json['hireDecision'] as String?) ?? '',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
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
    sessionMode,
    hireDecision,
    durationSeconds,
    completedAt,
  ];
}
