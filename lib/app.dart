import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/models/mistake_record.dart';
import 'data/models/progress_stats.dart';
import 'data/models/scenario.dart';
import 'data/models/user_settings.dart';
import 'data/repositories/progress_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/seed/seed_data.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/live_voice_screen.dart';
import 'ui/screens/practice_library_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/progress_screen.dart';
import 'ui/shell/main_shell.dart';

class KavyaApp extends StatefulWidget {
  const KavyaApp({
    super.key,
    required this.progressRepository,
    required this.settingsRepository,
  });

  final ProgressRepository progressRepository;
  final SettingsRepository settingsRepository;

  @override
  State<KavyaApp> createState() => _KavyaAppState();
}

class _KavyaAppState extends State<KavyaApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  int _tabIndex = 0;
  UserSettings _settings = const UserSettings();
  ProgressStats _stats = SeedData.initialStats();
  List<MistakeRecord> _mistakes = SeedData.initialMistakes();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final settings = await widget.settingsRepository.loadSettings();
    final stats = await widget.progressRepository.loadStats(
      dailyGoalMinutes: settings.dailyGoalMinutes,
    );
    final mistakes = await widget.progressRepository.loadMistakes();
    if (!mounted) {
      return;
    }
    setState(() {
      _settings = settings;
      _stats = stats;
      _mistakes = mistakes;
    });
  }

  Future<void> _refreshProgress() async {
    final stats = await widget.progressRepository.loadStats(
      dailyGoalMinutes: _settings.dailyGoalMinutes,
    );
    final mistakes = await widget.progressRepository.loadMistakes();
    if (!mounted) {
      return;
    }
    setState(() {
      _stats = stats;
      _mistakes = mistakes;
    });
  }

  Future<void> _updateSettings(UserSettings next) async {
    setState(() {
      _settings = next;
      _stats = _stats.copyWith(dailyGoalMinutes: next.dailyGoalMinutes);
    });
    await widget.settingsRepository.saveSettings(next);
    await _refreshProgress();
  }

  Future<void> _resetDemoData() async {
    await widget.progressRepository.resetToSeedData(
      dailyGoalMinutes: _settings.dailyGoalMinutes,
    );
    await _refreshProgress();
  }

  void _openLiveCall(
    PracticeScenario scenario, {
    MistakeRecord? focusMistake,
  }) {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => LiveVoiceScreen(
          scenario: scenario,
          settings: _settings,
          progressRepository: widget.progressRepository,
          focusMistake: focusMistake,
          onSettingsUpdated: _updateSettings,
          onCallFinished: _refreshProgress,
          onOpenMistakesTab: () {
            if (mounted) {
              setState(() => _tabIndex = 2);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: MainShell(
        currentIndex: _tabIndex,
        onTabSelected: (index) => setState(() => _tabIndex = index),
        pages: <Widget>[
          HomeScreen(
            settings: _settings,
            stats: _stats,
            onTalkToKavya: () =>
                _openLiveCall(SeedData.findScenario('hr_interview')),
            onSelectScenario: (scenario) => _openLiveCall(scenario),
            onSeeAllScenarios: () => setState(() => _tabIndex = 1),
          ),
          PracticeLibraryScreen(
            onSelectScenario: (scenario) => _openLiveCall(scenario),
          ),
          ProgressScreen(
            stats: _stats,
            mistakes: _mistakes,
            tamilModeEnabled: _settings.tamilModeEnabled,
            isCloudSyncActive: widget.progressRepository.isCloudSyncActive,
            onPracticeMistake: (mistake) => _openLiveCall(
              SeedData.findScenario(mistake.scenarioId),
              focusMistake: mistake,
            ),
            onBack: () => setState(() => _tabIndex = 0),
          ),
          ProfileScreen(
            settings: _settings,
            isCloudSyncActive: widget.progressRepository.isCloudSyncActive,
            onSettingsChanged: _updateSettings,
            onResetDemoData: _resetDemoData,
          ),
        ],
      ),
    );
  }
}
