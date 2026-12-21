import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../data/models/mistake_record.dart';
import '../data/models/resume_models.dart';
import '../data/models/scenario.dart';
import 'local_conversation_engine.dart';

/// Parses uploaded PDF/TXT or pasted resumes, extracts skills/projects/role,
/// generates **30 interview questions per session** (Q1 ALWAYS Self-Intro,
/// Q2–Q30 drawn freshly from a 70+ question pool avoiding previously asked
/// questions), and evaluates completed interviews with **Suggested Improve Lines**.
class ResumeAnalyzerService {
  const ResumeAnalyzerService._();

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

  /// Parses raw resume text and builds a fresh **30-question** interview set:
  /// - Q1 is **ALWAYS** Self-Introduction (the only common question).
  /// - Q2–Q30 are **29 distinct questions** avoiding [excludedQuestionKeys]
  ///   from previous interviews so every new interview asks different questions.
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

    final questions = _buildThirtyQuestions(
      role: detectedRole,
      skills: skills,
      projects: projects,
      experienceSummary: experienceSummary,
      experienceHighlights: experienceHighlights,
      education: education,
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
      questions: questions,
      analyzedAt: DateTime.now(),
    );
  }

  /// Generates a brand-new set of 29 unique questions (keeping Q1 Self Intro)
  /// from an already parsed resume.
  static ParsedResume regenerateQuestions(
    ParsedResume existing, {
    required Set<String> excludedQuestionKeys,
    int? randomSeed,
  }) {
    final freshQuestions = _buildThirtyQuestions(
      role: existing.detectedRole,
      skills: existing.skills,
      projects: existing.projects,
      experienceSummary: existing.experienceSummary,
      experienceHighlights: existing.experienceHighlights,
      education: existing.education,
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
      questions: freshQuestions,
      analyzedAt: DateTime.now(),
    );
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

  static List<ResumeInterviewQuestion> _buildThirtyQuestions({
    required String role,
    required List<String> skills,
    required List<String> projects,
    required String experienceSummary,
    required List<String> experienceHighlights,
    required String education,
    required Set<String> excludedKeys,
    int? seed,
  }) {
    final rng = math.Random(seed);
    final skillPool = skills.isNotEmpty
        ? skills
        : <String>[role, 'Problem Solving', 'Teamwork', 'Testing', 'Documentation'];
    String skillAt(int i) => skillPool[i % skillPool.length];
    final projectPool = projects.isNotEmpty
        ? projects
        : <String>['your most recent project', 'a key college or work project'];
    String projectAt(int i) => projectPool[i % projectPool.length];
    final topExp = experienceHighlights.isNotEmpty
        ? experienceHighlights.first
        : '$experienceSummary in $role';

    // Q1 is ALWAYS Self-Introduction — the ONLY common question across interviews!
    final selfIntro = ResumeInterviewQuestion(
      index: 0,
      category: 'Self Intro',
      question:
          'Hi! Let\'s start with your self-introduction. Tell me about yourself, your background as a $role, and what excites you about this role.',
      focusKeyword: role,
      tip: 'Use Present → Past → Future: your current role, one achievement, and your goal.',
      tamilTip:
          'முதலில் தற்போதைய நிலை, பிறகு கடந்த சாதனை, இறுதியில் எதிர்கால இலக்கு என 3 வரியில் கூறுங்கள்.',
      modelAnswerHint:
          'I am a $role with $experienceSummary, focused on ${skillAt(0)} and ${skillAt(1)}, and I am excited to contribute to impactful projects.',
    );

    // Rich 72-question pool across resume skills, projects, architecture,
    // debugging, collaboration, behavioral STAR, leadership, and HR goals!
    final pool = <ResumeInterviewQuestion>[
      // --- Resume Skills Deep Dive (12 distinct prompts) ---
      for (var i = 0; i < 6; i++)
        ResumeInterviewQuestion(
          index: 0,
          category: 'Core Skill',
          question:
              'I saw ${skillAt(i)} on your resume. What real problem did you solve using ${skillAt(i)}?',
          focusKeyword: skillAt(i),
          tip: 'Name the exact feature, tool, and measurable outcome.',
          tamilTip: '${skillAt(i)} மூலம் நீங்கள் தீர்த்த முக்கிய சிக்கலை விளக்குங்கள்.',
          modelAnswerHint:
              'Using ${skillAt(i)}, I solved a critical workflow bottleneck and cut processing time noticeably.',
        ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Skill Depth',
        question:
            'If a junior teammate struggled with ${skillAt(0)}, how would you explain its core concept in simple terms?',
        focusKeyword: skillAt(0),
        tip: 'Keep it structured: purpose, one example, and one common mistake to avoid.',
        tamilTip: 'நோக்கம், ஒரு எளிய உதாரணம், தவிர்க்க வேண்டிய தவறு எனப் புரியவையுங்கள்.',
        modelAnswerHint:
            'I would explain why ${skillAt(0)} matters first, walk through one small live example, and pair on their first task.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Skill Comparison',
        question:
            'Between ${skillAt(0)} and ${skillAt(1)}, which one do you feel stronger in today, and where do you want to improve?',
        focusKeyword: skillAt(1),
        tip: 'Show honest self-awareness paired with a concrete learning plan.',
        tamilTip: 'எதில் பலம் உள்ளது, எதை மேம்படுத்தத் திட்டமிட்டுள்ளீர்கள் எனத் தெளிவாகக் கூறுங்கள்.',
        modelAnswerHint:
            'I am strongest in ${skillAt(0)} from daily delivery, and I am actively sharpening ${skillAt(1)} through deeper practice.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Skill Trade-offs',
        question:
            'When would you choose NOT to use ${skillAt(0)} on a new project?',
        focusKeyword: skillAt(0),
        tip: 'Mention team skill, scale, or simpler alternatives.',
        tamilTip: 'எப்போது ஒரு தொழில்நுட்பத்தைத் தவிர்க்க வேண்டும் என்று நடைமுறைக் காரணங்களுடன் கூறுங்கள்.',
        modelAnswerHint:
            'I avoid ${skillAt(0)} when a simpler lightweight tool solves the problem faster for the team.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Continuous Learning',
        question:
            'What new update or best practice in ${skillAt(2)} have you learned recently?',
        focusKeyword: skillAt(2),
        tip: 'Briefly explain what changed and why it helps quality.',
        tamilTip: '${skillAt(2)}-இல் சமீபத்தில் கற்ற புதிய விஷயத்தை ஒரு வரியில் பகிருங்கள்.',
        modelAnswerHint:
            'Recently I adopted cleaner best practices in ${skillAt(2)} that improved readability and reduced bugs.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Workflow',
        question:
            'How do you combine ${skillAt(0)} and ${skillAt(1)} in your daily work to ship clean features?',
        focusKeyword: skillAt(1),
        tip: 'Connect both skills to reliability and maintainability.',
        tamilTip: 'இரண்டு திறன்களையும் தினசரி பணியில் எப்படி இணைக்கிறீர்கள் என்று சொல்லுங்கள்.',
        modelAnswerHint:
            'I build the core flow using ${skillAt(0)} and rely on ${skillAt(1)} to keep delivery smooth and reliable.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Best Practices',
        question:
            'What three mistakes do beginners commonly make with ${skillAt(0)}?',
        focusKeyword: skillAt(0),
        tip: 'Number your three points cleanly: First, Second, Finally.',
        tamilTip: 'First, Second, Finally என மூன்று தவறுகளை வரிசையாகக் கூறுங்கள்.',
        modelAnswerHint:
            'First, skipping edge cases; second, ignoring structure; finally, not testing early enough.',
      ),

      // --- Projects & Architecture (10 distinct prompts) ---
      ResumeInterviewQuestion(
        index: 0,
        category: 'Project Deep Dive',
        question:
            'Walk me through your exact role and architecture decisions in "${projectAt(0)}".',
        focusKeyword: 'project',
        tip: 'Explain what you owned personally rather than only saying "we".',
        tamilTip: '"We" என்பதை விட "I built / I designed" என உங்கள் பங்களிப்பைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'In that project, I designed the main flow, integrated key services, and handled performance tuning.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Project Impact',
        question:
            'How did you measure success after launching "${projectAt(0)}"?',
        focusKeyword: 'metrics',
        tip: 'Share a metric like speed, crash rate, user adoption, or saved time.',
        tamilTip: 'வேகம், பிழை குறைவு, அல்லது பயனர் பயன்பாடு போன்ற அளவீட்டைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'We measured success through faster load times, fewer user complaints, and stronger repeat usage.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Project Redesign',
        question:
            'If you could rebuild "${projectAt(1)}" from scratch today, what would you do differently?',
        focusKeyword: 'improve',
        tip: 'Shows engineering maturity — mention one cleaner architectural choice.',
        tamilTip: 'மீண்டும் கட்டினால் என்ன மேம்படுத்துவீர்கள் என்று தெளிவாகச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I would add automated tests from day one and separate core logic even more cleanly for easier scaling.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Scaling',
        question:
            'If users on "${projectAt(0)}" suddenly grew ten times overnight, what part would break first?',
        focusKeyword: 'scale',
        tip: 'Identify one bottleneck (API, DB, memory, network) and a fix.',
        tamilTip: 'அதிகப் பயனர்கள் வந்தால் முதலில் எது தாமதமாகும், அதை எப்படிச் சரி செய்வீர்கள் என்று சொல்லுங்கள்.',
        modelAnswerHint:
            'Heavy uncached queries would slow down first, so I would add caching, pagination, and better indexing.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Project Challenge',
        question:
            'What was the hardest unexpected bug or blocker in "${projectAt(0)}", and how did you debug it?',
        focusKeyword: 'debug',
        tip: 'Walk through logs, isolating the cause, and preventing repeats.',
        tamilTip: 'பிழையை எப்படிக் கண்டறிந்து நிரந்தரமாகத் தீர்த்தீர்கள் என்பதைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I reproduced the issue with logs, isolated the failing module, fixed the root cause, and added a guard test.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'End-to-End Flow',
        question:
            'Describe the complete journey of one user action inside "${projectAt(1)}" from tap to response.',
        focusKeyword: 'flow',
        tip: 'Keep it sequential: UI → state → API/database → error fallback.',
        tamilTip: 'UI → logic → backend → error handling என வரிசையாக விளக்குங்கள்.',
        modelAnswerHint:
            'The tap triggers state validation, calls the service layer, handles errors gracefully, and updates the screen.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Security & Privacy',
        question:
            'How do you protect sensitive user data and secrets in your projects?',
        focusKeyword: 'security',
        tip: 'Mention avoiding hardcoded keys, HTTPS, validation, and secure storage.',
        tamilTip: 'API keys பாதுகாப்பது, HTTPS, மற்றும் உள்ளீட்டுச் சரிபார்ப்பு குறித்துக் கூறுங்கள்.',
        modelAnswerHint:
            'I avoid committing secrets to Git, validate all inputs, and store sensitive values using secure environment or token flows.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Offline & Errors',
        question:
            'How do you make a feature stay helpful when the network is slow or completely offline?',
        focusKeyword: 'offline',
        tip: 'Mention caching, clear retry prompts, and graceful error states.',
        tamilTip: 'நெட்வொர்க் இல்லாதபோது cache, retry, மற்றும் தெளிவான செய்திகளைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I cache critical data locally, show friendly retry states, and queue safe updates until connectivity returns.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Code Quality',
        question:
            'How do you keep your project easy for another engineer to understand six months later?',
        focusKeyword: 'maintainability',
        tip: 'Mention clear naming, modular folders, comments where needed, and tests.',
        tamilTip: 'நல்ல பெயர்கள், சிறிய modules, மற்றும் தெளிவான ஆவணங்களைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I use clear naming, small focused modules, automated tests, and concise README setup notes.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Requirements',
        question:
            'Tell me about a time project requirements changed midway — how did you adjust?',
        focusKeyword: 'adapt',
        tip: 'Stay calm, re-prioritize scope, and communicate updated timelines.',
        tamilTip: 'திடீர் மாற்றங்களை அமைதியாக ஏற்று முன்னுரிமை அமைத்த விதத்தைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I clarified the must-have scope, communicated the impact honestly, and delivered the highest-value pieces first.',
      ),

      // --- Testing, Performance & Process (10 distinct prompts) ---
      ResumeInterviewQuestion(
        index: 0,
        category: 'Testing Strategy',
        question:
            'How do you decide what deserves automated testing versus quick manual checks?',
        focusKeyword: 'testing',
        tip: 'Prioritize critical user flows, edge cases, and regression-prone logic.',
        tamilTip: 'முக்கிய வணிக விதிகளுக்கும் அடிக்கடி மாறும் பகுதிகளுக்கும் automated test முக்கியம்.',
        modelAnswerHint:
            'I automate core business logic and key user journeys, while doing fast manual checks for visual polish.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Performance',
        question:
            'What steps do you follow when a user complains that your product feels slow?',
        focusKeyword: 'performance',
        tip: 'Measure first with profiling tools before optimizing.',
        tamilTip: 'யூகிப்பதை விட profiling மூலம் அளந்து சிக்கலைக் கண்டறிய வேண்டும்.',
        modelAnswerHint:
            'I reproduce the slowdown, profile CPU and network bottlenecks, optimize the hottest path, and re-measure.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Code Review',
        question:
            'What do you look for first when reviewing a teammate\'s pull request?',
        focusKeyword: 'review',
        tip: 'Correctness, edge cases, readability, and kind constructive wording.',
        tamilTip: 'சரியான செயல்பாடு, வாசிக்க எளிமை, மற்றும் மரியாதையான கருத்துகளைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I check correctness and edge cases first, then readability, and frame suggestions respectfully.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Release Safety',
        question:
            'What checklist do you run before pushing a critical release to production?',
        focusKeyword: 'release',
        tip: 'Tests, staging verification, logging, and rollback plan.',
        tamilTip: 'tests, staging சோதனை, logging, மற்றும் rollback திட்டத்தைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I verify automated tests, test key flows in staging, ensure monitoring is active, and confirm a rollback path.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Prioritization',
        question:
            'When you have five urgent tasks on Monday morning, how do you decide what to finish first?',
        focusKeyword: 'prioritize',
        tip: 'Rank by user impact, blockers, and deadline — then align with your lead.',
        tamilTip: 'பயனர் தாக்கம் மற்றும் காலக்கெடு அடிப்படையில் முன்னுரிமை அமைக்கவும்.',
        modelAnswerHint:
            'I sort tasks by customer impact and blockers, pick the top two priorities, and align early with my lead.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Estimation',
        question:
            'How do you estimate task timelines when you have never built something exact before?',
        focusKeyword: 'estimate',
        tip: 'Break down unknowns, spike quickly, and share realistic ranges.',
        tamilTip: 'பணியைச் சிறிய பகுதிகளாகப் பிரித்து, நிச்சயமற்ற நேரத்தை முன்கூட்டியே தெரிவிப்பது நல்லது.',
        modelAnswerHint:
            'I break the task into smaller pieces, research the riskiest unknown briefly, and share a realistic time range.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Incident Response',
        question:
            'Suppose a production bug happens right before the weekend — walk me through your first 30 minutes.',
        focusKeyword: 'incident',
        tip: 'Calm triage: assess impact, communicate status, mitigate safely, then investigate.',
        tamilTip: 'பயனர் பாதிப்பை மதிப்பிட்டு, குழுவுக்குத் தகவல் அளித்து, பாதுகாப்பாகச் சரிசெய்யவும்.',
        modelAnswerHint:
            'I assess user impact, notify stakeholders, roll back or apply a safe hotfix, and document follow-up prevention.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Documentation',
        question:
            'Do you enjoy documenting your work, and what makes documentation actually useful?',
        focusKeyword: 'documentation',
        tip: 'Short setup steps, clear architecture overview, and why decisions were made.',
        tamilTip: 'குறுகிய, தெளிவான, உடனடியாகப் பயன்படுத்தக்கூடிய ஆவணங்களே சிறந்தவை.',
        modelAnswerHint:
            'Useful docs stay short, explain setup and trade-offs clearly, and are updated alongside code changes.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Technical Debt',
        question:
            'How do you balance shipping new features quickly with fixing old messy code?',
        focusKeyword: 'balance',
        tip: 'Fix small parts as you touch them and schedule bigger refactors visibly.',
        tamilTip: 'புதிய வேலையுடன் சேர்த்து பழைய பகுதியைச் சிறிது சிறிதாகச் சுத்தப்படுத்தலாம்.',
        modelAnswerHint:
            'I clean small rough edges in files I already edit and propose dedicated time for high-risk refactors.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'User Empathy',
        question:
            'Tell me about a time you noticed a confusing user experience and improved it.',
        focusKeyword: 'ux',
        tip: 'Show you care about the end user, not just code.',
        tamilTip: 'பயனர் பார்வையிலிருந்து ஒரு குழப்பத்தை எளிமைப்படுத்திய அனுபவத்தைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I simplified extra clicks into one clear screen, which made first-time users complete the flow much faster.',
      ),

      // --- Experience, Behavioral & STAR (22 distinct prompts) ---
      ResumeInterviewQuestion(
        index: 0,
        category: 'Work Experience',
        question:
            'Looking at "$topExp", what single contribution are you most proud of?',
        focusKeyword: 'achievement',
        tip: 'Use STAR: Situation, Task, Action, Result.',
        tamilTip: 'STAR முறையில் சூழல், உங்கள் செயல், மற்றும் முடிவைக் கூறுங்கள்.',
        modelAnswerHint:
            'I am proud of taking ownership of our toughest delivery milestone and helping ship it cleanly on schedule.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Feedback',
        question:
            'Tell me about a time you received tough constructive feedback and how you reacted.',
        focusKeyword: 'feedback',
        tip: 'Stay humble, listen objectively, and explain the improvement.',
        tamilTip: 'கருத்தைத் திறந்த மனதுடன் ஏற்று மேம்பட்டதைக் கூறுங்கள்.',
        modelAnswerHint:
            'I thanked my reviewer, treated it as a growth chance, adjusted my habit immediately, and confirmed improvement.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Conflict Resolution',
        question:
            'Describe a disagreement you had with a teammate or manager. How did you reach common ground?',
        focusKeyword: 'conflict',
        tip: 'Focus on data, shared goals, and respectful listening.',
        tamilTip: 'தனிப்பட்ட விவாதம் அல்லாமல், தரவும் பொது இலக்கும் கொண்டு தீர்வு கண்டதைக் கூறுங்கள்.',
        modelAnswerHint:
            'We compared both approaches against user impact and timelines, listened calmly, and agreed on a balanced solution.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Missed Deadline',
        question:
            'Have you ever fallen behind on a commitment? How did you communicate it?',
        focusKeyword: 'deadline',
        tip: 'Early communication + revised ETA + action plan.',
        tamilTip: 'தாமதத்தை முன்கூட்டியே தெரிவித்து புதிய நேரத்தையும் திட்டத்தையும் சொல்ல வேண்டும்.',
        modelAnswerHint:
            'I flagged the delay as soon as I saw the blocker, shared a realistic new deadline, and prevented surprises.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Ownership',
        question:
            'Share an example where you stepped up even though a task was outside your official job description.',
        focusKeyword: 'ownership',
        tip: 'Highlights initiative and team spirit.',
        tamilTip: 'தானாக முன்வந்து குழுவுக்கு உதவிய ஒரு நிகழ்வைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'When QA was overloaded before release, I helped automate smoke checks so the team shipped safely on time.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Mistake Learned',
        question:
            'Tell me about a real mistake you made at work or college and what habit you changed after it.',
        focusKeyword: 'lesson',
        tip: 'Own it honestly, then emphasize the system you built to prevent repeats.',
        tamilTip: 'தவறை நேர்மையாக ஏற்று, அதன்பின் மாற்றிய பழக்கத்தை விளக்குங்கள்.',
        modelAnswerHint:
            'I once rushed a small fix without full checks; since then I always test edge cases before marking work done.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Fast Learning',
        question:
            'Describe a time you had to learn an unfamiliar tool or skill under a tight deadline.',
        focusKeyword: 'learning',
        tip: 'Focus on your learning method (official docs, small prototype, feedback).',
        tamilTip: 'புதிய திறனை வேகமாகக் கற்றுக்கொள்ள நீங்கள்பயன்படுத்திய முறையைக் கூறுங்கள்.',
        modelAnswerHint:
            'I read core documentation, built a small working prototype first, and asked targeted questions when stuck.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Pressure Handling',
        question:
            'How do you stay calm and focused during high-pressure release weeks?',
        focusKeyword: 'calm',
        tip: 'Mention clear checklists, short breaks, and focusing on controllable tasks.',
        tamilTip: 'பதட்டத்தைக் குறைத்து வரிசையாக வேலைகளை முடிக்கும் முறையைக் கூறுங்கள்.',
        modelAnswerHint:
            'I write a short daily checklist, tackle blockers first, communicate clearly, and keep steady pace.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Mentoring',
        question:
            'Have you ever helped a classmate or teammate get unstuck? How did you approach it?',
        focusKeyword: 'mentor',
        tip: 'Show patience and guiding rather than just handing over answers.',
        tamilTip: 'பதிலைக் கொடுப்பதை விட அவர்களே புரிந்துகொள்ள உதவியதைக் கூறுங்கள்.',
        modelAnswerHint:
            'I walked through the problem with guiding questions so they understood the logic and felt confident next time.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Ambiguity',
        question:
            'What do you do when you receive an unclear task with very little instruction?',
        focusKeyword: 'clarify',
        tip: 'Write down assumptions, ask crisp questions, and confirm quickly.',
        tamilTip: 'சந்தேகங்களைச் சுருக்கமாகப் பட்டியலிட்டு முன்கூட்டியே தெளிவுபடுத்த வேண்டும்.',
        modelAnswerHint:
            'I summarize what I understand, list two or three key questions, and confirm direction before building deeply.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Team Collaboration',
        question:
            'How do you communicate technical ideas clearly to non-technical teammates or clients?',
        focusKeyword: 'communication',
        tip: 'Use everyday analogies and focus on user outcome instead of jargon.',
        tamilTip: 'தொழில்நுட்பச் சொற்களைத் தவிர்த்துப் பயனர் நன்மையை எளிய மொழியில் கூறுங்கள்.',
        modelAnswerHint:
            'I skip heavy jargon, explain the user impact in plain words, and confirm we share the same expectation.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Remote / Hybrid',
        question:
            'How do you stay productive and visible when working remotely or in a hybrid team?',
        focusKeyword: 'remote',
        tip: 'Mention async updates, calendar discipline, and proactive check-ins.',
        tamilTip: 'தெளிவான written updates மற்றும் நேர மேலாண்மையைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I share concise daily updates, block deep-work hours, and flag blockers early in team channels.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Motivation',
        question:
            'What kind of work environment or team culture helps you do your best work?',
        focusKeyword: 'culture',
        tip: 'Highlight feedback, ownership, learning, and respectful collaboration.',
        tamilTip: 'கற்றல், மரியாதை, மற்றும் பொறுப்புணர்வு கொண்ட சூழலைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I thrive in teams with open feedback, clear ownership, and curiosity to improve quality continuously.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Strengths',
        question:
            'What are your top two strengths as a $role, and can you back one with a quick story?',
        focusKeyword: 'strength',
        tip: 'Pair each strength with real evidence.',
        tamilTip: 'இரண்டு பலங்களைச் சொல்லி ஒன்றிற்குச் சிறிய உதாரணம் கொடுங்கள்.',
        modelAnswerHint:
            'My strengths are structured problem solving and calm communication, which helped us hit a tough client demo.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Weakness',
        question:
            'What is one honest area you are actively improving right now?',
        focusKeyword: 'improve',
        tip: 'Real growth area + the concrete habit you use to improve it.',
        tamilTip: 'உண்மையான குறையைக் கூறி அதைச் சரிசெய்யும் முயற்சியைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I used to hesitate asking for help too early; now I time-box research and share context after 30 minutes.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Education Link',
        question:
            'How has your background ($education) prepared you for real-world problem solving?',
        focusKeyword: 'education',
        tip: 'Connect fundamentals, projects, or teamwork to your current role.',
        tamilTip: 'கல்லூரிப் படிப்பும் திட்டங்களும் நடைமுறை வேலைக்கு எப்படி உதவின என்று கூறுங்கள்.',
        modelAnswerHint:
            'It built my fundamentals and teamwork habits through hands-on projects and tight presentation deadlines.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Handling Repetition',
        question:
            'How do you stay motivated when handling routine or repetitive tasks like bug fixes?',
        focusKeyword: 'routine',
        tip: 'Mention pride in quality, automation, and helping users.',
        tamilTip: 'தரம், automation மற்றும் பயனர் திருப்தியில் கவனம் செலுத்துவதாகக் கூறுங்கள்.',
        modelAnswerHint:
            'I look for small automation opportunities and remember how every fix makes the experience smoother for users.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Saying No',
        question:
            'Tell me about a time you had to politely push back on an unrealistic request.',
        focusKeyword: 'diplomacy',
        tip: 'Offer options and trade-offs instead of a flat "no".',
        tamilTip: '"இல்லை" என்பதற்குப் பதிலாக மாற்று வழிகளையும் காலக்கெடுவையும் முன்வைக்கவும்.',
        modelAnswerHint:
            'I shared the quality risk clearly and proposed shipping the core slice first followed by phase two.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Decision Making',
        question:
            'Describe a difficult decision you had to make with incomplete information.',
        focusKeyword: 'decision',
        tip: 'Explain how you weighed risks and kept the choice reversible.',
        tamilTip: 'குறைந்த தகவலுடன் அபாயங்களை எடைபோட்டு முடிவெடுத்ததைக் கூறுங்கள்.',
        modelAnswerHint:
            'I picked the lowest-risk reversible option, validated quickly with feedback, and iterated based on real results.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Receiving Praise',
        question:
            'What compliment from a manager, teacher, or peer meant the most to you, and why?',
        focusKeyword: 'impact',
        tip: 'Reveals your core values (reliability, helpfulness, curiosity).',
        tamilTip: 'உங்களுக்குப் பிடித்த ஒரு பாராட்டை அதன் காரணத்துடன் கூறுங்கள்.',
        modelAnswerHint:
            'A lead appreciated that teammates felt safe bringing blockers to me early during stressful launches.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Adaptability',
        question:
            'What is one opinion about your field that you changed your mind on over the past year?',
        focusKeyword: 'growth',
        tip: 'Shows open-mindedness and continuous improvement.',
        tamilTip: 'அனுபவத்தால் உங்கள் பார்வை எப்படி முதிர்ச்சியடைந்தது என்பதைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I used to chase clever code; now I value simple, readable code that any teammate can debug quickly.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Attention to Detail',
        question:
            'Share a small detail you caught that prevented a bigger issue later.',
        focusKeyword: 'detail',
        tip: 'Specific check or edge case + what it saved.',
        tamilTip: 'நீங்கள் கவனித்த சிறிய தவறு எவ்வாறு பெரிய பிரச்சனையைத் தடுத்தது என்று கூறுங்கள்.',
        modelAnswerHint:
            'I spotted a buffer-size mismatch in testing before release, avoiding crashes on live user devices.',
      ),

      // --- HR, Career Goals & Closing (14 distinct prompts) ---
      ResumeInterviewQuestion(
        index: 0,
        category: 'Role Fit',
        question:
            'Why should we hire you over other qualified candidates for this $role role?',
        focusKeyword: role,
        tip: 'Match two verified resume strengths directly to team impact.',
        tamilTip: 'இரண்டு பலங்களை இந்தப் பணியின் தேவைகளுடன் இணைத்துக் கூறுங்கள்.',
        modelAnswerHint:
            'I combine hands-on strength in ${skillAt(0)} with clear ownership and calm communication under deadlines.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Career Goals',
        question:
            'Where do you see yourself growing professionally over the next two to three years?',
        focusKeyword: 'goals',
        tip: 'Tie ambition to skill mastery and helping others grow.',
        tamilTip: 'திறன் வளர்ச்சி மற்றும் குழு தலைமை இலக்கை இணைத்துப் பேசுங்கள்.',
        modelAnswerHint:
            'I aim to deepen my expertise in ${skillAt(0)}, lead larger features, and mentor junior teammates.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Why This Move',
        question:
            'What excites you most about moving to your next opportunity right now?',
        focusKeyword: 'growth',
        tip: 'Stay forward-looking and positive — never complain about past teams.',
        tamilTip: 'எதிர்கால வாய்ப்புகளைப் பற்றி நேர்மறையாகக் கூறுங்கள்.',
        modelAnswerHint:
            'I am looking for bigger product challenges where I can learn from strong peers and create measurable impact.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'First 90 Days',
        question:
            'What would your focus be during your first 30, 60, and 90 days in a new role?',
        focusKeyword: '90 days',
        tip: '30: learn & listen • 60: deliver small wins • 90: own end-to-end work.',
        tamilTip: '30: கற்றுக்கொள்ளுதல் • 60: சிறிய வெற்றிகள் • 90: முழுப் பொறுப்பு.',
        modelAnswerHint:
            'In 30 days I will learn the codebase and team; in 60 deliver features smoothly; in 90 own bigger improvements.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Work-Life Balance',
        question:
            'How do you recharge after a demanding sprint or intense study week?',
        focusKeyword: 'balance',
        tip: 'Shows healthy, sustainable energy.',
        tamilTip: 'ஓய்வும் ஆரோக்கியமும் உங்களை எப்படி உற்சாகமாக வைக்கின்றன என்று கூறுங்கள்.',
        modelAnswerHint:
            'I unwind with evening walks, music, and quality family time so I return fresh and focused.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Leadership Style',
        question:
            'What does good leadership mean to you — even without a manager title?',
        focusKeyword: 'leadership',
        tip: 'Ownership, empathy, clear communication, and raising the bar.',
        tamilTip: 'பொறுப்புணர்வு, உதவி மனப்பான்மை மற்றும் தெளிவான வழிகாட்டுதல் குறித்துக் கூறுங்கள்.',
        modelAnswerHint:
            'Good leadership means owning outcomes, supporting peers when blocked, and communicating transparently.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Innovation',
        question:
            'Tell me about one small idea or shortcut you introduced that saved your team time.',
        focusKeyword: 'innovation',
        tip: 'Highlight initiative and measurable time savings.',
        tamilTip: 'நீங்கள் உருவாக்கிய சிறிய மாற்றம் எப்படி நேரத்தை மிச்சப்படுத்தியது என்று சொல்லுங்கள்.',
        modelAnswerHint:
            'I created a reusable checklist and template that cut repetitive setup work noticeably for everyone.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Salary & Expectations',
        question:
            'How do you prefer to approach compensation discussions in an interview?',
        focusKeyword: 'compensation',
        tip: 'Keep it polite, market-aligned, and open to overall growth.',
        tamilTip: 'பணிப்பொறுப்பும் சந்தை தரமும் இணைத்துப் பணிவாகப் பதிலளியுங்கள்.',
        modelAnswerHint:
            'I focus on fair market compensation matching the role\'s scope, alongside long-term learning and impact.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Continuous Habits',
        question:
            'How do you keep your skills up to date outside daily work hours?',
        focusKeyword: 'habits',
        tip: 'Reading docs, small side projects, blogs, or practicing English daily.',
        tamilTip: 'சிறிய பயிற்சித் திட்டங்கள் மற்றும் தொடர் கற்றல் பழக்கங்களைக் குறிப்பிடுங்கள்.',
        modelAnswerHint:
            'I build tiny experiments, follow release notes, and practice explaining ideas clearly every week.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Customer Focus',
        question:
            'How do you keep the real end user in mind when making technical decisions?',
        focusKeyword: 'customer',
        tip: 'Think speed, clarity, accessibility, and zero confusion.',
        tamilTip: 'வேகம், எளிமை, தெளிவு ஆகியவற்றைப் பயனர் கோணத்தில் சிந்திக்கவும்.',
        modelAnswerHint:
            'I always test my work as a first-time user and ask whether every extra step truly helps them.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Diversity & Perspectives',
        question:
            'How do you respond when a teammate proposes an idea completely opposite to yours?',
        focusKeyword: 'openness',
        tip: 'Ask curious questions before defending your own idea.',
        tamilTip: 'அவர்களின் பார்வையை முதலில் ஆர்வமாகக் கேட்டுப் பின்னர் உங்கள் கருத்தைச் சொல்லுங்கள்.',
        modelAnswerHint:
            'I ask what problem their approach solves best, compare pros and cons objectively, and pick what serves users.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Availability & Closing',
        question:
            'Do you have any questions you would like to ask the hiring team about this role?',
        focusKeyword: 'questions',
        tip: 'Ask about success metrics, team workflow, or upcoming goals.',
        tamilTip: 'வெற்றி அளவீடுகள் அல்லது குழுவின் அடுத்த இலக்குகளைப் பற்றிக் கேளுங்கள்.',
        modelAnswerHint:
            'Yes — what does a great first three months look like for someone stepping into this role?',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'English & Communication',
        question:
            'How do you make sure important decisions from a call are never forgotten afterwards?',
        focusKeyword: 'follow-up',
        tip: 'Send a concise 3-line summary with owner and date.',
        tamilTip: 'அழைப்பிற்குப் பின் சுருக்கமான summary, பொறுப்பாளர், தேதி ஆகியவற்றைப் பகிரலாம்.',
        modelAnswerHint:
            'I send a brief summary listing key decisions, next owners, and target dates right after the call.',
      ),
      ResumeInterviewQuestion(
        index: 0,
        category: 'Final Pitch',
        question:
            'Before we finish, give me one memorable sentence describing what kind of teammate you are.',
        focusKeyword: 'teammate',
        tip: 'End warm, confident, and concise.',
        tamilTip: 'உங்களைப் பற்றிய நம்பிக்கையான, சுருக்கமான ஒரு வரியுடன் முடியுங்கள்.',
        modelAnswerHint:
            'I am a calm, dependable builder who learns fast, listens closely, and cares deeply about shipping quality work.',
      ),
    ];

    // Prefer fresh questions NOT in excludedKeys, then top up if exhausted.
    final fresh = <ResumeInterviewQuestion>[];
    final previouslyUsed = <ResumeInterviewQuestion>[];
    final seenThisSet = <String>{};

    for (final q in pool) {
      final key = questionKey(q);
      if (!seenThisSet.add(key)) {
        continue;
      }
      if (excludedKeys.contains(key)) {
        previouslyUsed.add(q);
      } else {
        fresh.add(q);
      }
    }

    fresh.shuffle(rng);
    previouslyUsed.shuffle(rng);

    final neededOthers = questionsPerInterview - 1;
    final picked = <ResumeInterviewQuestion>[
      ...fresh.take(neededOthers),
    ];
    if (picked.length < neededOthers) {
      picked.addAll(previouslyUsed.take(neededOthers - picked.length));
    }

    // Re-index Q1 = Self Intro (index 0), Q2..Q30 = indices 1..29.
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

      // Even if no grammar mistake occurred, suggest a stronger polished line
      // for any answer that was short, used fillers, or scored under 8/10.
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
        strengths: const <String>['Uploaded and analyzed resume successfully'],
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
        'Answer more of the ${resume.questions.length} questions next round to boost confidence score.',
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
        : 'Good warm-up! Read aloud the Suggested Improve Lines below and start a fresh 30-question round anytime.';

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
