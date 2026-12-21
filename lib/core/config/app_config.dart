/// Application-wide configuration for Kavya AI Partner.
///
/// The Gemini API key can be provided at build time via:
/// `--dart-define=GEMINI_API_KEY=your_key`
/// or entered at runtime inside the Profile > Settings screen.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Kavya AI Partner';
  static const String defaultUserName = 'Rahul';
  static const int defaultDailyGoalMinutes = 15;

  /// Default Gemini Live model specified in the product specification.
  static const String defaultLiveModel = 'gemini-3.8-live';

  /// Optional selectable Live models in settings.
  static const List<String> availableLiveModels = <String>[
    'gemini-3.8-live',
    'gemini-live-1',
    'gemini-live-duplex-1',
  ];

  /// Optional prebuilt voices supported by Gemini Live audio output.
  static const List<String> availableVoices = <String>[
    'Kore',
    'Aoede',
    'Leda',
    'Zephyr',
    'Puck',
  ];
  static const String defaultVoiceName = 'Kore';

  /// Real-time audio format rules from specification:
  /// - Microphone capture: Linear PCM 16-bit, 16,000 Hz mono.
  /// - Speaker playback: Linear PCM 16-bit, 24,000 Hz mono.
  static const int inputSampleRateHz = 16000;
  static const int inputChannels = 1;
  static const int outputSampleRateHz = 24000;
  static const int outputChannels = 1;

  /// Compile-time Gemini API key (optional).
  static const String compileTimeGeminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Asset paths.
  static const String kavyaAvatarAsset = 'assets/images/kavya_avatar.jpg';
  static const String rahulAvatarAsset = 'assets/images/rahul_avatar.jpg';

  /// Firestore collection names.
  static const String firestoreUsersCollection = 'users';
  static const String firestoreSessionsSubcollection = 'sessions';
  static const String firestoreMistakesSubcollection = 'mistakes';
}
