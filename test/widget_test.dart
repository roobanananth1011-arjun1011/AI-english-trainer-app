import 'dart:async';
import 'dart:typed_data';

import 'package:ai_speaker_partner/app.dart';
import 'package:ai_speaker_partner/bloc/voice_call/voice_call_bloc.dart';
import 'package:ai_speaker_partner/bloc/voice_call/voice_call_event.dart';
import 'package:ai_speaker_partner/bloc/voice_call/voice_call_state.dart';
import 'package:ai_speaker_partner/data/models/call_session_summary.dart';
import 'package:ai_speaker_partner/data/models/conversation_turn.dart';
import 'package:ai_speaker_partner/data/models/mistake_record.dart';
import 'package:ai_speaker_partner/data/models/progress_stats.dart';
import 'package:ai_speaker_partner/data/models/resume_models.dart';
import 'package:ai_speaker_partner/data/models/scenario.dart';
import 'package:ai_speaker_partner/data/models/user_settings.dart';
import 'package:ai_speaker_partner/data/repositories/progress_repository.dart';
import 'package:ai_speaker_partner/data/repositories/settings_repository.dart';
import 'package:ai_speaker_partner/data/seed/seed_data.dart';
import 'package:ai_speaker_partner/data/curriculum/english_curriculum.dart';
import 'package:ai_speaker_partner/services/local_conversation_engine.dart';
import 'package:ai_speaker_partner/services/mic_capture_service.dart';
import 'package:ai_speaker_partner/services/resume_analyzer_service.dart';
import 'package:ai_speaker_partner/services/soloud_playback_service.dart';
import 'package:ai_speaker_partner/services/voice_session_service.dart';
import 'package:ai_speaker_partner/ui/screens/live_voice_screen.dart';
import 'package:ai_speaker_partner/ui/widgets/video_mock_stage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProgressRepository implements ProgressRepository {
  ProgressStats stats = SeedData.initialStats();
  List<MistakeRecord> mistakes = List<MistakeRecord>.from(
    SeedData.initialMistakes(),
  );
  final List<CallSessionSummary> recordedSessions = <CallSessionSummary>[];

  @override
  bool get isCloudSyncActive => false;

  @override
  Future<ProgressStats> loadStats({int? dailyGoalMinutes}) async => stats;

  @override
  Future<List<MistakeRecord>> loadMistakes() async => mistakes;

  @override
  Future<ProgressStats> recordSession(
    CallSessionSummary summary, {
    required int dailyGoalMinutes,
  }) async {
    recordedSessions.add(summary);
    mistakes = <MistakeRecord>[...summary.newMistakes, ...mistakes];
    stats = stats.copyWith(
      totalSpeakingMinutes: stats.totalSpeakingMinutes + summary.creditedMinutes,
      todaySpeakingMinutes: stats.todaySpeakingMinutes + summary.creditedMinutes,
    );
    return stats;
  }

  @override
  Future<List<MistakeRecord>> markMistakeFixed(String mistakeId) async {
    mistakes = mistakes
        .map((m) => m.id == mistakeId ? m.copyWith(isFixed: true) : m)
        .toList();
    return mistakes;
  }

  @override
  Future<void> deleteMistake(String mistakeId) async {
    mistakes.removeWhere((m) => m.id == mistakeId);
  }

  @override
  Future<void> resetToSeedData({required int dailyGoalMinutes}) async {
    stats = SeedData.initialStats().copyWith(dailyGoalMinutes: dailyGoalMinutes);
    mistakes = List<MistakeRecord>.from(SeedData.initialMistakes());
  }
}

class _FakeSettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings();

  @override
  Future<UserSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings next) async {
    settings = next;
  }
}

class _FakeMicService extends MicCaptureService {
  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<Stream<Uint8List>?> startPcmStream({
    bool echoCancellation = true,
    bool noiseSuppression = true,
    required void Function(Uint8List pcmChunk) onChunk,
    void Function(Object error)? onError,
  }) async => null;

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class _FakePlaybackService extends SoLoudPlaybackService {
  int clearCalls = 0;
  int chunksFed = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> feedPcmChunk(Uint8List pcmChunk) async {
    chunksFed++;
  }

  @override
  Future<void> clearAndStopImmediate() async {
    clearCalls++;
  }

  @override
  Future<void> dispose() async {}
}

class _FakeVoiceSessionService implements VoiceSessionService {
  final StreamController<VoiceSessionEvent> controller =
      StreamController<VoiceSessionEvent>.broadcast();

  @override
  Stream<VoiceSessionEvent> get events => controller.stream;

  @override
  bool get isLiveGemini => true;

  @override
  Future<void> connect({
    required PracticeScenario scenario,
    required UserSettings settings,
    required bool tamilModeEnabled,
    MistakeRecord? focusMistake,
  }) async {
    controller.add(const VoiceSessionConnected(isLiveGemini: true));
  }

  @override
  void sendMicPcmChunk(Uint8List pcm16kBytes) {}

  @override
  void sendUserText(String text) {}

  @override
  void updateTamilMode(bool enabled) {}

  @override
  bool get managesOwnMicAndSpeaker => false;

  @override
  void startListening() {}

  @override
  void stopListening() {}

  @override
  void interruptPlayback() {}

  @override
  Future<void> disconnect() async {
    await controller.close();
  }
}

void main() {
  testWidgets('Home, Progress & Mistakes, and Practice navigation render cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final progressRepo = _FakeProgressRepository();
    final settingsRepo = _FakeSettingsRepository();

    await tester.pumpWidget(
      KavyaApp(
        progressRepository: progressRepo,
        settingsRepository: settingsRepo,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // Screen 01: Home & Scenarios Dashboard
    expect(find.textContaining('Hi, Rahul!'), findsOneWidget);
    expect(find.text('5 Days'), findsOneWidget);
    expect(find.text('Talk to Kavya'), findsOneWidget);
    expect(find.text('Daily Goal: 5 / 15 min'), findsOneWidget);
    expect(find.text('Daily Routine'), findsOneWidget);
    expect(find.text('HR Interview'), findsOneWidget);
    expect(find.text('Office Calls'), findsOneWidget);
    expect(find.text('Everyday Chat'), findsOneWidget);

    // Switch to Lessons tab (Basic → Advanced + 12 Tenses)
    await tester.tap(find.text('Lessons'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('English Lessons'), findsOneWidget);
    expect(find.text('12 Tenses'), findsOneWidget);
    expect(find.text('1. Simple Present Tense'), findsOneWidget);

    // Switch to Resume tab (Resume AI Interview)
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Resume AI Interview'), findsOneWidget);
    expect(find.text('Upload Resume'), findsOneWidget);

    // Switch to Mistakes / Progress tab (Screen 03)
    await tester.tap(find.text('Mistakes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('My Progress'), findsOneWidget);
    expect(find.text('120 min'), findsOneWidget);
    expect(find.text('42 Fixed'), findsOneWidget);
    expect(find.text('Weekly Speaking'), findsOneWidget);
    expect(find.text('I went to the office yesterday.'), findsOneWidget);

    // Filter chip interaction (first matching widget is the filter pill).
    await tester.tap(find.text('Prepositions').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('I am waiting for your call on Monday.'), findsOneWidget);
    expect(find.text('I went to the office yesterday.'), findsNothing);
  });

  test('VoiceCallBloc handles full flow including barge-in clear and CallEnded persistence', () async {
    final progressRepo = _FakeProgressRepository();
    final fakePlayback = _FakePlaybackService();
    final fakeSession = _FakeVoiceSessionService();
    final scenario = SeedData.findScenario('hr_interview');

    final bloc = VoiceCallBloc(
      initialScenario: scenario,
      initialTamilMode: true,
      progressRepository: progressRepo,
      micService: _FakeMicService(),
      playbackService: fakePlayback,
      sessionFactory: (_) => fakeSession,
    );

    final emittedStates = <VoiceCallState>[];
    final sub = bloc.stream.listen(emittedStates.add);

    bloc.add(
      StartCallRequested(
        scenario: scenario,
        settings: const UserSettings(tamilModeEnabled: true),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bloc.state, isA<Streaming>());
    expect((bloc.state as Streaming).isListening, isTrue);

    // Emit user feedback + Kavya speaking PCM chunk
    fakeSession.controller.add(
      const VoiceFeedbackCardEvent(
        BetterWayFeedback(
          originalPhrase: 'I am having two years experience.',
          betterWay: 'I have two years of experience.',
          tip: 'Use "I have" for experience.',
          tamilTip: 'அனுபவத்தைக் கூற "I have" பயன்படுத்துங்கள்.',
          category: MistakeCategory.tenses,
        ),
      ),
    );
    fakeSession.controller.add(
      VoiceKavyaAudioChunkEvent(Uint8List(960)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bloc.state, isA<Streaming>());
    expect((bloc.state as Streaming).isSpeaking, isTrue);
    expect(fakePlayback.chunksFed, 1);

    // Fire serverContent.interrupted == true (barge-in)
    fakeSession.controller.add(const VoiceServerInterruptedEvent());
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bloc.state, isA<Interrupted>());
    expect(fakePlayback.clearCalls, greaterThanOrEqualTo(1));

    // End call & verify persistence
    bloc.add(const EndCallRequested());
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(bloc.state, isA<CallEnded>());
    expect(progressRepo.recordedSessions, hasLength(1));
    expect(progressRepo.recordedSessions.single.newMistakes, hasLength(1));

    await sub.cancel();
    await bloc.close();
  });

  testWidgets('LiveVoiceScreen renders Screen 02 elements and toggles Tamil + EN', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final progressRepo = _FakeProgressRepository();
    final fakePlayback = _FakePlaybackService();
    final fakeSession = _FakeVoiceSessionService();
    final scenario = SeedData.findScenario('hr_interview');

    final bloc = VoiceCallBloc(
      initialScenario: scenario,
      initialTamilMode: true,
      progressRepository: progressRepo,
      micService: _FakeMicService(),
      playbackService: fakePlayback,
      sessionFactory: (_) => fakeSession,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LiveVoiceScreen(
          scenario: scenario,
          settings: const UserSettings(tamilModeEnabled: true),
          progressRepository: progressRepo,
          onCallFinished: () {},
          onOpenMistakesTab: () {},
          blocOverride: bloc,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('HR Interview'), findsOneWidget);
    expect(find.text('Tamil + EN'), findsOneWidget);
    expect(find.text('Kavya • AI English Partner'), findsOneWidget);
    expect(find.text('Better Way'), findsOneWidget);
    expect(find.text('Tamil Tip'), findsOneWidget);
    expect(find.text('Tap to listen'), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    expect(find.text('End'), findsOneWidget);

    // Toggle Tamil + EN OFF -> Tamil Tip hides cleanly.
    await tester.tap(find.text('Tamil + EN'));
    await tester.pump();
    expect(find.text('Tamil Tip'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => bloc.close());
  });

  test('LocalConversationEngine answers user questions and gives Tamil+EN feedback', () {
    final engine = LocalConversationEngine();
    final scenario = SeedData.findScenario('hr_interview');

    // Grammar Q&A ("I ask, AI answers")
    final sinceFor = engine.respond(
      input: 'What is the difference between since and for?',
      scenario: scenario,
      tamilModeEnabled: true,
      userName: 'Rahul',
    );
    expect(sinceFor.replyText, contains('duration'));
    expect(sinceFor.replyText, contains('starting point'));
    expect(sinceFor.feedback?.tamilTip, isNotEmpty);

    // HR interview coaching question
    final intro = engine.respond(
      input: 'How should I introduce myself in an interview?',
      scenario: scenario,
      tamilModeEnabled: true,
      userName: 'Rahul',
    );
    expect(intro.replyText, contains('Present-Past-Future'));

    // Speed command
    final slower = engine.respond(
      input: 'Can you speak slower please?',
      scenario: scenario,
      tamilModeEnabled: true,
    );
    expect(slower.speechRateOverride, isNotNull);
    expect(slower.speechRateOverride!, lessThan(0.45));

    // Expanded mistake detection
    final tenseFix = engine.respond(
      input: "I didn't went to office yesterday",
      scenario: scenario,
      tamilModeEnabled: true,
    );
    expect(tenseFix.feedback?.betterWay.toLowerCase(), contains("didn't go"));
  });

  test('EnglishCurriculum has all 12 tenses and ResumeAnalyzer generates Self Intro first + scores answers', () {
    expect(EnglishCurriculum.tenses, hasLength(12));
    expect(EnglishCurriculum.allTopics.length, greaterThanOrEqualTo(28));
    // Every single tense must include 4 sentence forms (+, -, ?, ?-), Tamil
    // verb-ending clue, and 3 MCQ quiz questions (36 total).
    var totalQuiz = 0;
    for (final tense in EnglishCurriculum.tenses) {
      final details = tense.tenseDetails;
      expect(details, isNotNull, reason: 'Missing details for ${tense.id}');
      expect(details!.forms, hasLength(4));
      expect(details.tamilEndingClue, isNotEmpty);
      expect(details.quiz, hasLength(3));
      totalQuiz += details.quiz.length;
    }
    expect(totalQuiz, 36);

    const sampleResume = '''
Rahul Kumar
Flutter Developer with 3 years of experience
Skills: Flutter, Dart, Firebase, REST API, SQL
Projects:
- Kavya AI English App: Built live voice practice in Flutter.
Experience:
- Mobile Engineer at TechLabs
Education:
B.E. Computer Science
''';

    final parsed = ResumeAnalyzerService.analyze(
      rawText: sampleResume,
      fileName: 'rahul.pdf',
      fallbackName: 'Rahul',
    );
    expect(parsed.detectedRole, 'Flutter Developer');
    expect(parsed.skills, contains('Flutter'));
    expect(parsed.questionBank.length, 150);
    // Every single question in the 150-question bank must be unique!
    expect(
      parsed.questionBank.map(ResumeAnalyzerService.questionKey).toSet().length,
      150,
    );
    expect(parsed.questions.length, 30);
    expect(parsed.questions.first.category, 'Self Intro');

    // Run 5 consecutive shuffled sessions (5 x 29 = 145 non-intro questions)
    // and verify Q1 is ALWAYS Self Intro with ZERO repeats across Q2–Q30!
    final seenNonIntro = <String>{
      ...parsed.questions.skip(1).map(ResumeAnalyzerService.questionKey),
    };
    var current = parsed;
    for (var round = 2; round <= 5; round++) {
      current = ResumeAnalyzerService.regenerateQuestions(
        current,
        excludedQuestionKeys: seenNonIntro,
        randomSeed: round * 17,
      );
      expect(current.questions.length, 30);
      expect(current.questions.first.category, 'Self Intro');
      final roundKeys = current.questions
          .skip(1)
          .map(ResumeAnalyzerService.questionKey)
          .toSet();
      expect(roundKeys.intersection(seenNonIntro), isEmpty);
      seenNonIntro.addAll(roundKeys);
    }
    expect(seenNonIntro.length, 145);

    // Also test a minimal 1-skill resume has 0 duplicates inside one 30-Q session!
    final minimalResume = ResumeAnalyzerService.analyze(
      rawText: 'Arjun\nJava developer fresher\nSkills: Java',
      fileName: 'minimal.txt',
      fallbackName: 'Arjun',
      randomSeed: 7,
    );
    expect(minimalResume.questionBank.length, 150);
    expect(
      minimalResume.questionBank
          .map(ResumeAnalyzerService.questionKey)
          .toSet()
          .length,
      150,
    );
    expect(minimalResume.questions.length, 30);
    expect(
      minimalResume.questions
          .map(ResumeAnalyzerService.questionKey)
          .toSet()
          .length,
      30,
    );

    final report = ResumeAnalyzerService.evaluateInterview(
      resume: parsed,
      userAnswersByQuestion: const <String>[
        'Hi I am Rahul and I am having 3 years experience building Flutter apps with Firebase.',
        'Good app.',
      ],
      tamilModeEnabled: true,
    );
    expect(report.overallScore, inInclusiveRange(40, 100));
    expect(report.questionReviews, hasLength(2));
    expect(report.allMistakes, isNotEmpty);
    // Suggested Improve Lines must cover both the grammar mistake AND short answer!
    expect(report.improveLines.length, greaterThanOrEqualTo(2));
    expect(report.improveLines.first.isGrammarFix, isTrue);

    // Full multi-type coverage verification (Flutter + Android + Domains + Claims)
    const richResume = '''
Anantharooban P
Flutter & Mobile Application Developer - 3.5+ years of experience
Skills: Flutter, Dart, Kotlin, Java, Clean Architecture, BLoC, Cubit, Provider, Dio, Retrofit, Floor, SQLite, Room, SharedPreferences, Firebase Auth, Crashlytics, FCM, Unit Testing, Widget Testing
Projects:
- Nelcast QR Scanner: SAP-integrated warehouse handheld scanner app for production confirmation and quality rejection.
- Service Ticket: Android Kotlin Room maintenance ticketing app with 10,000+ downloads.
- ALMS: Workforce attendance app with check-in/check-out, leave, and work-from-home approvals.
- Sri Mariyamman Steels: Multi-platform app deployed on Netlify and Render with CORS configuration.
Experience:
- Contributed to 20+ enterprise applications and 2+ iOS applications.
''';
    final richParsed = ResumeAnalyzerService.analyze(
      rawText: richResume,
      fileName: 'anantharooban.pdf',
      fallbackName: 'Anantharooban',
      randomSeed: 42,
    );
    expect(richParsed.questionBank.length, 150);
    expect(
      richParsed.questionBank
          .map(ResumeAnalyzerService.questionKey)
          .toSet()
          .length,
      150,
    );
    expect(richParsed.skills, containsAll(<String>['Clean Architecture', 'BLoC', 'Cubit', 'Dio', 'Retrofit', 'Floor', 'Room', 'Crashlytics', 'FCM']));
    expect(
      richParsed.detectedDomains,
      containsAll(<String>[
        'SAP / Warehouse',
        'Ticketing / Workflow',
        'Workforce / Attendance',
        'Multi-Platform / Web',
      ]),
    );
    expect(richParsed.resumeClaims, isNotEmpty);
    expect(richParsed.projects.length, 4);

    // All 8 question types must exist in the 150-question bank AND in the
    // balanced 30-question session!
    final bankCounts = richParsed.bankCountsByType;
    for (final type in ResumeQuestionType.values) {
      expect(bankCounts[type] ?? 0, greaterThanOrEqualTo(10), reason: 'Missing $type');
    }
    final sessionTypes = richParsed.questions.map((q) => q.type).toSet();
    expect(sessionTypes, containsAll(ResumeQuestionType.values));

    // Every Coding question MUST include a non-empty code snippet.
    final codingQuestions = richParsed.questionBank
        .where((q) => q.type == ResumeQuestionType.coding)
        .toList();
    expect(codingQuestions.length, greaterThanOrEqualTo(18));
    expect(codingQuestions.every((q) => q.codeSnippet.trim().isNotEmpty), isTrue);

    // Focus filter prioritizes selected type while keeping Q1 Self Intro.
    final codingFocused = ResumeAnalyzerService.regenerateQuestions(
      richParsed,
      excludedQuestionKeys: const <String>{},
      focusType: ResumeQuestionType.coding,
      updateFocusType: true,
      randomSeed: 9,
    );
    expect(codingFocused.questions.first.category, 'Self Intro');
    expect(
      codingFocused.questions
          .skip(1)
          .take(codingQuestions.length)
          .every((q) => q.type == ResumeQuestionType.coding),
      isTrue,
    );
  });

  testWidgets('ResumeInterviewScreen shows all question types and expands code guide', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      KavyaApp(
        progressRepository: _FakeProgressRepository(),
        settingsRepository: _FakeSettingsRepository(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    await tester.tap(find.text('Try with Sample Resume'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('150-Question Multi-Type Bank'), findsOneWidget);
    expect(find.text('Detected Workflow Domains'), findsOneWidget);
    expect(find.text('Resume Claims to Defend'), findsOneWidget);
    expect(find.textContaining('Coding ('), findsOneWidget);
    expect(find.textContaining('Real-Time ('), findsOneWidget);
    expect(find.textContaining('Functional ('), findsOneWidget);

    // Switch session focus to Coding and expand first coding card.
    await tester.ensureVisible(find.textContaining('Coding ('));
    await tester.tap(find.textContaining('Coding ('));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    final viewCode = find.text('Tap to view answer & code').first;
    await tester.ensureVisible(viewCode);
    await tester.tap(viewCode);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Answer Guide'), findsOneWidget);
    expect(find.text('Code Reference'), findsOneWidget);

    // Switch to Senior (6+y) Flutter track and verify bank updates.
    final seniorChip = find.text('Senior (6+y)');
    await tester.ensureVisible(seniorChip);
    await tester.tap(seniorChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('150 Senior (6+ yrs) Multi-Type Bank'), findsOneWidget);

    // Switch to All (Basic→Adv) Master Bank and verify >200 bank count.
    final allChip = find.text('All (Basic→Adv)');
    await tester.ensureVisible(allChip);
    await tester.tap(allChip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.textContaining('Basic → Senior Master Bank'), findsOneWidget);
    expect(find.textContaining('Video Mock Interview'), findsOneWidget);
    expect(find.text('Voice Mock (8 Qs)'), findsOneWidget);
  });

  testWidgets('VideoMockStage renders live interview stage with graceful camera fallback', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sampleQ = ResumeInterviewQuestion(
      index: 0,
      category: 'Senior Self Intro',
      question: 'Walk me through your Flutter architecture ownership.',
      focusKeyword: 'Flutter',
      tip: 'Use 4 pillars.',
      tamilTip: '',
      modelAnswerHint: 'Sample hint',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Color(0xFF060913),
          body: VideoMockStage(
            candidateName: 'Anantharooban',
            detectedRole: 'Flutter Developer',
            currentQuestion: sampleQ,
            questionIndex: 0,
            totalQuestions: 8,
            audioLevel: 0.4,
            isSpeaking: true,
            isListening: false,
            isMuted: false,
            isCameraEnabled: true,
            cameraFlipToken: 0,
            liveUserSpeech: 'I have six years of Flutter experience',
            elapsedLabel: '00:12',
            lastTurnScore: 8,
            lastTurnReaction: 'Solid answer!',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('Kavya • Senior Interviewer'), findsOneWidget);
    expect(find.text('LIVE • 00:12'), findsOneWidget);
    expect(find.text('Speaking...'), findsOneWidget);
    expect(find.text('Q1/8 • Senior Self Intro'), findsOneWidget);
    expect(find.text('You: "I have six years of Flutter experience"'), findsOneWidget);
    expect(find.textContaining('Last Turn: 8/10'), findsOneWidget);
    expect(
      find.textContaining(
        RegExp(r'Camera unavailable|No camera detected|Starting\.\.\.'),
      ),
      findsOneWidget,
    );
  });

  test('Basic, Senior (6+ yrs), and All (Basic→Adv) Flutter & Dart tracks', () {
    // 1. Basic (fresher) Flutter resume auto-detection
    const fresherFlutter = '''
Karthik S
Junior Flutter Developer fresher
Skills: Flutter, Dart, Firebase, REST API
Projects:
- Expense Tracker: Built a daily expense logger app in Flutter.
''';
    final basic = ResumeAnalyzerService.analyze(
      rawText: fresherFlutter,
      fileName: 'karthik.pdf',
      fallbackName: 'Karthik',
      randomSeed: 3,
    );
    expect(basic.seniority, ResumeSeniority.basic);
    expect(basic.questionBank.length, 150);
    expect(
      basic.questionBank.map(ResumeAnalyzerService.questionKey).toSet().length,
      150,
    );
    expect(
      basic.questionBank.any((q) => q.difficulty == 'Basic' && q.category == 'OOP & Mixins'),
      isTrue,
    );
    expect(
      basic.questionBank
          .where((q) => q.type == ResumeQuestionType.coding)
          .every((q) => q.codeSnippet.trim().isNotEmpty),
      isTrue,
    );

    // 2. Senior (6+ yrs) Flutter resume auto-detection & deep engine topics
    const seniorFlutter = '''
Anantharooban P
Senior Flutter Developer • 6 years of experience
Skills: Flutter, Dart, BLoC, Clean Architecture, Dio, Floor, Firebase, Impeller, Melos, GoRouter, Pigeon, Certificate Pinning, Fastlane, Shorebird, Unit Testing, Kotlin, Room
Projects:
- FleetPulse Logistics: Offline-first SAP-integrated handheld warehouse scanner & fleet tracking platform with 50,000+ downloads.
- Service Ticket Pro: Enterprise ticketing app with RBAC workflows and real-time updates.
Experience:
- Lead Flutter Engineer at Client Linx Software (6 years): Reduced crash rates by 40% and led a team of 8 developers.
Education:
B.Sc. Computer Science
''';
    final senior = ResumeAnalyzerService.analyze(
      rawText: seniorFlutter,
      fileName: 'senior_flutter_6y.pdf',
      fallbackName: 'Anantharooban',
      randomSeed: 11,
    );
    expect(senior.detectedYears, 6.0);
    expect(senior.seniority, ResumeSeniority.senior);
    expect(senior.questionBank.length, 150);
    expect(
      senior.questionBank.map(ResumeAnalyzerService.questionKey).toSet().length,
      150,
    );
    expect(senior.questions.first.category, 'Senior Self Intro');
    expect(senior.questions.first.question, contains('FleetPulse Logistics'));

    final categories = senior.questionBank.map((q) => q.category).toSet();
    expect(
      categories,
      containsAll(<String>[
        'Impeller vs Skia',
        'Constraints Protocol',
        'Channel vs FFI',
        'Monorepo Melos',
        'Deep Linking',
        'TLS Pinning',
        'Completer Lock',
        'Worker Isolate',
        'Sync Design',
      ]),
    );
    expect(
      senior.questionBank
          .where((q) => q.type == ResumeQuestionType.coding)
          .every((q) => q.codeSnippet.trim().isNotEmpty),
      isTrue,
    );

    // 5 rounds of Senior shuffled sessions => 0 duplicate Q2–Q30!
    final seenSenior = <String>{
      ...senior.questions.skip(1).map(ResumeAnalyzerService.questionKey),
    };
    var cur = senior;
    for (var round = 2; round <= 5; round++) {
      cur = ResumeAnalyzerService.regenerateQuestions(
        cur,
        excludedQuestionKeys: seenSenior,
        randomSeed: round * 23,
      );
      expect(cur.questions.length, 30);
      final rk = cur.questions
          .skip(1)
          .map(ResumeAnalyzerService.questionKey)
          .toSet();
      expect(rk.intersection(seenSenior), isEmpty);
      seenSenior.addAll(rk);
    }
    expect(seenSenior.length, 145);

    // 3. All (Basic → Mid → Senior) Master Bank
    final master = ResumeAnalyzerService.regenerateQuestions(
      senior,
      excludedQuestionKeys: const <String>{},
      seniority: ResumeSeniority.all,
      updateSeniority: true,
      randomSeed: 5,
    );
    expect(master.questionBank.length, greaterThan(220));
    expect(
      master.questionBank.map(ResumeAnalyzerService.questionKey).toSet().length,
      master.questionBank.length,
    );
    expect(master.questions.length, 30);
    // Ordered Basic → Mid → Senior after Q1 intro
    final diffs = master.questionBank.skip(1).map((q) => q.difficulty).toList();
    expect(diffs.first, 'Basic');
    expect(diffs.last, 'Senior');

    // Deep resume-grounded grilling: skill pairs, Staff topics, follow-up probes,
    // and ALL parsed projects directly questioned!
    final seniorCategories = senior.questionBank.map((q) => q.category).toSet();
    expect(
      seniorCategories,
      containsAll(<String>[
        'Flutter vs Native',
        'Render Phase Bug',
        'Biometric & OWASP',
        'Lifecycle Listener',
        'Timeline Trace',
        'Project #1 Audit',
        'Project #2 Audit',
      ]),
    );
    final resumeGrounded =
        senior.questionBank.where((q) => q.isResumeGrounded).toList();
    expect(resumeGrounded.length, greaterThanOrEqualTo(6));
    expect(
      resumeGrounded.every((q) => q.followUpQuestion.trim().isNotEmpty),
      isTrue,
    );
    // Verify BOTH projects appear inside dedicated project grilling questions.
    expect(
      senior.questionBank.any((q) => q.question.contains('FleetPulse Logistics')),
      isTrue,
    );
    expect(
      senior.questionBank.any((q) => q.question.contains('Service Ticket Pro')),
      isTrue,
    );

    // Mock Interview panel builder + live turn scorer + Hire Verdict report
    final mockRound = ResumeAnalyzerService.buildMockRound(
      senior,
      mainQuestions: 8,
      randomSeed: 7,
    );
    expect(mockRound.length, 8);
    expect(mockRound.first.category, 'Senior Self Intro');
    expect(mockRound.any((q) => q.isResumeGrounded), isTrue);

    final briefTurn = ResumeAnalyzerService.evaluateTurn(
      question: mockRound[1],
      answer: 'We used BLoC.',
      alreadyProbed: false,
      hasGrammarMistake: false,
    );
    expect(briefTurn.triggerProbe, isTrue);
    expect(briefTurn.score, lessThanOrEqualTo(7));

    final detailedTurn = ResumeAnalyzerService.evaluateTurn(
      question: ResumeInterviewQuestion(
        index: 2,
        category: 'Sync',
        question: 'Design offline sync.',
        focusKeyword: 'idempotency',
        tip: '',
        tamilTip: '',
        modelAnswerHint: '',
      ),
      answer:
          'We used an atomic outbox table with idempotency keys, delta cursor pulls, soft delete tombstones, exponential backoff with jitter, and optimistic locking for conflicts.',
      alreadyProbed: true,
      hasGrammarMistake: false,
    );
    expect(detailedTurn.triggerProbe, isFalse);
    expect(detailedTurn.score, greaterThanOrEqualTo(9));

    final mockReport = ResumeAnalyzerService.evaluateInterview(
      resume: senior,
      userAnswersByQuestion: const <String>[
        'I am a Senior Flutter Developer with 6 years of experience architecting FleetPulse Logistics using Flutter, Dart, BLoC, Clean Architecture, and Floor with offline sync.',
        'We split domain and data layers cleanly and tested edge cases before every release.',
      ],
      tamilModeEnabled: true,
      sessionMode: InterviewSessionMode.mockInterview,
      durationSeconds: 185,
    );
    expect(mockReport.sessionMode, InterviewSessionMode.mockInterview);
    expect(
      const <String>{'Strong Hire', 'Hire', 'Leaning Hire', 'Needs Prep'},
      contains(mockReport.hireDecision),
    );
    final roundTripped = ResumeInterviewReport.fromJson(mockReport.toJson());
    expect(roundTripped.sessionMode, InterviewSessionMode.mockInterview);
    expect(roundTripped.hireDecision, mockReport.hireDecision);
    expect(roundTripped.durationSeconds, 185);
  });
}
