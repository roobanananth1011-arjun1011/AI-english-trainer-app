import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../data/models/mistake_record.dart';
import '../data/models/resume_models.dart';
import '../data/models/scenario.dart';
import 'local_conversation_engine.dart';
import 'resume_question_bank.dart';

/// Parses uploaded PDF/TXT or pasted resumes, builds a **150-question tailored
/// bank**, shuffles **30 questions per session** (Q1 ALWAYS Self-Intro,
/// Q2–Q30 avoiding prior sessions until the 149-question pool is exhausted),
/// and scores completed interviews with **Suggested Improve Lines**.
class ResumeAnalyzerService {
  const ResumeAnalyzerService._();

  static const int totalBankSize = ResumeQuestionBank.totalBankSize; // 150
  static const int questionsPerInterview = 30;

  static const List<String> _knownSkills = <String>[
    'Flutter', 'Dart', 'Firebase', 'REST API', 'GraphQL', 'Provider', 'BLoC',
    'Riverpod', 'GetX', 'Android', 'Kotlin', 'Java', 'iOS', 'Swift',
    'React', 'React Native', 'Next.js', 'TypeScript', 'JavaScript', 'HTML',
    'CSS', 'Tailwind', 'Angular', 'Vue', 'Node.js', 'Express', 'Python',
    'Django', 'FastAPI', 'Flask', 'Spring Boot', 'C#', '.NET', 'C++', 'Go',
    'SQL', 'MySQL', 'PostgreSQL', 'MongoDB', 'Firestore', 'Redis', 'SQLite',
    'AWS', 'Azure', 'GCP', 'Docker', 'Kubernetes', 'CI/CD', 'Git', 'GitHub',
    'Jenkins', 'Linux', 'Agile', 'Scrum', 'Jira', 'Testing', 'Unit Testing',
    'Selenium', 'Cypress', 'Manual Testing', 'QA', 'Figma', 'UI/UX',
    'Machine Learning', 'AI', 'Deep Learning', 'Data Science', 'Pandas',
    'NumPy', 'TensorFlow', 'Power BI', 'Tableau', 'Excel', 'Analytics',
    'Communication', 'Leadership', 'Problem Solving', 'Teamwork',
    'Digital Marketing', 'SEO', 'Sales', 'CRM', 'SAP', 'Accounting',
  ];

  static const List<(String, List<String>)> _rolePatterns =
      <(String, List<String>)>[
        ('Flutter Developer', <String>['flutter', 'dart']),
        ('Mobile App Developer', <String>['android developer', 'ios developer', 'react native', 'kotlin', 'swift']),
        ('Frontend Developer', <String>['frontend', 'front-end', 'react', 'angular', 'vue']),
        ('Backend Developer', <String>['backend', 'back-end', 'node.js', 'spring boot', 'django', 'fastapi']),
        ('Full Stack Developer', <String>['full stack', 'fullstack', 'mern', 'mean']),
        ('Software Engineer', <String>['software engineer', 'software developer', 'programmer']),
        ('Data Analyst', <String>['data analyst', 'power bi', 'tableau', 'sql']),
        ('Data Scientist', <String>['data scientist', 'machine learning', 'deep learning', 'tensorflow']),
        ('QA / Test Engineer', <String>['qa engineer', 'quality assurance', 'selenium', 'manual testing', 'automation testing']),
        ('UI/UX Designer', <String>['ui/ux', 'product designer', 'figma', 'ux designer']),
        ('DevOps Engineer', <String>['devops', 'kubernetes', 'docker', 'ci/cd']),
        ('Business / Sales Analyst', <String>['sales', 'marketing', 'business analyst', 'crm']),
      ];

  /// Extracts plain text from PDF or UTF-8 text file bytes.
  static String extractTextFromBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) {
      final document = PdfDocument(inputBytes: bytes);
      try {
        return PdfTextExtractor(document).extractText();
      } finally {
        document.dispose();
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// Stable fingerprint for tracking non-repeating interview questions across runs.
  static String questionKey(ResumeInterviewQuestion question) {
    return '${question.category.toLowerCase()}|${question.question.toLowerCase().trim()}';
  }

  /// Parses raw resume text, generates a **150-question tailored bank**, and
  /// shuffles **30 questions for this session** (`Q1 Self Intro + 29 fresh`).
  static ParsedResume analyze({
    required String rawText,
    required String fileName,
    String fallbackName = 'Candidate',
    Set<String> excludedQuestionKeys = const <String>{},
    int? randomSeed,
  }) {
    final cleanedText = rawText.replaceAll('\r', '\n').trim();
    final lines = cleanedText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final candidateName = _extractName(lines, fallbackName);
    final skills = _extractSkills(cleanedText);
    final detectedRole = _extractRole(cleanedText, skills);
    final experienceSummary = _extractExperienceSummary(cleanedText);
    final projects = _extractSectionItems(
      lines,
      headers: const <String>['project', 'projects', 'key projects', 'academic projects'],
      limit: 4,
    );
    final experienceHighlights = _extractSectionItems(
      lines,
      headers: const <String>['experience', 'work experience', 'employment', 'internship'],
      limit: 4,
    );
    final education = _extractEducation(lines);

    final fullBank = ResumeQuestionBank.generate150(
      role: detectedRole,
      skills: skills,
      projects: projects,
      experienceSummary: experienceSummary,
      experienceHighlights: experienceHighlights,
      education: education,
    );

    final session30 = _shuffleSessionFromBank(
      fullBank: fullBank,
      excludedKeys: excludedQuestionKeys,
      seed: randomSeed,
    );

    return ParsedResume(
      fileName: fileName,
      rawText: cleanedText,
      candidateName: candidateName,
      detectedRole: detectedRole,
      experienceSummary: experienceSummary,
      skills: skills,
      projects: projects,
      experienceHighlights: experienceHighlights,
      education: education,
      questions: session30,
      questionBank: fullBank,
      analyzedAt: DateTime.now(),
    );
  }

  /// Shuffles a fresh **30-question session** (keeping Q1 Self Intro) from the
  /// resume's existing 150-question bank, avoiding [excludedQuestionKeys].
  static ParsedResume regenerateQuestions(
    ParsedResume existing, {
    required Set<String> excludedQuestionKeys,
    int? randomSeed,
  }) {
    final bank = existing.questionBank.length >= totalBankSize
        ? existing.questionBank
        : ResumeQuestionBank.generate150(
            role: existing.detectedRole,
            skills: existing.skills,
            projects: existing.projects,
            experienceSummary: existing.experienceSummary,
            experienceHighlights: existing.experienceHighlights,
            education: existing.education,
          );

    final session30 = _shuffleSessionFromBank(
      fullBank: bank,
      excludedKeys: excludedQuestionKeys,
      seed: randomSeed,
    );

    return ParsedResume(
      fileName: existing.fileName,
      rawText: existing.rawText,
      candidateName: existing.candidateName,
      detectedRole: existing.detectedRole,
      experienceSummary: existing.experienceSummary,
      skills: existing.skills,
      projects: existing.projects,
      experienceHighlights: existing.experienceHighlights,
      education: existing.education,
      questions: session30,
      questionBank: bank,
      analyzedAt: DateTime.now(),
    );
  }

  static List<ResumeInterviewQuestion> _shuffleSessionFromBank({
    required List<ResumeInterviewQuestion> fullBank,
    required Set<String> excludedKeys,
    int? seed,
  }) {
    final rng = math.Random(seed);
    final selfIntro = fullBank.first;
    final selfIntroKey = questionKey(selfIntro);

    // Strictly deduplicate the entire bank inside a session so the same
    // question can NEVER appear twice in one 30-question interview.
    final seenInSession = <String>{selfIntroKey};
    final fresh = <ResumeInterviewQuestion>[];
    final usedBefore = <ResumeInterviewQuestion>[];

    for (final q in fullBank.skip(1)) {
      final key = questionKey(q);
      if (!seenInSession.add(key)) {
        continue;
      }
      if (excludedKeys.contains(key)) {
        usedBefore.add(q);
      } else {
        fresh.add(q);
      }
    }

    fresh.shuffle(rng);
    usedBefore.shuffle(rng);

    final neededOthers = questionsPerInterview - 1;
    final pickedKeys = <String>{selfIntroKey};
    final picked = <ResumeInterviewQuestion>[];

    void addUnique(ResumeInterviewQuestion q) {
      if (picked.length >= neededOthers) return;
      if (pickedKeys.add(questionKey(q))) {
        picked.add(q);
      }
    }

    for (final q in fresh) {
      addUnique(q);
    }
    for (final q in usedBefore) {
      addUnique(q);
    }

    return <ResumeInterviewQuestion>[
      selfIntro,
      for (var i = 0; i < picked.length; i++)
        ResumeInterviewQuestion(
          index: i + 1,
          category: picked[i].category,
          question: picked[i].question,
          focusKeyword: picked[i].focusKeyword,
          tip: picked[i].tip,
          tamilTip: picked[i].tamilTip,
          modelAnswerHint: picked[i].modelAnswerHint,
        ),
    ];
  }

  static String _extractName(List<String> lines, String fallback) {
    for (final line in lines.take(5)) {
      if (line.contains('@') ||
          line.contains('http') ||
          RegExp(r'\d{5,}').hasMatch(line)) {
        continue;
      }
      final lower = line.toLowerCase();
      if (lower.startsWith('resume') || lower.startsWith('curriculum')) {
        continue;
      }
      final words = line.split(RegExp(r'\s+'));
      if (words.isNotEmpty && words.length <= 4 && line.length <= 36) {
        return line;
      }
    }
    return fallback;
  }

  static List<String> _extractSkills(String text) {
    final lower = text.toLowerCase();
    final found = <String>[];
    for (final skill in _knownSkills) {
      final token = skill.toLowerCase();
      final matched = token.length <= 3
          ? RegExp('\\b${RegExp.escape(token)}\\b', caseSensitive: false)
                .hasMatch(lower)
          : lower.contains(token);
      if (matched) {
        found.add(skill);
      }
    }
    return found.take(15).toList();
  }

  static String _extractRole(String text, List<String> skills) {
    final lower = text.toLowerCase();
    for (final (role, keywords) in _rolePatterns) {
      if (keywords.any(lower.contains)) {
        return role;
      }
    }
    if (skills.isNotEmpty) {
      return '${skills.first} Specialist';
    }
    return 'Software Professional';
  }

  static String _extractExperienceSummary(String text) {
    final match = RegExp(
      r'(\d+(?:\.\d+)?)\s*\+?\s*(years?|yrs?)(\s+of\s+experience)?',
      caseSensitive: false,
    ).firstMatch(text);
    if (match != null) {
      final count = match.group(1)!;
      return '$count+ years experience';
    }
    final lower = text.toLowerCase();
    if (lower.contains('fresher') || lower.contains('graduate')) {
      return 'Fresher / Entry-level';
    }
    if (lower.contains('intern')) {
      return 'Internship experience';
    }
    return 'Experience listed in resume';
  }

  static List<String> _extractSectionItems(
    List<String> lines, {
    required List<String> headers,
    required int limit,
  }) {
    var inSection = false;
    final items = <String>[];
    final stopHeaders = <String>[
      'education',
      'skills',
      'technical skills',
      'certifications',
      'achievements',
      'languages',
      'declaration',
      'hobbies',
      'summary',
      'contact',
      'references',
    ];

    for (final line in lines) {
      final clean = line.toLowerCase().replaceAll(':', '').trim();
      if (!inSection) {
        if (headers.any((h) => clean == h || clean.startsWith(h))) {
          inSection = true;
        }
        continue;
      }
      if (stopHeaders.any(
        (h) => clean == h || (clean.startsWith(h) && clean.length < 24),
      )) {
        break;
      }
      if (headers.any((h) => clean == h)) {
        continue;
      }
      final trimmed = line.replaceFirst(RegExp(r'^[•\-\*\d\.)]+\s*'), '').trim();
      if (trimmed.length >= 6 && trimmed.length <= 120) {
        items.add(trimmed);
        if (items.length >= limit) {
          break;
        }
      }
    }
    return items;
  }

  static String _extractEducation(List<String> lines) {
    final pattern = RegExp(
      r'(b\.?e\.?|b\.?tech|m\.?tech|mca|bca|m\.?sc|b\.?sc|mba|bba|bachelor|master)',
      caseSensitive: false,
    );
    for (final line in lines) {
      if (pattern.hasMatch(line)) {
        return line.length > 72 ? '${line.substring(0, 72)}...' : line;
      }
    }
    return 'Not specified';
  }

  /// Evaluates all answers recorded during a resume interview and produces
  /// an overall score (0–100), 4-dimension breakdown, strengths, improvements,
  /// per-question scores, mistakes list, AND **Suggested Improve Lines**.
  static ResumeInterviewReport evaluateInterview({
    required ParsedResume resume,
    required List<String> userAnswersByQuestion,
    required bool tamilModeEnabled,
  }) {
    final engine = LocalConversationEngine();
    final scenario = PracticeScenario(
      id: 'resume_interview',
      title: 'Resume Interview',
      subtitle: resume.detectedRole,
      topicCount: resume.questions.length,
      difficulty: 'Resume AI',
      icon: Icons.work_rounded,
      iconColor: const Color(0xFF4F37C8),
      iconBackground: const Color(0xFFEDE9FE),
      openingPrompt: resume.questions.first.question,
      systemContext: resume.detectedRole,
      sampleHint: resume.questions.first.tip,
      sampleTamilHint: resume.questions.first.tamilTip,
      suggestedReplies: const <String>[],
    );

    final reviews = <InterviewQuestionReview>[];
    final allMistakes = <MistakeRecord>[];
    final improveLines = <ImproveLineSuggestion>[];

    var grammarTotal = 0;
    var clarityTotal = 0;
    var relevanceTotal = 0;
    var confidenceTotal = 0;
    var answeredCount = 0;
    var fillerHits = 0;

    final resumeKeywords = <String>{
      ...resume.skills.map((s) => s.toLowerCase()),
      ...resume.detectedRole.toLowerCase().split(RegExp(r'\s+')),
    }..removeWhere((w) => w.length < 3);

    for (var i = 0; i < resume.questions.length; i++) {
      final q = resume.questions[i];
      final rawAnswer =
          i < userAnswersByQuestion.length ? userAnswersByQuestion[i].trim() : '';
      if (rawAnswer.isEmpty) {
        continue;
      }
      answeredCount++;

      final lower = rawAnswer.toLowerCase();
      final words = rawAnswer
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      final wordCount = words.length;

      final analysis = engine.respond(
        input: rawAnswer,
        scenario: scenario,
        tamilModeEnabled: tamilModeEnabled,
        userName: resume.candidateName,
      );

      final qMistakes = <MistakeRecord>[];
      final fb = analysis.feedback;
      if (fb != null &&
          fb.isMistake &&
          fb.originalPhrase.trim().toLowerCase() !=
              fb.betterWay.trim().toLowerCase()) {
        final record = MistakeRecord(
          id: 'res_m_${DateTime.now().microsecondsSinceEpoch}_$i',
          category: fb.category,
          youSaid: fb.originalPhrase,
          betterWay: fb.betterWay,
          tip: fb.tip,
          tamilTip: fb.tamilTip,
          scenarioId: 'hr_interview',
          scenarioTitle: 'Resume Interview',
          createdAt: DateTime.now(),
        );
        qMistakes.add(record);
        allMistakes.add(record);
        improveLines.add(
          ImproveLineSuggestion(
            questionLabel: 'Q${q.index + 1} • ${q.category}',
            originalLine: rawAnswer,
            improvedLine: fb.betterWay,
            reason: fb.tip,
            tamilTip: fb.tamilTip,
            isGrammarFix: true,
          ),
        );
      }

      final fillers = RegExp(
        r'\b(um+|uh+|actually|basically|like|you know)\b',
        caseSensitive: false,
      ).allMatches(rawAnswer).length;
      fillerHits += fillers;

      final qGrammar = (94 - qMistakes.length * 16 - (wordCount < 5 ? 10 : 0))
          .clamp(42, 98);
      final qClarity =
          (wordCount >= 18
                  ? 90
                  : wordCount >= 10
                  ? 78
                  : wordCount >= 5
                  ? 62
                  : 46) -
              (fillers * 5);
      final clampedClarity = qClarity.clamp(38, 96);

      final keywordHits = resumeKeywords.where(lower.contains).length +
          (lower.contains(q.focusKeyword.toLowerCase()) ? 2 : 0);
      final qRelevance =
          (58 +
                  keywordHits * 10 +
                  (q.index == 0 &&
                          (lower.contains('i am') ||
                              lower.contains("i'm") ||
                              lower.contains('have'))
                      ? 14
                      : 0))
              .clamp(45, 98);
      final qConfidence =
          (wordCount >= 14 ? 88 : wordCount >= 8 ? 74 : 58) - (fillers * 4);
      final clampedConfidence = qConfidence.clamp(40, 96);

      final qOutOf10 =
          ((qGrammar + clampedClarity + qRelevance + clampedConfidence) / 40)
              .round()
              .clamp(3, 10);

      if (qMistakes.isEmpty && (wordCount < 12 || fillers >= 2 || qOutOf10 < 8)) {
        improveLines.add(
          ImproveLineSuggestion(
            questionLabel: 'Q${q.index + 1} • ${q.category}',
            originalLine: rawAnswer,
            improvedLine: q.modelAnswerHint,
            reason: fillers >= 2
                ? 'Smooth upgrade without filler words ("um/actually/basically").'
                : 'A fuller, more confident interview phrasing tied to your resume.',
            tamilTip: tamilModeEnabled ? q.tamilTip : '',
            isGrammarFix: false,
          ),
        );
      }

      grammarTotal += qGrammar;
      clarityTotal += clampedClarity;
      relevanceTotal += qRelevance;
      confidenceTotal += clampedConfidence;

      final note = qMistakes.isNotEmpty
          ? 'Good attempt! Watch out for: ${qMistakes.first.tip}'
          : wordCount < 10
          ? 'Try expanding your answer to 2–3 sentences with a specific example.'
          : 'Clear, structured, and relevant answer!';

      reviews.add(
        InterviewQuestionReview(
          questionIndex: q.index,
          category: q.category,
          question: q.question,
          userAnswer: rawAnswer,
          scoreOutOf10: qOutOf10,
          feedback: note,
          betterWay: qMistakes.isNotEmpty
              ? qMistakes.first.betterWay
              : q.modelAnswerHint,
          tamilTip: qMistakes.isNotEmpty && qMistakes.first.tamilTip.isNotEmpty
              ? qMistakes.first.tamilTip
              : (tamilModeEnabled ? q.tamilTip : ''),
          mistakes: qMistakes,
        ),
      );
    }

    if (answeredCount == 0) {
      return ResumeInterviewReport(
        reportId: 'report_${DateTime.now().microsecondsSinceEpoch}',
        resumeFileName: resume.fileName,
        detectedRole: resume.detectedRole,
        overallScore: 0,
        grammarScore: 0,
        clarityScore: 0,
        relevanceScore: 0,
        confidenceScore: 0,
        gradeLabel: 'Incomplete',
        summaryVerdict:
            'No spoken answers were recorded yet. Try answering at least Q1 (Self Intro)!',
        strengths: const <String>['Generated 150-question bank successfully'],
        improvements: const <String>[
          'Speak or type answers to get a complete score and improve lines',
        ],
        questionReviews: const <InterviewQuestionReview>[],
        allMistakes: const <MistakeRecord>[],
        improveLines: <ImproveLineSuggestion>[
          ImproveLineSuggestion(
            questionLabel: 'Q1 • Self Intro',
            originalLine: '(No answer recorded yet)',
            improvedLine: resume.questions.first.modelAnswerHint,
            reason: 'Great starter line to open your next interview confidently.',
            tamilTip: tamilModeEnabled ? resume.questions.first.tamilTip : '',
            isGrammarFix: false,
          ),
        ],
        completedAt: DateTime.now(),
      );
    }

    final completionFactor =
        (answeredCount / resume.questions.length).clamp(0.45, 1.0);
    final grammarScore = (grammarTotal / answeredCount).round();
    final clarityScore = (clarityTotal / answeredCount).round();
    final relevanceScore = (relevanceTotal / answeredCount).round();
    final confidenceScore =
        ((confidenceTotal / answeredCount) * (0.75 + 0.25 * completionFactor))
            .round()
            .clamp(35, 98);

    final overallScore =
        (grammarScore * 0.28 +
                clarityScore * 0.24 +
                relevanceScore * 0.26 +
                confidenceScore * 0.22)
            .round()
            .clamp(0, 100);

    final gradeLabel = overallScore >= 85
        ? 'Excellent'
        : overallScore >= 70
        ? 'Good'
        : overallScore >= 50
        ? 'Developing'
        : 'Needs Practice';

    final strengths = <String>[];
    if (grammarScore >= 80) {
      strengths.add('Strong grammar accuracy across your spoken answers.');
    }
    if (relevanceScore >= 75) {
      strengths.add('Good alignment with skills and role from your resume.');
    }
    if (clarityScore >= 78) {
      strengths.add('Well-paced, detailed sentences with clear structure.');
    }
    if (answeredCount >= resume.questions.length) {
      strengths.add('Completed all ${resume.questions.length} interview questions!');
    }
    if (strengths.isEmpty) {
      strengths.add(
        'Great initiative practicing your self-introduction and interview skills.',
      );
    }

    final improvements = <String>[];
    if (allMistakes.isNotEmpty) {
      improvements.add(
        'Practice the ${allMistakes.length} grammar/phrasing mistake(s) and Suggested Improve Lines below.',
      );
    }
    if (clarityScore < 76) {
      improvements.add('Give fuller 2–3 sentence answers with concrete results.');
    }
    if (fillerHits >= 3) {
      improvements.add(
        'Pause silently instead of filler words like "um", "actually", or "basically".',
      );
    }
    if (answeredCount < resume.questions.length) {
      improvements.add(
        'Answer more of the ${resume.questions.length} shuffled questions next round.',
      );
    }
    if (relevanceScore < 74 && resume.skills.isNotEmpty) {
      improvements.add(
        'Mention more resume skills explicitly (e.g. ${resume.skills.take(3).join(', ')}).',
      );
    }
    if (improvements.isEmpty) {
      improvements.add(
        'Try adding measurable numbers (%, time saved) using the STAR format.',
      );
    }

    final verdict = overallScore >= 85
        ? 'Interview-ready! You answered clearly and matched your ${resume.detectedRole} resume well.'
        : overallScore >= 70
        ? 'Solid performance! Practicing the Suggested Improve Lines below will make your ${resume.detectedRole} answers shine.'
        : 'Good warm-up! Practice the Suggested Improve Lines below and shuffle a fresh 30-question round from your 150-question bank.';

    return ResumeInterviewReport(
      reportId: 'report_${DateTime.now().microsecondsSinceEpoch}',
      resumeFileName: resume.fileName,
      detectedRole: resume.detectedRole,
      overallScore: overallScore,
      grammarScore: grammarScore,
      clarityScore: clarityScore,
      relevanceScore: relevanceScore,
      confidenceScore: confidenceScore,
      gradeLabel: gradeLabel,
      summaryVerdict: verdict,
      strengths: strengths,
      improvements: improvements,
      questionReviews: reviews,
      allMistakes: allMistakes,
      improveLines: improveLines,
      completedAt: DateTime.now(),
    );
  }
}
