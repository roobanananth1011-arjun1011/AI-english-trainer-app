import 'package:equatable/equatable.dart';

import '../../data/models/call_session_summary.dart';
import '../../data/models/conversation_turn.dart';
import '../../data/models/mistake_record.dart';
import '../../data/models/scenario.dart';

enum StreamingPhase {
  listening,
  speaking,
}

/// Exact `VoiceCallBloc` state machine from page 2 of the PDF specification:
/// `CallConnecting` -> `Streaming(listening/speaking)` -> `Interrupted` -> `CallEnded`.
sealed class VoiceCallState extends Equatable {
  const VoiceCallState({
    required this.scenario,
    required this.tamilModeEnabled,
    required this.isLiveGemini,
    required this.isMuted,
    required this.audioLevel,
    required this.elapsed,
    required this.entries,
    required this.activeHint,
    required this.recordedMistakes,
    required this.replayingEntryId,
    this.errorMessage,
    this.showHintBanner = false,
    this.interruptionsCount = 0,
  });

  final PracticeScenario scenario;
  final bool tamilModeEnabled;
  final bool isLiveGemini;
  final bool isMuted;
  final double audioLevel;
  final Duration elapsed;
  final List<ConversationEntry> entries;
  final String activeHint;
  final List<MistakeRecord> recordedMistakes;
  final String? replayingEntryId;
  final String? errorMessage;
  final bool showHintBanner;
  final int interruptionsCount;

  @override
  List<Object?> get props => <Object?>[
    scenario,
    tamilModeEnabled,
    isLiveGemini,
    isMuted,
    audioLevel,
    elapsed,
    entries,
    activeHint,
    recordedMistakes,
    replayingEntryId,
    errorMessage,
    showHintBanner,
    interruptionsCount,
  ];
}

/// Step 1: Opening bidirectional WebSocket to `gemini-3.8-live`.
final class CallConnecting extends VoiceCallState {
  const CallConnecting({
    required super.scenario,
    required super.tamilModeEnabled,
    required super.isLiveGemini,
    super.isMuted = false,
    super.audioLevel = 0.08,
    super.elapsed = Duration.zero,
    required super.entries,
    required super.activeHint,
    super.recordedMistakes = const <MistakeRecord>[],
    super.replayingEntryId,
    super.errorMessage,
    super.showHintBanner,
    super.interruptionsCount,
  });
}

/// Steps 2 & 3: Active bidirectional voice streaming (Listening / Speaking).
final class Streaming extends VoiceCallState {
  const Streaming({
    required this.phase,
    required super.scenario,
    required super.tamilModeEnabled,
    required super.isLiveGemini,
    required super.isMuted,
    required super.audioLevel,
    required super.elapsed,
    required super.entries,
    required super.activeHint,
    required super.recordedMistakes,
    super.replayingEntryId,
    super.errorMessage,
    super.showHintBanner,
    super.interruptionsCount,
  });

  final StreamingPhase phase;

  bool get isListening => phase == StreamingPhase.listening;
  bool get isSpeaking => phase == StreamingPhase.speaking;

  @override
  List<Object?> get props => <Object?>[...super.props, phase];
}

/// Step 4: Server flagged `serverContent.interrupted == true` (barge-in).
final class Interrupted extends VoiceCallState {
  const Interrupted({
    required super.scenario,
    required super.tamilModeEnabled,
    required super.isLiveGemini,
    required super.isMuted,
    required super.audioLevel,
    required super.elapsed,
    required super.entries,
    required super.activeHint,
    required super.recordedMistakes,
    super.replayingEntryId,
    super.errorMessage,
    super.showHintBanner,
    super.interruptionsCount,
  });
}

/// Step 5: Session closed and persisted to Cloud Firestore / local storage.
final class CallEnded extends VoiceCallState {
  const CallEnded({
    required this.summary,
    required super.scenario,
    required super.tamilModeEnabled,
    required super.isLiveGemini,
    required super.isMuted,
    required super.audioLevel,
    required super.elapsed,
    required super.entries,
    required super.activeHint,
    required super.recordedMistakes,
    super.replayingEntryId,
    super.errorMessage,
    super.showHintBanner,
    super.interruptionsCount,
  });

  final CallSessionSummary summary;

  @override
  List<Object?> get props => <Object?>[...super.props, summary];
}
