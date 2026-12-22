import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/resume_models.dart';
import '../../services/tts_helper.dart';

/// Displays the post-interview overall score (0–100), 4-dimension breakdown,
/// strengths, improvements, per-question reviews, and all mistakes detected.
class InterviewReportScreen extends StatefulWidget {
  const InterviewReportScreen({
    super.key,
    required this.report,
    required this.tamilModeEnabled,
    required this.onOpenMistakes,
  });

  final ResumeInterviewReport report;
  final bool tamilModeEnabled;
  final VoidCallback onOpenMistakes;

  @override
  State<InterviewReportScreen> createState() => _InterviewReportScreenState();
}

class _InterviewReportScreenState extends State<InterviewReportScreen> {
  final TtsHelper _tts = TtsHelper();

  @override
  void dispose() {
    _tts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final scoreColor = report.overallScore >= 80
        ? AppColors.emerald
        : report.overallScore >= 60
        ? AppColors.accentBlue
        : AppColors.amberDark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Interview Score Report',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Hero Overall Score Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: <Widget>[
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: CircularProgressIndicator(
                            value: (report.overallScore / 100.0).clamp(0.0, 1.0),
                            strokeWidth: 10,
                            backgroundColor: AppColors.surfaceSoft,
                            valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              '${report.overallScore}',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                color: scoreColor,
                              ),
                            ),
                            const Text(
                              'out of 100',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${report.gradeLabel} • ${report.detectedRole}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (report.hireDecision.isNotEmpty) ...<Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: switch (report.hireDecision) {
                              'Strong Hire' => AppColors.emerald,
                              'Hire' => AppColors.accentBlue,
                              'Leaning Hire' => AppColors.amberDark,
                              _ => AppColors.coralDark,
                            },
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Panel Verdict: ${report.hireDecision}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (report.sessionMode ==
                            InterviewSessionMode.mockInterview)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              report.durationSeconds > 0
                                  ? 'Mock • ${(report.durationSeconds ~/ 60)}m ${report.durationSeconds % 60}s'
                                  : 'Mock Interview',
                              style: const TextStyle(
                                fontSize: 11.2,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    report.summaryVerdict,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // 4-Dimension Score Breakdown
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Score Breakdown',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _ScoreBar(
                    label: 'Grammar & Accuracy',
                    score: report.grammarScore,
                    color: AppColors.emerald,
                  ),
                  _ScoreBar(
                    label: 'Clarity & Structure',
                    score: report.clarityScore,
                    color: AppColors.accentBlue,
                  ),
                  _ScoreBar(
                    label: 'Resume Relevance',
                    score: report.relevanceScore,
                    color: AppColors.primary,
                  ),
                  _ScoreBar(
                    label: 'Confidence & Fluency',
                    score: report.confidenceScore,
                    color: AppColors.teal,
                    bottomPadding: 0,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _BulletCard(
              title: 'Strengths',
              items: report.strengths,
              accent: AppColors.emerald,
              background: AppColors.emeraldSoft,
              icon: Icons.thumb_up_rounded,
            ),
            const SizedBox(height: 12),
            _BulletCard(
              title: 'What to Improve',
              items: report.improvements,
              accent: AppColors.amberDark,
              background: AppColors.amberSoft,
              icon: Icons.trending_up_rounded,
            ),
            if (report.improveLines.isNotEmpty) ...<Widget>[
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.auto_fix_high_rounded,
                    color: AppColors.emerald,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Suggested Improve Lines (${report.improveLines.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'Tap any line to listen and practice a stronger, mistake-free answer.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              ...report.improveLines.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.isGrammarFix
                                    ? '${item.questionLabel} • Fix'
                                    : '${item.questionLabel} • Upgrade',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => _tts.speak(item.improvedLine),
                              tooltip: 'Listen',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.volume_up_rounded,
                                size: 20,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You said: "${item.originalLine}"',
                          style: TextStyle(
                            fontSize: 12.2,
                            color: item.isGrammarFix
                                ? AppColors.coralDark
                                : AppColors.textSecondary,
                            decoration: item.isGrammarFix
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Say This Instead:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emerald,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.improvedLine,
                          style: const TextStyle(
                            fontSize: 13.8,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.reason,
                          style: const TextStyle(
                            fontSize: 11.8,
                            color: Color(0xFF047857),
                          ),
                        ),
                        if (widget.tamilModeEnabled &&
                            item.tamilTip.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 3),
                          Text(
                            item.tamilTip,
                            style: const TextStyle(
                              fontSize: 11.8,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (report.allMistakes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 18),
              Text(
                'Mistakes Found (${report.allMistakes.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...report.allMistakes.map(
                (mistake) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.coralBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          mistake.youSaid,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.coralDark,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          mistake.betterWay,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emerald,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tip: ${mistake.tip}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (widget.tamilModeEnabled &&
                            mistake.tamilTip.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            mistake.tamilTip,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (report.questionReviews.isNotEmpty) ...<Widget>[
              const SizedBox(height: 18),
              Text(
                'Question-by-Question Review',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...report.questionReviews.map(
                (review) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                review.isFollowUp
                                    ? 'Q${review.questionIndex + 1} • Follow-Up Probe'
                                    : 'Q${review.questionIndex + 1} • ${review.category}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: review.isFollowUp
                                      ? AppColors.amberDark
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: review.scoreOutOf10 >= 7
                                    ? AppColors.emeraldSoft
                                    : AppColors.amberSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${review.scoreOutOf10}/10',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: review.scoreOutOf10 >= 7
                                      ? AppColors.emerald
                                      : AppColors.amberDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          review.question,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'You said: "${review.userAnswer}"',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _tts.speak(review.betterWay),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(
                                Icons.volume_up_rounded,
                                size: 16,
                                color: AppColors.emerald,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Better Way: "${review.betterWay}"',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.emerald,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          review.feedback,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onOpenMistakes();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'My Mistakes',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({
    required this.label,
    required this.score,
    required this.color,
    this.bottomPadding = 12,
  });

  final String label;
  final int score;
  final Color color;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '$score%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (score / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.surfaceSoft,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.title,
    required this.items,
    required this.accent,
    required this.background,
    required this.icon,
  });

  final String title;
  final List<String> items;
  final Color accent;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $item',
                style: const TextStyle(
                  fontSize: 12.8,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
