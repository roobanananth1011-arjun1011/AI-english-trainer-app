import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/models/conversation_turn.dart';
import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';
import '../data/models/user_settings.dart';
import 'tts_helper.dart';
import 'voice_session_service.dart';

/// Free real-time on-device voice session powered by `speech_to_text` (mic
/// listening + live partial transcript) and `flutter_tts` (clear spoken Kavya
/// replies), matching the PDF Development Tip.
///
/// Automatically used when no `GEMINI_API_KEY` is configured so users can speak
/// directly into the microphone and hear Kavya respond aloud out of the box.
/// Adding a `GEMINI_API_KEY` upgrades seamlessly to native `gemini_live`
/// speech-to-speech WebSocket streaming.
class MockVoiceSessionService implements VoiceSessionService {
  MockVoiceSessionService({
    SpeechToText? speechToText,
    TtsHelper? ttsHelper,
  }) : _speech = speechToText ?? SpeechToText(),
       _tts = ttsHelper ?? TtsHelper();

  final StreamController<VoiceSessionEvent> _events =
      StreamController<VoiceSessionEvent>.broadcast();
  final SpeechToText _speech;
  final TtsHelper _tts;

  PracticeScenario? _scenario;
  MistakeRecord? _focusMistake;
  bool _tamilModeEnabled = true;
  bool _closed = false;
  bool _isMuted = false;
  bool _isSpeaking = false;
  bool _sttAvailable = false;
  String _lastUtterance = '';
  int _turnIndex = 0;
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
    _focusMistake = focusMistake;
    _tamilModeEnabled = tamilModeEnabled;
    _closed = false;
    _isMuted = false;
    _isSpeaking = false;
    _turnIndex = 0;
    _lastUtterance = '';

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

    // Greet aloud immediately so the user hears Kavya clearly right on call start.
    final greeting = focusMistake != null
        ? 'Let us practice that sentence together! Try saying: ${focusMistake.betterWay}'
        : scenario.openingPrompt;
    unawaited(_speakKavyaTurn(greeting, appendToTranscript: true));
  }

  void _handleSttStatus(String status) {
    if (_closed || _isMuted || _isSpeaking) {
      return;
    }
    if (status == 'done' || status == 'notListening') {
      // If user spoke a partial phrase without Android firing finalResult,
      // flush it cleanly before restarting listen.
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
        onSoundLevelChange: (double dbLevel) {
          if (_closed || _isSpeaking) {
            return;
          }
          // Map typical Android/iOS dB range (-2..12 or -40..0) to [0.08, 1.0].
          final normalized = dbLevel < 0
              ? ((dbLevel + 35) / 35).clamp(0.08, 1.0)
              : (dbLevel / 10).clamp(0.08, 1.0);
          _events.add(VoiceAudioLevelEvent(normalized));
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 3),
          localeId: 'en_IN',
        ),
      );
    } catch (error) {
      // Fallback to default device English locale if `en_IN` isn't installed.
      try {
        await _speech.listen(
          onResult: _handleSpeechResult,
          onSoundLevelChange: (double dbLevel) {
            if (_closed || _isSpeaking) {
              return;
            }
            final normalized = dbLevel < 0
                ? ((dbLevel + 35) / 35).clamp(0.08, 1.0)
                : (dbLevel / 10).clamp(0.08, 1.0);
            _events.add(VoiceAudioLevelEvent(normalized));
          },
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
    if (_closed) {
      return;
    }
    final feedback = _buildFeedbackForInput(text);
    final replyText = _buildReplyForInput(text);

    if (feedback != null) {
      _events.add(VoiceFeedbackCardEvent(feedback));
    }
    unawaited(_speakKavyaTurn(replyText, appendToTranscript: true));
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

    _isSpeaking = true;
    _events.add(const VoiceKavyaSpeakingStateEvent(isSpeaking: true));
    if (appendToTranscript) {
      _events.add(VoiceKavyaTextEvent(text));
    }
    _events.add(const VoiceAudioLevelEvent(0.58));

    // Speak aloud through phone speaker using flutter_tts.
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
  void sendMicPcmChunk(Uint8List pcm16kBytes) {
    // Unused because `managesOwnMicAndSpeaker == true`.
  }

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

  /// Convenience alias for barge-in tests / manual interrupt button.
  void triggerSimulatedInterrupt() => interruptPlayback();

  BetterWayFeedback? _buildFeedbackForInput(String input) {
    final trimmed = input.trim();
    final lower = trimmed.toLowerCase();

    if (lower.contains('am having') || lower.contains('software field')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: 'I have three years of experience in the software field.',
        tip: 'Use "I have" instead of "I am having" when talking about experience.',
        tamilTip: _tamilModeEnabled
            ? 'அனுபவத்தைக் கூறும்போது "I have" பயன்படுத்த வேண்டும், "I am having" அல்ல.'
            : '',
        category: MistakeCategory.tenses,
      );
    }

    final inDayMatch = RegExp(
      r'\bin\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (inDayMatch != null) {
      final day = inDayMatch.group(1)!;
      final capitalized = '${day[0].toUpperCase()}${day.substring(1).toLowerCase()}';
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceRange(
          inDayMatch.start,
          inDayMatch.end,
          'on $capitalized',
        ),
        tip: 'Use "on" before days of the week (e.g. on $capitalized).',
        tamilTip: _tamilModeEnabled
            ? 'கிழமைகளுக்கு முன் எப்போதும் "on" பயன்படுத்த வேண்டும் ("on $capitalized").'
            : '',
        category: MistakeCategory.prepositions,
      );
    }

    if (lower.contains('yesterday') &&
        (lower.contains('am going') ||
            lower.contains('i go ') ||
            lower.contains('am waking') ||
            lower.contains('i wake '))) {
      final corrected = trimmed
          .replaceAll(RegExp(r'\bam going\b', caseSensitive: false), 'went')
          .replaceAll(RegExp(r'\bi go\b', caseSensitive: false), 'I went')
          .replaceAll(RegExp(r'\bam waking\b', caseSensitive: false), 'woke')
          .replaceAll(RegExp(r'\bi wake\b', caseSensitive: false), 'I woke');
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: corrected,
        tip: 'Use past tense ("went" / "woke") with past markers like "yesterday".',
        tamilTip: _tamilModeEnabled
            ? '"yesterday" போன்ற கடந்த கால சொற்களுக்கு Past Tense பயன்படுத்த வேண்டும்.'
            : '',
        category: MistakeCategory.tenses,
      );
    }

    if (lower.contains('discuss about')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceAll(
          RegExp(r'\bdiscuss about\b', caseSensitive: false),
          'discuss',
        ),
        tip: 'Skip "about" after the verb "discuss".',
        tamilTip: _tamilModeEnabled
            ? '"discuss" என்ற சொல்லுக்கு பிறகு "about" தேவையில்லை.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    if (lower.contains('revert back') || lower.contains('repeat back')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed
            .replaceAll(RegExp(r'\brevert back\b', caseSensitive: false), 'reply')
            .replaceAll(RegExp(r'\brepeat back\b', caseSensitive: false), 'repeat'),
        tip: 'Drop "back" after "repeat" or use "reply" instead of "revert back".',
        tamilTip: _tamilModeEnabled
            ? '"repeat back" என்பதற்கு பதிலாக "repeat" மட்டும் சொன்னால் போதும்.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    if (lower.contains('go for walking')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceAll(
          RegExp(r'\bgo for walking\b', caseSensitive: false),
          'go for a walk',
        ),
        tip: 'Say "go for a walk" instead of "go for walking".',
        tamilTip: _tamilModeEnabled
            ? 'நடைபயிற்சி செல்ல "go for a walk" என்று சொல்வது இயல்பானது.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    if (lower.contains('suggest me')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceAll(
          RegExp(r'\bsuggest me\b', caseSensitive: false),
          'suggest',
        ),
        tip: 'Say "suggest some places to me" or simply "suggest some places".',
        tamilTip: _tamilModeEnabled
            ? '"suggest me" என்பதற்கு பதிலாக "suggest" அல்லது "suggest to me" பயன்படுத்துங்கள்.'
            : '',
        category: MistakeCategory.prepositions,
      );
    }

    if (lower.contains('very much passionate')) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceAll(
          RegExp(r'\bvery much passionate\b', caseSensitive: false),
          'passionate',
        ),
        tip: 'Skip "very much" before "passionate" — "really passionate" sounds natural.',
        tamilTip: _tamilModeEnabled
            ? '"really passionate" என்று சொல்வது இயல்பான ஆங்கிலம்.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    if (trimmed.split(RegExp(r'\s+')).length >= 3 && _focusMistake == null) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed,
        tip: 'Nice clear sentence! Keep going with steady natural pacing.',
        tamilTip: _tamilModeEnabled
            ? 'அருமை! உங்கள் வாக்கியம் தெளிவாக உள்ளது. இதே வேகத்தில் தொடருங்கள்.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    return null;
  }

  String _buildReplyForInput(String input) {
    final scenario = _scenario;
    final lower = input.toLowerCase();
    final turn = _turnIndex++;

    if (lower.contains('hint')) {
      final hint =
          scenario?.sampleHint ?? 'Try speaking one short sentence about your day.';
      return 'Take your time! $hint';
    }

    if (_focusMistake != null &&
        lower.contains(
          _focusMistake!.betterWay.toLowerCase().split(' ').take(3).join(' '),
        )) {
      return 'Oh nice, you nailed it! That sounded confident and natural. Try saying it one more time at a relaxed pace.';
    }

    final replies = switch (scenario?.id) {
      'hr_interview' => const <String>[
        "That's great! Could you tell me about a challenging project you worked on?",
        'Nice answer! What was your favorite part about working with your team?',
        'Got it! Where do you see your career growing in the next two years?',
      ],
      'daily_routine' => const <String>[
        'Got it, sounds like a nice rhythm! What helps you unwind in the evening?',
        'Oh nice! Do you usually cook at home or grab something quick?',
        'That sounds super organized! How do you usually spend your Sunday morning?',
      ],
      'office_calls' => const <String>[
        'Sounds clear! Are there any blockers you need help with before Monday?',
        'Got it, thanks for the update. Should we schedule a quick review call tomorrow?',
        'Makes total sense! Could you share the ETA with the QA team today?',
      ],
      'travel_airport' => const <String>[
        "Of course, I've saved a window seat for you. How many bags are you checking in?",
        'Great! Your boarding gate is B12. Would you like directions to the lounge?',
        'All set! Is there anything else I can help you with before boarding?',
      ],
      'public_speaking' => const <String>[
        'Nice crisp opening! What key takeaway do you want the audience to remember most?',
        'Good energy! How would you handle a tough question from a stakeholder?',
        'Strong point! Try summarizing that idea in one short punchy line.',
      ],
      _ => const <String>[
        "Oh nice! I'd love to hear more about that — what made it special for you?",
        'That sounds fun! Who did you enjoy spending time with?',
        'Got it! What are you looking forward to next this week?',
      ],
    };

    return replies[turn % replies.length];
  }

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
