import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/resume_models.dart';
import '../../data/repositories/curriculum_storage_repository.dart';
import '../../services/resume_analyzer_service.dart';

/// Extra menu tab: Upload PDF/TXT or paste a resume, extract skills, projects,
/// workflow domains, and claims, generate a **150-question multi-type bank**
/// (Intro & HR, Fundamentals, Architecture, APIs & DB, Functional, Coding with
/// snippets, Real-Time Scenarios, and Project Deep Dives), filter/expand answer
/// guides, start a live voice interview, and inspect past score reports.
class ResumeInterviewScreen extends StatefulWidget {
  const ResumeInterviewScreen({
    super.key,
    required this.userName,
    required this.pastReports,
    required this.onStartInterview,
    this.onStartInterviewWithMode,
    this.onStartInterviewConfigured,
    required this.onOpenReport,
    this.curriculumStorage,
  });

  final String userName;
  final List<ResumeInterviewReport> pastReports;
  final ValueChanged<ParsedResume> onStartInterview;
  final void Function(ParsedResume resume, InterviewSessionMode mode)?
  onStartInterviewWithMode;
  final void Function(
    ParsedResume resume,
    InterviewSessionMode mode,
    bool enableVideoCamera,
  )?
  onStartInterviewConfigured;
  final ValueChanged<ResumeInterviewReport> onOpenReport;
  final CurriculumStorageRepository? curriculumStorage;

  @override
  State<ResumeInterviewScreen> createState() => _ResumeInterviewScreenState();
}

class _ResumeInterviewScreenState extends State<ResumeInterviewScreen> {
  final TextEditingController _pasteController = TextEditingController();
  ParsedResume? _parsedResume;
  Set<String> _usedKeys = <String>{};
  ResumeQuestionType? _sessionFocusType;
  bool _isParsing = false;
  bool _showPasteBox = false;
  String? _error;

  static const String _sampleResumeText = '''
Anantharooban P
Flutter & Mobile Application Developer • 3.5+ years of experience
Skills: Flutter, Dart, Kotlin, Java, Clean Architecture, BLoC, Cubit, Provider, REST API, Dio, Retrofit, Floor, SQLite, Room, SharedPreferences, Firebase Auth, Crashlytics, FCM, Unit Testing, Widget Testing, Git, GitHub, Postman, Figma
Projects:
- Nelcast QR Scanner: Flutter & BLoC SAP-integrated warehouse app for handheld scanners supporting production confirmation, quality rejection, and warehouse receipt.
- Service Ticket: Native Android Kotlin, Retrofit, Room maintenance ticketing app with Pending to Closed lifecycle, role-based workflows, offline caching, and 10,000+ downloads.
- ALMS: Workforce management Android app with Kotlin, Retrofit, Crashlytics for check-in/check-out, leave, permission, and work-from-home approvals.
- Sri Mariyamman Steels: Multi-platform Flutter app (Android, iOS, web, desktop) with Render/AWS backend, Netlify web frontend, real-time data tracking, and CORS setup.
Experience:
- Mobile Application Developer at Client Linx Software Pvt Ltd (June 2023 - Present): Contributed to 20+ enterprise applications and 2+ iOS applications.
Education:
B.Sc. Computer Science
''';

  static const String _sampleSeniorFlutterText = '''
Anantharooban P
Senior Flutter Developer • 6 years of experience
Skills: Flutter, Dart, BLoC, Cubit, Provider, Clean Architecture, Dio, Retrofit, Floor, SQLite, Room, Kotlin, Java, Firebase Auth, Crashlytics, FCM, Impeller, Melos, GoRouter, Deep Linking, Pigeon, Dart FFI, Certificate Pinning, Fastlane, Shorebird, Golden Testing, Patrol, Unit Testing, Widget Testing, Offline Sync, CORS, Render, Netlify
Projects:
- Nelcast QR Scanner: Offline-first SAP-integrated Flutter & BLoC handheld warehouse scanner supporting production confirmation, quality rejection, and warehouse receipt.
- Service Ticket Pro: Enterprise maintenance ticketing platform with RBAC workflows, Room offline sync, and 10,000+ downloads.
- ALMS Workforce Suite: Check-in/check-out, leave, permission, and WFH approval system with Crashlytics observability.
- Sri Mariyamman Steels: Multi-platform Flutter app (Android, iOS, web, desktop) with real-time tracking, Render/AWS APIs, Netlify web hosting, and CORS hardening.
Experience:
- Lead Flutter Engineer at Client Linx Software Pvt Ltd (6 years): Architected 20+ enterprise applications, 2+ iOS apps, reduced crash rates by 40%, and mentored 8 developers.
Education:
B.Sc. Computer Science
''';

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickAndParseResume() async {
    setState(() {
      _error = null;
      _isParsing = true;
    });

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['pdf', 'txt'],
      );
      if (files.isEmpty) {
        setState(() => _isParsing = false);
        return;
      }
      final file = files.first;
      final bytes = await file.readAsBytes();
      final extracted = ResumeAnalyzerService.extractTextFromBytes(
        bytes: bytes,
        fileName: file.name,
      );
      if (extracted.trim().length < 20) {
        setState(() {
          _isParsing = false;
          _error =
              'Could not extract enough text from this file. Try a text-based PDF or paste your resume below.';
        });
        return;
      }
      final usedKeys =
          await widget.curriculumStorage?.loadUsedResumeQuestionKeys() ??
          const <String>{};
      final parsed = ResumeAnalyzerService.analyze(
        rawText: extracted,
        fileName: file.name,
        fallbackName: widget.userName,
        excludedQuestionKeys: usedKeys,
        focusType: _sessionFocusType,
      );
      setState(() {
        _usedKeys = usedKeys;
        _parsedResume = parsed;
        _isParsing = false;
      });
    } catch (error) {
      setState(() {
        _isParsing = false;
        _error = 'Failed to read resume file. You can also paste your resume text below.';
      });
      debugPrint('Resume pick error: $error');
    }
  }

  Future<void> _analyzePastedText(
    String text, {
    String fileName = 'Pasted_Resume.txt',
  }) async {
    if (text.trim().length < 20) {
      setState(() {
        _error = 'Please paste a bit more resume text (role, skills, or projects).';
      });
      return;
    }
    final usedKeys =
        await widget.curriculumStorage?.loadUsedResumeQuestionKeys() ??
        const <String>{};
    if (!mounted) return;
    setState(() {
      _error = null;
      _usedKeys = usedKeys;
      _parsedResume = ResumeAnalyzerService.analyze(
        rawText: text,
        fileName: fileName,
        fallbackName: widget.userName,
        excludedQuestionKeys: usedKeys,
        focusType: _sessionFocusType,
      );
      _showPasteBox = false;
    });
  }

  Future<void> _shuffleNewQuestionSet({
    ResumeQuestionType? focusType,
    bool updateFocus = false,
    ResumeSeniority? seniority,
    bool updateSeniority = false,
  }) async {
    final existing = _parsedResume;
    if (existing == null) return;
    final nextFocus = updateFocus ? focusType : _sessionFocusType;
    final currentKeys = existing.questions
        .skip(1)
        .map(ResumeAnalyzerService.questionKey);
    final usedKeys = <String>{
      ...(await widget.curriculumStorage?.loadUsedResumeQuestionKeys() ??
          const <String>{}),
      ...currentKeys,
    };
    if (!mounted) return;
    setState(() {
      _sessionFocusType = nextFocus;
      _usedKeys = usedKeys;
      _parsedResume = ResumeAnalyzerService.regenerateQuestions(
        existing,
        excludedQuestionKeys:
            (updateFocus || updateSeniority) ? const <String>{} : usedKeys,
        focusType: nextFocus,
        updateFocusType: true,
        seniority: seniority,
        updateSeniority: updateSeniority,
      );
    });
  }

  void _openFullBankSheet(ParsedResume resume) {
    final bank = resume.questionBank.isNotEmpty
        ? resume.questionBank
        : resume.questions;
    final counts = resume.bankCountsByType;
    var query = '';
    ResumeQuestionType? activeType;
    String? activeDifficulty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final filtered = bank.where((q) {
            if (activeType != null && q.type != activeType) return false;
            if (activeDifficulty != null && q.difficulty != activeDifficulty) {
              return false;
            }
            if (query.trim().isEmpty) return true;
            final lower = query.toLowerCase();
            return q.question.toLowerCase().contains(lower) ||
                q.category.toLowerCase().contains(lower) ||
                q.type.label.toLowerCase().contains(lower) ||
                q.difficulty.toLowerCase().contains(lower) ||
                q.modelAnswerHint.toLowerCase().contains(lower) ||
                q.codeSnippet.toLowerCase().contains(lower);
          }).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.88,
            minChildSize: 0.5,
            maxChildSize: 0.96,
            expand: false,
            builder: (_, scrollController) => Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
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
                      const SizedBox(height: 12),
                        Text(
                          resume.seniority == ResumeSeniority.all
                              ? '${resume.questionBank.length} Basic→Senior Bank (${filtered.length} shown)'
                              : '${resume.questionBank.length}-Question Bank (${filtered.length} shown)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap any question to view answer guide, Tamil tip & code.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            _TypeFilterChip(
                              label: 'All Levels',
                              selected: activeDifficulty == null,
                              accentColor: AppColors.textPrimary,
                              onSelected: () =>
                                  setModalState(() => activeDifficulty = null),
                            ),
                            for (final diff in const <String>[
                              'Basic',
                              'Mid',
                              'Senior',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _TypeFilterChip(
                                  label: diff,
                                  selected: activeDifficulty == diff,
                                  accentColor: switch (diff) {
                                    'Basic' => AppColors.emerald,
                                    'Senior' => const Color(0xFF0F172A),
                                    _ => AppColors.primary,
                                  },
                                  onSelected: () => setModalState(
                                    () => activeDifficulty = diff,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setModalState(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Search functional, code, SAP, Dio, SQL...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 19),
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.surfaceSoft,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            _TypeFilterChip(
                              label: 'All Levels',
                              selected: activeDifficulty == null,
                              accentColor: AppColors.textPrimary,
                              onSelected: () =>
                                  setModalState(() => activeDifficulty = null),
                            ),
                            for (final diff in const <String>[
                              'Basic',
                              'Mid',
                              'Senior',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _TypeFilterChip(
                                  label: diff,
                                  selected: activeDifficulty == diff,
                                  accentColor: switch (diff) {
                                    'Basic' => AppColors.emerald,
                                    'Senior' => const Color(0xFF0F172A),
                                    _ => AppColors.primary,
                                  },
                                  onSelected: () => setModalState(
                                    () => activeDifficulty = diff,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            _TypeFilterChip(
                              label: 'All (${bank.length})',
                              selected: activeType == null,
                              onSelected: () =>
                                  setModalState(() => activeType = null),
                            ),
                            ...ResumeQuestionType.values.map(
                              (type) => Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: _TypeFilterChip(
                                  label: '${type.label} (${counts[type] ?? 0})',
                                  selected: activeType == type,
                                  accentColor: _questionTypeStyle(type).$1,
                                  onSelected: () =>
                                      setModalState(() => activeType = type),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) => _ResumeQuestionCard(
                      key: ValueKey('bank_${filtered[idx].index}'),
                      question: filtered[idx],
                      displayNumber: filtered[idx].index + 1,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resume = _parsedResume;
    final counts = resume?.bankCountsByType ?? const <ResumeQuestionType, int>{};

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Resume AI Interview',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 3),
            Text(
              'Upload PDF/TXT → Functional, Code, Real-Time & Project Q&A → Live Voice Score',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.description_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Analyze Your Resume',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'PDF & TXT • Generates 8 question types offline',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFE0DAFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isParsing ? null : _pickAndParseResume,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: _isParsing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.upload_file_rounded, size: 19),
                          label: const Text(
                            'Upload Resume',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () =>
                            setState(() => _showPasteBox = !_showPasteBox),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Paste',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 0,
                    children: <Widget>[
                      TextButton.icon(
                        onPressed: () => _analyzePastedText(
                          _sampleResumeText,
                          fileName: 'Sample_Flutter_Android_Resume.txt',
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFE0DAFF),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                        label: const Text(
                          'Try with Sample Resume',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _analyzePastedText(
                          _sampleSeniorFlutterText,
                          fileName: 'Senior_Flutter_6Y_Sample.txt',
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(
                          Icons.workspace_premium_rounded,
                          size: 15,
                        ),
                        label: const Text(
                          '6+ Yr Senior Flutter Sample',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.coralSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.coralBorder),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.coralDark,
                  ),
                ),
              ),
            ],
            if (_showPasteBox) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Paste Resume Text',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _pasteController,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        hintText:
                            'Paste your skills, experience, projects, and education...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () =>
                            _analyzePastedText(_pasteController.text),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        child: const Text('Analyze & Generate Questions'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (resume != null) ...<Widget>[
              const SizedBox(height: 18),
              _ResumeAnalysisCard(resume: resume),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: resume.seniority == ResumeSeniority.senior
                        ? AppColors.primary.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.workspace_premium_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Level:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ResumeSeniority.values
                              .map(
                                (tier) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: _TypeFilterChip(
                                    label: tier.label,
                                    selected: resume.seniority == tier,
                                    accentColor: switch (tier) {
                                      ResumeSeniority.basic => AppColors.emerald,
                                      ResumeSeniority.mid => AppColors.primary,
                                      ResumeSeniority.senior =>
                                        const Color(0xFF0F172A),
                                      ResumeSeniority.all =>
                                        AppColors.accentBlue,
                                    },
                                    onSelected: () => _shuffleNewQuestionSet(
                                      seniority: tier,
                                      updateSeniority: true,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.library_books_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            switch (resume.seniority) {
                              ResumeSeniority.basic =>
                                '${resume.questionBank.length} Basic (0–2y) Multi-Type Bank',
                              ResumeSeniority.mid =>
                                '${resume.questionBank.length}-Question Multi-Type Bank',
                              ResumeSeniority.senior =>
                                '${resume.questionBank.length} Senior (6+ yrs) Multi-Type Bank',
                              ResumeSeniority.all =>
                                '${resume.questionBank.length} Basic → Senior Master Bank',
                            },
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Balanced 30/session • ${resume.questionBank.skip(1).where((q) => !_usedKeys.contains(ResumeAnalyzerService.questionKey(q))).length} unseen left',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openFullBankSheet(resume),
                      child: const Text(
                        'View All',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    _TypeFilterChip(
                      label: 'All Mix (${resume.questionBank.length})',
                      selected: _sessionFocusType == null,
                      onSelected: () => _shuffleNewQuestionSet(
                        focusType: null,
                        updateFocus: true,
                      ),
                    ),
                    ...ResumeQuestionType.values.map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _TypeFilterChip(
                          label: '${type.label} (${counts[type] ?? 0})',
                          selected: _sessionFocusType == type,
                          accentColor: _questionTypeStyle(type).$1,
                          onSelected: () => _shuffleNewQuestionSet(
                            focusType: type,
                            updateFocus: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final cfg = widget.onStartInterviewConfigured;
                    final cb = widget.onStartInterviewWithMode;
                    if (cfg != null) {
                      cfg(resume, InterviewSessionMode.mockInterview, true);
                    } else if (cb != null) {
                      cb(resume, InterviewSessionMode.mockInterview);
                    } else {
                      widget.onStartInterview(resume);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.videocam_rounded),
                  label: Text(
                    resume.seniority == ResumeSeniority.senior
                        ? 'Video Mock Interview (6+y • Live Cam + Probes)'
                        : 'Video Mock Interview (Live Cam + Timer)',
                    style: const TextStyle(
                      fontSize: 13.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        final cfg = widget.onStartInterviewConfigured;
                        final cb = widget.onStartInterviewWithMode;
                        if (cfg != null) {
                          cfg(resume, InterviewSessionMode.mockInterview, false);
                        } else if (cb != null) {
                          cb(resume, InterviewSessionMode.mockInterview);
                        } else {
                          widget.onStartInterview(resume);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.record_voice_over_rounded, size: 17),
                      label: const Text(
                        'Voice Mock (8 Qs)',
                        style: TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final cfg = widget.onStartInterviewConfigured;
                        final cb = widget.onStartInterviewWithMode;
                        if (cfg != null) {
                          cfg(resume, InterviewSessionMode.practice30, false);
                        } else if (cb != null) {
                          cb(resume, InterviewSessionMode.practice30);
                        } else {
                          widget.onStartInterview(resume);
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.mic_rounded, size: 17),
                      label: Text(
                        _sessionFocusType == null
                            ? 'Practice 30 Qs'
                            : '30 Qs (${_sessionFocusType!.label})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _sessionFocusType == null
                          ? 'Session 30 Questions (All Types)'
                          : 'Session 30 Questions (${_sessionFocusType!.label} Focus)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _shuffleNewQuestionSet,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.shuffle_rounded, size: 17),
                    label: const Text(
                      'Shuffle 30',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Tap any question to expand answer guide, Tamil tip & code snippet.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              ...resume.questions.map(
                (q) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ResumeQuestionCard(
                    key: ValueKey('session_${q.index}_${q.category}_${q.type.name}'),
                    question: q,
                    displayNumber: q.index + 1,
                    highlightIntro: q.index == 0,
                  ),
                ),
              ),
            ],
            if (widget.pastReports.isNotEmpty) ...<Widget>[
              const SizedBox(height: 22),
              Text(
                'Past Interview Score Reports',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...widget.pastReports.map(
                (report) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => widget.onOpenReport(report),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: report.overallScore >= 70
                                    ? AppColors.emeraldSoft
                                    : AppColors.amberSoft,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${report.overallScore}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: report.overallScore >= 70
                                      ? AppColors.emerald
                                      : AppColors.amberDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    report.detectedRole,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${report.gradeLabel} • ${report.questionReviews.length} answered • ${report.allMistakes.length} mistake(s)',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

(Color, Color, IconData) _questionTypeStyle(ResumeQuestionType type) =>
    switch (type) {
      ResumeQuestionType.introBehavioral => (
        AppColors.primary,
        AppColors.primarySoft,
        Icons.person_outline_rounded,
      ),
      ResumeQuestionType.fundamentals => (
        AppColors.accentBlue,
        AppColors.accentBlueSoft,
        Icons.school_rounded,
      ),
      ResumeQuestionType.architecture => (
        const Color(0xFF7C3AED),
        const Color(0xFFF3E8FF),
        Icons.account_tree_rounded,
      ),
      ResumeQuestionType.apisAndData => (
        const Color(0xFF0284C7),
        const Color(0xFFE0F2FE),
        Icons.cloud_sync_rounded,
      ),
      ResumeQuestionType.functional => (
        AppColors.teal,
        AppColors.tealSoft,
        Icons.rule_folder_rounded,
      ),
      ResumeQuestionType.coding => (
        const Color(0xFF0F172A),
        const Color(0xFFE2E8F0),
        Icons.code_rounded,
      ),
      ResumeQuestionType.realTimeScenario => (
        AppColors.amberDark,
        AppColors.amberSoft,
        Icons.bolt_rounded,
      ),
      ResumeQuestionType.projectDeepDive => (
        AppColors.emerald,
        AppColors.emeraldSoft,
        Icons.work_outline_rounded,
      ),
    };

class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.accentColor = AppColors.primary,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.2,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: accentColor,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? accentColor : AppColors.border,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => onSelected(),
    );
  }
}

class _ResumeQuestionCard extends StatefulWidget {
  const _ResumeQuestionCard({
    super.key,
    required this.question,
    required this.displayNumber,
    this.highlightIntro = false,
  });

  final ResumeInterviewQuestion question;
  final int displayNumber;
  final bool highlightIntro;

  @override
  State<_ResumeQuestionCard> createState() => _ResumeQuestionCardState();
}

class _ResumeQuestionCardState extends State<_ResumeQuestionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final (fg, bg, icon) = _questionTypeStyle(q.type);
    final hasCode = q.codeSnippet.isNotEmpty;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.highlightIntro
                  ? AppColors.emeraldBorder
                  : _expanded
                  ? fg.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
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
                      color: widget.highlightIntro ? AppColors.emeraldSoft : bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          icon,
                          size: 12,
                          color: widget.highlightIntro ? AppColors.emerald : fg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Q${widget.displayNumber} • ${q.type.label}',
                          style: TextStyle(
                            fontSize: 10.6,
                            fontWeight: FontWeight.w800,
                            color: widget.highlightIntro ? AppColors.emerald : fg,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      q.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (q.isResumeGrounded) ...<Widget>[
                    Container(
                      margin: const EdgeInsets.only(right: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Resume',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                  Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: switch (q.difficulty) {
                          'Senior' => const Color(0xFF0F172A),
                          'Basic' => AppColors.emeraldSoft,
                          _ => AppColors.surfaceSoft,
                        },
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        q.difficulty,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: switch (q.difficulty) {
                            'Senior' => Colors.white,
                            'Basic' => AppColors.emerald,
                            _ => AppColors.textSecondary,
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                q.question,
                style: const TextStyle(
                  fontSize: 13.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Text(
                    _expanded
                        ? 'Hide guide'
                        : hasCode
                        ? 'Tap to view answer & code'
                        : 'Tap to view answer guide',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: fg,
                  ),
                ],
              ),
              if (_expanded) ...<Widget>[
                const Divider(height: 16),
                const Text(
                  'Answer Guide',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  q.modelAnswerHint,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tip: ${q.tip}',
                  style: const TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (q.tamilTip.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    q.tamilTip,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                if (q.followUpQuestion.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Row(
                          children: <Widget>[
                            Icon(
                              Icons.question_answer_rounded,
                              size: 13,
                              color: AppColors.amberDark,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Interviewer Follow-Up Probe',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amberDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          q.followUpQuestion,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (hasCode) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 6, 6, 2),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.terminal_rounded,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'Code Reference',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: q.codeSnippet),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Code copied to clipboard'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFE2E8F0),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                ),
                                icon: const Icon(Icons.copy_rounded, size: 12),
                                label: const Text(
                                  'Copy',
                                  style: TextStyle(fontSize: 10.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                          child: SelectableText(
                            q.codeSnippet,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.2,
                              height: 1.45,
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeAnalysisCard extends StatelessWidget {
  const _ResumeAnalysisCard({required this.resume});
  final ParsedResume resume;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.verified_rounded,
                color: AppColors.emerald,
                size: 19,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  resume.fileName,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emerald,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            resume.detectedRole,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${resume.candidateName} • ${resume.experienceSummary} • ${resume.seniority.label}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (resume.skills.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: resume.skills
                  .map(
                    (skill) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentBlueSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        skill,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (resume.detectedDomains.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              'Detected Workflow Domains',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: resume.detectedDomains
                  .map(
                    (domain) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tealSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        domain,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (resume.projects.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Detected Projects (${resume.projects.length})',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            ...resume.projects.map(
              (proj) => Text(
                '• $proj',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          if (resume.resumeClaims.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              'Resume Claims to Defend',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: resume.resumeClaims
                  .map(
                    (claim) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        claim,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberDark,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
