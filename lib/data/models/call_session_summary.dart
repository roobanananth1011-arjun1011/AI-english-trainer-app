import 'package:equatable/equatable.dart';

import 'mistake_record.dart';

/// Persisted summary generated when a voice call ends (`CallEnded`).
class CallSessionSummary extends Equatable {
  const CallSessionSummary({
    required this.sessionId,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.duration,
    required this.userTurns,
    required this.interruptionsCount,
    required this.newMistakes,
    required this.usedLiveGemini,
    required this.endedAt,
  });

  final String sessionId;
  final String scenarioId;
  final String scenarioTitle;
  final Duration duration;
  final int userTurns;
  final int interruptionsCount;
  final List<MistakeRecord> newMistakes;
  final bool usedLiveGemini;
  final DateTime endedAt;

  /// Rounds up partial sessions of at least 15s to 1 speaking minute so short
  /// live practices reflect immediately in the daily progress bar.
  int get creditedMinutes {
    if (duration.inSeconds < 15) {
      return 0;
    }
    return (duration.inSeconds / 60.0).ceil();
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'sessionId': sessionId,
      'scenarioId': scenarioId,
      'scenarioTitle': scenarioTitle,
      'durationSeconds': duration.inSeconds,
      'userTurns': userTurns,
      'interruptionsCount': interruptionsCount,
      'newMistakesCount': newMistakes.length,
      'usedLiveGemini': usedLiveGemini,
      'endedAt': endedAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => <Object?>[
    sessionId,
    scenarioId,
    scenarioTitle,
    duration,
    userTurns,
    interruptionsCount,
    newMistakes,
    usedLiveGemini,
    endedAt,
  ];
}
