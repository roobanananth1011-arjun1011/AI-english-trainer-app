import 'package:equatable/equatable.dart';

/// Aggregated learner progress displayed on Home and Screen 03 ("My Progress").
class ProgressStats extends Equatable {
  const ProgressStats({
    required this.totalSpeakingMinutes,
    required this.todaySpeakingMinutes,
    required this.dailyGoalMinutes,
    required this.streakDays,
    required this.bestStreakDays,
    required this.mistakesFixed,
    required this.accuracyPercent,
    required this.weeklyMinutes,
    this.lastPracticeDate,
  });

  final int totalSpeakingMinutes;
  final int todaySpeakingMinutes;
  final int dailyGoalMinutes;
  final int streakDays;
  final int bestStreakDays;
  final int mistakesFixed;
  final int accuracyPercent;

  /// Ordered Monday (index 0) through Sunday (index 6).
  final List<int> weeklyMinutes;
  final DateTime? lastPracticeDate;

  int get minutesLeftToday =>
      (dailyGoalMinutes - todaySpeakingMinutes).clamp(0, dailyGoalMinutes);

  double get dailyGoalProgress {
    if (dailyGoalMinutes <= 0) {
      return 0;
    }
    return (todaySpeakingMinutes / dailyGoalMinutes).clamp(0.0, 1.0);
  }

  ProgressStats copyWith({
    int? totalSpeakingMinutes,
    int? todaySpeakingMinutes,
    int? dailyGoalMinutes,
    int? streakDays,
    int? bestStreakDays,
    int? mistakesFixed,
    int? accuracyPercent,
    List<int>? weeklyMinutes,
    DateTime? lastPracticeDate,
  }) {
    return ProgressStats(
      totalSpeakingMinutes: totalSpeakingMinutes ?? this.totalSpeakingMinutes,
      todaySpeakingMinutes: todaySpeakingMinutes ?? this.todaySpeakingMinutes,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      streakDays: streakDays ?? this.streakDays,
      bestStreakDays: bestStreakDays ?? this.bestStreakDays,
      mistakesFixed: mistakesFixed ?? this.mistakesFixed,
      accuracyPercent: accuracyPercent ?? this.accuracyPercent,
      weeklyMinutes: weeklyMinutes ?? this.weeklyMinutes,
      lastPracticeDate: lastPracticeDate ?? this.lastPracticeDate,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'totalSpeakingMinutes': totalSpeakingMinutes,
      'todaySpeakingMinutes': todaySpeakingMinutes,
      'dailyGoalMinutes': dailyGoalMinutes,
      'streakDays': streakDays,
      'bestStreakDays': bestStreakDays,
      'mistakesFixed': mistakesFixed,
      'accuracyPercent': accuracyPercent,
      'weeklyMinutes': weeklyMinutes,
      'lastPracticeDate': lastPracticeDate?.toIso8601String(),
    };
  }

  factory ProgressStats.fromJson(Map<String, dynamic> json) {
    final rawWeekly = json['weeklyMinutes'];
    final parsedWeekly = rawWeekly is List
        ? rawWeekly.map((item) => (item as num).toInt()).toList()
        : <int>[15, 22, 18, 25, 12, 28, 0];
    while (parsedWeekly.length < 7) {
      parsedWeekly.add(0);
    }

    return ProgressStats(
      totalSpeakingMinutes: (json['totalSpeakingMinutes'] as num?)?.toInt() ?? 0,
      todaySpeakingMinutes: (json['todaySpeakingMinutes'] as num?)?.toInt() ?? 0,
      dailyGoalMinutes: (json['dailyGoalMinutes'] as num?)?.toInt() ?? 15,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      bestStreakDays: (json['bestStreakDays'] as num?)?.toInt() ?? 0,
      mistakesFixed: (json['mistakesFixed'] as num?)?.toInt() ?? 0,
      accuracyPercent: (json['accuracyPercent'] as num?)?.toInt() ?? 0,
      weeklyMinutes: parsedWeekly.take(7).toList(),
      lastPracticeDate: DateTime.tryParse(
        (json['lastPracticeDate'] as String?) ?? '',
      ),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    totalSpeakingMinutes,
    todaySpeakingMinutes,
    dailyGoalMinutes,
    streakDays,
    bestStreakDays,
    mistakesFixed,
    accuracyPercent,
    weeklyMinutes,
    lastPracticeDate,
  ];
}
