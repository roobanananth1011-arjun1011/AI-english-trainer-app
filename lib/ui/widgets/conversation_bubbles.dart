import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/pcm_audio_utils.dart';
import '../../data/models/conversation_turn.dart';
import 'avatar_image.dart';

/// User utterance card ("You said:") matching Screen 02 mockup.
class UserSpeechBubble extends StatelessWidget {
  const UserSpeechBubble({
    super.key,
    required this.entry,
  });

  final ConversationEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.userBubble,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.userBubbleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.mic_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                'You said:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (entry.isStreaming) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  'listening…',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            entry.text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Emerald green inline "Better Way" + concise "Tamil Tip" feedback card.
class BetterWayCard extends StatelessWidget {
  const BetterWayCard({
    super.key,
    required this.feedback,
    required this.showTamilTip,
  });

  final BetterWayFeedback feedback;
  final bool showTamilTip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.emeraldBorder),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: AppColors.emeraldBright,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppColors.emerald,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          feedback.isMistake ? 'Better Way' : 'Example & Tip',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.emerald,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.1,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            feedback.category.label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      feedback.betterWay,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF064E3B),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (showTamilTip && feedback.tamilTip.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Tamil Tip',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.emerald,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              feedback.tamilTip,
                              style: const TextStyle(
                                fontSize: 12.2,
                                height: 1.4,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF065F46),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (feedback.tip.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'Tip: ${feedback.tip}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kavya's spoken reply bubble with inline replay bar matching Screen 02.
class KavyaReplyBubble extends StatelessWidget {
  const KavyaReplyBubble({
    super.key,
    required this.entry,
    required this.isReplaying,
    required this.onReplay,
  });

  final ConversationEntry entry;
  final bool isReplaying;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final durationLabel = PcmAudioUtils.formatShortDuration(
      entry.audioDuration > Duration.zero
          ? entry.audioDuration
          : const Duration(seconds: 4),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF14162E).withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const AvatarImage(
                assetPath: AppConfig.kavyaAvatarAsset,
                size: 20,
                fallbackLabel: 'K',
              ),
              const SizedBox(width: 7),
              Text(
                'Kavya',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (entry.isStreaming) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryBright,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            entry.text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: onReplay,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isReplaying
                    ? AppColors.primarySoft
                    : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    isReplaying
                        ? Icons.graphic_eq_rounded
                        : Icons.play_arrow_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isReplaying ? 'Playing' : '0:00',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniWaveformBar(active: isReplaying),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isReplaying ? durationLabel : 'Tap to listen',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniWaveformBar extends StatelessWidget {
  const _MiniWaveformBar({required this.active});

  final bool active;

  static const List<double> _heights = <double>[
    4, 8, 5, 11, 7, 13, 6, 10, 4, 12, 8, 5, 9, 6, 11, 5, 7, 4,
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List<Widget>.generate(_heights.length, (index) {
          final h = _heights[index];
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 2.5,
            height: active ? (h * 0.95).clamp(4, 14) : h * 0.72,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.primaryBright
                  : AppColors.primary.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}
