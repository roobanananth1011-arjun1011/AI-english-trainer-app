import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/call_session_summary.dart';
import '../../data/models/conversation_turn.dart';
import '../../data/models/resume_models.dart';
import '../../data/models/scenario.dart';
import '../../data/models/user_settings.dart';
import '../../data/repositories/curriculum_storage_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../services/local_conversation_engine.dart';
import '../../services/resume_analyzer_service.dart';
import '../../services/tts_helper.dart';
import '../widgets/conversation_bubbles.dart';
import '../widgets/kavya_waveform_avatar.dart';
import 'interview_report_screen.dart';

/// Dedicated full-screen voice Resume Interview call screen.
/// ALWAYS asks Self-Introduction as Question 1, progresses through all
/// resume-based questions, scores the overall interview on completion, logs
/// mistakes to My Mistakes, and navigates directly to [InterviewReportScreen].
class ResumeInterviewCallScreen extends StatefulWidget {
  const ResumeInterviewCallScreen({
    super.key,
    required this.resume,
    required this.settings,
    required this.progressRepository,
    required this.curriculumStorage,
    required this.onCompleted,
    required this.onOpenMistakesTab,
  });

  final ParsedResume resume;
  final UserSettings settings;
  final ProgressRepository progressRepository;
  final CurriculumStorageRepository curriculumStorage;
  final VoidCallback onCompleted;
  final VoidCallback onOpenMistakesTab;

  @override
  State<ResumeInterviewCallScreen> createState() =>
      _ResumeInterviewCallScreenState();
}

class _ResumeInterviewCallScreenState extends State<ResumeInterviewCallScreen> {
  final SpeechToText _speech = SpeechToText();
  final TtsHelper _tts = TtsHelper();
  final LocalConversationEngine _engine = LocalConversationEngine();
  final ScrollController _scrollController = ScrollController();

  late final DateTime _startedAt;
  late final List<String> _answers;
  final List<ConversationEntry> _entries = <ConversationEntry>[];

  int _currentQuestionIndex = 0;
  int _activePromptToken = 0;
  bool _isAdvancing = false;
  final Set<String> _askedKeysThisSession = <String>{};
  bool _tamilMode = true;
  bool _sttReady = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _isMuted = false;
  bool _showHint = false;
  bool _finishing = false;
  double _audioLevel = 0.14;
  String _livePartial = '';
  Timer? _restartTimer;

  ResumeInterviewQuestion get _currentQ =>
      widget.resume.questions[_currentQuestionIndex];

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _tamilMode = widget.settings.tamilModeEnabled;
    _answers = List<String>.filled(widget.resume.questions.length, '');
    _initAndAskFirst();
  }

  @override
  void dispose() {
    _finishing = true;
    _restartTimer?.cancel();
    if (_speech.isListening) {
      unawaited(_speech.stop());
    }
    _tts.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initAndAskFirst() async {
    await _tts.initialize();
    try {
      _sttReady = await _speech.initialize(
        onStatus: (status) {
          if (_finishing || _isMuted || _isSpeaking) return;
          if (status == 'done' || status == 'notListening') {
            if (_livePartial.trim().isNotEmpty) {
              final captured = _livePartial.trim();
              _livePartial = '';
              _submitAnswer(captured);
            } else {
              _scheduleListen();
            }
          }
        },
        onError: (err) {
          if (_finishing || _isMuted || _isSpeaking) return;
          if (err.errorMsg == 'error_no_match' ||
              err.errorMsg == 'error_speech_timeout') {
            _scheduleListen();
          }
        },
      );
    } catch (_) {
      _sttReady = false;
    }
    if (!mounted || _finishing) return;
    await _askQuestion(_currentQuestionIndex);
  }

  void _scheduleListen() {
    _restartTimer?.cancel();
    if (_finishing || _isMuted || _isSpeaking || !_sttReady) return;
    _restartTimer = Timer(const Duration(milliseconds: 350), _startListening);
  }

  Future<void> _startListening() async {
    if (_finishing || _isMuted || _isSpeaking || !_sttReady || _speech.isListening) {
      return;
    }
    if (mounted) {
      setState(() => _isListening = true);
    }
    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        onSoundLevelChange: (db) {
          if (!mounted || _isSpeaking) return;
          final level = db < 0
              ? ((db + 35) / 35).clamp(0.08, 1.0)
              : (db / 10).clamp(0.08, 1.0);
          setState(() => _audioLevel = level);
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 4),
          localeId: 'en_IN',
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _isListening = false);
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (_finishing || _isSpeaking) return;
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return;
    setState(() {
      _livePartial = words;
    });
    if (result.finalResult) {
      _livePartial = '';
      unawaited(_speech.stop());
      _submitAnswer(words);
    }
  }

  Future<void> _askQuestion(int index) async {
    if (_finishing || !mounted) return;
    if (index < 0 || index >= widget.resume.questions.length) {
      await _finishAndScore();
      return;
    }

    final q = widget.resume.questions[index];
    final qKey = ResumeAnalyzerService.questionKey(q);
    // Guarantee zero duplicate questions asked inside one session.
    if (!_askedKeysThisSession.add(qKey)) {
      if (index + 1 < widget.resume.questions.length) {
        await _askQuestion(index + 1);
      } else {
        await _finishAndScore();
      }
      return;
    }

    final token = ++_activePromptToken;
    _restartTimer?.cancel();
    await _tts.stop();
    if (_speech.isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
    }

    if (!mounted || _finishing || token != _activePromptToken) return;
    setState(() {
      _currentQuestionIndex = index;
      _isSpeaking = true;
      _isListening = false;
      _showHint = false;
      _livePartial = '';
      _audioLevel = 0.56;
      _entries.add(
        ConversationEntry(
          id: 'rq_${index}_${DateTime.now().microsecondsSinceEpoch}',
          kind: ConversationEntryKind.kavya,
          text: 'Q${index + 1} (${q.category}): ${q.question}',
          timestamp: DateTime.now(),
        ),
      );
    });
    _scrollToBottom();
    await _tts.speak(q.question);
    if (!mounted || _finishing || token != _activePromptToken) return;
    setState(() {
      _isSpeaking = false;
      _audioLevel = 0.14;
    });
    _scheduleListen();
  }

  Future<void> _submitAnswer(String answer) async {
    final cleaned = answer.trim();
    if (cleaned.isEmpty || _finishing || _isAdvancing) return;
    _isAdvancing = true;
    final token = ++_activePromptToken;
    _restartTimer?.cancel();
    if (_speech.isListening) {
      await _speech.stop();
    }

    _answers[_currentQuestionIndex] = _answers[_currentQuestionIndex].isEmpty
        ? cleaned
        : '${_answers[_currentQuestionIndex]} $cleaned';

    // Run live grammar feedback for the spoken answer.
    final scenario = PracticeScenario(
      id: 'resume_interview',
      title: 'Resume Interview',
      subtitle: widget.resume.detectedRole,
      topicCount: widget.resume.questions.length,
      difficulty: 'Resume AI',
      icon: Icons.work_rounded,
      iconColor: AppColors.primary,
      iconBackground: AppColors.primarySoft,
      openingPrompt: _currentQ.question,
      systemContext: widget.resume.detectedRole,
      sampleHint: _currentQ.tip,
      sampleTamilHint: _currentQ.tamilTip,
      suggestedReplies: const <String>[],
    );
    final evaluated = _engine.respond(
      input: cleaned,
      scenario: scenario,
      tamilModeEnabled: _tamilMode,
      userName: widget.resume.candidateName,
    );

    if (!mounted) return;
    setState(() {
      _isListening = false;
      _livePartial = '';
      _entries.add(
        ConversationEntry(
          id: 'ru_${DateTime.now().microsecondsSinceEpoch}',
          kind: ConversationEntryKind.user,
          text: cleaned,
          timestamp: DateTime.now(),
        ),
      );
      if (evaluated.feedback != null && evaluated.feedback!.isMistake) {
        _entries.add(
          ConversationEntry(
            id: 'rbw_${DateTime.now().microsecondsSinceEpoch}',
            kind: ConversationEntryKind.betterWay,
            text: evaluated.feedback!.betterWay,
            timestamp: DateTime.now(),
            feedback: evaluated.feedback,
          ),
        );
      }
    });
    _scrollToBottom();

    // Advance smoothly to next question or finish & show Overall Score report.
    if (_currentQuestionIndex < widget.resume.questions.length - 1) {
      const transitions = <String>[
        'Got it! Moving on to the next question.',
        'Nice answer, thank you! Here is your next question.',
        'Makes sense! Let us continue to the next one.',
        'Thank you for sharing! Next question coming up.',
        'Great, noted! Let us try another angle.',
        'Good point! On to our next question.',
      ];
      await _tts.speak(
        transitions[_currentQuestionIndex % transitions.length],
      );
      if (!mounted || _finishing || token != _activePromptToken) {
        _isAdvancing = false;
        return;
      }
      _isAdvancing = false;
      await _askQuestion(_currentQuestionIndex + 1);
    } else {
      _isAdvancing = false;
      await _finishAndScore();
    }
  }

  Future<void> _finishAndScore() async {
    if (_finishing) return;
    _finishing = true;
    _restartTimer?.cancel();
    if (_speech.isListening) {
      await _speech.stop();
    }
    await _tts.stop();

    final report = ResumeAnalyzerService.evaluateInterview(
      resume: widget.resume,
      userAnswersByQuestion: _answers,
      tamilModeEnabled: _tamilMode,
    );

    // Remember the non-Self-Intro questions used so the next interview
    // generates a fresh, different set of Q2–Q30 questions!
    final askedNonIntroKeys = widget.resume.questions
        .skip(1)
        .map(ResumeAnalyzerService.questionKey);
    await widget.curriculumStorage.markResumeQuestionsUsed(askedNonIntroKeys);
    await widget.curriculumStorage.saveInterviewReport(report);
    await widget.progressRepository.recordSession(
      CallSessionSummary(
        sessionId: report.reportId,
        scenarioId: 'hr_interview',
        scenarioTitle: 'Resume Interview (${widget.resume.detectedRole})',
        duration: DateTime.now().difference(_startedAt),
        userTurns: report.questionReviews.length,
        interruptionsCount: 0,
        newMistakes: report.allMistakes,
        usedLiveGemini: false,
        endedAt: DateTime.now(),
      ),
      dailyGoalMinutes: widget.settings.dailyGoalMinutes,
    );

    widget.onCompleted();

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => InterviewReportScreen(
          report: report,
          tamilModeEnabled: _tamilMode,
          onOpenMistakes: widget.onOpenMistakesTab,
        ),
      ),
    );
  }

  void _showTypeAnswerSheet() {
    final controller = TextEditingController(
      text: _currentQ.modelAnswerHint,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Type Your Answer (Q${_currentQuestionIndex + 1})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Write or edit your spoken answer...',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final text = controller.text.trim();
                      Navigator.of(sheetContext).pop();
                      if (text.isNotEmpty) {
                        _submitAnswer(text);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    child: const Text('Submit Answer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.resume.questions.length;
    final progress = (_currentQuestionIndex + 1) / total;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 14, 4),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: _finishAndScore,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        Text(
                          'Q${_currentQuestionIndex + 1} / $total • ${_currentQ.category}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor: AppColors.surfaceSoft,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _tamilMode = !_tamilMode),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: _tamilMode
                            ? AppColors.bilingualToggleGradient
                            : null,
                        color: _tamilMode ? null : AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Tamil + EN',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: _tamilMode
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                children: <Widget>[
                  Center(
                    child: KavyaWaveformAvatar(
                      audioLevel: _audioLevel,
                      isSpeaking: _isSpeaking,
                      isListening: _isListening && !_isMuted,
                      isInterrupted: false,
                      isConnecting: false,
                      avatarSize: 80,
                    ),
                  ),
                  Center(
                    child: Text(
                      _isSpeaking
                          ? 'Kavya is asking...'
                          : _isMuted
                          ? 'Mic muted'
                          : 'Listening for your answer...',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  if (_showHint) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Tip: ${_currentQ.tip}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_tamilMode) ...<Widget>[
                            const SizedBox(height: 3),
                            Text(
                              _currentQ.tamilTip,
                              style: const TextStyle(
                                fontSize: 11.8,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            'Sample: "${_currentQ.modelAnswerHint}"',
                            style: const TextStyle(
                              fontSize: 11.8,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ..._entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: switch (entry.kind) {
                        ConversationEntryKind.user =>
                          UserSpeechBubble(entry: entry),
                        ConversationEntryKind.betterWay =>
                          entry.feedback != null
                              ? BetterWayCard(
                                  feedback: entry.feedback!,
                                  showTamilTip: _tamilMode,
                                )
                              : const SizedBox.shrink(),
                        ConversationEntryKind.kavya => KavyaReplyBubble(
                          entry: entry,
                          isReplaying: false,
                          onReplay: () => _tts.speak(entry.text),
                        ),
                      },
                    ),
                  ),
                  if (_livePartial.isNotEmpty)
                    UserSpeechBubble(
                      entry: ConversationEntry(
                        id: 'partial',
                        kind: ConversationEntryKind.user,
                        text: _livePartial,
                        timestamp: DateTime.now(),
                        isStreaming: true,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      ActionChip(
                        avatar: const Icon(Icons.keyboard_rounded, size: 16),
                        label: const Text('Type Answer'),
                        onPressed: _showTypeAnswerSheet,
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(Icons.skip_next_rounded, size: 16),
                        label: Text(
                          _currentQuestionIndex < total - 1 ? 'Skip Q' : 'Score',
                        ),
                        onPressed: () {
                          if (_currentQuestionIndex < total - 1) {
                            _tts.stop();
                            _askQuestion(_currentQuestionIndex + 1);
                          } else {
                            _finishAndScore();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      IconButton.filledTonal(
                        onPressed: () => setState(() => _showHint = !_showHint),
                        icon: const Icon(Icons.lightbulb_rounded),
                        tooltip: 'Hint',
                      ),
                      GestureDetector(
                        onTap: () {
                          if (_isSpeaking) {
                            _tts.stop();
                            setState(() => _isSpeaking = false);
                            _scheduleListen();
                          } else if (_isMuted) {
                            setState(() => _isMuted = false);
                            _scheduleListen();
                          } else {
                            setState(() => _isMuted = true);
                            _speech.stop();
                          }
                        },
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: _isMuted
                                ? null
                                : AppColors.micButtonGradient,
                            color: _isMuted ? AppColors.textMuted : null,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isSpeaking
                                ? Icons.pan_tool_rounded
                                : _isMuted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: _finishAndScore,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'End & Score',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
