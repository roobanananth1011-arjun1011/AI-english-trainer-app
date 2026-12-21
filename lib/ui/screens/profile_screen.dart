import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_settings.dart';
import '../widgets/avatar_image.dart';

/// Profile & Live Voice Settings screen: configure Gemini API key, Live model
/// (`gemini-3.8-live`), voice persona, Tamil+EN default, daily goal, DSP audio
/// options, and Firebase Cloud Firestore sync status.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.settings,
    required this.isCloudSyncActive,
    required this.onSettingsChanged,
    required this.onResetDemoData,
  });

  final UserSettings settings;
  final bool isCloudSyncActive;
  final ValueChanged<UserSettings> onSettingsChanged;
  final VoidCallback onResetDemoData;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _apiKeyController;
  bool _obscureApiKey = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.settings.userName);
    _apiKeyController = TextEditingController(text: widget.settings.geminiApiKey);
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.userName != widget.settings.userName &&
        _nameController.text != widget.settings.userName) {
      _nameController.text = widget.settings.userName;
    }
    if (oldWidget.settings.geminiApiKey != widget.settings.geminiApiKey &&
        _apiKeyController.text != widget.settings.geminiApiKey) {
      _apiKeyController.text = widget.settings.geminiApiKey;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _saveTextFields() {
    final name = _nameController.text.trim().isEmpty
        ? AppConfig.defaultUserName
        : _nameController.text.trim();
    widget.onSettingsChanged(
      widget.settings.copyWith(
        userName: name,
        geminiApiKey: _apiKeyController.text.trim(),
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Profile & Gemini Live settings saved'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Profile & Voice Setup',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: <Widget>[
                  const AvatarImage(
                    assetPath: AppConfig.rahulAvatarAsset,
                    size: 56,
                    fallbackLabel: 'R',
                    borderColor: AppColors.primarySoft,
                    borderWidth: 2,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Your Name',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _saveTextFields(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Gemini Live Voice Engine',
              subtitle:
                  'Streams 16 kHz PCM mic input & plays 24 kHz PCM voice responses.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: settings.hasLiveApiKey
                          ? AppColors.emeraldSoft
                          : AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          settings.hasLiveApiKey
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          size: 16,
                          color: settings.hasLiveApiKey
                              ? AppColors.emerald
                              : AppColors.amberDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            settings.hasLiveApiKey
                                ? 'Live WebSocket ready (${settings.liveModel})'
                                : 'Interactive Preview mode active — add API key for live Gemini voice calls',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: settings.hasLiveApiKey
                                  ? AppColors.emerald
                                  : const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIza... (or use --dart-define=GEMINI_API_KEY)',
                      isDense: true,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscureApiKey = !_obscureApiKey),
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: AppConfig.availableLiveModels.contains(
                      settings.liveModel,
                    )
                        ? settings.liveModel
                        : AppConfig.defaultLiveModel,
                    decoration: const InputDecoration(
                      labelText: 'Live Model',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: AppConfig.availableLiveModels
                        .map(
                          (model) => DropdownMenuItem<String>(
                            value: model,
                            child: Text(model),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        widget.onSettingsChanged(
                          settings.copyWith(liveModel: value),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: AppConfig.availableVoices.contains(
                      settings.voiceName,
                    )
                        ? settings.voiceName
                        : AppConfig.defaultVoiceName,
                    decoration: const InputDecoration(
                      labelText: 'Kavya Voice Persona',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: AppConfig.availableVoices
                        .map(
                          (voice) => DropdownMenuItem<String>(
                            value: voice,
                            child: Text(
                              voice == 'Kore' ? 'Kore (Warm & empathetic)' : voice,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        widget.onSettingsChanged(
                          settings.copyWith(voiceName: value),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saveTextFields,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Save Name & API Key',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Coaching & Audio Preferences',
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Tamil + EN Bilingual Hints',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Show concise Tamil tips inside Better Way cards',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.tamilModeEnabled,
                    onChanged: (val) => widget.onSettingsChanged(
                      settings.copyWith(tamilModeEnabled: val),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Echo Cancellation',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Prevents Kavya from hearing speaker playback',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.echoCancellation,
                    onChanged: (val) => widget.onSettingsChanged(
                      settings.copyWith(echoCancellation: val),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Noise Suppression',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Cleaner 16 kHz PCM capture in busy rooms',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: settings.noiseSuppression,
                    onChanged: (val) => widget.onSettingsChanged(
                      settings.copyWith(noiseSuppression: val),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Text(
                              'Daily Speaking Goal',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${settings.dailyGoalMinutes} min/day',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: settings.dailyGoalMinutes.toDouble().clamp(
                            5,
                            60,
                          ),
                          min: 5,
                          max: 60,
                          divisions: 11,
                          label: '${settings.dailyGoalMinutes} min',
                          onChanged: (val) => widget.onSettingsChanged(
                            settings.copyWith(dailyGoalMinutes: val.round()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Cloud Storage & Data',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      widget.isCloudSyncActive
                          ? Icons.cloud_done_rounded
                          : Icons.storage_rounded,
                      color: widget.isCloudSyncActive
                          ? AppColors.emerald
                          : AppColors.accentBlue,
                    ),
                    title: Text(
                      widget.isCloudSyncActive
                          ? 'Firebase Cloud Firestore Active'
                          : 'Local Storage Active',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      widget.isCloudSyncActive
                          ? 'Sessions, streaks, and mistakes sync automatically.'
                          : 'Run flutterfire configure to enable Cloud Firestore sync.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: widget.onResetDemoData,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reset Progress to Starter Snapshot'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
