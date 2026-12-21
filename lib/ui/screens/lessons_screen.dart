import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/curriculum/english_curriculum.dart';
import '../../data/models/lesson_topic.dart';
import '../../data/models/scenario.dart';
import '../../services/tts_helper.dart';
import '../widgets/tense_matrix_sheet.dart';

/// Complete Basic → Advanced English & enhanced All 12 Tenses learning hub.
class LessonsScreen extends StatefulWidget {
  const LessonsScreen({
    super.key,
    required this.completedLessonIds,
    required this.tamilModeEnabled,
    required this.onToggleCompleted,
    required this.onPracticeTopic,
  });

  final Set<String> completedLessonIds;
  final bool tamilModeEnabled;
  final ValueChanged<String> onToggleCompleted;
  final ValueChanged<PracticeScenario> onPracticeTopic;

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  static const List<String> _filters = <String>[
    'All',
    '12 Tenses',
    'Basic',
    'Intermediate',
    'Advanced',
  ];

  final TtsHelper _tts = TtsHelper();
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _tts.dispose();
    super.dispose();
  }

  List<LessonTopic> _filteredTopics() {
    final q = _query.trim().toLowerCase();
    return EnglishCurriculum.allTopics.where((topic) {
      final matchesFilter = switch (_selectedFilter) {
        '12 Tenses' => topic.isTense,
        'Basic' => topic.level == LessonLevel.basic,
        'Intermediate' => topic.level == LessonLevel.intermediate,
        'Advanced' => topic.level == LessonLevel.advanced,
        _ => true,
      };
      if (!matchesFilter) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      return topic.title.toLowerCase().contains(q) ||
          topic.category.toLowerCase().contains(q) ||
          topic.summary.toLowerCase().contains(q) ||
          topic.formula.toLowerCase().contains(q);
    }).toList();
  }

  void _openTenseMatrix() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => TenseMatrixSheet(onSelectTense: _openLessonSheet),
    );
  }

  void _openLessonSheet(LessonTopic topic) {
    final isDone = widget.completedLessonIds.contains(topic.id);
    final selectedAnswers = <int, int>{};
    var activeTab = 0; // 0 = Rules & Forms, 1 = Quiz

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final details = topic.tenseDetails;
          final quizList = details?.quiz ?? const <TenseQuizQuestion>[];
          final correctCount = quizList.asMap().entries.where((e) {
            return selectedAnswers[e.key] == e.value.correctIndex;
          }).length;

          return DraggableScrollableSheet(
            initialChildSize: 0.88,
            minChildSize: 0.55,
            maxChildSize: 0.96,
            expand: false,
            builder: (_, controller) => SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                  Row(
                    children: <Widget>[
                      _LevelBadge(level: topic.level),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          topic.category,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          widget.onToggleCompleted(topic.id);
                          Navigator.of(sheetContext).pop();
                        },
                        icon: Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18,
                          color: isDone ? AppColors.emerald : AppColors.textMuted,
                        ),
                        label: Text(
                          isDone ? 'Completed' : 'Mark Done',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDone ? AppColors.emerald : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    topic.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    topic.summary,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (details != null) ...<Widget>[
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _SheetSegmentTab(
                            label: 'Rules & 4 Forms',
                            selected: activeTab == 0,
                            onTap: () => setModalState(() => activeTab = 0),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SheetSegmentTab(
                            label: selectedAnswers.length == quizList.length
                                ? 'Quiz ($correctCount/${quizList.length})'
                                : 'Quick Quiz (${quizList.length})',
                            selected: activeTab == 1,
                            onTap: () => setModalState(() => activeTab = 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (details != null && activeTab == 1) ...<Widget>[
                    if (selectedAnswers.length == quizList.length)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: correctCount == quizList.length
                              ? AppColors.emeraldSoft
                              : AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          correctCount == quizList.length
                              ? 'Awesome! $correctCount / ${quizList.length} mastered!'
                              : 'Score: $correctCount / ${quizList.length} — review the tips below and try again!',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: correctCount == quizList.length
                                ? AppColors.emerald
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ...quizList.asMap().entries.map((entry) {
                      final qIndex = entry.key;
                      final q = entry.value;
                      final chosen = selectedAnswers[qIndex];
                      final answered = chosen != null;
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Q${qIndex + 1}. ${q.prompt}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...q.options.asMap().entries.map((opt) {
                              final isPicked = chosen == opt.key;
                              final isCorrect = opt.key == q.correctIndex;
                              final borderColor = !answered
                                  ? AppColors.border
                                  : isCorrect
                                  ? AppColors.emerald
                                  : isPicked
                                  ? AppColors.coral
                                  : AppColors.border;
                              final bgColor = !answered
                                  ? AppColors.surface
                                  : isCorrect
                                  ? AppColors.emeraldSoft
                                  : isPicked
                                  ? AppColors.coralSoft
                                  : AppColors.surface;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InkWell(
                                  onTap: () => setModalState(
                                    () => selectedAnswers[qIndex] = opt.key,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: bgColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Text(
                                      opt.value,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: answered && isCorrect
                                            ? AppColors.emerald
                                            : answered && isPicked
                                            ? AppColors.coralDark
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                            if (answered) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                q.explanation,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (widget.tamilModeEnabled) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  q.tamilExplanation,
                                  style: const TextStyle(
                                    fontSize: 11.8,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      );
                    }),
                  ] else ...<Widget>[
                    // Timeline visual for all 12 Tenses
                    if (details != null) ...<Widget>[
                      _TenseTimelineCard(
                        position: details.timelinePosition,
                        caption: details.timelineCaption,
                      ),
                      const SizedBox(height: 10),
                      if (widget.tamilModeEnabled) ...<Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.translate_rounded,
                                size: 17,
                                color: Color(0xFFB45309),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tamil Ending Clue: ${details.tamilEndingClue}',
                                  style: const TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Formula / Rule',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            topic.formula,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.tamilModeEnabled) ...<Widget>[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.emeraldBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Tamil Explanation',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.emerald,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              topic.tamilExplanation,
                              style: const TextStyle(
                                fontSize: 12.8,
                                height: 1.4,
                                color: Color(0xFF065F46),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // 4 Sentence Forms (+, −, ?, ?−) with tap-to-listen audio!
                    if (details != null) ...<Widget>[
                      const SizedBox(height: 14),
                      Text(
                        'All 4 Sentence Forms (Tap to Listen)',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      ...details.forms.map(
                        (form) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () => _tts.speak(form.example),
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: form.symbol == '+'
                                          ? AppColors.emeraldSoft
                                          : form.symbol == '−'
                                          ? AppColors.coralSoft
                                          : AppColors.accentBlueSoft,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      form.symbol,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: form.symbol == '+'
                                            ? AppColors.emerald
                                            : form.symbol == '−'
                                            ? AppColors.coralDark
                                            : AppColors.accentBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${form.label} • ${form.formula}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          form.example,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (widget.tamilModeEnabled)
                                          Text(
                                            form.tamilMeaning,
                                            style: const TextStyle(
                                              fontSize: 11.6,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.volume_up_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'When to Use It',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      ...details.whenToUse.map(
                        (bullet) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $bullet',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Signal Words',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: topic.signalWords
                          .map(
                            (word) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                word,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Common Mistake vs Better Way',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.coralSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.coralBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            topic.commonMistake,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.coralDark,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            topic.correctVersion,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Spoken Examples (Tap to Listen)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    ...topic.examples.map(
                      (example) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => _tts.speak(example.sentence),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        example.sentence,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (widget.tamilModeEnabled) ...<Widget>[
                                        const SizedBox(height: 3),
                                        Text(
                                          example.tamilMeaning,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.volume_up_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        widget.onPracticeTopic(
                          PracticeScenario(
                            id: topic.id,
                            title: topic.title,
                            subtitle: topic.summary,
                            topicCount: topic.examples.length,
                            difficulty: topic.level.label,
                            icon: Icons.menu_book_rounded,
                            iconColor: AppColors.primary,
                            iconBackground: AppColors.primarySoft,
                            openingPrompt:
                                'Let us practice ${topic.title}! ${topic.practicePrompt}',
                            systemContext:
                                'Coach the learner specifically on ${topic.title}. Formula: ${topic.formula}. Common mistake: "${topic.commonMistake}".',
                            sampleHint: 'Try: "${topic.correctVersion}"',
                            sampleTamilHint: topic.tamilExplanation,
                            suggestedReplies: topic.examples
                                .map((e) => e.sentence)
                                .toList(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.mic_rounded),
                      label: const Text(
                        'Practice Speaking with Kavya',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = EnglishCurriculum.allTopics.length;
    final done = widget.completedLessonIds.length;
    final topics = _filteredTopics();

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'English Lessons',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 3),
            Text(
              'Basic to Advanced • All 12 Tenses & Quizzes',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Course Progress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$done / $total done',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFE0DAFF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : (done / total).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openTenseMatrix,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.grid_view_rounded, size: 17),
                      label: const Text(
                        'Open All 12 Tenses Master Chart & Quizzes',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search tenses, modals, STAR, idioms...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final active = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: active,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _selectedFilter = filter),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : AppColors.textSecondary,
                      ),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: active ? AppColors.primary : AppColors.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            ...topics.map((topic) {
              final isDone = widget.completedLessonIds.contains(topic.id);
              final quizCount = topic.tenseDetails?.quiz.length ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => _openLessonSheet(topic),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDone
                              ? AppColors.emeraldBorder
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? AppColors.emeraldSoft
                                  : topic.isTense
                                  ? AppColors.accentBlueSoft
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isDone
                                  ? Icons.check_rounded
                                  : topic.isTense
                                  ? Icons.schedule_rounded
                                  : Icons.menu_book_rounded,
                              color: isDone
                                  ? AppColors.emerald
                                  : topic.isTense
                                  ? AppColors.accentBlue
                                  : AppColors.primary,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        topic.title,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _LevelBadge(level: topic.level),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  topic.formula,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  quizCount > 0
                                      ? '4 forms (+/−/?/?−) • $quizCount-Q Quiz • Tamil clues'
                                      : topic.summary,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SheetSegmentTab extends StatelessWidget {
  const _SheetSegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TenseTimelineCard extends StatelessWidget {
  const _TenseTimelineCard({
    required this.position,
    required this.caption,
  });

  final double position;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (context, constraints) {
              final markerX =
                  (constraints.maxWidth - 14) * position.clamp(0.0, 1.0);
              return SizedBox(
                height: 20,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: <Widget>[
                    Container(
                      height: 3,
                      width: constraints.maxWidth,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Positioned(
                      left: constraints.maxWidth * 0.5 - 1,
                      child: Container(
                        width: 2,
                        height: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Positioned(
                      left: markerX,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'PAST',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                'NOW',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                'FUTURE',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final LessonLevel level;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (level) {
      LessonLevel.basic => (AppColors.emeraldSoft, AppColors.emerald),
      LessonLevel.intermediate => (AppColors.accentBlueSoft, AppColors.accentBlue),
      LessonLevel.advanced => (const Color(0xFFF5ECFE), const Color(0xFF9333EA)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        level.label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}
