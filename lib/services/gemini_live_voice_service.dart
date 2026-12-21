import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gemini_live/gemini_live.dart';

import '../core/config/app_config.dart';
import '../data/models/conversation_turn.dart';
import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';
import '../data/models/user_settings.dart';
import 'voice_session_service.dart';

/// Direct bidirectional speech-to-speech WebSocket client powered by
/// `gemini_live` (`gemini-3.8-live` by default).
class GeminiLiveVoiceService implements VoiceSessionService {
  final StreamController<VoiceSessionEvent> _events =
      StreamController<VoiceSessionEvent>.broadcast();

  GoogleGenAI? _genAI;
  LiveSession? _session;
  PracticeScenario? _scenario;
  UserSettings? _settings;
  MistakeRecord? _focusMistake;
  bool _tamilModeEnabled = true;
  bool _connected = false;
  bool _closed = false;

  @override
  Stream<VoiceSessionEvent> get events => _events.stream;

  @override
  bool get isLiveGemini => true;

  @override
  bool get managesOwnMicAndSpeaker => false;

  @override
  void startListening() {}

  @override
  void stopListening() {}

  @override
  void interruptPlayback() {}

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

    final apiKey = settings.effectiveGeminiApiKey;
    if (apiKey.isEmpty) {
      throw StateError(
        'Missing Gemini API key. Add it in Profile settings or via '
        '--dart-define=GEMINI_API_KEY=your_key.',
      );
    }

    _genAI = GoogleGenAI(
      apiKey: apiKey,
      logger: kDebugMode ? (message) => debugPrint('[gemini_live] $message') : null,
    );

    final voice =
        GeminiLiveVoice.fromName(settings.voiceName) ?? GeminiLiveVoice.kore;
    final modelName = settings.liveModel.trim().isEmpty
        ? AppConfig.defaultLiveModel
        : settings.liveModel.trim();

    _session = await _genAI!.live.connect(
      LiveConnectParameters(
        model: modelName,
        systemInstruction: _buildSystemPrompt(
          scenario: scenario,
          userName: settings.userName,
          tamilModeEnabled: tamilModeEnabled,
          focusMistake: focusMistake,
        ),
        responseModalities: const <Modality>[Modality.AUDIO],
        speechConfig: SpeechConfig.fromLiveVoice(voice),
        inputAudioTranscription: AudioTranscriptionConfig(),
        outputAudioTranscription: AudioTranscriptionConfig(),
        enableAffectiveDialog: true,
        tools: <Object>[_buildFeedbackTool()],
        realtimeInputConfig: RealtimeInputConfig(
          automaticActivityDetection: AutomaticActivityDetection(
            disabled: false,
            silenceDurationMs: 550,
          ),
        ),
        callbacks: LiveCallbacks(
          onOpen: () {
            _connected = true;
            if (!_closed) {
              _events.add(const VoiceSessionConnected(isLiveGemini: true));
            }
          },
          onMessage: _handleServerMessage,
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Gemini Live error: $error\n$stackTrace');
            if (!_closed) {
              _events.add(VoiceSessionErrorEvent(error.toString()));
            }
          },
          onClose: (int? code, String? reason) {
            _connected = false;
            if (!_closed) {
              _events.add(VoiceSessionClosedEvent(reason: reason));
            }
          },
        ),
      ),
    );

    // Kick off Kavya's warm natural opening turn for the chosen scenario.
    final starter = focusMistake != null
        ? 'The learner wants to re-practice this correction: they previously said '
            '"${focusMistake.youSaid}" instead of "${focusMistake.betterWay}". '
            'Greet them warmly in 1 sentence and invite them to say it naturally.'
        : 'Start the "${scenario.title}" voice call warmly in 1-2 short sentences.';
    _session?.sendText(starter);
  }

  void _handleServerMessage(LiveServerMessage message) {
    if (_closed) {
      return;
    }

    final serverContent = message.serverContent;
    if (serverContent != null) {
      // Immediate barge-in interruption signal from server VAD.
      if (serverContent.interrupted == true) {
        _events.add(const VoiceServerInterruptedEvent());
      }

      // Live user input transcript.
      final inputText = serverContent.inputTranscription?.text;
      if (inputText != null && inputText.trim().isNotEmpty) {
        _events.add(
          VoiceUserTranscriptEvent(
            inputText,
            isFinal: serverContent.inputTranscription?.finished ?? false,
          ),
        );
      }

      // Live model spoken transcript.
      final outputText = serverContent.outputTranscription?.text;
      if (outputText != null && outputText.isNotEmpty) {
        _events.add(VoiceKavyaTextEvent(outputText));
      } else {
        final fallbackText = message.text;
        if (fallbackText != null && fallbackText.isNotEmpty) {
          _events.add(VoiceKavyaTextEvent(fallbackText));
        }
      }

      // 24 kHz mono signed 16-bit PCM audio bytes from Gemini Live.
      final pcmBytes = message.audio;
      if (pcmBytes != null && pcmBytes.isNotEmpty) {
        _events.add(VoiceKavyaAudioChunkEvent(pcmBytes));
      }

      if (serverContent.turnComplete == true) {
        _events.add(const VoiceTurnCompleteEvent());
      }
    }

    // Handle structured Better Way + Tamil Tip card tool call.
    final toolCalls = message.toolCall?.functionCalls;
    if (toolCalls != null && toolCalls.isNotEmpty) {
      for (final call in toolCalls) {
        if (call.name == 'log_language_feedback') {
          final args = call.args ?? const <String, dynamic>{};
          final original = (args['original_phrase'] as String?)?.trim() ?? '';
          final better = (args['better_way'] as String?)?.trim() ?? '';
          if (original.isNotEmpty && better.isNotEmpty) {
            final feedback = BetterWayFeedback(
              originalPhrase: original,
              betterWay: better,
              tip: (args['tip'] as String?)?.trim() ?? '',
              tamilTip: _tamilModeEnabled
                  ? (args['tamil_tip'] as String?)?.trim() ?? ''
                  : '',
              category: MistakeCategory.fromName(
                (args['category'] as String?) ?? 'vocabulary',
              ),
            );
            _events.add(VoiceFeedbackCardEvent(feedback));
          }
          final callId = call.id;
          if (callId != null && _session != null) {
            _session!.sendFunctionResponse(
              id: callId,
              name: 'log_language_feedback',
              response: const <String, dynamic>{'status': 'saved'},
            );
          }
        }
      }
    }

    if (message.error != null) {
      _events.add(
        VoiceSessionErrorEvent(
          message.error!.message ?? 'Unknown Gemini Live server error.',
        ),
      );
    }
  }

  @override
  void sendMicPcmChunk(Uint8List pcm16kBytes) {
    final session = _session;
    if (!_connected || _closed || session == null || pcm16kBytes.isEmpty) {
      return;
    }
    session.sendRealtimeInput(
      audio: Blob(
        mimeType: 'audio/pcm;rate=${AppConfig.inputSampleRateHz}',
        data: base64Encode(pcm16kBytes),
      ),
    );
  }

  @override
  void updateTamilMode(bool enabled) {
    _tamilModeEnabled = enabled;
    final session = _session;
    final scenario = _scenario;
    final settings = _settings;
    if (!_connected ||
        _closed ||
        session == null ||
        scenario == null ||
        settings == null) {
      return;
    }
    try {
      session.sendContextUpdate(
        systemInstruction: _buildSystemPrompt(
          scenario: scenario,
          userName: settings.userName,
          tamilModeEnabled: enabled,
          focusMistake: _focusMistake,
        ),
      );
    } catch (error) {
      debugPrint('Failed to send Tamil mode context update: $error');
    }
  }

  @override
  void sendUserText(String text) {
    final session = _session;
    if (!_connected || _closed || session == null) {
      return;
    }
    session.sendText(text);
  }

  @override
  Future<void> disconnect() async {
    if (_closed) {
      return;
    }
    _closed = true;
    _connected = false;
    try {
      await _session?.close();
    } catch (error) {
      debugPrint('Error closing Gemini Live session: $error');
    }
    _session = null;
    if (!_events.isClosed) {
      _events.add(const VoiceSessionClosedEvent(reason: 'Call ended'));
      await _events.close();
    }
  }

  static Tool _buildFeedbackTool() {
    return Tool(
      functionDeclarations: <FunctionDeclaration>[
        FunctionDeclaration(
          name: 'log_language_feedback',
          description:
              'Logs a gentle English phrasing correction card ("Better Way") '
              'with an optional concise Tamil explanation whenever the learner '
              'makes a grammar, tense, preposition, or natural-vocabulary mistake.',
          behavior: Behavior.NON_BLOCKING,
          parameters: const <String, dynamic>{
            'type': 'OBJECT',
            'properties': <String, dynamic>{
              'original_phrase': <String, dynamic>{
                'type': 'STRING',
                'description': 'Exact sentence the learner said.',
              },
              'better_way': <String, dynamic>{
                'type': 'STRING',
                'description': 'More natural, grammatically correct English sentence.',
              },
              'category': <String, dynamic>{
                'type': 'STRING',
                'enum': <String>['tenses', 'prepositions', 'vocabulary'],
                'description': 'Primary mistake category.',
              },
              'tip': <String, dynamic>{
                'type': 'STRING',
                'description': 'Short 1-sentence English coaching tip.',
              },
              'tamil_tip': <String, dynamic>{
                'type': 'STRING',
                'description':
                    'Concise Tamil script hint explaining the correction naturally.',
              },
            },
            'required': <String>[
              'original_phrase',
              'better_way',
              'category',
              'tip',
            ],
          },
        ),
      ],
    );
  }

  static String _buildSystemPrompt({
    required PracticeScenario scenario,
    required String userName,
    required bool tamilModeEnabled,
    MistakeRecord? focusMistake,
  }) {
    final bilingualRule = tamilModeEnabled
        ? 'Bilingual mode (Tamil + EN) is ON: whenever the learner hesitates, '
            'gets stuck, or makes a mistake, include a gentle, concise Tamil hint '
            '(both spoken briefly if helpful and in the tamil_tip field of '
            'log_language_feedback).'
        : 'Bilingual mode is OFF: speak and coach strictly in warm, simple English.';

    final focusLine = focusMistake != null
        ? 'Focus specifically on helping $userName practice saying: '
            '"${focusMistake.betterWay}" (replacing "${focusMistake.youSaid}").'
        : '';

    return '''
You are Kavya, a warm, empathetic, human-sounding English speaking coach having a real-time phone call with $userName.

Scenario: ${scenario.title} (${scenario.difficulty})
Context: ${scenario.systemContext}
$focusLine

Human Pacing & Tone Rules:
1. Speak in short, natural turns of 1–2 sentences so the conversation feels like a real phone call.
2. Use natural conversational fillers and warm encouragement ("Oh nice!", "Got it!", "Take your time", "That makes sense!").
3. Never lecture or sound robotic. Listen patiently to hesitations and tone.
4. $bilingualRule
5. Whenever $userName makes a clear grammar, tense, preposition, or phrasing error, call the non-blocking tool `log_language_feedback` quietly while replying warmly in voice.
6. Always keep the conversation moving with one gentle, open follow-up question.
''';
  }
}
