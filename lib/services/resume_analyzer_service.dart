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

/// Parses uploaded PDF/TXT or pasted resumes, extracts skills, projects,
/// workflow domains, and notable claims, builds a **150-question multi-type
/// bank**, shuffles **30 balanced questions per session** (Q1 ALWAYS
/// Self-Intro, Q2–Q30 covering every question type without repeating across
/// sessions until the 149-question pool is exhausted), and scores completed
/// interviews with **Suggested Improve Lines**.
class ResumeAnalyzerService {
  const ResumeAnalyzerService._();

  static const int totalBankSize = ResumeQuestionBank.totalBankSize; // 150
  static const int questionsPerInterview = 30;

  /// Canonical skill name mapped to lowercase match aliases.
  static const List<(String, List<String>)> _skillCatalog =
      <(String, List<String>)>[
        // Mobile & Flutter
        ('Flutter', <String>['flutter']),
        ('Dart', <String>['dart']),
        ('Impeller', <String>['impeller']),
        ('Platform Channels', <String>['platform channel', 'platform channels', 'methodchannel', 'eventchannel']),
        ('Pigeon', <String>['pigeon']),
        ('Dart FFI', <String>['ffi', 'ffigen', 'jnigen']),
        ('Melos', <String>['melos', 'monorepo']),
        ('GoRouter', <String>['gorouter', 'go_router', 'navigator 2']),
        ('Deep Linking', <String>['deep link', 'deep linking', 'app links', 'universal links']),
        ('Golden Testing', <String>['golden test', 'golden testing', 'golden tests']),
        ('Patrol', <String>['patrol']),
        ('Shorebird', <String>['shorebird', 'code push', 'ota']),
        ('Fastlane', <String>['fastlane', 'codemagic']),
        ('Sentry', <String>['sentry']),
        ('SQLCipher', <String>['sqlcipher']),
        ('Certificate Pinning', <String>['certificate pinning', 'ssl pinning', 'tls pinning']),
        ('BLoC', <String>['bloc']),
        ('Cubit', <String>['cubit']),
        ('Provider', <String>['provider']),
        ('Riverpod', <String>['riverpod']),
        ('GetX', <String>['getx']),
        ('Equatable', <String>['equatable']),
        ('Clean Architecture', <String>['clean architecture']),
        ('MVVM', <String>['mvvm']),
        ('Android', <String>['android']),
        ('Kotlin', <String>['kotlin']),
        ('Java', <String>['java']),
        ('Jetpack Compose', <String>['jetpack compose', 'compose']),
        ('Coroutines', <String>['coroutines', 'coroutine']),
        ('WorkManager', <String>['workmanager']),
        ('Material Design', <String>['material design']),
        ('iOS', <String>['ios']),
        ('Swift', <String>['swift']),
        ('SwiftUI', <String>['swiftui']),
        ('React Native', <String>['react native']),
        // Networking & Persistence
        ('REST API', <String>['rest api', 'rest apis', 'restful', 'rest']),
        ('GraphQL', <String>['graphql']),
        ('Dio', <String>['dio']),
        ('Retrofit', <String>['retrofit']),
        ('OkHttp', <String>['okhttp']),
        ('WebSocket', <String>['websocket', 'websockets', 'web socket']),
        ('Floor', <String>['floor']),
        ('Room', <String>['room']),
        ('SQLite', <String>['sqlite']),
        ('SharedPreferences', <String>['sharedpreferences', 'shared preferences']),
        ('Hive', <String>['hive']),
        ('Drift', <String>['drift']),
        ('SQL', <String>['sql']),
        ('MySQL', <String>['mysql']),
        ('PostgreSQL', <String>['postgresql', 'postgres']),
        ('MongoDB', <String>['mongodb', 'mongo']),
        ('Firestore', <String>['firestore', 'cloud firestore']),
        ('Redis', <String>['redis']),
        // Firebase & Cloud / Web infra
        ('Firebase', <String>['firebase']),
        ('Firebase Auth', <String>['firebase auth', 'firebase authentication']),
        ('Crashlytics', <String>['crashlytics']),
        ('FCM', <String>['fcm', 'firebase cloud messaging', 'push notification', 'push notifications']),
        ('AWS', <String>['aws', 'amazon web services']),
        ('Azure', <String>['azure']),
        ('GCP', <String>['gcp', 'google cloud']),
        ('Render', <String>['render']),
        ('Netlify', <String>['netlify']),
        ('Vercel', <String>['vercel']),
        ('CORS', <String>['cors', 'cross-origin']),
        ('Docker', <String>['docker']),
        ('Kubernetes', <String>['kubernetes', 'k8s']),
        ('CI/CD', <String>['ci/cd', 'cicd', 'github actions']),
        ('Jenkins', <String>['jenkins']),
        ('Linux', <String>['linux']),
        // Web & Frontend
        ('React', <String>['react', 'reactjs']),
        ('Next.js', <String>['next.js', 'nextjs']),
        ('TypeScript', <String>['typescript']),
        ('JavaScript', <String>['javascript']),
        ('HTML', <String>['html', 'html5']),
        ('CSS', <String>['css', 'css3']),
        ('Tailwind', <String>['tailwind', 'tailwindcss']),
        ('Redux', <String>['redux']),
        ('Angular', <String>['angular']),
        ('Vue', <String>['vue', 'vue.js', 'vuejs']),
        // Backend
        ('Node.js', <String>['node.js', 'nodejs']),
        ('Express', <String>['express', 'express.js']),
        ('Python', <String>['python']),
        ('Django', <String>['django']),
        ('FastAPI', <String>['fastapi']),
        ('Flask', <String>['flask']),
        ('Spring Boot', <String>['spring boot']),
        ('C#', <String>['c#']),
        ('.NET', <String>['.net', 'dotnet']),
        ('C++', <String>['c++']),
        ('Go', <String>['golang']),
        ('JWT', <String>['jwt', 'json web token']),
        ('OAuth', <String>['oauth', 'oauth2']),
        // Testing, Tools & Enterprise
        ('Unit Testing', <String>['unit testing', 'unit test', 'unit tests', 'bloc_test']),
        ('Widget Testing', <String>['widget testing', 'widget test', 'widget tests']),
        ('Integration Testing', <String>['integration testing', 'integration test']),
        ('Selenium', <String>['selenium']),
        ('Cypress', <String>['cypress']),
        ('Manual Testing', <String>['manual testing']),
        ('QA', <String>['qa', 'quality assurance']),
        ('Testing', <String>['testing']),
        ('Git', <String>['git']),
        ('GitHub', <String>['github']),
        ('Postman', <String>['postman']),
        ('Figma', <String>['figma']),
        ('UI/UX', <String>['ui/ux', 'ux design']),
        ('Android Studio', <String>['android studio']),
        ('VS Code', <String>['vs code', 'vscode']),
        ('Agile', <String>['agile']),
        ('Scrum', <String>['scrum']),
        ('Jira', <String>['jira']),
        ('SAP', <String>['sap', 'odata', 'bapi']),
        ('QR / Barcode', <String>['qr', 'barcode', 'scanner']),
        ('Offline Sync', <String>['offline', 'synchronisation', 'synchronization']),
        ('Play Console', <String>['play console', 'google play']),
        ('App Store', <String>['app store', 'testflight']),
        // Data & Business
        ('Machine Learning', <String>['machine learning']),
        ('AI', <String>['artificial intelligence', 'ai']),
        ('Deep Learning', <String>['deep learning']),
        ('Data Science', <String>['data science']),
        ('Pandas', <String>['pandas']),
        ('NumPy', <String>['numpy']),
        ('TensorFlow', <String>['tensorflow']),
        ('Power BI', <String>['power bi']),
        ('Tableau', <String>['tableau']),
        ('Excel', <String>['excel']),
        ('Analytics', <String>['analytics']),
        ('Digital Marketing', <String>['digital marketing']),
        ('SEO', <String>['seo']),
        ('Sales', <String>['sales']),
        ('CRM', <String>['crm']),
        ('Accounting', <String>['accounting']),
        ('Communication', <String>['communication']),
        ('Leadership', <String>['leadership']),
        ('Problem Solving', <String>['problem solving']),
        ('Teamwork', <String>['teamwork']),
      ];

  static const List<(String, List<String>)> _domainPatterns =
      <(String, List<String>)>[
        (
          'SAP / Warehouse',
          <String>[
            'sap',
            'warehouse',
            'inventory',
            'barcode',
            'qr scanner',
            'production confirmation',
            'quality rejection',
            'handheld',
          ],
        ),
        (
          'Ticketing / Workflow',
          <String>[
            'ticketing',
            'ticket lifecycle',
            'service ticket',
            'maintenance',
            'requester',
            'technician',
            'approver',
          ],
        ),
        (
          'Workforce / Attendance',
          <String>[
            'workforce',
            'attendance',
            'check-in',
            'check-out',
            'work-from-home',
            'leave',
            'alms',
          ],
        ),
        (
          'Multi-Platform / Web',
          <String>[
            'multi-platform',
            'netlify',
            'render',
            'cors',
            'desktop',
            'web frontend',
          ],
        ),
        (
          'E-Commerce',
          <String>[
            'e-commerce',
            'ecommerce',
            'shopping cart',
            'checkout',
            'catalog',
            'razorpay',
            'stripe',
          ],
        ),
        (
          'Healthcare',
          <String>[
            'healthcare',
            'hospital',
            'patient',
            'appointment',
            'clinic',
            'medical',
          ],
        ),
        (
          'Fintech / Payments',
          <String>[
            'fintech',
            'banking',
            'payment',
            'wallet',
            'upi',
            'ledger',
            'invoice',
          ],
        ),
        (
          'Real-Time / Voice',
          <String>[
            'real-time',
            'realtime',
            'websocket',
            'speech-to-speech',
            'live voice',
            'streaming',
          ],
        ),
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

  /// Parses raw resume text, generates a **150-question multi-type bank**, and
  /// shuffles **30 balanced questions for this session** (`Q1 Self Intro + 29`).
  static ParsedResume analyze({
    required String rawText,
    required String fileName,
    String fallbackName = 'Candidate',
    Set<String> excludedQuestionKeys = const <String>{},
    ResumeQuestionType? focusType,
    ResumeSeniority? seniorityOverride,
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
    final detectedYears = _extractYears(cleanedText);
    final seniority =
        seniorityOverride ?? _detectSeniority(cleanedText, detectedYears);
    final experienceSummary = _extractExperienceSummary(cleanedText);
    final projects = _extractProjects(lines, cleanedText);
    final experienceHighlights = _extractSectionItems(
      lines,
      headers: const <String>[
        'experience',
        'work experience',
        'professional experience',
        'employment',
        'employment history',
        'internship',
        'internships',
      ],
      limit: 6,
    );
    final education = _extractEducation(lines);
    final detectedDomains = _extractDomains(cleanedText);
    final resumeClaims = _extractClaims(cleanedText);

    final fullBank = ResumeQuestionBank.generate150(
      role: detectedRole,
      skills: skills,
      projects: projects,
      experienceSummary: experienceSummary,
      experienceHighlights: experienceHighlights,
      education: education,
      domains: detectedDomains,
      claims: resumeClaims,
      seniority: seniority,
      yearsOfExperience: detectedYears,
    );

    final session30 = _shuffleSessionFromBank(
      fullBank: fullBank,
      excludedKeys: excludedQuestionKeys,
      focusType: focusType,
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
      detectedDomains: detectedDomains,
      resumeClaims: resumeClaims,
      detectedYears: detectedYears,
      seniority: seniority,
      activeFocusType: focusType,
      analyzedAt: DateTime.now(),
    );
  }

  /// Shuffles a fresh **30-question session** (keeping Q1 Self Intro) from the
  /// resume's existing 150-question bank, avoiding [excludedQuestionKeys] and
  /// optionally prioritizing [focusType] or switching [seniority].
  static ParsedResume regenerateQuestions(
    ParsedResume existing, {
    required Set<String> excludedQuestionKeys,
    ResumeQuestionType? focusType,
    bool updateFocusType = false,
    ResumeSeniority? seniority,
    bool updateSeniority = false,
    int? randomSeed,
  }) {
    final resolvedFocus = updateFocusType ? focusType : existing.activeFocusType;
    final resolvedSeniority =
        updateSeniority && seniority != null ? seniority : existing.seniority;
    final needsRebuild =
        (resolvedSeniority != ResumeSeniority.all &&
            existing.questionBank.length < totalBankSize) ||
        resolvedSeniority != existing.seniority;
    final bank = needsRebuild
        ? ResumeQuestionBank.generate150(
            role: existing.detectedRole,
            skills: existing.skills,
            projects: existing.projects,
            experienceSummary: existing.experienceSummary,
            experienceHighlights: existing.experienceHighlights,
            education: existing.education,
            domains: existing.detectedDomains,
            claims: existing.resumeClaims,
            seniority: resolvedSeniority,
            yearsOfExperience: existing.detectedYears,
          )
        : existing.questionBank;

    final session30 = _shuffleSessionFromBank(
      fullBank: bank,
      excludedKeys: excludedQuestionKeys,
      focusType: resolvedFocus,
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
      detectedDomains: existing.detectedDomains,
      resumeClaims: existing.resumeClaims,
      detectedYears: existing.detectedYears,
      seniority: resolvedSeniority,
      activeFocusType: resolvedFocus,
      analyzedAt: DateTime.now(),
    );
  }

  static List<ResumeInterviewQuestion> _shuffleSessionFromBank({
    required List<ResumeInterviewQuestion> fullBank,
    required Set<String> excludedKeys,
    ResumeQuestionType? focusType,
    int? seed,
  }) {
    final rng = math.Random(seed);
    final selfIntro = fullBank.first;
    final selfIntroKey = questionKey(selfIntro);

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

    final neededOthers = questionsPerInterview - 1;
    final pickedKeys = <String>{selfIntroKey};
    final picked = <ResumeInterviewQuestion>[];

    void addUnique(ResumeInterviewQuestion q) {
      if (picked.length >= neededOthers) return;
      if (pickedKeys.add(questionKey(q))) {
        picked.add(q);
      }
    }

    if (focusType != null) {
      final freshFocus = fresh.where((q) => q.type == focusType).toList()
        ..shuffle(rng);
      final usedFocus = usedBefore.where((q) => q.type == focusType).toList()
        ..shuffle(rng);
      final freshOther = fresh.where((q) => q.type != focusType).toList()
        ..shuffle(rng);
      final usedOther = usedBefore.where((q) => q.type != focusType).toList()
        ..shuffle(rng);

      for (final q in freshFocus) {
        addUnique(q);
      }
      for (final q in usedFocus) {
        addUnique(q);
      }
      for (final q in freshOther) {
        addUnique(q);
      }
      for (final q in usedOther) {
        addUnique(q);
      }
    } else {
      // Stratified round-robin shuffle across ALL question types so every
      // 30-question session contains Coding, Real-Time, Functional, Project,
      // Architecture, APIs & DB, Fundamentals, and Intro/HR — while still
      // draining all 149 fresh questions with zero repeats across 5 rounds!
      void pickBalanced(List<ResumeInterviewQuestion> pool) {
        final byType = <ResumeQuestionType, List<ResumeInterviewQuestion>>{};
        for (final q in pool) {
          byType.putIfAbsent(q.type, () => <ResumeInterviewQuestion>[]).add(q);
        }
        final typeOrder = byType.keys.toList()..shuffle(rng);
        for (final list in byType.values) {
          list.shuffle(rng);
        }
        var addedInPass = true;
        var cursor = 0;
        while (picked.length < neededOthers && addedInPass) {
          addedInPass = false;
          for (final type in typeOrder) {
            final bucket = byType[type]!;
            if (cursor < bucket.length) {
              addUnique(bucket[cursor]);
              addedInPass = true;
              if (picked.length >= neededOthers) break;
            }
          }
          cursor++;
        }
      }

      pickBalanced(fresh);
      pickBalanced(usedBefore);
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
          type: picked[i].type,
          codeSnippet: picked[i].codeSnippet,
          difficulty: picked[i].difficulty,
          followUpQuestion: picked[i].followUpQuestion,
          isResumeGrounded: picked[i].isResumeGrounded,
        ),
    ];
  }

  static String _extractName(List<String> lines, String fallback) {
    for (final line in lines.take(6)) {
      if (line.contains('@') ||
          line.contains('http') ||
          RegExp(r'\d{5,}').hasMatch(line)) {
        continue;
      }
      final lower = line.toLowerCase();
      if (lower.startsWith('resume') ||
          lower.startsWith('curriculum') ||
          lower.contains('interview questions')) {
        continue;
      }
      final words = line.split(RegExp(r'\s+'));
      if (words.isNotEmpty && words.length <= 4 && line.length <= 36) {
        return line;
      }
    }
    return fallback;
  }

  static bool _matchesAlias(String lowerText, String alias) {
    // Handle symbols like c++, c#, .net, ci/cd, ui/ux safely.
    if (alias.contains('+') ||
        alias.contains('#') ||
        alias.contains('/') ||
        alias.startsWith('.')) {
      return lowerText.contains(alias);
    }
    if (alias.length <= 4) {
      return RegExp('\\b${RegExp.escape(alias)}\\b', caseSensitive: false)
          .hasMatch(lowerText);
    }
    return lowerText.contains(alias);
  }

  static List<String> _extractSkills(String text) {
    final lower = text.toLowerCase();
    final found = <String>[];
    final seen = <String>{};
    for (final (canonical, aliases) in _skillCatalog) {
      if (aliases.any((alias) => _matchesAlias(lower, alias))) {
        if (seen.add(canonical.toLowerCase())) {
          found.add(canonical);
        }
      }
    }
    // Avoid redundant generic 'Testing' if specific test skills exist.
    if (found.contains('Testing') &&
        (found.contains('Unit Testing') ||
            found.contains('Widget Testing') ||
            found.contains('Integration Testing') ||
            found.contains('Manual Testing'))) {
      found.remove('Testing');
    }
    return found.take(28).toList();
  }

  static List<String> _extractDomains(String text) {
    final lower = text.toLowerCase();
    final domains = <String>[];
    for (final (domain, keywords) in _domainPatterns) {
      if (keywords.any(lower.contains)) {
        domains.add(domain);
      }
    }
    return domains;
  }

  static List<String> _extractClaims(String text) {
    final patterns = <RegExp>[
      RegExp(
        r'\b\d[\d,\.]*\s*\+?\s*(?:downloads?|users?|active users?)\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\b(?:more than\s+)?\d+\s*\+?\s*(?:enterprise\s+)?(?:mobile\s+)?(?:applications?|apps?)\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\b\d+(?:\.\d+)?\s*\+?\s*(?:ios|android)\s+(?:applications?|apps?)\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\b\d{1,3}\s*%\s*(?:faster|reduction|improvement|increase|crash(?:\s+rate)?\s+reduction|less|boost|saved)\b',
        caseSensitive: false,
      ),
      RegExp(
        r'\breduced\s+[a-z\s]{2,24}\s+by\s+\d{1,3}\s*%',
        caseSensitive: false,
      ),
    ];

    final results = <String>[];
    final seen = <String>{};
    for (final regex in patterns) {
      for (final match in regex.allMatches(text)) {
        final raw = match.group(0)?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
        if (raw.length < 4) continue;
        if (seen.add(raw.toLowerCase())) {
          results.add(raw);
          if (results.length >= 6) return results;
        }
      }
    }
    return results;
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

  static double _extractYears(String text) {
    final match = RegExp(
      r'(\d+(?:\.\d+)?)\s*\+?\s*(?:years?|yrs?)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return 0;
    return double.tryParse(match.group(1)!) ?? 0;
  }

  static ResumeSeniority _detectSeniority(String text, double years) {
    final lower = text.toLowerCase();
    if (years >= 5.0 ||
        RegExp(
          r'\b(senior|sr\.?|lead|tech lead|architect|staff|principal|engineering manager)\b',
        ).hasMatch(lower)) {
      return ResumeSeniority.senior;
    }
    if ((years > 0 && years < 2.0) ||
        RegExp(r'\b(fresher|intern|trainee|junior|entry[\s-]level)\b')
            .hasMatch(lower)) {
      return ResumeSeniority.basic;
    }
    return ResumeSeniority.mid;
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

  static List<String> _extractProjects(List<String> lines, String cleanedText) {
    final sectionProjects = _extractSectionItems(
      lines,
      headers: const <String>[
        'project',
        'projects',
        'key projects',
        'academic projects',
        'personal projects',
        'selected projects',
        'notable projects',
        'enterprise projects',
        'project experience',
        'mobile applications',
      ],
      limit: 6,
    );
    if (sectionProjects.isNotEmpty) {
      return sectionProjects;
    }

    // Fallback: extract named projects from Q&A-style docs or summaries
    // (e.g., "Explain the Nelcast QR Scanner project." or "Service Ticket: ...").
    final fallback = <String>[];
    final seen = <String>{};
    final explainRegex = RegExp(
      r'explain\s+(?:the\s+)?([A-Z][A-Za-z0-9 &_-]{2,40}?)\s+project\b',
      caseSensitive: false,
    );
    for (final match in explainRegex.allMatches(cleanedText)) {
      final name = match.group(1)?.trim() ?? '';
      if (name.length >= 3 && seen.add(name.toLowerCase())) {
        fallback.add(name);
        if (fallback.length >= 6) return fallback;
      }
    }

    final bulletProjectRegex = RegExp(
      r'^([A-Z][A-Za-z0-9 ]{2,34}(?:App|Scanner|Portal|System|Platform|Tracker|Ticket|Steels|Dashboard|Hub))\s*(?:[-–—:]|\s+is\s+)',
    );
    for (final line in lines) {
      final stripped = line.replaceFirst(RegExp(r'^[•\-\*\d\.)]+\s*'), '').trim();
      final match = bulletProjectRegex.firstMatch(stripped);
      if (match != null) {
        final name = match.group(1)?.trim() ?? '';
        if (name.length >= 3 && seen.add(name.toLowerCase())) {
          fallback.add(name);
          if (fallback.length >= 6) return fallback;
        }
      }
    }
    return fallback;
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
      'core competencies',
      'certifications',
      'achievements',
      'languages',
      'declaration',
      'hobbies',
      'summary',
      'contact',
      'references',
      'tools',
      'final reminders',
      'resume facts',
      'work experience',
      'professional experience',
      'experience',
    ];

    for (final line in lines) {
      final clean = line.toLowerCase().replaceAll(':', '').trim();
      if (!inSection) {
        if (headers.any((h) => clean == h || clean.startsWith('$h '))) {
          inSection = true;
        } else if (headers.any((h) => clean.startsWith(h) && clean.length < 32)) {
          inSection = true;
        }
        continue;
      }
      if (headers.any((h) => clean == h)) {
        continue;
      }
      if (stopHeaders.any(
        (h) =>
            !headers.contains(h) &&
            (clean == h || (clean.startsWith(h) && clean.length < 28)),
      )) {
        break;
      }
      final trimmed = line.replaceFirst(RegExp(r'^[•\-\*\d\.)]+\s*'), '').trim();
      if (trimmed.length >= 6 && trimmed.length <= 160) {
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

  /// Builds a realistic **Mock Interview panel round** (default 8 main Qs):
  /// Q1 is always Self Intro, followed by a balanced panel prioritizing
  /// resume-grounded questions and follow-up-ready topics across Project,
  /// Coding, Real-Time, Functional, Architecture, APIs & DB, and Fundamentals.
  static List<ResumeInterviewQuestion> buildMockRound(
    ParsedResume resume, {
    int mainQuestions = 8,
    int? randomSeed,
  }) {
    final source = resume.questionBank.isNotEmpty
        ? resume.questionBank
        : resume.questions;
    if (source.isEmpty) return const <ResumeInterviewQuestion>[];

    final rng = math.Random(randomSeed);
    final selfIntro = source.first;
    final usedKeys = <String>{questionKey(selfIntro)};
    final picked = <ResumeInterviewQuestion>[selfIntro];

    final panelOrder = <ResumeQuestionType>[
      ResumeQuestionType.projectDeepDive,
      ResumeQuestionType.functional,
      ResumeQuestionType.architecture,
      ResumeQuestionType.coding,
      ResumeQuestionType.realTimeScenario,
      ResumeQuestionType.apisAndData,
      ResumeQuestionType.fundamentals,
    ];

    final remaining = source.skip(1).toList();
    // Prefer resume-grounded and follow-up-rich questions inside each slot!
    for (final type in panelOrder) {
      if (picked.length >= mainQuestions) break;
      final candidates = remaining.where((q) {
        if (q.type != type) return false;
        return !usedKeys.contains(questionKey(q));
      }).toList()
        ..shuffle(rng)
        ..sort((a, b) {
          final aScore =
              (a.isResumeGrounded ? 2 : 0) +
              (a.followUpQuestion.isNotEmpty ? 1 : 0);
          final bScore =
              (b.isResumeGrounded ? 2 : 0) +
              (b.followUpQuestion.isNotEmpty ? 1 : 0);
          return bScore.compareTo(aScore);
        });
      if (candidates.isNotEmpty) {
        final chosen = candidates.first;
        usedKeys.add(questionKey(chosen));
        picked.add(chosen);
      }
    }

    // Top up cleanly if a narrow bank couldn't fill every panel slot.
    if (picked.length < mainQuestions) {
      for (final q in remaining) {
        if (picked.length >= mainQuestions) break;
        if (usedKeys.add(questionKey(q))) {
          picked.add(q);
        }
      }
    }

    return <ResumeInterviewQuestion>[
      for (var i = 0; i < picked.length; i++)
        ResumeInterviewQuestion(
          index: i,
          category: picked[i].category,
          question: picked[i].question,
          focusKeyword: picked[i].focusKeyword,
          tip: picked[i].tip,
          tamilTip: picked[i].tamilTip,
          modelAnswerHint: picked[i].modelAnswerHint,
          type: picked[i].type,
          codeSnippet: picked[i].codeSnippet,
          difficulty: picked[i].difficulty,
          followUpQuestion: picked[i].followUpQuestion,
          isResumeGrounded: picked[i].isResumeGrounded,
        ),
    ];
  }

  /// Evaluates a single live turn during **Mock Interview** mode so Kavya
  /// responds like a real interviewer with a score, reaction, and optional
  /// follow-up probe trigger.
  static ({int score, String reaction, bool triggerProbe, String probeQuestion})
  evaluateTurn({
    required ResumeInterviewQuestion question,
    required String answer,
    required bool alreadyProbed,
    required bool hasGrammarMistake,
  }) {
    final cleaned = answer.trim();
    final lower = cleaned.toLowerCase();
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final wordCount = words.length;
    final fillers = RegExp(
      r'\b(um+|uh+|actually|basically|like|you know)\b',
      caseSensitive: false,
    ).allMatches(cleaned).length;
    final hitFocus = lower.contains(question.focusKeyword.toLowerCase());

    var score = 5;
    if (wordCount >= 22) {
      score += 3;
    } else if (wordCount >= 12) {
      score += 2;
    } else if (wordCount >= 6) {
      score += 1;
    }
    if (hitFocus) score += 1;
    if (!hasGrammarMistake) score += 1;
    if (fillers >= 2) score -= 1;
    score = score.clamp(2, 10);

    final hasExplicitFollowUp = question.followUpQuestion.trim().isNotEmpty;
    final triggerProbe =
        !alreadyProbed && (hasExplicitFollowUp || wordCount < 14);
    final probeQuestion = hasExplicitFollowUp
        ? question.followUpQuestion.trim()
        : 'That was brief—can you walk me through a concrete edge case or trade-off you handled around ${question.focusKeyword}?';

    final reaction = triggerProbe
        ? (score >= 8
              ? 'Solid answer! Let me ask one deeper follow-up on that.'
              : 'Good start. Let me probe a bit deeper so you can give more detail.')
        : (score >= 8
              ? 'Great depth, thank you! Let us move to the next area.'
              : 'Got it, noted! Let us continue to the next question.');

    return (
      score: score,
      reaction: reaction,
      triggerProbe: triggerProbe,
      probeQuestion: probeQuestion,
    );
  }

  /// Evaluates all answers recorded during a resume interview and produces
  /// an overall score (0–100), 4-dimension breakdown, strengths, improvements,
  /// per-question scores, mistakes list, **Hire Verdict**, AND **Suggested
  /// Improve Lines**.
  static ResumeInterviewReport evaluateInterview({
    required ParsedResume resume,
    required List<String> userAnswersByQuestion,
    required bool tamilModeEnabled,
    InterviewSessionMode sessionMode = InterviewSessionMode.practice30,
    int durationSeconds = 0,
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
          isFollowUp: q.category == 'Follow-Up Probe',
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
        sessionMode: sessionMode,
        hireDecision: 'Incomplete',
        durationSeconds: durationSeconds,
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

    final hireDecision = overallScore >= 85
        ? 'Strong Hire'
        : overallScore >= 72
        ? 'Hire'
        : overallScore >= 58
        ? 'Leaning Hire'
        : 'Needs Prep';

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
      sessionMode: sessionMode,
      hireDecision: hireDecision,
      durationSeconds: durationSeconds,
      completedAt: DateTime.now(),
    );
  }
}
