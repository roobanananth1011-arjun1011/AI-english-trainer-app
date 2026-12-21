import 'dart:async';
import 'dart:typed_data';

import '../core/config/app_config.dart';
import '../core/utils/pcm_audio_utils.dart';
import '../data/models/conversation_turn.dart';
import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';
import '../data/models/user_settings.dart';
import 'voice_session_service.dart';

/// Interactive offline simulator used automatically when no `GEMINI_API_KEY`
/// is configured, so the entire Kavya UI, waveform reactivity, Better Way +
/// Tamil Tip cards, barge-in interruption, and session persistence can be
/// experienced immediately out of the box.
class MockVoiceSessionService implements VoiceSessionService {
  final StreamController<VoiceSessionEvent> _events =
      StreamController<VoiceSessionEvent>.broadcast();

  PracticeScenario? _scenario;
  MistakeRecord? _focusMistake;
  bool _tamilModeEnabled = true;
  int _turnIndex = 0;
  bool _closed = false;
  Timer? _activeTimer;

  @override
  Stream<VoiceSessionEvent> get events => _events.stream;

  @override
  bool get isLiveGemini => false;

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
    _turnIndex = 0;

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (_closed) {
      return;
    }
    _events.add(const VoiceSessionConnected(isLiveGemini: false));

    // When re-practicing a specific mistake from Screen 03, greet with it.
    if (focusMistake != null) {
      _simulateKavyaReply(
        text:
            "Let's practice that sentence together! Try saying: \"${focusMistake.betterWay}\"",
      );
    }
  }

  @override
  void sendMicPcmChunk(Uint8List pcm16kBytes) {
    // In simulation mode, live mic chunks drive the real avatar waveform RMS
    // via VoiceCallBloc without requiring a remote WebSocket.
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
    _activeTimer?.cancel();
    _events.add(VoiceUserTranscriptEvent(text));

    final feedback = _buildFeedbackForInput(text);
    final replyText = _buildReplyForInput(text);

    Timer(const Duration(milliseconds: 380), () {
      if (_closed) {
        return;
      }
      if (feedback != null) {
        _events.add(VoiceFeedbackCardEvent(feedback));
      }
      _simulateKavyaReply(text: replyText);
    });
  }

  /// Triggers an instant simulated `serverContent.interrupted == true` event.
  void triggerSimulatedInterrupt() {
    _activeTimer?.cancel();
    _events.add(const VoiceServerInterruptedEvent());
  }

  void _simulateKavyaReply({required String text}) {
    final tone = PcmAudioUtils.generateWarmTonePcm(
      sampleRateHz: AppConfig.outputSampleRateHz,
      duration: const Duration(milliseconds: 900),
      baseFrequencyHz: 350.0 + (_turnIndex % 3) * 28.0,
    );
    _turnIndex++;

    // Emit chunked frames to mirror streaming audio + live transcript.
    const chunkSize = 4800; // ~100ms at 24kHz mono PCM16
    final words = text.split(' ');
    var wordCursor = 0;
    var offset = 0;

    _activeTimer?.cancel();
    _activeTimer = Timer.periodic(const Duration(milliseconds: 95), (timer) {
      if (_closed) {
        timer.cancel();
        return;
      }
      if (wordCursor < words.length) {
        final chunkWords = words.skip(wordCursor).take(2).join(' ');
        wordCursor += 2;
        _events.add(
          VoiceKavyaTextEvent(wordCursor <= 2 ? chunkWords : ' $chunkWords'),
        );
      }
      if (offset < tone.length) {
        final end = (offset + chunkSize).clamp(0, tone.length);
        _events.add(
          VoiceKavyaAudioChunkEvent(
            Uint8List.sublistView(tone, offset, end),
          ),
        );
        offset = end;
      }
      if (wordCursor >= words.length && offset >= tone.length) {
        timer.cancel();
        _events.add(const VoiceTurnCompleteEvent());
      }
    });
  }

  BetterWayFeedback? _buildFeedbackForInput(String input) {
    final lower = input.toLowerCase();
    if (lower.contains('am having') || lower.contains('software field')) {
      return BetterWayFeedback(
        originalPhrase: input,
        betterWay: 'I have three years of experience in the software field.',
        tip: 'Use "I have" instead of "I am having" when talking about experience.',
        tamilTip: _tamilModeEnabled
            ? 'அனுபவத்தைக் கூறும்போது "I have" பயன்படுத்த வேண்டும், "I am having" அல்ல.'
            : '',
        category: MistakeCategory.tenses,
      );
    }
    if (lower.contains('in monday') || lower.contains('in tuesday')) {
      return BetterWayFeedback(
        originalPhrase: input,
        betterWay: input.replaceAll(
          RegExp(r'\bin\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b', caseSensitive: false),
          r'on $1',
        ).replaceAll(r'$1', 'Monday'),
        tip: 'Use "on" before days of the week (e.g. on Monday).',
        tamilTip: _tamilModeEnabled
            ? 'கிழமைகளுக்கு முன் எப்போதும் "on" பயன்படுத்த வேண்டும் ("on Monday").'
            : '',
        category: MistakeCategory.prepositions,
      );
    }
    if (lower.contains('yesterday') &&
        (lower.contains('am going') || lower.contains('am waking'))) {
      final isWaking = lower.contains('waking');
      return BetterWayFeedback(
        originalPhrase: input,
        betterWay: isWaking
            ? 'Yesterday I woke up late because of heavy rain.'
            : 'Yesterday I went to a nice cafe with my college friends.',
        tip: isWaking
            ? 'Use past tense "woke up" with "yesterday".'
            : 'Use past tense "went" for past time markers like "yesterday".',
        tamilTip: _tamilModeEnabled
            ? '"yesterday" போன்ற கடந்த கால சொற்களுக்கு Past Tense ("went" / "woke up") பயன்படுத்துங்கள்.'
            : '',
        category: MistakeCategory.tenses,
      );
    }
    if (lower.contains('discuss about') ||
        lower.contains('revert back') ||
        lower.contains('repeat back') ||
        lower.contains('suggest me') ||
        lower.contains('go for walking')) {
      if (lower.contains('discuss about')) {
        return BetterWayFeedback(
          originalPhrase: input,
          betterWay: "Let's discuss the roadmap on the next slide.",
          tip: 'Skip "about" after "discuss".',
          tamilTip: _tamilModeEnabled
              ? '"discuss" என்ற சொல்லுக்கு பிறகு "about" தேவையில்லை.'
              : '',
          category: MistakeCategory.vocabulary,
        );
      }
      if (lower.contains('go for walking')) {
        return BetterWayFeedback(
          originalPhrase: input,
          betterWay: 'After work, I go for a walk and listen to podcasts.',
          tip: 'Say "go for a walk" instead of "go for walking".',
          tamilTip: _tamilModeEnabled
              ? 'நடைபயிற்சி செல்ல "go for a walk" என்று சொல்வது இயல்பானது.'
              : '',
          category: MistakeCategory.vocabulary,
        );
      }
      return BetterWayFeedback(
        originalPhrase: input,
        betterWay: 'Could you please repeat the deadline for the QA review?',
        tip: 'Drop "back" after "repeat" for cleaner, natural English.',
        tamilTip: _tamilModeEnabled
            ? '"repeat back" என்பதற்கு பதிலாக "repeat" மட்டும் சொன்னால் போதும்.'
            : '',
        category: MistakeCategory.vocabulary,
      );
    }

    if (_focusMistake != null) {
      return null;
    }

    return BetterWayFeedback(
      originalPhrase: input,
      betterWay: input.trim(),
      tip: 'Nice natural phrasing! Keep speaking with steady pauses.',
      tamilTip: _tamilModeEnabled
          ? 'அருமை! உங்கள் வாக்கியம் தெளிவாக உள்ளது. இதே வேகத்தில் தொடருங்கள்.'
          : '',
      category: MistakeCategory.vocabulary,
    );
  }

  String _buildReplyForInput(String input) {
    final scenario = _scenario;
    final lower = input.toLowerCase();
    if (lower.contains('hint')) {
      final tamil = _tamilModeEnabled && scenario != null
          ? ' ${scenario.sampleTamilHint}'
          : '';
      return "Take your time! ${scenario?.sampleHint ?? 'Try speaking one short sentence about your day.'}$tamil";
    }
    if (_focusMistake != null &&
        lower.contains(
          _focusMistake!.betterWay.toLowerCase().split(' ').take(3).join(' '),
        )) {
      return "Oh nice, you nailed it! That sounded really confident and natural — let's try one more example.";
    }
    switch (scenario?.id) {
      case 'hr_interview':
        return "That's great! Could you tell me about a challenging project you worked on during those three years?";
      case 'daily_routine':
        return 'Got it, sounds like a nice rhythm! What part of your evening helps you unwind after work?';
      case 'office_calls':
        return 'Sounds clear and well organized! Are there any blockers you need help with before Monday?';
      case 'travel_airport':
        return "Of course, I've saved a window seat for you. How many bags are you checking in today?";
      case 'public_speaking':
        return 'Nice crisp opening! What key takeaway do you want the team to remember most?';
      default:
        return "Oh nice! I'd love to hear more about that — what made it special for you?";
    }
  }

  @override
  Future<void> disconnect() async {
    _closed = true;
    _activeTimer?.cancel();
    _activeTimer = null;
    _events.add(const VoiceSessionClosedEvent(reason: 'Call ended'));
    await _events.close();
  }
}
