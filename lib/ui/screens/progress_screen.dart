import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/pcm_audio_utils.dart';
import '../../data/models/mistake_record.dart';
import '../../data/models/progress_stats.dart';
import '../../services/soloud_playback_service.dart';
import '../widgets/mistake_card.dart';
import '../widgets/weekly_speaking_chart.dart';

/// Screen 03: Progress & "My Mistakes" Review matching the PDF mockup.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.stats,
    required this.mistakes,
    required this.tamilModeEnabled,
    required this.isCloudSyncActive,
    required this.onPracticeMistake,
    this.onBack,
  });

  final ProgressStats stats;
  final List<MistakeRecord> mistakes;
  final bool tamilModeEnabled;
  final bool isCloudSyncActive;
  final ValueChanged<MistakeRecord> onPracticeMistake;
  final VoidCallback? onBack;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final SoLoudPlaybackService _replayPlayer = SoLoudPlaybackService();
  MistakeCategory? _selectedCategory;

  @override
  void dispose() {
    _replayPlayer.dispose();
    super.dispose();
  }

  Future<void> _replayPhrase(MistakeRecord mistake) async {
    final tone = PcmAudioUtils.generateWarmTonePcm(
      sampleRateHz: AppConfig.outputSampleRateHz,
      duration: const Duration(milliseconds: 650),
      baseFrequencyHz: 420.0,
    );
    await _replayPlayer.playBufferedClip(tone);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          content: Text('Better Way: "${mistake.betterWay}"'),
        ),
      );
  }

  void _showStreakDetails() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Speaking Consistency'),
        content: Text(
          'Current streak: ${widget.stats.streakDays} days\n'
          'Personal best: ${widget.stats.bestStreakDays} days\n'
          'Daily goal: ${widget.stats.dailyGoalMinutes} min/day\n'
          'Storage: ${widget.isCloudSyncActive ? 'Cloud Firestore synced' : 'Local cache (add Firebase config to sync)'}',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredMistakes = widget.mistakes.where((mistake) {
      if (_selectedCategory == null) {
        return true;
      }
      return mistake.category == _selectedCategory;
    }).toList();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 40,
                  child: widget.onBack != null
                      ? IconButton(
                          onPressed: widget.onBack,
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      : null,
                ),
                Expanded(
                  child: Text(
                    'My Progress',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _showStreakDetails,
                  tooltip: 'Sync & Goal Info',
                  icon: Icon(
                    widget.isCloudSyncActive
                        ? Icons.cloud_done_rounded
                        : Icons.calendar_today_rounded,
                    size: 20,
                    color: widget.isCloudSyncActive
                        ? AppColors.emerald
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _MetricCard(
                    icon: Icons.access_time_filled_rounded,
                    iconColor: AppColors.accentBlue,
                    label: 'Speaking Time',
                    value: '${widget.stats.totalSpeakingMinutes} min',
                    caption: '+${widget.stats.todaySpeakingMinutes}m today',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: const Color(0xFFEA580C),
                    label: 'Daily Streak',
                    value: '${widget.stats.streakDays} Days',
                    caption:
                        widget.stats.streakDays >= widget.stats.bestStreakDays
                        ? 'Personal best'
                        : 'Best: ${widget.stats.bestStreakDays}d',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.check_circle_rounded,
                    iconColor: AppColors.emerald,
                    label: 'Mistakes Fixed',
                    value: '${widget.stats.mistakesFixed} Fixed',
                    caption: '${widget.stats.accuracyPercent}% accuracy',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            WeeklySpeakingChart(
              weeklyMinutes: widget.stats.weeklyMinutes,
              dailyGoalMinutes: widget.stats.dailyGoalMinutes,
            ),
            const SizedBox(height: 22),
            Text(
              'My Mistakes Review',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Review and re-practice common errors',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  _FilterPill(
                    label: 'All',
                    selected: _selectedCategory == null,
                    showCheckIcon: true,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  const SizedBox(width: 8),
                  ...MistakeCategory.values.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterPill(
                        label: category.label,
                        selected: _selectedCategory == category,
                        onTap: () => setState(() => _selectedCategory = category),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filteredMistakes.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: <Widget>[
                    Icon(
                      Icons.verified_rounded,
                      size: 32,
                      color: AppColors.emerald,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'No mistakes in this category yet!',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Start a live session with Kavya to track new tips.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...filteredMistakes.map(
                (mistake) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MistakeCard(
                    mistake: mistake,
                    showTamilTip: widget.tamilModeEnabled,
                    onReplay: () => _replayPhrase(mistake),
                    onPracticeAgain: () => widget.onPracticeMistake(mistake),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showCheckIcon = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showCheckIcon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.accentBlue : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (showCheckIcon && selected) ...<Widget>[
              const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
