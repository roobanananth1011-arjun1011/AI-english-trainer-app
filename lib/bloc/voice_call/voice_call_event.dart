import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../data/models/conversation_turn.dart';
import '../../data/models/mistake_record.dart';
import '../../data/models/scenario.dart';
import '../../data/models/user_settings.dart';

sealed class VoiceCallEvent extends Equatable {
  const VoiceCallEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class StartCallRequested extends VoiceCallEvent {
  const StartCallRequested({
    required this.scenario,
    required this.settings,
    this.focusMistake,
  });

  final PracticeScenario scenario;
  final UserSettings settings;
  final MistakeRecord? focusMistake;

  @override
  List<Object?> get props => <Object?>[scenario, settings, focusMistake];
}

final class ToggleTamilModeRequested extends VoiceCallEvent {
  const ToggleTamilModeRequested();
}

final class ToggleMuteRequested extends VoiceCallEvent {
  const ToggleMuteRequested();
}

final class ManualInterruptRequested extends VoiceCallEvent {
  const ManualInterruptRequested();
}

final class HintRequested extends VoiceCallEvent {
  const HintRequested();
}

final class SendPracticePhraseRequested extends VoiceCallEvent {
  const SendPracticePhraseRequested(this.phrase);
  final String phrase;

  @override
  List<Object?> get props => <Object?>[phrase];
}

final class ReplayEntryAudioRequested extends VoiceCallEvent {
  const ReplayEntryAudioRequested(this.entryId);
  final String entryId;

  @override
  List<Object?> get props => <Object?>[entryId];
}

final class EndCallRequested extends VoiceCallEvent {
  const EndCallRequested();
}

// Internal events fed by mic/session streams.
final class MicChunkCaptured extends VoiceCallEvent {
  const MicChunkCaptured(this.pcm16kBytes);
  final Uint8List pcm16kBytes;

  @override
  List<Object?> get props => <Object?>[pcm16kBytes.length];
}

final class SessionConnectedInternal extends VoiceCallEvent {
  const SessionConnectedInternal({required this.isLiveGemini});
  final bool isLiveGemini;

  @override
  List<Object?> get props => <Object?>[isLiveGemini];
}

final class UserTranscriptReceivedInternal extends VoiceCallEvent {
  const UserTranscriptReceivedInternal(this.text, {required this.isFinal});
  final String text;
  final bool isFinal;

  @override
  List<Object?> get props => <Object?>[text, isFinal];
}

final class KavyaTextReceivedInternal extends VoiceCallEvent {
  const KavyaTextReceivedInternal(this.textFragment);
  final String textFragment;

  @override
  List<Object?> get props => <Object?>[textFragment];
}

final class ServerAudioChunkReceivedInternal extends VoiceCallEvent {
  const ServerAudioChunkReceivedInternal(this.pcm24kBytes);
  final Uint8List pcm24kBytes;

  @override
  List<Object?> get props => <Object?>[pcm24kBytes.length];
}

final class FeedbackCardReceivedInternal extends VoiceCallEvent {
  const FeedbackCardReceivedInternal(this.feedback);
  final BetterWayFeedback feedback;

  @override
  List<Object?> get props => <Object?>[feedback];
}

final class ServerInterruptedInternal extends VoiceCallEvent {
  const ServerInterruptedInternal();
}

final class ServerTurnCompleteInternal extends VoiceCallEvent {
  const ServerTurnCompleteInternal();
}

final class SessionErrorInternal extends VoiceCallEvent {
  const SessionErrorInternal(this.message);
  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class CallTimerTickInternal extends VoiceCallEvent {
  const CallTimerTickInternal(this.elapsed);
  final Duration elapsed;

  @override
  List<Object?> get props => <Object?>[elapsed];
}

final class AudioLevelUpdatedInternal extends VoiceCallEvent {
  const AudioLevelUpdatedInternal(this.level);
  final double level;

  @override
  List<Object?> get props => <Object?>[level];
}

final class KavyaSpeakingStateInternal extends VoiceCallEvent {
  const KavyaSpeakingStateInternal({required this.isSpeaking});
  final bool isSpeaking;

  @override
  List<Object?> get props => <Object?>[isSpeaking];
}

final class ReconnectWithNewSettingsRequested extends VoiceCallEvent {
  const ReconnectWithNewSettingsRequested(this.settings);
  final UserSettings settings;

  @override
  List<Object?> get props => <Object?>[settings];
}
