import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'mistake_record.dart';

/// Structured inline correction card shown directly below a user utterance.
class BetterWayFeedback extends Equatable {
  const BetterWayFeedback({
    required this.originalPhrase,
    required this.betterWay,
    required this.tip,
    required this.tamilTip,
    required this.category,
    this.isMistake = true,
  });

  final String originalPhrase;
  final String betterWay;
  final String tip;
  final String tamilTip;
  final MistakeCategory category;
  final bool isMistake;

  @override
  List<Object?> get props => <Object?>[
    originalPhrase,
    betterWay,
    tip,
    tamilTip,
    category,
    isMistake,
  ];
}

enum ConversationEntryKind {
  user,
  betterWay,
  kavya,
}

/// A single item inside Screen 02's live conversation stream.
class ConversationEntry extends Equatable {
  const ConversationEntry({
    required this.id,
    required this.kind,
    required this.text,
    required this.timestamp,
    this.feedback,
    this.audioDuration = Duration.zero,
    this.audioBytes,
    this.isStreaming = false,
  });

  final String id;
  final ConversationEntryKind kind;
  final String text;
  final DateTime timestamp;
  final BetterWayFeedback? feedback;
  final Duration audioDuration;
  final Uint8List? audioBytes;
  final bool isStreaming;

  ConversationEntry copyWith({
    String? id,
    ConversationEntryKind? kind,
    String? text,
    DateTime? timestamp,
    BetterWayFeedback? feedback,
    Duration? audioDuration,
    Uint8List? audioBytes,
    bool? isStreaming,
  }) {
    return ConversationEntry(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      feedback: feedback ?? this.feedback,
      audioDuration: audioDuration ?? this.audioDuration,
      audioBytes: audioBytes ?? this.audioBytes,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    kind,
    text,
    timestamp,
    feedback,
    audioDuration,
    audioBytes?.length ?? 0,
    isStreaming,
  ];
}
