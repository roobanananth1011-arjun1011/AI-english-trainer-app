import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/resume_models.dart';
import '../../data/repositories/curriculum_storage_repository.dart';
import '../../services/resume_analyzer_service.dart';

/// Extra menu tab: Upload PDF/TXT or paste a resume, analyze skills/projects,
/// preview 30 tailored interview questions (Q1 ALWAYS Self Intro, Q2–Q30 fresh
/// each session), start live voice interview, and inspect past score reports.
class ResumeInterviewScreen extends StatefulWidget {
  const ResumeInterviewScreen({
    super.key,
    required this.userName,
    required this.pastReports,
    required this.onStartInterview,
    required this.onOpenReport,
    this.curriculumStorage,
  });

  final String userName;
  final List<ResumeInterviewReport> pastReports;
  final ValueChanged<ParsedResume> onStartInterview;
  final ValueChanged<ResumeInterviewReport> onOpenReport;
  final CurriculumStorageRepository? curriculumStorage;

  @override
  State<ResumeInterviewScreen> createState() => _ResumeInterviewScreenState();
}

class _ResumeInterviewScreenState extends State<ResumeInterviewScreen> {
  final TextEditingController _pasteController = TextEditingController();
  ParsedResume? _parsedResume;
  Set<String> _usedKeys = <String>{};
  bool _isParsing = false;
  bool _showPasteBox = false;
  String? _error;

  static const String _sampleResumeText = '''
Rahul Kumar
Flutter Developer • 3 years of experience
Skills: Flutter, Dart, Firebase, Cloud Firestore, REST API, BLoC, Git, CI/CD, Agile
Projects:
- Kavya AI English Partner: Built real-time speech-to-speech calling app using WebSocket and Flutter.
- Healthcare Booking App: Developed appointment tracking, push alerts, and offline caching.
Experience:
- Senior Mobile Engineer at TechLabs (2023 - Present): Led Flutter architecture and reduced crash rates by 35%.
Education:
B.E. Computer Science and Engineering, Anna University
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
      );
      _showPasteBox = false;
    });
  }

  Future<void> _shuffleNewQuestionSet() async {
    final existing = _parsedResume;
    if (existing == null) return;
    // Exclude both historic questions and the current 29 non-Self-Intro items.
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
      _usedKeys = usedKeys;
      _parsedResume = ResumeAnalyzerService.regenerateQuestions(
        existing,
        excludedQuestionKeys: usedKeys,
      );
    });
  }

  void _openFullBankSheet(ParsedResume resume) {
    final bank = resume.questionBank.isNotEmpty
        ? resume.questionBank
        : resume.questions;
    var query = '';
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
            if (query.trim().isEmpty) return true;
            final lower = query.toLowerCase();
            return q.question.toLowerCase().contains(lower) ||
                q.category.toLowerCase().contains(lower);
          }).toList();
          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollController) => Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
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
                        'Full ${bank.length}-Question Resume Bank',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (v) => setModalState(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Search skills, projects, STAR, HR...',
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
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final q = filtered[idx];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '#${q.index + 1} • ${q.category}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              q.question,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
              'Upload your resume → Q1 Self Intro → Tailored Q&A → Overall Score & Mistakes',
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
                              'Supports PDF & TXT • Works offline on device',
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _analyzePastedText(
                        _sampleResumeText,
                        fileName: 'Sample_Flutter_Resume.txt',
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE0DAFF),
                        padding: EdgeInsets.zero,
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
                            '${resume.questionBank.length}-Question Bank Ready',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Shuffles 30 per session • ${resume.questionBank.skip(1).where((q) => !_usedKeys.contains(ResumeAnalyzerService.questionKey(q))).length} unseen left',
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
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => widget.onStartInterview(resume),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.mic_rounded),
                  label: Text(
                    'Start Interview (${resume.questions.length} Questions • Q1 Self Intro)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Session 30 Questions (Q1 Self Intro)',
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
              const SizedBox(height: 8),
              ...resume.questions.map(
                (q) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: q.index == 0
                            ? AppColors.emeraldBorder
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
                                color: q.index == 0
                                    ? AppColors.emeraldSoft
                                    : AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Q${q.index + 1} • ${q.category}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: q.index == 0
                                      ? AppColors.emerald
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          q.question,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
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
            '${resume.candidateName} • ${resume.experienceSummary}',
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
        ],
      ),
    );
  }
}
