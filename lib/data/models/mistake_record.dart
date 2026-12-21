import 'package:equatable/equatable.dart';

enum MistakeCategory {
  tenses('Tenses'),
  prepositions('Prepositions'),
  vocabulary('Vocabulary');

  const MistakeCategory(this.label);

  final String label;

  static MistakeCategory fromName(String value) {
    final normalized = value.trim().toLowerCase();
    for (final category in MistakeCategory.values) {
      if (category.name.toLowerCase() == normalized ||
          category.label.toLowerCase() == normalized) {
        return category;
      }
    }
    return MistakeCategory.vocabulary;
  }
}

/// A permanent mistake record persisted to Cloud Firestore (and local storage).
class MistakeRecord extends Equatable {
  const MistakeRecord({
    required this.id,
    required this.category,
    required this.youSaid,
    required this.betterWay,
    required this.tip,
    this.tamilTip = '',
    this.scenarioId = 'general',
    this.scenarioTitle = 'General Practice',
    this.isFixed = false,
    required this.createdAt,
  });

  final String id;
  final MistakeCategory category;
  final String youSaid;
  final String betterWay;
  final String tip;
  final String tamilTip;
  final String scenarioId;
  final String scenarioTitle;
  final bool isFixed;
  final DateTime createdAt;

  MistakeRecord copyWith({
    String? id,
    MistakeCategory? category,
    String? youSaid,
    String? betterWay,
    String? tip,
    String? tamilTip,
    String? scenarioId,
    String? scenarioTitle,
    bool? isFixed,
    DateTime? createdAt,
  }) {
    return MistakeRecord(
      id: id ?? this.id,
      category: category ?? this.category,
      youSaid: youSaid ?? this.youSaid,
      betterWay: betterWay ?? this.betterWay,
      tip: tip ?? this.tip,
      tamilTip: tamilTip ?? this.tamilTip,
      scenarioId: scenarioId ?? this.scenarioId,
      scenarioTitle: scenarioTitle ?? this.scenarioTitle,
      isFixed: isFixed ?? this.isFixed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'category': category.name,
      'youSaid': youSaid,
      'betterWay': betterWay,
      'tip': tip,
      'tamilTip': tamilTip,
      'scenarioId': scenarioId,
      'scenarioTitle': scenarioTitle,
      'isFixed': isFixed,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MistakeRecord.fromJson(Map<String, dynamic> json) {
    return MistakeRecord(
      id: (json['id'] as String?) ?? '',
      category: MistakeCategory.fromName((json['category'] as String?) ?? ''),
      youSaid: (json['youSaid'] as String?) ?? '',
      betterWay: (json['betterWay'] as String?) ?? '',
      tip: (json['tip'] as String?) ?? '',
      tamilTip: (json['tamilTip'] as String?) ?? '',
      scenarioId: (json['scenarioId'] as String?) ?? 'general',
      scenarioTitle: (json['scenarioTitle'] as String?) ?? 'General Practice',
      isFixed: (json['isFixed'] as bool?) ?? false,
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    category,
    youSaid,
    betterWay,
    tip,
    tamilTip,
    scenarioId,
    scenarioTitle,
    isFixed,
    createdAt,
  ];
}
