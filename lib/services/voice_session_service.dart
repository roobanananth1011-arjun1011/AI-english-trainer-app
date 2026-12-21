import 'dart:async';
import 'dart:typed_data';

import '../data/models/conversation_turn.dart';
import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';
import '../data/models/user_settings.dart';

/// Events emitted by a real-time speech-to-speech session (`gemini_live` or
/// on-device `speech_to_text` + `flutter_tts`).
sealed class VoiceSessionEvent {
  const VoiceSessionEvent();
}

final class VoiceSessionConnected extends VoiceSessionEvent {
  const VoiceSessionConnected({required this.isLiveGemini});
  final bool isLiveGemini;
}

final class VoiceUserTranscriptEvent extends VoiceSessionEvent {
  const VoiceUserTranscriptEvent(this.text, {this.isFinal = true});
  final String text;
  final bool isFinal;
}

final class VoiceKavyaTextEvent extends VoiceSessionEvent {
  const VoiceKavyaTextEvent(this.textFragment);
  final String textFragment;
}

final class VoiceKavyaAudioChunkEvent extends VoiceSessionEvent {
  const VoiceKavyaAudioChunkEvent(this.pcm24kBytes);
  final Uint8List pcm24kBytes;
}

final class VoiceFeedbackCardEvent extends VoiceSessionEvent {
  const VoiceFeedbackCardEvent(this.feedback);
  final BetterWayFeedback feedback;
}

final class VoiceAudioLevelEvent extends VoiceSessionEvent {
  const VoiceAudioLevelEvent(this.level);
  final double level;
}

final class VoiceKavyaSpeakingStateEvent extends VoiceSessionEvent {
  const VoiceKavyaSpeakingStateEvent({required this.isSpeaking});
  final bool isSpeaking;
}

final class VoiceServerInterruptedEvent extends VoiceSessionEvent {
  const VoiceServerInterruptedEvent();
}

final class VoiceTurnCompleteEvent extends VoiceSessionEvent {
  const VoiceTurnCompleteEvent();
}

final class VoiceSessionErrorEvent extends VoiceSessionEvent {
  const VoiceSessionErrorEvent(this.message);
  final String message;
}

final class VoiceSessionClosedEvent extends VoiceSessionEvent {
  const VoiceSessionClosedEvent({this.reason});
  final String? reason;
}

/// Shared contract implemented by `GeminiLiveVoiceService` and
/// `MockVoiceSessionService` (which powers real on-device STT + TTS calls).
abstract class VoiceSessionService {
  Stream<VoiceSessionEvent> get events;
  bool get isLiveGemini;

  /// When `true`, this service owns microphone capture & speaker output
  /// directly (e.g. `speech_to_text` + `flutter_tts`), so `VoiceCallBloc`
  /// avoids opening a competing `record` stream at the same time.
  bool get managesOwnMicAndSpeaker => false;

  Future<void> connect({
    required PracticeScenario scenario,
    required UserSettings settings,
    required bool tamilModeEnabled,
    MistakeRecord? focusMistake,
  });

  /// Streams a 16 kHz mono Linear PCM 16-bit microphone chunk.
  void sendMicPcmChunk(Uint8List pcm16kBytes);

  /// Updates the bilingual `Tamil + EN` coaching instruction dynamically.
  void updateTamilMode(bool enabled);

  /// Sends a text prompt or hint request over the active session.
  void sendUserText(String text);

  /// Starts or resumes microphone listening (for on-device STT sessions).
  void startListening() {}

  /// Pauses microphone listening (for mute toggle on on-device STT sessions).
  void stopListening() {}

  /// Immediately stops active model speech output (barge-in interruption).
  void interruptPlayback() {}

  /// Closes the session and releases resources.
  Future<void> disconnect();
}
