import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// A speaking practice scenario shown on the Home grid and Practice Library.
class PracticeScenario extends Equatable {
  const PracticeScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.topicCount,
    required this.difficulty,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.openingPrompt,
    required this.systemContext,
    required this.sampleHint,
    required this.sampleTamilHint,
    required this.suggestedReplies,
    this.isFeaturedOnHome = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final int topicCount;
  final String difficulty;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String openingPrompt;
  final String systemContext;
  final String sampleHint;
  final String sampleTamilHint;
  final List<String> suggestedReplies;
  final bool isFeaturedOnHome;

  String get metaLabel => '$topicCount topics • $difficulty';

  @override
  List<Object?> get props => <Object?>[
    id,
    title,
    subtitle,
    topicCount,
    difficulty,
    isFeaturedOnHome,
  ];
}
