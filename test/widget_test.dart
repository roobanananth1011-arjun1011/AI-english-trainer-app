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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();
    expect(find.text('English Lessons'), findsOneWidget);
    expect(find.text('12 Tenses'), findsOneWidget);
    expect(find.text('1. Simple Present Tense'), findsOneWidget);

    // Switch to Resume tab (Resume AI Interview)
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.text('Resume AI Interview'), findsOneWidget);
    expect(find.text('Upload Resume'), findsOneWidget);

    // Switch to Mistakes / Progress tab (Screen 03)
    await tester.tap(find.text('Mistakes'));
    await tester.pumpAndSettle();

    expect(find.text('My Progress'), findsOneWidget);
    expect(find.text('120 min'), findsOneWidget);
    expect(find.text('42 Fixed'), findsOneWidget);
    expect(find.text('Weekly Speaking'), findsOneWidget);
    expect(find.text('I went to the office yesterday.'), findsOneWidget);

    // Filter chip interaction (first matching widget is the filter pill).
    await tester.tap(find.text('Prepositions').first);
    await tester.pumpAndSettle();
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
  });
}
