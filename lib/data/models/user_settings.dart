import 'package:equatable/equatable.dart';

import '../../core/config/app_config.dart';

/// Persisted user preferences and live voice engine configuration.
class UserSettings extends Equatable {
  const UserSettings({
    this.userName = AppConfig.defaultUserName,
    this.tamilModeEnabled = true,
    this.dailyGoalMinutes = AppConfig.defaultDailyGoalMinutes,
    this.geminiApiKey = '',
    this.liveModel = AppConfig.defaultLiveModel,
    this.voiceName = AppConfig.defaultVoiceName,
    this.echoCancellation = true,
    this.noiseSuppression = true,
  });

  final String userName;
  final bool tamilModeEnabled;
  final int dailyGoalMinutes;
  final String geminiApiKey;
  final String liveModel;
  final String voiceName;
  final bool echoCancellation;
  final bool noiseSuppression;

  /// Resolves runtime key first, falling back to `--dart-define=GEMINI_API_KEY`.
  String get effectiveGeminiApiKey {
    final trimmed = geminiApiKey.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    return AppConfig.compileTimeGeminiApiKey.trim();
  }

  bool get hasLiveApiKey => effectiveGeminiApiKey.isNotEmpty;

  UserSettings copyWith({
    String? userName,
    bool? tamilModeEnabled,
    int? dailyGoalMinutes,
    String? geminiApiKey,
    String? liveModel,
    String? voiceName,
    bool? echoCancellation,
    bool? noiseSuppression,
  }) {
    return UserSettings(
      userName: userName ?? this.userName,
      tamilModeEnabled: tamilModeEnabled ?? this.tamilModeEnabled,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      liveModel: liveModel ?? this.liveModel,
      voiceName: voiceName ?? this.voiceName,
      echoCancellation: echoCancellation ?? this.echoCancellation,
      noiseSuppression: noiseSuppression ?? this.noiseSuppression,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userName': userName,
      'tamilModeEnabled': tamilModeEnabled,
      'dailyGoalMinutes': dailyGoalMinutes,
      'geminiApiKey': geminiApiKey,
      'liveModel': liveModel,
      'voiceName': voiceName,
      'echoCancellation': echoCancellation,
      'noiseSuppression': noiseSuppression,
    };
  }

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      userName: (json['userName'] as String?) ?? AppConfig.defaultUserName,
      tamilModeEnabled: (json['tamilModeEnabled'] as bool?) ?? true,
      dailyGoalMinutes:
          (json['dailyGoalMinutes'] as num?)?.toInt() ??
          AppConfig.defaultDailyGoalMinutes,
      geminiApiKey: (json['geminiApiKey'] as String?) ?? '',
      liveModel: (json['liveModel'] as String?) ?? AppConfig.defaultLiveModel,
      voiceName: (json['voiceName'] as String?) ?? AppConfig.defaultVoiceName,
      echoCancellation: (json['echoCancellation'] as bool?) ?? true,
      noiseSuppression: (json['noiseSuppression'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    userName,
    tamilModeEnabled,
    dailyGoalMinutes,
    geminiApiKey,
    liveModel,
    voiceName,
    echoCancellation,
    noiseSuppression,
  ];
}
