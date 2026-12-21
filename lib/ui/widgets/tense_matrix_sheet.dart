import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/curriculum/english_curriculum.dart';
import '../../data/models/lesson_topic.dart';

/// Interactive All-12-Tenses comparison matrix (Present / Past / Future ×
/// Simple / Continuous / Perfect / Perfect Continuous).
class TenseMatrixSheet extends StatelessWidget {
  const TenseMatrixSheet({
    super.key,
    required this.onSelectTense,
  });

  final ValueChanged<LessonTopic> onSelectTense;

  @override
  Widget build(BuildContext context) {
    final tenses = EnglishCurriculum.tenses;
    final present = tenses
        .where((t) => t.tenseDetails?.timeGroup == TenseTimeGroup.present)
        .toList();
    final past = tenses
        .where((t) => t.tenseDetails?.timeGroup == TenseTimeGroup.past)
        .toList();
    final future = tenses
        .where((t) => t.tenseDetails?.timeGroup == TenseTimeGroup.future)
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'All 12 English Tenses Chart',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Tap any tense to view +, −, ?, ?− forms, Tamil clues & quiz.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _TimeSection(
              title: 'Present Tenses (நிகழ்காலம்)',
              color: AppColors.emerald,
              bgColor: AppColors.emeraldSoft,
              items: present,
              onSelect: onSelectTense,
            ),
            const SizedBox(height: 14),
            _TimeSection(
              title: 'Past Tenses (இறந்தகாலம்)',
              color: AppColors.accentBlue,
              bgColor: AppColors.accentBlueSoft,
              items: past,
              onSelect: onSelectTense,
            ),
            const SizedBox(height: 14),
            _TimeSection(
              title: 'Future Tenses (எதிர்காலம்)',
              color: AppColors.primary,
              bgColor: AppColors.primarySoft,
              items: future,
              onSelect: onSelectTense,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeSection extends StatelessWidget {
  const _TimeSection({
    required this.title,
    required this.color,
    required this.bgColor,
    required this.items,
    required this.onSelect,
  });

  final String title;
  final Color color;
  final Color bgColor;
  final List<LessonTopic> items;
  final ValueChanged<LessonTopic> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.48,
          ),
          itemBuilder: (context, index) {
            final topic = items[index];
            final details = topic.tenseDetails;
            return InkWell(
              onTap: () {
                Navigator.of(context).pop();
                onSelect(topic);
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      details?.aspectLabel ?? topic.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      details?.shortFormula ?? topic.formula,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Text(
                      topic.examples.first.sentence,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
