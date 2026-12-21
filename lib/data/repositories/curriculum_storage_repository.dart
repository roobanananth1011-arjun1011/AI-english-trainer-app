import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/resume_models.dart';

/// Persists completed Basic→Advanced lesson IDs and past Resume AI Interview
/// score reports locally.
class CurriculumStorageRepository {
  CurriculumStorageRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _completedLessonsKey = 'kavya_completed_lessons_v1';
  static const String _interviewReportsKey = 'kavya_resume_reports_v1';
  static const String _usedQuestionKeys = 'kavya_used_resume_questions_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  /// Tracks non-Self-Intro interview questions already asked across prior
  /// sessions so each new 30-question interview serves fresh questions.
  Future<Set<String>> loadUsedResumeQuestionKeys() async {
    final prefs = await _instance();
    final list = prefs.getStringList(_usedQuestionKeys);
    return list?.toSet() ?? <String>{};
  }

  Future<void> markResumeQuestionsUsed(Iterable<String> questionKeys) async {
    final prefs = await _instance();
    final merged = <String>{
      ...await loadUsedResumeQuestionKeys(),
      ...questionKeys,
    };
    // Cap history to 180 keys so old questions recycle smoothly once exhausted.
    final trimmed = merged.length > 180
        ? merged.skip(merged.length - 180).toList()
        : merged.toList();
    await prefs.setStringList(_usedQuestionKeys, trimmed);
  }

  Future<void> clearUsedResumeQuestionKeys() async {
    final prefs = await _instance();
    await prefs.remove(_usedQuestionKeys);
  }

  Future<Set<String>> loadCompletedLessonIds() async {
    final prefs = await _instance();
    final list = prefs.getStringList(_completedLessonsKey);
    return list?.toSet() ?? <String>{};
  }

  Future<Set<String>> toggleLessonCompleted(String lessonId) async {
    final prefs = await _instance();
    final current = await loadCompletedLessonIds();
    if (!current.add(lessonId)) {
      current.remove(lessonId);
    }
    await prefs.setStringList(_completedLessonsKey, current.toList());
    return current;
  }

  Future<List<ResumeInterviewReport>> loadInterviewReports() async {
    final prefs = await _instance();
    final raw = prefs.getString(_interviewReportsKey);
    if (raw == null || raw.isEmpty) {
      return const <ResumeInterviewReport>[];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (item) =>
                ResumeInterviewReport.fromJson(item as Map<String, dynamic>),
          )
          .toList()
        ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    } catch (_) {
      return const <ResumeInterviewReport>[];
    }
  }

  Future<List<ResumeInterviewReport>> saveInterviewReport(
    ResumeInterviewReport report,
  ) async {
    final prefs = await _instance();
    final current = List<ResumeInterviewReport>.from(
      await loadInterviewReports(),
    );
    current.removeWhere((r) => r.reportId == report.reportId);
    current.insert(0, report);
    final trimmed = current.take(20).toList();
    await prefs.setString(
      _interviewReportsKey,
      jsonEncode(trimmed.map((r) => r.toJson()).toList()),
    );
    return trimmed;
  }
}
