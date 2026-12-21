import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/pcm_audio_utils.dart';
import '../../data/models/call_session_summary.dart';
import '../../data/models/conversation_turn.dart';
import '../../data/models/mistake_record.dart';
import '../../data/models/scenario.dart';
import '../../data/models/user_settings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/seed/seed_data.dart';
import '../../services/gemini_live_voice_service.dart';
import '../../services/mic_capture_service.dart';
import '../../services/mock_voice_session_service.dart';
import '../../services/soloud_playback_service.dart';
import '../../services/tts_helper.dart';
import '../../services/voice_session_service.dart';
import 'voice_call_event.dart';
import 'voice_call_state.dart';

typedef VoiceSessionFactory = VoiceSessionService Function(UserSettings settings);

/// Implements the real-time voice call state machine described in the PDF spec:
/// `CallConnecting` -> `Streaming(listening/speaking)` -> `Interrupted` -> `CallEnded`.
class VoiceCallBloc extends Bloc<VoiceCallEvent, VoiceCallState> {
  VoiceCallBloc({
    required PracticeScenario initialScenario,
    required bool initialTamilMode,
    required ProgressRepository progressRepository,
    MicCaptureService? micService,
    SoLoudPlaybackService? playbackService,
    TtsHelper? ttsHelper,
    VoiceSessionFactory? sessionFactory,
  }) : _progressRepository = progressRepository,
       _micService = micService ?? MicCaptureService(),
       _playbackService = playbackService ?? SoLoudPlaybackService(),
       _ttsHelper = ttsHelper ?? TtsHelper(),
       _sessionFactory = sessionFactory ?? _defaultSessionFactory,
       super(
         CallConnecting(
           scenario: initialScenario,
           tamilModeEnabled: initialTamilMode,
           isLiveGemini: false,
           entries: SeedData.previewConversationForScenario(initialScenario),
           activeHint: initialScenario.sampleHint,
         ),
       ) {
    on<StartCallRequested>(_onStartCall);
    on<ReconnectWithNewSettingsRequested>(_onReconnectWithNewSettings);
    on<ToggleTamilModeRequested>(_onToggleTamilMode);
    on<ToggleMuteRequested>(_onToggleMute);
    on<ManualInterruptRequested>(_onManualInterrupt);
    on<HintRequested>(_onHintRequested);
    on<SendPracticePhraseRequested>(_onSendPracticePhrase);
    on<ReplayEntryAudioRequested>(_onReplayEntryAudio);
    on<MicChunkCaptured>(_onMicChunk);
    on<AudioLevelUpdatedInternal>(_onAudioLevelUpdated);
    on<KavyaSpeakingStateInternal>(_onKavyaSpeakingState);
    on<SessionConnectedInternal>(_onSessionConnected);
    on<UserTranscriptReceivedInternal>(_onUserTranscript);
    on<KavyaTextReceivedInternal>(_onKavyaText);
    on<ServerAudioChunkReceivedInternal>(_onServerAudioChunk);
    on<FeedbackCardReceivedInternal>(_onFeedbackCard);
    on<ServerInterruptedInternal>(_onServerInterrupted);
    on<ServerTurnCompleteInternal>(_onServerTurnComplete);
    on<SessionErrorInternal>(_onSessionError);
    on<CallTimerTickInternal>(_onTimerTick);
    on<EndCallRequested>(_onEndCall);
  }

  static VoiceSessionService _defaultSessionFactory(UserSettings settings) {
    if (settings.hasLiveApiKey) {
      return GeminiLiveVoiceService();
    }
    return MockVoiceSessionService();
  }

  final ProgressRepository _progressRepository;
  final MicCaptureService _micService;
  final SoLoudPlaybackService _playbackService;
  final TtsHelper _ttsHelper;
  final VoiceSessionFactory _sessionFactory;

  VoiceSessionService? _session;
  StreamSubscription<VoiceSessionEvent>? _sessionSub;
  Timer? _elapsedTimer;
  Timer? _interruptResetTimer;
  Timer? _replayResetTimer;
  DateTime? _callStartedAt;
  UserSettings _settings = const UserSettings();
  MistakeRecord? _focusMistake;
  bool _hasEnded = false;
  int _userTurnsCount = 0;

  String? _activeUserEntryId;
  String? _activeKavyaEntryId;
  final List<Uint8List> _currentKavyaAudioChunks = <Uint8List>[];
  int _entryCounter = 0;

  String _nextId(String prefix) {
    _entryCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_entryCounter';
  }

  Future<void> _onStartCall(
    StartCallRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    _hasEnded = false;
    _settings = event.settings;
    _focusMistake = event.focusMistake;
    _userTurnsCount = 0;
    _activeUserEntryId = null;
    _activeKavyaEntryId = null;
    _currentKavyaAudioChunks.clear();
    _callStartedAt = DateTime.now();

    final starterEntries = event.focusMistake != null
        ? <ConversationEntry>[
            ConversationEntry(
              id: _nextId('focus_bw'),
              kind: ConversationEntryKind.betterWay,
              text: event.focusMistake!.betterWay,
              timestamp: DateTime.now(),
              feedback: BetterWayFeedback(
                originalPhrase: event.focusMistake!.youSaid,
                betterWay: event.focusMistake!.betterWay,
                tip: event.focusMistake!.tip,
                tamilTip: event.focusMistake!.tamilTip,
                category: event.focusMistake!.category,
              ),
            ),
          ]
        : const <ConversationEntry>[];

    final service = _sessionFactory(event.settings);
    _session = service;

    emit(
      CallConnecting(
        scenario: event.scenario,
        tamilModeEnabled: event.settings.tamilModeEnabled,
        isLiveGemini: service.isLiveGemini,
        entries: starterEntries,
        activeHint: event.focusMistake != null
            ? 'Try: "${event.focusMistake!.betterWay}"'
            : event.scenario.sampleHint,
      ),
    );

    await _sessionSub?.cancel();
    _sessionSub = service.events.listen(_mapSessionEventToBloc);

    if (!service.managesOwnMicAndSpeaker) {
      await _playbackService.initialize();
    }

    try {
      await service.connect(
        scenario: event.scenario,
        settings: event.settings,
        tamilModeEnabled: event.settings.tamilModeEnabled,
        focusMistake: event.focusMistake,
      );
    } catch (error) {
      add(SessionErrorInternal(error.toString()));
    }
  }

  Future<void> _onReconnectWithNewSettings(
    ReconnectWithNewSettingsRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    _elapsedTimer?.cancel();
    _interruptResetTimer?.cancel();
    _replayResetTimer?.cancel();
    await _micService.stop();
    await _playbackService.clearAndStopImmediate();
    await _ttsHelper.stop();
    await _sessionSub?.cancel();
    _sessionSub = null;
    await _session?.disconnect();
    _session = null;

    await _onStartCall(
      StartCallRequested(
        scenario: state.scenario,
        settings: event.settings,
        focusMistake: _focusMistake,
      ),
      emit,
    );
  }

  void _mapSessionEventToBloc(VoiceSessionEvent event) {
    if (isClosed || _hasEnded) {
      return;
    }
    switch (event) {
      case VoiceSessionConnected(:final isLiveGemini):
        add(SessionConnectedInternal(isLiveGemini: isLiveGemini));
      case VoiceUserTranscriptEvent(:final text, :final isFinal):
        add(UserTranscriptReceivedInternal(text, isFinal: isFinal));
      case VoiceKavyaTextEvent(:final textFragment):
        add(KavyaTextReceivedInternal(textFragment));
      case VoiceKavyaAudioChunkEvent(:final pcm24kBytes):
        add(ServerAudioChunkReceivedInternal(pcm24kBytes));
      case VoiceFeedbackCardEvent(:final feedback):
        add(FeedbackCardReceivedInternal(feedback));
      case VoiceAudioLevelEvent(:final level):
        add(AudioLevelUpdatedInternal(level));
      case VoiceKavyaSpeakingStateEvent(:final isSpeaking):
        add(KavyaSpeakingStateInternal(isSpeaking: isSpeaking));
      case VoiceServerInterruptedEvent():
        add(const ServerInterruptedInternal());
      case VoiceTurnCompleteEvent():
        add(const ServerTurnCompleteInternal());
      case VoiceSessionErrorEvent(:final message):
        add(SessionErrorInternal(message));
      case VoiceSessionClosedEvent():
        break;
    }
  }

  Future<void> _onSessionConnected(
    SessionConnectedInternal event,
    Emitter<VoiceCallState> emit,
  ) async {
    _startElapsedTimer();
    emit(
      Streaming(
        phase: StreamingPhase.listening,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: event.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: 0.14,
        elapsed: state.elapsed,
        entries: state.entries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: state.replayingEntryId,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount,
      ),
    );

    if (state.isMuted) {
      return;
    }

    final session = _session;
    if (session != null && session.managesOwnMicAndSpeaker) {
      // On-device STT + TTS owns microphone & speaker exclusively.
      return;
    }

    await _micService.startPcmStream(
      echoCancellation: _settings.echoCancellation,
      noiseSuppression: _settings.noiseSuppression,
      onChunk: (chunk) {
        if (!isClosed && !_hasEnded) {
          add(MicChunkCaptured(chunk));
        }
      },
      onError: (_) {
        add(
          const SessionErrorInternal(
            'Could not access microphone. Please allow mic permission.',
          ),
        );
      },
    );
  }

  void _onMicChunk(MicChunkCaptured event, Emitter<VoiceCallState> emit) {
    if (state is CallEnded || state.isMuted) {
      return;
    }
    _session?.sendMicPcmChunk(event.pcm16kBytes);

    final rms = PcmAudioUtils.computeRmsLevel(event.pcm16kBytes);
    final current = state;
    if (current is Streaming && current.isListening) {
      emit(
        Streaming(
          phase: StreamingPhase.listening,
          scenario: current.scenario,
          tamilModeEnabled: current.tamilModeEnabled,
          isLiveGemini: current.isLiveGemini,
          isMuted: current.isMuted,
          audioLevel: (rms * 0.65 + current.audioLevel * 0.35).clamp(0.06, 1.0),
          elapsed: current.elapsed,
          entries: current.entries,
          activeHint: current.activeHint,
          recordedMistakes: current.recordedMistakes,
          replayingEntryId: current.replayingEntryId,
          errorMessage: current.errorMessage,
          showHintBanner: current.showHintBanner,
          interruptionsCount: current.interruptionsCount,
        ),
      );
    }
  }

  void _onAudioLevelUpdated(
    AudioLevelUpdatedInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    if (state is CallEnded || state.isMuted) {
      return;
    }
    emit(
      _copyActiveState(
        audioLevel: (event.level * 0.65 + state.audioLevel * 0.35).clamp(
          0.08,
          1.0,
        ),
      ),
    );
  }

  void _onKavyaSpeakingState(
    KavyaSpeakingStateInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    if (state is CallEnded) {
      return;
    }
    emit(
      Streaming(
        phase: event.isSpeaking
            ? StreamingPhase.speaking
            : StreamingPhase.listening,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: event.isSpeaking ? 0.56 : 0.14,
        elapsed: state.elapsed,
        entries: state.entries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: state.replayingEntryId,
        errorMessage: state.errorMessage,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount,
      ),
    );
  }

  void _onUserTranscript(
    UserTranscriptReceivedInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    final trimmed = event.text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final updated = List<ConversationEntry>.from(state.entries);
    if (_activeUserEntryId == null) {
      final id = _nextId('u');
      _activeUserEntryId = id;
      updated.add(
        ConversationEntry(
          id: id,
          kind: ConversationEntryKind.user,
          text: trimmed,
          timestamp: DateTime.now(),
          isStreaming: !event.isFinal,
        ),
      );
      _userTurnsCount++;
    } else {
      final index = updated.indexWhere((entry) => entry.id == _activeUserEntryId);
      if (index != -1) {
        final existing = updated[index];
        final mergedText =
            (_session?.managesOwnMicAndSpeaker ?? false) ||
                (event.isFinal && trimmed.length >= existing.text.length)
            ? trimmed
            : (existing.text.endsWith(trimmed)
                  ? existing.text
                  : '${existing.text} $trimmed'.trim());
        updated[index] = existing.copyWith(
          text: mergedText,
          isStreaming: !event.isFinal,
        );
      }
    }

    if (event.isFinal) {
      _activeUserEntryId = null;
    }

    emit(_copyActiveState(entries: updated));
  }

  void _onFeedbackCard(
    FeedbackCardReceivedInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    final feedback = event.feedback;
    final updatedEntries = List<ConversationEntry>.from(state.entries)
      ..add(
        ConversationEntry(
          id: _nextId('bw'),
          kind: ConversationEntryKind.betterWay,
          text: feedback.betterWay,
          timestamp: DateTime.now(),
          feedback: feedback,
        ),
      );

    final updatedMistakes = List<MistakeRecord>.from(state.recordedMistakes);
    final changed =
        feedback.isMistake &&
        feedback.originalPhrase.trim().toLowerCase() !=
            feedback.betterWay.trim().toLowerCase();
    if (changed) {
      updatedMistakes.add(
        MistakeRecord(
          id: _nextId('mistake'),
          category: feedback.category,
          youSaid: feedback.originalPhrase,
          betterWay: feedback.betterWay,
          tip: feedback.tip,
          tamilTip: feedback.tamilTip,
          scenarioId: state.scenario.id,
          scenarioTitle: state.scenario.title,
          createdAt: DateTime.now(),
        ),
      );
    }

    emit(
      _copyActiveState(
        entries: updatedEntries,
        recordedMistakes: updatedMistakes,
      ),
    );
  }

  void _onKavyaText(
    KavyaTextReceivedInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    if (event.textFragment.isEmpty) {
      return;
    }
    final updated = List<ConversationEntry>.from(state.entries);
    if (_activeKavyaEntryId == null) {
      final id = _nextId('k');
      _activeKavyaEntryId = id;
      updated.add(
        ConversationEntry(
          id: id,
          kind: ConversationEntryKind.kavya,
          text: event.textFragment.trimLeft(),
          timestamp: DateTime.now(),
          isStreaming: true,
        ),
      );
    } else {
      final index = updated.indexWhere((e) => e.id == _activeKavyaEntryId);
      if (index != -1) {
        final current = updated[index];
        updated[index] = current.copyWith(
          text: '${current.text}${event.textFragment}',
          isStreaming: true,
        );
      }
    }

    emit(
      Streaming(
        phase: StreamingPhase.speaking,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: state.audioLevel.clamp(0.32, 1.0),
        elapsed: state.elapsed,
        entries: updated,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: state.replayingEntryId,
        errorMessage: state.errorMessage,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount,
      ),
    );
  }

  Future<void> _onServerAudioChunk(
    ServerAudioChunkReceivedInternal event,
    Emitter<VoiceCallState> emit,
  ) async {
    _currentKavyaAudioChunks.add(event.pcm24kBytes);
    unawaited(_playbackService.feedPcmChunk(event.pcm24kBytes));

    final rms = PcmAudioUtils.computeRmsLevel(event.pcm24kBytes);
    emit(
      Streaming(
        phase: StreamingPhase.speaking,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: (rms * 0.72 + state.audioLevel * 0.28).clamp(0.24, 1.0),
        elapsed: state.elapsed,
        entries: state.entries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: state.replayingEntryId,
        errorMessage: state.errorMessage,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount,
      ),
    );
  }

  Future<void> _onServerInterrupted(
    ServerInterruptedInternal event,
    Emitter<VoiceCallState> emit,
  ) async {
    // Immediate barge-in rule: clear & stop local playback buffer now.
    await _playbackService.clearAndStopImmediate();
    await _ttsHelper.stop();
    _finalizeActiveKavyaEntry(emit, interrupted: true);

    emit(
      Interrupted(
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: 0.16,
        elapsed: state.elapsed,
        entries: state.entries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: null,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount + 1,
      ),
    );

    _interruptResetTimer?.cancel();
    _interruptResetTimer = Timer(const Duration(milliseconds: 900), () {
      if (!isClosed && !_hasEnded && state is Interrupted) {
        add(const ServerTurnCompleteInternal());
      }
    });
  }

  void _onServerTurnComplete(
    ServerTurnCompleteInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    final finalizedEntries = _buildFinalizedKavyaEntries();
    _activeKavyaEntryId = null;
    _activeUserEntryId = null;
    _currentKavyaAudioChunks.clear();

    emit(
      Streaming(
        phase: StreamingPhase.listening,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: state.isMuted,
        audioLevel: 0.12,
        elapsed: state.elapsed,
        entries: finalizedEntries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        replayingEntryId: null,
        errorMessage: state.errorMessage,
        showHintBanner: state.showHintBanner,
        interruptionsCount: state.interruptionsCount,
      ),
    );
  }

  void _finalizeActiveKavyaEntry(
    Emitter<VoiceCallState> emit, {
    required bool interrupted,
  }) {
    final updated = _buildFinalizedKavyaEntries();
    _activeKavyaEntryId = null;
    _currentKavyaAudioChunks.clear();
    emit(_copyActiveState(entries: updated));
  }

  List<ConversationEntry> _buildFinalizedKavyaEntries() {
    if (_activeKavyaEntryId == null) {
      return state.entries;
    }
    final mergedAudio = PcmAudioUtils.concatChunks(_currentKavyaAudioChunks);
    final duration = PcmAudioUtils.estimateDuration(
      mergedAudio.length,
      sampleRateHz: AppConfig.outputSampleRateHz,
    );
    return state.entries.map((entry) {
      if (entry.id != _activeKavyaEntryId) {
        return entry;
      }
      return entry.copyWith(
        isStreaming: false,
        audioBytes: mergedAudio.isNotEmpty ? mergedAudio : entry.audioBytes,
        audioDuration: duration > Duration.zero
            ? duration
            : Duration(seconds: (entry.text.split(' ').length / 2.6).ceil().clamp(2, 12)),
      );
    }).toList();
  }

  void _onToggleTamilMode(
    ToggleTamilModeRequested event,
    Emitter<VoiceCallState> emit,
  ) {
    final nextValue = !state.tamilModeEnabled;
    _session?.updateTamilMode(nextValue);
    emit(_copyActiveState(tamilModeEnabled: nextValue));
  }

  Future<void> _onToggleMute(
    ToggleMuteRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    final nextMuted = !state.isMuted;
    final session = _session;
    if (session != null && session.managesOwnMicAndSpeaker) {
      if (nextMuted) {
        session.stopListening();
      } else {
        session.startListening();
      }
    } else {
      if (nextMuted) {
        await _micService.stop();
      } else if (state is! CallEnded) {
        await _micService.startPcmStream(
          echoCancellation: _settings.echoCancellation,
          noiseSuppression: _settings.noiseSuppression,
          onChunk: (chunk) {
            if (!isClosed && !_hasEnded) {
              add(MicChunkCaptured(chunk));
            }
          },
        );
      }
    }
    emit(
      _copyActiveState(
        isMuted: nextMuted,
        audioLevel: nextMuted ? 0.04 : 0.14,
      ),
    );
  }

  Future<void> _onManualInterrupt(
    ManualInterruptRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    final session = _session;
    if (session != null && session.managesOwnMicAndSpeaker) {
      session.interruptPlayback();
      return;
    }
    await _playbackService.clearAndStopImmediate();
    await _ttsHelper.stop();
    add(const ServerInterruptedInternal());
  }

  void _onHintRequested(
    HintRequested event,
    Emitter<VoiceCallState> emit,
  ) {
    emit(_copyActiveState(showHintBanner: !state.showHintBanner));
  }

  void _onSendPracticePhrase(
    SendPracticePhraseRequested event,
    Emitter<VoiceCallState> emit,
  ) {
    final phrase = event.phrase.trim();
    if (phrase.isEmpty) {
      return;
    }
    _activeUserEntryId = null;
    if (_session is MockVoiceSessionService) {
      _session?.sendUserText(phrase);
    } else {
      add(UserTranscriptReceivedInternal(phrase, isFinal: true));
      _session?.sendUserText(phrase);
    }
    emit(_copyActiveState(showHintBanner: false));
  }

  Future<void> _onReplayEntryAudio(
    ReplayEntryAudioRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    final target = state.entries.where((e) => e.id == event.entryId).firstOrNull;
    if (target == null) {
      return;
    }

    emit(_copyActiveState(replayingEntryId: event.entryId));

    if (target.audioBytes != null && target.audioBytes!.isNotEmpty) {
      final duration = PcmAudioUtils.estimateDuration(
        target.audioBytes!.length,
        sampleRateHz: AppConfig.outputSampleRateHz,
      );
      await _playbackService.playBufferedClip(target.audioBytes!);
      _replayResetTimer?.cancel();
      _replayResetTimer = Timer(
        duration > const Duration(milliseconds: 300)
            ? duration
            : const Duration(milliseconds: 900),
        () {
          if (!isClosed && state.replayingEntryId == event.entryId) {
            add(const ServerTurnCompleteInternal());
          }
        },
      );
    } else {
      // Speak Kavya's sentence aloud loudly and clearly using on-device TTS.
      _session?.stopListening();
      await _ttsHelper.speak(target.text);
      if (!isClosed && state.replayingEntryId == event.entryId) {
        add(const ServerTurnCompleteInternal());
        if (!state.isMuted) {
          _session?.startListening();
        }
      }
    }
  }

  void _onSessionError(
    SessionErrorInternal event,
    Emitter<VoiceCallState> emit,
  ) {
    emit(_copyActiveState(errorMessage: event.message));
  }

  void _onTimerTick(CallTimerTickInternal event, Emitter<VoiceCallState> emit) {
    if (state is CallEnded) {
      return;
    }
    emit(_copyActiveState(elapsed: event.elapsed));
  }

  Future<void> _onEndCall(
    EndCallRequested event,
    Emitter<VoiceCallState> emit,
  ) async {
    if (_hasEnded) {
      return;
    }
    _hasEnded = true;
    _elapsedTimer?.cancel();
    _interruptResetTimer?.cancel();
    _replayResetTimer?.cancel();

    await _micService.stop();
    await _playbackService.clearAndStopImmediate();
    await _ttsHelper.stop();
    await _sessionSub?.cancel();
    _sessionSub = null;
    await _session?.disconnect();
    _session = null;

    final endedAt = DateTime.now();
    final elapsed = _callStartedAt != null
        ? endedAt.difference(_callStartedAt!)
        : state.elapsed;

    final summary = CallSessionSummary(
      sessionId: _nextId('session'),
      scenarioId: state.scenario.id,
      scenarioTitle: state.scenario.title,
      duration: elapsed,
      userTurns: _userTurnsCount,
      interruptionsCount: state.interruptionsCount,
      newMistakes: state.recordedMistakes,
      usedLiveGemini: state.isLiveGemini,
      endedAt: endedAt,
    );

    await _progressRepository.recordSession(
      summary,
      dailyGoalMinutes: _settings.dailyGoalMinutes,
    );

    if (_focusMistake != null && _userTurnsCount > 0) {
      await _progressRepository.markMistakeFixed(_focusMistake!.id);
    }

    emit(
      CallEnded(
        summary: summary,
        scenario: state.scenario,
        tamilModeEnabled: state.tamilModeEnabled,
        isLiveGemini: state.isLiveGemini,
        isMuted: true,
        audioLevel: 0.0,
        elapsed: elapsed,
        entries: state.entries,
        activeHint: state.activeHint,
        recordedMistakes: state.recordedMistakes,
        interruptionsCount: state.interruptionsCount,
      ),
    );
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed || _hasEnded || _callStartedAt == null) {
        return;
      }
      add(CallTimerTickInternal(DateTime.now().difference(_callStartedAt!)));
    });
  }

  VoiceCallState _copyActiveState({
    bool? tamilModeEnabled,
    bool? isMuted,
    double? audioLevel,
    Duration? elapsed,
    List<ConversationEntry>? entries,
    String? activeHint,
    List<MistakeRecord>? recordedMistakes,
    String? replayingEntryId,
    String? errorMessage,
    bool? showHintBanner,
  }) {
    final current = state;
    final nextReplay = replayingEntryId ?? current.replayingEntryId;
    return switch (current) {
      CallConnecting() => CallConnecting(
        scenario: current.scenario,
        tamilModeEnabled: tamilModeEnabled ?? current.tamilModeEnabled,
        isLiveGemini: current.isLiveGemini,
        isMuted: isMuted ?? current.isMuted,
        audioLevel: audioLevel ?? current.audioLevel,
        elapsed: elapsed ?? current.elapsed,
        entries: entries ?? current.entries,
        activeHint: activeHint ?? current.activeHint,
        recordedMistakes: recordedMistakes ?? current.recordedMistakes,
        replayingEntryId: nextReplay,
        errorMessage: errorMessage ?? current.errorMessage,
        showHintBanner: showHintBanner ?? current.showHintBanner,
        interruptionsCount: current.interruptionsCount,
      ),
      Streaming() => Streaming(
        phase: current.phase,
        scenario: current.scenario,
        tamilModeEnabled: tamilModeEnabled ?? current.tamilModeEnabled,
        isLiveGemini: current.isLiveGemini,
        isMuted: isMuted ?? current.isMuted,
        audioLevel: audioLevel ?? current.audioLevel,
        elapsed: elapsed ?? current.elapsed,
        entries: entries ?? current.entries,
        activeHint: activeHint ?? current.activeHint,
        recordedMistakes: recordedMistakes ?? current.recordedMistakes,
        replayingEntryId: nextReplay,
        errorMessage: errorMessage ?? current.errorMessage,
        showHintBanner: showHintBanner ?? current.showHintBanner,
        interruptionsCount: current.interruptionsCount,
      ),
      Interrupted() => Interrupted(
        scenario: current.scenario,
        tamilModeEnabled: tamilModeEnabled ?? current.tamilModeEnabled,
        isLiveGemini: current.isLiveGemini,
        isMuted: isMuted ?? current.isMuted,
        audioLevel: audioLevel ?? current.audioLevel,
        elapsed: elapsed ?? current.elapsed,
        entries: entries ?? current.entries,
        activeHint: activeHint ?? current.activeHint,
        recordedMistakes: recordedMistakes ?? current.recordedMistakes,
        replayingEntryId: nextReplay,
        errorMessage: errorMessage ?? current.errorMessage,
        showHintBanner: showHintBanner ?? current.showHintBanner,
        interruptionsCount: current.interruptionsCount,
      ),
      CallEnded() => current,
    };
  }

  @override
  Future<void> close() async {
    _elapsedTimer?.cancel();
    _interruptResetTimer?.cancel();
    _replayResetTimer?.cancel();
    await _sessionSub?.cancel();
    await _session?.disconnect();
    await _micService.dispose();
    await _playbackService.dispose();
    await _ttsHelper.dispose();
    return super.close();
  }
}
