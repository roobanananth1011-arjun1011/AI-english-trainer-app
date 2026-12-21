import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';
import '../data/models/user_settings.dart';
import 'local_conversation_engine.dart';
import 'tts_helper.dart';
import 'voice_session_service.dart';

/// Free real-time on-device two-way voice session powered by `speech_to_text`
/// (live mic listening + partial transcripts), `flutter_tts` (clear spoken
/// Kavya replies), and [LocalConversationEngine] (rich Q&A, interview coaching,
/// grammar doubts, and Tamil+EN feedback).
class MockVoiceSessionService implements VoiceSessionService {
  MockVoiceSessionService({
    SpeechToText? speechToText,
    TtsHelper? ttsHelper,
    LocalConversationEngine? conversationEngine,
  }) : _speech = speechToText ?? SpeechToText(),
       _tts = ttsHelper ?? TtsHelper(),
       _engine = conversationEngine ?? LocalConversationEngine();

  final StreamController<VoiceSessionEvent> _events =
      StreamController<VoiceSessionEvent>.broadcast();
  final SpeechToText _speech;
  final TtsHelper _tts;
  final LocalConversationEngine _engine;

  PracticeScenario? _scenario;
  UserSettings? _settings;
  MistakeRecord? _focusMistake;
  bool _tamilModeEnabled = true;
  bool _closed = false;
  bool _isMuted = false;
  bool _isSpeaking = false;
  bool _sttAvailable = false;
  String _lastUtterance = '';
  String? _lastKavyaReply;
  Timer? _restartListenTimer;

  @override
  Stream<VoiceSessionEvent> get events => _events.stream;

  @override
  bool get isLiveGemini => false;

  @override
  bool get managesOwnMicAndSpeaker => true;

  @override
  Future<void> connect({
    required PracticeScenario scenario,
    required UserSettings settings,
    required bool tamilModeEnabled,
    MistakeRecord? focusMistake,
  }) async {
    _scenario = scenario;
    _settings = settings;
    _focusMistake = focusMistake;
    _tamilModeEnabled = tamilModeEnabled;
    _closed = false;
    _isMuted = false;
    _isSpeaking = false;
    _lastUtterance = '';
    _lastKavyaReply = null;
    _engine.reset();

    await _tts.initialize();

    try {
      _sttAvailable = await _speech.initialize(
        onStatus: _handleSttStatus,
        onError: _handleSttError,
      );
    } catch (error) {
      _sttAvailable = false;
      debugPrint('SpeechToText init unavailable: $error');
    }

    if (_closed) {
      return;
    }

    _events.add(const VoiceSessionConnected(isLiveGemini: false));

    // Greet aloud immediately and invite two-way questions!
    final greeting = focusMistake != null
        ? 'Let us practice that sentence together! Try saying: ${focusMistake.betterWay} Or ask me anything about it.'
        : '${scenario.openingPrompt} You can also ask me any English question anytime!';
    unawaited(_speakKavyaTurn(greeting, appendToTranscript: true));
  }

  void _handleSttStatus(String status) {
    if (_closed || _isMuted || _isSpeaking) {
      return;
    }
    if (status == 'done' || status == 'notListening') {
      if (_lastUtterance.trim().isNotEmpty) {
        final flushed = _lastUtterance.trim();
        _lastUtterance = '';
        _processFinalUserUtterance(flushed);
      } else {
        _scheduleRestartListening(delay: const Duration(milliseconds: 450));
      }
    }
  }

  void _handleSttError(SpeechRecognitionError error) {
    if (_closed || _isMuted || _isSpeaking) {
      return;
    }
    debugPrint('STT error: ${error.errorMsg} (permanent=${error.permanent})');
    if (error.errorMsg == 'error_permission') {
      _events.add(
        const VoiceSessionErrorEvent(
          'Microphone permission is needed so Kavya can hear you speak.',
        ),
      );
      return;
    }
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      _scheduleRestartListening(delay: const Duration(milliseconds: 500));
    }
  }

  void _scheduleRestartListening({
    Duration delay = const Duration(milliseconds: 300),
  }) {
    _restartListenTimer?.cancel();
    if (_closed || _isMuted || _isSpeaking || !_sttAvailable) {
      return;
    }
    _restartListenTimer = Timer(delay, () {
      if (!_closed && !_isMuted && !_isSpeaking) {
        unawaited(_beginSttListening());
      }
    });
  }

  Future<void> _beginSttListening() async {
    if (_closed || _isMuted || _isSpeaking || !_sttAvailable) {
      return;
    }
    if (_speech.isListening) {
      return;
    }
    try {
      await _speech.listen(
        onResult: _handleSpeechResult,
        onSoundLevelChange: _emitSoundLevel,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 3),
          localeId: 'en_IN',
        ),
      );
    } catch (_) {
      try {
        await _speech.listen(
          onResult: _handleSpeechResult,
          onSoundLevelChange: _emitSoundLevel,
          listenOptions: SpeechListenOptions(
            listenMode: ListenMode.dictation,
            partialResults: true,
            cancelOnError: false,
            listenFor: const Duration(seconds: 45),
            pauseFor: const Duration(seconds: 3),
          ),
        );
      } catch (innerError) {
        debugPrint('Failed to start STT listen: $innerError');
      }
    }
  }

  void _emitSoundLevel(double dbLevel) {
    if (_closed || _isSpeaking) {
      return;
    }
    final normalized = dbLevel < 0
        ? ((dbLevel + 35) / 35).clamp(0.08, 1.0)
        : (dbLevel / 10).clamp(0.08, 1.0);
    _events.add(VoiceAudioLevelEvent(normalized));
  }

  void _handleSpeechResult(SpeechRecognitionResult result) {
    if (_closed || _isSpeaking) {
      return;
    }
    final words = result.recognizedWords.trim();
    if (words.isEmpty) {
      return;
    }
    _lastUtterance = words;
    _events.add(
      VoiceUserTranscriptEvent(words, isFinal: result.finalResult),
    );

    if (result.finalResult) {
      _lastUtterance = '';
      unawaited(_speech.stop());
      _processFinalUserUtterance(words);
    }
  }

  void _processFinalUserUtterance(String text) {
    if (_closed || _scenario == null) {
      return;
    }
    final response = _engine.respond(
      input: text,
      scenario: _scenario!,
      tamilModeEnabled: _tamilModeEnabled,
      userName: _settings?.userName,
      focusMistake: _focusMistake,
      lastKavyaReply: _lastKavyaReply,
    );

    if (response.speechRateOverride != null) {
      unawaited(_tts.setSpeechRate(response.speechRateOverride!));
    }
    if (response.feedback != null) {
      _events.add(VoiceFeedbackCardEvent(response.feedback!));
    }
    unawaited(_speakKavyaTurn(response.replyText, appendToTranscript: true));
  }

  Future<void> _speakKavyaTurn(
    String text, {
    required bool appendToTranscript,
  }) async {
    if (_closed) {
      return;
    }
    _restartListenTimer?.cancel();
    if (_speech.isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
    }

    _lastKavyaReply = text;
    _isSpeaking = true;
    _events.add(const VoiceKavyaSpeakingStateEvent(isSpeaking: true));
    if (appendToTranscript) {
      _events.add(VoiceKavyaTextEvent(text));
    }
    _events.add(const VoiceAudioLevelEvent(0.58));

    await _tts.speak(text);

    if (_closed || !_isSpeaking) {
      return;
    }
    _isSpeaking = false;
    _events.add(const VoiceKavyaSpeakingStateEvent(isSpeaking: false));
    _events.add(const VoiceTurnCompleteEvent());
    _scheduleRestartListening(delay: const Duration(milliseconds: 280));
  }

  @override
  void startListening() {
    _isMuted = false;
    if (_isSpeaking) {
      interruptPlayback();
      return;
    }
    _scheduleRestartListening(delay: Duration.zero);
  }

  @override
  void stopListening() {
    _isMuted = true;
    _restartListenTimer?.cancel();
    if (_speech.isListening) {
      unawaited(_speech.stop());
    }
  }

  @override
  void interruptPlayback() {
    _restartListenTimer?.cancel();
    _isSpeaking = false;
    unawaited(_tts.stop());
    _events.add(const VoiceServerInterruptedEvent());
    _scheduleRestartListening(delay: const Duration(milliseconds: 220));
  }

  @override
  void sendMicPcmChunk(Uint8List pcm16kBytes) {}

  @override
  void updateTamilMode(bool enabled) {
    _tamilModeEnabled = enabled;
  }

  @override
  void sendUserText(String text) {
    if (_closed) {
      return;
    }
    final cleaned = text.trim();
    if (cleaned.isEmpty) {
      return;
    }
    _lastUtterance = '';
    if (_speech.isListening) {
      unawaited(_speech.stop());
    }
    _events.add(VoiceUserTranscriptEvent(cleaned, isFinal: true));
    _processFinalUserUtterance(cleaned);
  }

  void triggerSimulatedInterrupt() => interruptPlayback();

  @override
  Future<void> disconnect() async {
    _closed = true;
    _restartListenTimer?.cancel();
    _restartListenTimer = null;
    if (_speech.isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
    }
    await _tts.dispose();
    if (!_events.isClosed) {
      _events.add(const VoiceSessionClosedEvent(reason: 'Call ended'));
      await _events.close();
    }
  }
}
