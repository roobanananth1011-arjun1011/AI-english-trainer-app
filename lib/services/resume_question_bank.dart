import '../data/models/resume_models.dart';
import 'basic_flutter_questions.dart';
import 'senior_flutter_questions.dart';

/// Generates a strictly deduplicated **150-question multi-type interview bank**
/// dynamically tailored to ANY uploaded or pasted resume PDF/TXT.
///
/// Covers all 8 interview question types:
/// - **Intro & HR** (`introBehavioral`) — Q1 ALWAYS Self-Intro + claims checks
/// - **Fundamentals** (`fundamentals`) — stack-specific core concepts
/// - **Architecture** (`architecture`) — state management, layers, DI, testing
/// - **APIs & DB** (`apisAndData`) — networking, offline sync, DB, cloud/FCM
/// - **Functional** (`functional`) — domain workflows, RBAC, edge cases
/// - **Coding** (`coding`) — practical code/debug/SQL tasks WITH code snippets
/// - **Real-Time** (`realTimeScenario`) — production incidents & trade-offs
/// - **Project** (`projectDeepDive`) — deep probes on parsed resume projects
class ResumeQuestionBank {
  const ResumeQuestionBank._();

  static const int totalBankSize = 150;

  static ResumeInterviewQuestion buildSelfIntro({
    required String role,
    required String experienceSummary,
    required List<String> skills,
  }) {
    final top = skills.take(4).join(', ');
    final skillLine = top.isNotEmpty ? top : role;
    return ResumeInterviewQuestion(
      index: 0,
      category: 'Self Intro',
      type: ResumeQuestionType.introBehavioral,
      difficulty: 'Core',
      question:
          "Hi! Let's start with your self-introduction. Tell me about yourself, your background as a $role, and what excites you about this role.",
      focusKeyword: role,
      tip: 'Use Present → Past → Future: current role & stack, one concrete project impact, and why this role.',
      tamilTip:
          'முதலில் தற்போதைய பணி/தொழில்நுட்பம், பிறகு ஒரு முக்கிய திட்ட சாதனை, இறுதியில் அடுத்த இலக்கு என 3 வரியில் கூறுங்கள்.',
      modelAnswerHint:
          'I am a $role with $experienceSummary, working primarily with $skillLine. I focus on clean architecture, reliable API/database workflows, and shipping stable releases, and I am looking to take on deeper technical ownership.',
    );
  }

  static List<ResumeInterviewQuestion> generate150({
    required String role,
    required List<String> skills,
    required List<String> projects,
    required String experienceSummary,
    required List<String> experienceHighlights,
    required String education,
    List<String> domains = const <String>[],
    List<String> claims = const <String>[],
    ResumeSeniority seniority = ResumeSeniority.mid,
    double yearsOfExperience = 0,
  }) {
    final lowerSkills = skills.map((s) => s.toLowerCase()).toSet();
    final lowerDomains = domains.map((d) => d.toLowerCase()).toSet();
    final lowerRole = role.toLowerCase();

    bool hasAny(Iterable<String> keys) =>
        keys.any((k) => lowerSkills.contains(k.toLowerCase()));

    final isFlutter = hasAny(<String>['flutter', 'dart']) ||
        lowerRole.contains('flutter');
    final isAndroid = hasAny(<String>['android', 'kotlin', 'room', 'workmanager', 'jetpack compose']) ||
        lowerRole.contains('mobile');
    final isWebFrontend = hasAny(<String>['react', 'next.js', 'angular', 'vue', 'javascript', 'typescript', 'html', 'css']);
    final isBackend = hasAny(<String>['node.js', 'express', 'python', 'django', 'fastapi', 'flask', 'spring boot', 'c#', '.net', 'go']);
    final isJavaOnly = hasAny(<String>['java']) && !isFlutter && !isAndroid;
    final hasSql = hasAny(<String>['sql', 'sqlite', 'floor', 'room', 'mysql', 'postgresql', 'drift']);

    final skillList = skills.isNotEmpty
        ? skills
        : <String>[role, 'Problem Solving', 'Teamwork', 'Testing', 'Communication', 'Design'];
    String sk(int i) => skillList[i % skillList.length];

    final projectList = projects.isNotEmpty
        ? projects
        : <String>[
            'your most recent project',
            'your flagship portfolio project',
            'a challenging team project',
          ];
    String pj(int i) {
      final raw = projectList[i % projectList.length];
      return raw.length > 72 ? '${raw.substring(0, 72)}...' : raw;
    }

    final expList = experienceHighlights.isNotEmpty
        ? experienceHighlights
        : <String>[
            '$experienceSummary as a $role',
            'your recent role delivering production features',
          ];
    String ex(int i) {
      final raw = expList[i % expList.length];
      return raw.length > 80 ? '${raw.substring(0, 80)}...' : raw;
    }

    final formattedYears = yearsOfExperience % 1 == 0
        ? '${yearsOfExperience.toInt()}'
        : '$yearsOfExperience';
    final yearsLabel = seniority == ResumeSeniority.senior
        ? (yearsOfExperience >= 5 ? '$formattedYears+ years' : '6+ years')
        : seniority == ResumeSeniority.basic
        ? (yearsOfExperience > 0 ? '$formattedYears yrs' : '0–2 yrs')
        : (yearsOfExperience >= 1 ? '$formattedYears+ years' : 'Mid-level');
    final selfIntro = seniority == ResumeSeniority.senior
        ? SeniorFlutterQuestions.buildSeniorSelfIntro(
            role: role,
            yearsLabel: yearsLabel,
            experienceSummary: experienceSummary,
            skills: skillList,
            leadProject: pj(0),
          )
        : buildSelfIntro(
            role: role,
            experienceSummary: experienceSummary,
            skills: skillList,
          );

    final buckets = <ResumeQuestionType, List<ResumeInterviewQuestion>>{
      for (final type in ResumeQuestionType.values)
        type: <ResumeInterviewQuestion>[],
    };
    final seenQuestions = <String>{
      selfIntro.question.toLowerCase().trim(),
    };
    final seenKeys = <String>{
      '${selfIntro.category.toLowerCase()}|${selfIntro.question.toLowerCase().trim()}',
    };

    void addQ({
      required ResumeQuestionType type,
      required String category,
      required String question,
      required String focus,
      required String tip,
      required String tamilTip,
      required String answer,
      String code = '',
      String difficulty = 'Mid',
      String followUp = '',
      bool isResumeGrounded = false,
    }) {
      final normQ = question.toLowerCase().trim();
      final key = '${category.toLowerCase()}|$normQ';
      if (!seenQuestions.add(normQ) || !seenKeys.add(key)) {
        return;
      }
      buckets[type]!.add(
        ResumeInterviewQuestion(
          index: 0,
          category: category,
          type: type,
          question: question,
          focusKeyword: focus,
          tip: tip,
          tamilTip: tamilTip,
          modelAnswerHint: answer,
          codeSnippet: code,
          difficulty: difficulty,
          followUpQuestion: followUp,
          isResumeGrounded: isResumeGrounded,
        ),
      );
    }

    // Populate **Basic (0–2y)** and/or **Senior (6+y)** Flutter & Dart packs
    // BEFORE Mid templates so the chosen tier owns the top slots!
    if (seniority == ResumeSeniority.basic ||
        seniority == ResumeSeniority.all) {
      BasicFlutterQuestions.populate(
        addQ: addQ,
        pj: pj,
        isFlutter: isFlutter,
      );
    }
    if (seniority == ResumeSeniority.senior ||
        seniority == ResumeSeniority.all) {
      SeniorFlutterQuestions.populate(
        addQ: addQ,
        role: role,
        yearsLabel: yearsLabel,
        sk: sk,
        pj: pj,
        ex: ex,
        allProjects: projects,
        lowerSkills: lowerSkills,
        claims: claims,
        isFlutter: isFlutter,
        isAndroid: isAndroid,
      );
    }

    // =========================================================================
    // 1. INTRO, BEHAVIOURAL & RESUME CLAIMS (target 15 + Q1 Self Intro = 16)
    // =========================================================================
    for (final claim in claims.take(3)) {
      addQ(
        type: ResumeQuestionType.introBehavioral,
        category: 'Claim Check',
        difficulty: 'Senior',
        question:
            'Your resume mentions "$claim". Can you break down exactly what you personally owned behind that number?',
        focus: claim,
        tip: 'Distinguish team results from your direct contribution and avoid inflating metrics.',
        tamilTip:
            '"$claim" என்ற எண்ணிக்கையில் உங்கள் நேரடிப் பங்களிப்பு என்ன என்பதை நேர்மையாக விளக்குங்கள்.',
        answer:
            'State the exact baseline, your personal modules (UI, API, DB, release), how the metric was measured, and one concrete challenge you solved.',
      );
    }

    final introItems = <(String, String, String, String, String, String)>[
      ('Experience', 'Looking at "${ex(0)}" as a $role, what daily responsibilities do you personally own end to end?', role, 'Mention requirements, coding, testing, debugging, and release.', 'தேவை புரிதலிலிருந்து ரிலீஸ் வரை உங்கள் தினசரி பொறுப்புகளைக் கூறுங்கள்.', 'I take features from API contract review through UI, state management, local persistence, testing, bug triage, and release support.'),
      ('Strongest Skills', 'Between ${sk(0)}, ${sk(1)}, and ${sk(2)}, which one are you strongest in today, and how do you prove it?', sk(0), 'Pick one lead skill and cite a concrete production example.', 'வலுவான ஒரு திறனைத் தேர்ந்தெடுத்து, உண்மையான திட்ட உதாரணத்துடன் கூறுங்கள்.', 'My strongest area is ${sk(0)}; I apply it with clean boundaries, proper error handling, and testable code in production.'),
      ('Career Move', 'Why are you looking for a change right now, and what kind of engineering culture helps you grow fastest?', 'growth', 'Keep it positive—focus on growth, architecture, and ownership.', 'பழைய நிறுவனத்தைப் பற்றி குறை சொல்லாமல், அடுத்த வளர்ச்சி இலக்கை முன்னிலைப்படுத்துங்கள்.', 'I am grateful for my hands-on experience and want deeper architecture ownership, stronger code reviews, and larger product scale.'),
      ('Why Hire You', 'Why should we choose you for this $role position over other candidates with similar years of experience?', role, 'Differentiate with real workflow depth rather than toy apps.', 'சாதாரண sample app அல்லாமல், உங்கள் உண்மையான production அனுபவத்தைச் சொல்லுங்கள்.', 'I ship real enterprise workflows end to end—UI, API integration, offline reliability, debugging, and release coordination with backend and QA.'),
      ('Biggest Strength', 'What is your biggest engineering strength, and how does it show up in "${pj(0)}"?', 'strength', 'Pair the trait with one specific feature or bug win.', 'ஒரு பலத்தை உங்கள் திட்ட உதாரணத்துடன் இணைத்துக் கூறுங்கள்.', 'My strength is breaking complex requirements into modular, testable pieces—keeping screens, business rules, and data layers clean.'),
      ('Growth Area', 'What honest technical weakness or skill gap are you actively improving right now?', 'weakness', 'Name a real gap plus concrete weekly action you take.', 'ஒரு உண்மையான மேம்படுத்த வேண்டிய பகுதியையும், எடுக்கும் முயற்சியையும் சொல்லுங்கள்.', 'I am sharpening automated testing depth, performance profiling, and system design trade-offs by reviewing metrics after each release.'),
      ('Tight Deadlines', 'Tell me about handling a tight deadline without silently skipping edge-case testing.', 'deadline', 'Explain scoping, risk flagging, and critical-path validation.', 'நேரம் குறையும் போது முக்கிய flow-களைப் பாதுகாத்து எவ்வாறு முடித்தீர்கள் எனக் கூறுங்கள்.', 'I clarify acceptance criteria early, split tasks into milestones, flag blockers before sprint end, and test critical user paths first.'),
      ('Collaboration', 'How do you collaborate with backend developers and UI/UX designers to avoid last-minute rework?', 'collaboration', 'Mention API contracts, error/loading states, and early edge-case checks.', 'API ஒப்பந்தம், error/loading நிலைகளை முதலிலேயே பேசும் பழக்கத்தை விளக்குங்கள்.', 'I confirm request/response schemas, error codes, and empty/loading states upfront so frontend and backend stay aligned before coding.'),
      ('Conflict Resolution', 'Tell me about a technical disagreement with a teammate and how you resolved it calmly.', 'conflict', 'Focus on objective trade-offs, benchmarks, and shared goals.', 'தனிப்பட்ட கருத்தை விட, தரவும் திட்ட நலனும் அடிப்படையில் தீர்த்ததைக் கூறுங்கள்.', 'We compared both options against maintainability, delivery time, and testability, ran a quick prototype, and agreed on the simpler reliable choice.'),
      ('Mistake Learned', 'Share a production mistake you made and the safeguard you added afterward so it never repeated.', 'mistake', 'Own it clearly—focus 70% on the fix and prevention.', 'தவறை ஒப்புக்கொண்டு, அதைத் தடுக்க சேர்த்த புதிய பாதுகாப்பை விளக்குங்கள்.', 'After an edge-case crash slipped into a build, I added strict null/error handling, a regression test, and a release-mode smoke checklist.'),
      ('Ownership', 'Describe a moment you stepped outside your usual task list to unblock a release or team goal.', 'ownership', 'Show proactive ownership without criticizing teammates.', 'உங்கள் பகுதிக்கு வெளியேயும் சென்று குழுவை உதவிய நிகழ்வைக் கூறுங்கள்.', 'I traced an API mismatch using Postman and logs, documented the exact payload diff, and helped both sides verify the fix quickly.'),
      ('Education Link', 'How has your education ($education) helped you tackle practical $role problems?', 'education', 'Connect CS/foundation concepts (DSA, DBMS, OOP) to real tasks.', 'படிப்பில் கற்ற அடிப்படைகளை நடைமுறை வேலைகளுடன் இணைத்துக் கூறுங்கள்.', 'Strong fundamentals in OOP, data structures, and relational databases help me debug performance issues and design clean schemas.'),
      ('Prioritization', 'When three urgent bugs and a feature task land on Monday morning, how do you prioritize?', 'prioritize', 'Use severity, user impact, data-loss risk, and workarounds.', 'பயனர் பாதிப்பு மற்றும் data-loss அபாயத்தின் அடிப்படையில் வரிசைப்படுத்துங்கள்.', 'I fix crashes, security, and blocked core workflows first, communicate trade-offs to stakeholders, then schedule lower-impact UI tweaks.'),
      ('Future Vision', 'Where do you see yourself growing technically over the next 2–3 years as a $role?', 'goals', 'Aim toward senior ownership, architecture, mentoring, and reliability.', 'அடுத்த 2–3 ஆண்டுகளில் senior engineer மற்றும் வழிகாட்டியாக வளரும் இலக்கைக் கூறுங்கள்.', 'I want to lead end-to-end mobile architecture decisions, raise automated testing standards, and mentor junior developers.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in introItems) {
      addQ(
        type: ResumeQuestionType.introBehavioral,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Core',
      );
    }

    // =========================================================================
    // 2. FUNDAMENTALS — STACK-TAILORED CORE CONCEPTS (target 20)
    // =========================================================================
    if (isFlutter) {
      final flutterFund = <(String, String, String, String, String, String)>[
        ('Flutter Trees', 'Explain Flutter’s Widget, Element, and RenderObject trees—and where BuildContext actually sits.', 'BuildContext', 'Say clearly that Element IS the BuildContext.', 'Widget மாறாத அமைப்பு, Element தான் BuildContext, RenderObject அளவு/வரைதல் செய்யும்.', 'Widgets are immutable configs; Elements hold lifecycle state and act as BuildContext; RenderObjects compute layout constraints and paint. Flutter reconciles widgets by runtimeType + key.'),
        ('Event Loop', 'Dart is single-threaded per isolate. Explain Event Queue vs Microtask Queue priority.', 'event loop', 'Microtasks ALWAYS drain completely before the next event-queue task.', 'Event Queue-க்கு முன் Microtask Queue முழுவதும் முடிவடையும் என்பதை விளக்குங்கள்.', 'Synchronous code runs first, then all queued microtasks (Future.microtask/scheduleMicrotask), and only then FIFO event-queue callbacks (Future, timers, I/O).'),
        ('const vs final', 'Beyond "compile-time vs runtime", why does `const` improve rebuild performance in Flutter?', 'const', 'Mention identical() short-circuiting during Element updates.', 'rebuild-இன் போது identical() மூலம் Flutter ஒப்பீட்டைத் தவிர்க்கும் எனக் கூறுங்கள்.', '`final` is assigned once at runtime. `const` canonicalizes instances at compile time so Flutter checks `identical(oldWidget, newWidget)` and skips rebuilding that subtree.'),
        ('Keys Deep Dive', 'When do you actually NEED `ValueKey`, `ObjectKey`, `UniqueKey`, or `GlobalKey`—and why avoid overusing `GlobalKey`?', 'Keys', 'Explain stateful list reordering and GlobalKey cost.', 'வரிசை மாறும் பட்டியலில் state குழப்பத்தைத் தவிர்க்க Keys அவசியம்.', 'Keys keep Element/State attached to the right item when list items move or get removed. Avoid `GlobalKey` widely because it is expensive and breaks widget encapsulation.'),
        ('Widget Lifecycle', 'Compare `didChangeDependencies` vs `didUpdateWidget` in a StatefulWidget.', 'lifecycle', 'InheritedWidget change vs parent passing new widget config.', 'InheritedWidget மாறினால் didChangeDependencies; parent புதிய input அனுப்பினால் didUpdateWidget.', '`didChangeDependencies` fires when an InheritedWidget (Theme/MediaQuery/Provider) changes. `didUpdateWidget` fires when the parent rebuilds with a new widget instance of the same type.'),
        ('async vs CPU', 'Why can an `async` / `await` function still freeze the Flutter UI at 60 FPS?', 'isolate', 'async prevents blocking during I/O wait, NOT heavy CPU loops.', 'I/O காத்திருப்புக்கு மட்டுமே async உதவும்; அதிக CPU வேலைக்கு Isolate தேவை.', 'Both run on the main UI isolate. Large JSON decoding or image loops starve frame rendering until moved off the main isolate via `Isolate.run` or Dio BackgroundTransformer.'),
        ('Dart 3', 'How do Dart 3 `sealed` classes, records, and pattern matching make BLoC or Result types safer?', 'Dart 3', 'Highlight compile-time exhaustive switch checks.', 'sealed class + switch மூலம் விடுபட்ட state-ஐ compiler பிடித்துவிடும்.', '`sealed` classes restrict subtypes to the same library so the compiler enforces exhaustive `switch` handling for every state or failure—preventing forgotten UI states.'),
        ('Null Safety', 'What is the hidden production risk of `late` and `!` in Dart null-safe code?', 'null safety', 'Runtime LateInitializationError / null-check crash.', 'late மற்றும் ! தவறினால் runtime crash ஏற்படும்; nullable + fallback சிறந்தது.', '`!` and `late` shift checks from compile time to runtime. Prefer non-nullable defaults, `?` safe access, or constructor injection instead of risky force-unwraps.'),
        ('Future vs Stream', 'When would you choose a `Stream` over a `Future`—and what must you always remember about subscriptions?', 'Stream', 'Single result vs sequence over time + cancel in dispose.', 'தொடர்ச்சியான தரவுக்கு Stream; எப்போதும் dispose-இல் cancel செய்ய வேண்டும்.', 'Use `Future` for one-shot HTTP calls and `Stream` for connectivity, live DB updates, or search inputs. Always cancel `StreamSubscription` in `dispose()` (or use StreamBuilder/Bloc).'),
        ('BuildContext Bug', 'Why does `ScaffoldMessenger.of(context)` fail right inside the same `build()` above `Scaffold` or after `await`?', 'context', 'Lookup walks UP the tree; after await widget may be unmounted.', 'Scaffold-க்கு மேலுள்ள context அல்லது await-க்குப் பின் unmounted context பிழை தரும்.', 'Context lookup searches ancestor widgets only, so you need a descendant context below `Scaffold` (e.g., `Builder`). After `await`, guard with `if (!mounted) return;`.'),
        ('Isolate Limits', 'What objects CANNOT be passed across `Isolate.run`, and how do isolates communicate?', 'Isolate', 'Mention isolated memory heaps and message passing.', 'BuildContext, DB connection, Socket போன்றவற்றை Isolate-க்கு அனுப்ப முடியாது.', 'Isolates do not share mutable memory; they communicate via message passing. Never capture `BuildContext`, open sockets, DB handles, or non-sendable native objects.'),
        ('Hot Reload Limits', 'When does Hot Reload fail and force a Hot Restart or full rebuild?', 'hot reload', 'initState, main(), static/global init, native plugins.', 'initState, native code, enum/class shape மாற்றங்களில் Hot Restart/rebuild தேவை.', 'Changes to `main()`, `initState()`, global/static initializers, native Kotlin/Swift plugins, or new assets require a hot restart or full native rebuild.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in flutterFund) {
        addQ(
          type: ResumeQuestionType.fundamentals,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Mid',
        );
      }
    }

    if (isAndroid) {
      final androidFund = <(String, String, String, String, String, String)>[
        ('Android Lifecycle', 'What happens to an `Activity` and `ViewModel` during a screen rotation vs OS process death?', 'ViewModel', 'ViewModel survives config change, NOT process death (use SavedStateHandle).', 'rotation-இல் ViewModel தங்கும்; process death-இல் SavedStateHandle தேவை.', '`Activity` recreates on rotation while `ViewModel` survives. On process death both are destroyed, so restore minimal UI state/IDs using `SavedStateHandle`.'),
        ('Flow vs LiveData', 'Compare `StateFlow`, `SharedFlow`, and `LiveData`—and why use `repeatOnLifecycle`?', 'StateFlow', 'Hot state vs one-shot events + stopping collection in background.', 'பின்னணியில் collection நிறுத்த repeatOnLifecycle(STARTED) அவசியம்.', '`StateFlow` holds the latest state and replays it; `SharedFlow` fits one-shot events (snackbars/navigation). Collecting inside `repeatOnLifecycle(STARTED)` avoids background work and leaks.'),
        ('Coroutines', 'How do `Dispatchers.Main`, `IO`, and `Default` differ—and why must you rethrow `CancellationException`?', 'coroutines', 'UI vs blocking I/O vs CPU work; swallowing cancellation breaks structured concurrency.', 'IO-க்கும் CPU-க்கும் சரியான Dispatcher; CancellationException-ஐ மறைக்கக் கூடாது.', 'Use `Main` for UI, `IO` for network/Room disk calls, and `Default` for heavy parsing/sorting. Swallowing `CancellationException` prevents parent scopes from cancelling properly.'),
        ('RecyclerView', 'Why does `DiffUtil` + `ListAdapter` beat `notifyDataSetChanged()` on large lists?', 'DiffUtil', 'Computes minimal item animations/updates off the main thread.', 'notifyDataSetChanged முழு பட்டியலையும் மீண்டும் வரையும்; DiffUtil மாறியதை மட்டும் புதுப்பிக்கும்.', '`notifyDataSetChanged()` forces a full rebind with zero animations. `ListAdapter` uses `AsyncListDiffer` to compute minimal diffs on a background thread using stable IDs.'),
        ('Kotlin Types', 'When do you choose `data class` vs `sealed class` vs `object` in Kotlin?', 'Kotlin', 'Value models vs closed UI/result hierarchies vs singleton state.', 'மாதிரிகளுக்கு data class, UI/result நிலைகளுக்கு sealed class, singleton-க்கு object.', 'Use `data class` for DTOs/entities, `sealed class`/`sealed interface` for exhaustive UI or API result states, and `object` for stateless singletons like `Loading`.'),
        ('R8 / ProGuard', 'Why does a Retrofit + Gson Android app work in Debug but crash with missing fields in Release?', 'R8', 'R8 shrinks/obfuscates reflection-accessed DTO fields without @Keep rules.', 'Release build-இல் R8 model class-களை மாற்றாமல் தடுக்க @Keep/proguard rules தேவை.', 'R8 obfuscates/strips fields accessed via reflection. Add `@Keep`, `@SerializedName`, or `-keep` rules, or prefer compile-time adapters like Moshi/Kotlinx Serialization.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in androidFund) {
        addQ(
          type: ResumeQuestionType.fundamentals,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Mid',
        );
      }
    }

    if (isWebFrontend) {
      final webFund = <(String, String, String, String, String, String)>[
        ('Web Event Loop', 'Explain JavaScript’s call stack, microtask queue (Promises), and macrotask queue (`setTimeout`).', 'event loop', 'Synchronous → Promises → setTimeout.', 'முதலில் sync, பிறகு Promise microtasks, இறுதியில் setTimeout.', 'JS drains the synchronous stack first, executes all queued Promise microtasks, and only then runs the next macrotask like `setTimeout`.'),
        ('DOM & Keys', 'Why does using array index as a `key` in React/list UI cause subtle input bugs?', 'keys', 'Deleting or sorting shifts indices and reuses wrong component state.', 'index-ஐ key ஆக வைத்தால், delete/reorder-இல் தவறான state இணைந்துவிடும்.', 'Stable domain IDs ensure framework reconciliation tracks the right row state when items are inserted, deleted, or reordered.'),
        ('Effect Cleanup', 'What breaks when an async `useEffect` fetch lacks cleanup or an `AbortController`?', 'cleanup', 'Race conditions and updates on unmounted/stale state.', 'பழைய fetch response புதியதை மேலெழுதாமல் இருக்க AbortController தேவை.', 'Rapid prop/query changes can resolve out of order. Cancelling stale requests via `AbortController` prevents stale overwrites and wasted work.'),
        ('Type Safety', 'Compare TypeScript `interface` vs `type` and how discriminated unions prevent impossible states.', 'TypeScript', 'Union narrowing guarantees valid fields per status.', 'discriminated union மூலம் தவறான state கலவையைத் தவிர்க்கலாம்.', 'Discriminated unions (`{ status: "ok", data } | { status: "err", message }`) let the compiler narrow types cleanly without optional-field guesswork.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in webFund) {
        addQ(
          type: ResumeQuestionType.fundamentals,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Mid',
        );
      }
    }

    if (isBackend || isJavaOnly) {
      final backendFund = <(String, String, String, String, String, String)>[
        ('REST Methods', 'Explain idempotency across `GET`, `POST`, `PUT`, `PATCH`, and `DELETE`.', 'idempotency', 'Repeating PUT/DELETE gives same final state; POST is non-idempotent.', 'மீண்டும் அனுப்பினால் ஒரே முடிவு வந்தால் idempotent; POST-க்கு idempotency key தேவை.', '`GET`, `PUT`, and `DELETE` should be idempotent. `POST` creates resources so retries risk duplicates unless protected by an idempotency key.'),
        ('HTTP Codes', 'When should an API return `401` vs `403` vs `409` vs `422` vs `429`?', 'HTTP codes', 'Unauthenticated vs forbidden vs conflict vs validation vs rate limit.', '401 auth இல்லை, 403 அனுமதி இல்லை, 409 மோதல், 422 validation, 429 limit.', '`401` = missing/expired auth; `403` = authenticated but forbidden; `409` = version/duplicate conflict; `422` = semantic validation error; `429` = rate-limited.'),
        ('N+1 Query', 'What is the N+1 query problem and how do you fix it cleanly?', 'N+1', '1 parent query + N child queries → JOIN or eager batch load.', 'ஒவ்வொரு வரிக்கும் தனி query போவதை JOIN/batch loading மூலம் நிறுத்தலாம்.', 'Fetching a list then querying each child row individually multiplies round-trips. Fix with SQL `JOIN`, `IN (...)` batch query, or ORM eager loading.'),
        ('ACID & Locks', 'Explain ACID transactions and why optimistic locking beats pessimistic locks for web/mobile APIs.', 'ACID', 'No row locks held during user think time; version column detects conflicts.', 'நீண்ட lock தவிர்க்க version column கொண்ட optimistic locking சிறந்தது.', 'Transactions keep multi-step writes atomic and consistent. Optimistic locking compares a `version` column on UPDATE, avoiding deadlocks and long-held DB locks.'),
        ('Memory & GC', 'How do Java/Node/Python garbage collectors work, and how can a managed language still leak memory?', 'memory leak', 'Strong references in static maps, caches, or unclosed listeners.', 'static cache அல்லது மூடாத listener மூலம் GC-யிலும் memory leak ஆகும்.', 'Even with GC, holding references in static collections, unbounded caches, timers, or event listeners prevents objects from being reclaimed.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in backendFund) {
        addQ(
          type: ResumeQuestionType.fundamentals,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Mid',
        );
      }
    }

    // Universal skill-grounded fundamentals to fill smoothly to 20
    final fundFill = <String>[
      'Explain the core trade-off that makes {s} a strong fit for production work—and when you would skip it.',
      'What common mistake do developers make with {s}, and what habit helps you catch it early?',
      'Compare synchronous vs asynchronous execution in the context of {s}.',
      'What core concept in {s} took you the longest to master, and how do you explain it simply today?',
      'How do immutability and predictable state reduce bugs when building with {s}?',
      'What built-in diagnostic or profiling tool do you reach for first when debugging {s}?',
      'How do you keep {s} modules small, cohesive, and easy for a new teammate to understand?',
      'Explain time and space complexity trade-offs for a hot path you wrote using {s}.',
      'Why is separating business rules from framework code important when using {s}?',
      'How does memory management behave inside {s}, and what causes unexpected pauses or leaks?',
      'What key breaking change or modern feature in {s} improved your workflow most recently?',
      'How do you verify assumptions in {s} before writing hundreds of lines of code?',
    ];
    for (var i = 0; i < fundFill.length && buckets[ResumeQuestionType.fundamentals]!.length < 20; i++) {
      final skill = sk(i);
      addQ(
        type: ResumeQuestionType.fundamentals,
        category: 'Core Concepts',
        focus: skill,
        question: fundFill[i].replaceAll('{s}', skill),
        tip: 'Anchor theory with a concrete example from your actual codebase.',
        tamilTip: '$skill பற்றிய கருத்தை உங்கள் உண்மையான திட்ட உதாரணத்துடன் விளக்குங்கள்.',
        answer: 'Define the concept in one crisp line, explain why it matters in production, and cite one trade-off or pitfall you encountered.',
        difficulty: 'Core',
      );
    }

    // =========================================================================
    // 3. ARCHITECTURE & STATE MANAGEMENT (target 18)
    // =========================================================================
    final archItems = <(String, String, String, String, String, String)>[
      ('Clean Arch', 'Trace the dependency rule across Presentation, Domain, and Data layers. Why must Domain stay pure?', 'Clean Architecture', 'Presentation & Data depend inward on Domain; Domain has zero UI/HTTP imports.', 'Domain layer-இல் Flutter/Dio/Room import இருக்கக் கூடாது; test செய்வது எளிதாகும்.', 'Domain defines entities, repository interfaces, and use cases in pure language code. Data implements interfaces; Presentation calls use cases—so swapping API or DB never breaks business logic.'),
      ('Overkill Check', 'When is full Clean Architecture overkill, and what lighter structure would you choose instead?', 'architecture', 'Senior answer: "It depends" on complexity, team size, and lifespan.', 'சிறிய CRUD app-க்கு எளிய feature folder + Cubit/Repository போதும்.', 'For a 3-screen CRUD app or quick prototype, feature folders + Cubit/ViewModel + Repository ship faster. Reserve full UseCases + abstractions for rule-heavy, long-lived enterprise apps.'),
      ('BLoC vs Cubit', 'When do you choose BLoC over Cubit—and when is Provider/Context enough?', 'BLoC', 'Event traceability & concurrency transformers vs simple method calls.', 'சிக்கலான async flow-க்கு BLoC; எளிய CRUD/form-க்கு Cubit அல்லது Provider.', 'Use Cubit for simple CRUD/form flows. Use BLoC when you need explicit events, auditability, undo/redo, or `bloc_concurrency` transformers (`droppable`, `restartable`). Use Provider for simple DI/shared theme/auth state.'),
      ('Equatable Trap', 'How can `Equatable` silently stop a BLoC or UI from rebuilding when you update a list?', 'Equatable', 'Mutating the same List reference makes `oldState == newState` return true!', 'ஒரே List reference-ஐ மாற்றினால் old == new true ஆகி rebuild நடக்காது.', 'Calling `state.items.add(x)` and emitting the same list instance causes `props` equality to match. Always emit a new list copy (`[...state.items, x]`) or `List.unmodifiable`.'),
      ('Concurrency', 'Compare `concurrent`, `sequential`, `droppable`, and `restartable` event handling with real UI examples.', 'concurrency', 'Submit = droppable, Search = restartable, Ledger write = sequential.', 'Submit பட்டனுக்கு droppable; தேடலுக்கு restartable; வரிசை எழுத்திற்கு sequential.', '`droppable()` prevents double-submit/duplicate QR scans. `restartable()` cancels stale search calls. `sequential()` preserves write ordering. `concurrent()` runs independent loads in parallel.'),
      ('DI Setup', 'How do you organize Dependency Injection across features so unit tests can easily swap mocks?', 'DI', 'Constructor injection + composition root (`get_it`/Hilt/Riverpod).', 'class-க்குள் service-ஐ உருவாக்காமல் constructor வழியாக அனுப்புங்கள்.', 'Construct singletons (HTTP client, DB, storage) in one composition root, bind interfaces to implementations, and pass dependencies through constructors so tests inject mocks cleanly.'),
      ('Repository', 'Why put a Repository interface between your state manager and your API/local database?', 'repository', 'Single source of truth hiding cache vs network complexity.', 'API மற்றும் local DB விவரங்களை UI/BLoC-இலிருந்து மறைக்க Repository உதவும்.', 'The Repository hides whether data comes from REST, cache, or offline queue, maps raw DTOs into domain models, and translates technical exceptions into typed Failures.'),
      ('Error Modeling', 'How do you model Loading, Content, Empty, Partial-Offline, and Error states without boolean flag chaos?', 'state modeling', 'Replace `isLoading + hasError + data` booleans with sealed union states.', 'பல boolean flag-களுக்கு பதில் sealed states பயன்படுத்தினால் தவறான நிலை வராது.', 'Separate booleans allow impossible combinations like `isLoading=true && error!=null`. Model states as a `sealed` hierarchy (`Initial`, `Loading`, `Loaded(data, isStale)`, `Empty`, `Failure`).'),
      ('Rebuild Control', 'How do you prevent an entire complex screen from rebuilding when only one badge counter changes?', 'rebuilds', 'Keep listeners narrow (`BlocSelector`, `buildWhen`, smaller widgets).', 'முழு திரையையும் listen செய்யாமல் தேவையான சிறிய பகுதியை மட்டும் rebuild செய்யுங்கள்.', 'Split large widgets into small components, use `BlocSelector`/`select()` or `buildWhen`, apply `const` constructors, and verify actual rebuild counts in DevTools.'),
      ('Feature Folders', 'Compare Feature-First vs Layer-First folder structure on a 40-screen enterprise app.', 'folders', 'Feature-first scales better for parallel team ownership.', 'பெரிய திட்டங்களில் Feature-First கோப்பு அமைப்பு பராமரிக்க மிகவும் எளிது.', 'Feature-first groups `data/domain/presentation` inside each feature (e.g., `scanner/`, `tickets/`), reducing merge conflicts and keeping related changes side by side.'),
      ('Testing Layers', 'If you have only one hour to add tests to a critical feature, which layer gives the highest ROI?', 'testing', 'Domain rules + BLoC/ViewModel state transitions + key smoke widget test.', 'அதிக பயன் தரும் domain logic மற்றும் state transition test-களுக்கு முன்னுரிமை.', 'Test business validation rules and BLoC/ViewModel state transitions first (fast, deterministic), then add a targeted widget/UI test for critical button guards and error states.'),
      ('Legacy Migration', 'How would you migrate a legacy `setState`/Provider app to Clean Architecture + BLoC without stopping releases?', 'migration', 'Strangler Fig: pilot one vertical slice, never big-bang rewrite.', 'முழு app-ஐயும் நிறுத்தி மாற்றாமல், ஒரு ஒரு feature ஆக மாற்றுங்கள்.', 'Use the Strangler Fig approach: freeze new logic inside widgets, convert one vertical slice cleanly as a template, share core DI/network adapters, and migrate remaining screens incrementally.'),
      ('Navigation', 'How do you keep navigation, back-button rules, deep links, and auth guards cleanly separated from business logic?', 'navigation', 'Declarative routes (`GoRouter`/Navigation Component) listening to auth state.', 'Auth நிலைக்கு ஏற்ப route redirect-ஐ router-இல் வைத்து business logic-ஐ சுத்தமாக வையுங்கள்.', 'Centralize routes in a declarative router with auth redirect guards and deep-link parsing, keeping navigation side effects in UI listeners rather than inside domain classes.'),
      ('Multi-Tenant', 'How would you architect one shared codebase supporting 5 enterprise clients with slight theme/workflow differences?', 'white-label', 'Flavors/build configs + feature flags + themed tokens.', 'ஒரே codebase-ல் flavor, feature flag மற்றும் theme token மூலம் clients-ஐ பிரித்து விடலாம்.', 'Use build flavors (API URL, app ID, icons), injectable theme tokens, and backend-driven feature flags instead of duplicating branches per client.'),
      ('Event Side Effects', 'How do you trigger one-shot side effects (Snackbar, Navigate, Dialog) without re-firing on rebuild?', 'side effects', '`BlocListener` / `SharedFlow` — never trigger inside `build()`!', 'Snackbar/Navigate போன்றவற்றை build()-இல் வைக்காமல் Listener-இல் மட்டும் வைக்கவும்.', 'Keep persistent UI data in state and trigger navigation/toasts inside `BlocListener` (with `listenWhen`) or a one-shot event stream so screen rotation or rebuilds never replay them.'),
      ('Responsive Arch', 'How do you architect layouts cleanly across phone, industrial handheld, tablet, and desktop web?', 'responsive', 'Layout breakpoints + adaptive navigation (bottom bar vs rail/sidebar).', 'fixed pixel தவிர்த்து Constraints மற்றும் adaptive navigation பயன்படுத்துங்கள்.', 'Avoid hardcoded widths/heights; define breakpoint builders using `LayoutBuilder`, switch BottomNavigationBar → NavigationRail/Sidebar on wider screens, and test small 4–5 inch handhelds.'),
      ('DTO vs Entity', 'Why maintain separate Data DTOs and Domain Entities instead of reusing JSON models directly in UI?', 'DTO', 'Insulates UI from backend renames, null quirks, and DB annotations.', 'Backend field பெயர் மாறினாலும் UI பாதிக்கப்படாமல் mapper பாதுகாக்கும்.', 'Server payloads carry snake_case keys, nullable quirks, or SAP codes. Mapping DTO → Entity inside Data layer shields UI and Domain from backend schema changes.'),
      ('Observability', 'How do you structure logging, analytics, and crash reporting behind an abstraction without leaking PII?', 'observability', 'Wrap Crashlytics/analytics in an interface and scrub sensitive fields.', 'Crashlytics-ஐ ஒரு wrapper-க்குள் வைத்து, token/password log ஆகாமல் தடுக்கவும்.', 'Route logs/errors through a telemetry service interface so production disables verbose body logs, scrubs tokens/PII, and attaches non-sensitive breadcrumbs (screen, app version, request ID).'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in archItems) {
      addQ(
        type: ResumeQuestionType.architecture,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Mid',
      );
    }

    // =========================================================================
    // 4. APIS, NETWORKING, PERSISTENCE & CLOUD (target 18)
    // =========================================================================
    final apiItems = <(String, String, String, String, String, String)>[
      ('Client Design', 'How do Dio and Retrofit complement each other—and what belongs in an interceptor vs a repository?', 'Dio', 'Interceptors = cross-cutting headers/auth/logging; Repository = business mapping.', 'Common header/token refresh interceptor-இல்; domain error mapping repository-இல்.', 'Retrofit generates typed endpoint boilerplate on top of Dio (or OkHttp on Android). Put headers, token refresh, and debug logging in interceptors; map DTOs and business rules in repositories.'),
      ('Token Refresh', 'Design a race-condition-safe JWT refresh flow when 5 concurrent requests all return HTTP `401`.', 'JWT', 'Serialize refresh once, check latest stored token, guard retry flag, use separate client.', '5 request 401 ஆனாலும் refresh ஒருமுறை மட்டுமே நடக்க queue/lock அவசியம்.', 'Use `QueuedInterceptor` (Dio) or synchronized OkHttp `Authenticator` with a separate refresh client. Compare failed header vs latest stored token to reuse the fresh token, retry once with a flag, and only log out on refresh `401`/`403`—not offline timeouts.'),
      ('API Errors', 'How do you handle network loss, timeouts, `401`, `409`, `422`, `500`, and malformed JSON separately?', 'error handling', 'Map technical exceptions to typed Failures with clear user actions.', 'ஒவ்வொரு பிழைக்கும் பொருத்தமான பயனர் செய்தியும் retry விருப்பமும் கொடுங்கள்.', 'Distinguish offline (show cache + retry), timeout (warn unknown status on POST), `401` (refresh/re-login), `409` (reload conflict), `422` (show field errors), `5xx` (safe retry), and JSON schema mismatch (log diagnostic safely + friendly fallback).'),
      ('Timeouts', 'How do connect, send, and receive timeouts differ—and why shouldn’t you blindly auto-retry every timed-out POST?', 'timeouts', 'Non-idempotent POST might have already committed on the server!', 'POST timeout-ஐ கண்மூடித்தனமாக retry செய்தால் duplicate record விழலாம்.', 'Connect = TCP handshake; send = upload payload; receive = wait for server response. Blindly retrying a timed-out `POST` can double-post orders unless protected by an idempotency key.'),
      ('Pagination', 'Compare page/offset vs cursor pagination. Which breaks when new records arrive mid-scroll?', 'pagination', 'Offset shifts and duplicates/skips rows; cursor stays stable.', 'புதிய data வரும்போது offset pagination-இல் duplicate வரும்; cursor சிறந்தது.', 'Offset pagination drifts whenever new items are inserted above the current page. Cursor pagination (`afterId`/`updatedAt`) keeps scrolling stable and scales faster on large SQL tables.'),
      ('File Upload', 'How do you upload photos/PDFs with progress, cancellation, retry, and safe size limits?', 'upload', 'Compress client-side, send multipart stream, cancel via CancelToken, rebuild FormData on retry.', 'படத்தை compress செய்து progress + cancel வசதியுடன் multipart அனுப்புங்கள்.', 'Validate MIME/size and compress images first, send multipart with `onSendProgress` and `CancelToken`, and rebuild finalized `FormData` streams before retrying after a failure.'),
      ('Offline Sync', 'Explain the outbox queue pattern for offline-first apps: write path, replay ordering, and retry policy.', 'offline sync', 'Local DB first + FIFO outbox queue + unique idempotency key.', 'முதலில் local DB-இல் சேமித்து, internet வந்ததும் FIFO வரிசையில் sync செய்யுங்கள்.', 'Write both the domain row and an outbox action row inside one transaction with a UUID idempotency key. Replay in FIFO `created_at` order with exponential backoff for transient errors only.'),
      ('Sync Conflicts', 'What are the 4 main conflict-resolution strategies, and which fits enterprise tickets vs notes?', 'conflict', 'Server-wins, client-wins, last-write-wins (timestamp), manual merge / 409 prompt.', 'enterprise workflow-இல் அமைதியாக overwrite செய்யாமல் conflict UI காட்டுவது பாதுகாப்பானது.', 'Simple preferences can use last-write-wins, but multi-user enterprise workflows (tickets, approvals, stock) should use server version checks (`409`) and prompt the user instead of silently overwriting work.'),
      ('DB Selection', 'Compare Floor, Room, Drift, Hive, and raw SQLite. Why pick a relational DB over key-value storage?', 'SQLite', 'Relational schemas, joins, indexes, transactions, migrations.', 'Structured data, query, join, transaction தேவைப்பட்டால் SQLite/Floor/Room சிறந்தது.', 'Room (Android) and Floor (Flutter) provide annotated DAOs over SQLite. Use relational DBs for queries, indexes, and atomic transactions; Drift adds stronger Dart type-safe SQL DSL. Hive fits simple local caches.'),
      ('Migrations', 'What happens if you add a `NOT NULL` column to SQLite/Room/Floor without a proper migration?', 'migration', 'App crashes on upgrade—or worse, destructive fallback wipes unsynced offline data!', 'fallbackToDestructiveMigration production-இல் user offline data-வை அழித்துவிடும்.', 'Missing migration throws schema mismatch crash on upgrade. Always write explicit `Migration(v1, v2)` scripts with default values, test upgrading from real older DB dumps, and never wipe unsynced user tables.'),
      ('Secure Storage', 'Why should JWT tokens NEVER be stored in `SharedPreferences`?', 'security', 'SharedPreferences is plaintext XML/plist; use Keystore/Keychain.', 'Token-களை SharedPreferences-இல் சேமிக்காமல் flutter_secure_storage-இல் வையுங்கள்.', '`SharedPreferences` stores unencrypted plaintext and may be backed up. Store tokens in `flutter_secure_storage` (Android Keystore / iOS Keychain) and disable unsafe backups.'),
      ('DB Indexing', 'A local SQLite query filtering 50,000 tickets by `status` and `sla_due_ms` is slow. How do you speed it up?', 'index', 'Add composite index matching WHERE + ORDER BY; inspect with EXPLAIN QUERY PLAN.', 'WHERE மற்றும் ORDER BY-க்கு பொருத்தமான composite index போட்டால் வேகம் பல மடங்கு கூடும்.', 'Create `CREATE INDEX idx_tickets_status_sla ON tickets(status, sla_due_ms);`, avoid `SELECT *`, paginate with `LIMIT/OFFSET` or cursor, and verify index usage via `EXPLAIN QUERY PLAN`.'),
      ('JSON Parsing', 'How do you defend mobile models against unexpected `null`, string-instead-of-int, or new enum values from backend?', 'JSON', 'Safe defaults, unknown enum fallback, schema validation, graceful logging.', 'எதிர்பாராத null அல்லது புதிய enum வந்தாலும் app crash ஆகாமல் பாதுகாக்க வேண்டும்.', 'Parse numbers defensively, always include an `unknown` fallback for enums, avoid force-casting (`as String`) on optional fields, and log contract drift without crashing the screen.'),
      ('Real-Time Data', 'Compare short polling, Server-Sent Events (SSE), and WebSockets for real-time tracking apps.', 'WebSocket', 'Latency, directionality, reconnect handling, battery/proxy trade-offs.', 'இருவழி live update-க்கு WebSocket; ஒருவழி board-க்கு SSE; எளிய டேஷ்போர்டுக்கு polling.', 'Polling is simplest across proxies/cold-starts but wastes battery. SSE suits one-way live dashboards with auto-reconnect. WebSockets enable instant bidirectional sync but require heartbeat, backoff reconnect, and missed-event catch-up.'),
      ('FCM Deep Dive', 'How does Firebase Cloud Messaging behave differently in Foreground, Background, and Terminated states?', 'FCM', 'Foreground suppresses banner; background needs top-level entry-point; terminated uses getInitialMessage.', 'Foreground-இல் local notification காட்ட வேண்டும்; logout-இல் token unlink செய்ய வேண்டும்.', 'Foreground delivers to `onMessage` (show local notification manually). Background/terminated taps route via `onMessageOpenedApp` / `getInitialMessage`. Always handle `POST_NOTIFICATIONS` (Android 13+), APNs `.p8` (iOS), and unlink tokens on logout.'),
      ('Crashlytics', 'Why are production Crashlytics stack traces sometimes unreadable gibberish, and how do you fix it?', 'Crashlytics', 'Upload R8 mapping.txt (Android) and split-debug-info/dSYM (Flutter/iOS).', 'Obfuscation செய்த build-க்கு mapping.txt மற்றும் dSYM upload செய்தால் தான் stack trace புரியும்.', 'Release obfuscation strips symbol names. Configure Gradle/CI to upload R8 `mapping.txt`, iOS `dSYM` files, and Flutter `--split-debug-info` symbols for every shipped build.'),
      ('CORS Preflight', 'Why does a Flutter/React Web app hit a CORS error on an API that works perfectly in Postman and Android?', 'CORS', 'Browsers enforce CORS and fire preflight OPTIONS for Authorization/JSON headers.', 'Browser மட்டுமே CORS-ஐ சரிபார்க்கும்; OPTIONS request-க்கு backend header அனுப்ப வேண்டும்.', 'Custom headers like `Authorization` trigger a browser preflight `OPTIONS` request. The backend must allow `OPTIONS` without auth and return `Access-Control-Allow-Origin`, `Allow-Headers`, and `Allow-Methods` (and check for `502` cold-start responses masquerading as CORS errors!).'),
      ('Firebase Auth', 'How should a mobile app authenticate securely with your own backend after signing in via Firebase Auth?', 'Firebase Auth', 'Send Firebase ID token over HTTPS; backend verifies signature with Admin SDK.', 'Firebase ID token-ஐ backend-இல் verify செய்து தான் user data தர வேண்டும்.', 'Client fetches a short-lived Firebase ID token and sends it in `Authorization: Bearer <idToken>`. The backend verifies signature, expiry, and tenant/role claims using the Firebase Admin SDK rather than trusting a plain `uid` field.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in apiItems) {
      addQ(
        type: ResumeQuestionType.apisAndData,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Mid',
      );
    }

    // =========================================================================
    // 5. FUNCTIONAL & BUSINESS WORKFLOWS (target 18) — DOMAIN-AWARE!
    // =========================================================================
    if (lowerDomains.any((d) => d.contains('sap') || d.contains('warehouse'))) {
      final sapFunc = <(String, String, String, String, String, String)>[
        ('SAP Workflow', 'Walk through the functional validation differences between Production Confirmation, Quality Rejection, and Warehouse Receipt.', 'SAP', 'Compare required fields: order/qty vs mandatory defect code vs plant/bin/batch/UOM.', 'Production, Rejection (reason code கட்டாயம்), Receipt (bin/batch/UOM) வித்தியாசத்தை விளக்குங்கள்.', 'Production Confirmation validates open order qty & shift; Quality Rejection mandates defect reason codes and disposition (rework/scrap); Warehouse Receipt checks plant, storage bin, batch, and UOM against open orders.'),
        ('Duplicate Scans', 'An operator scans the same QR label twice in 0.5 seconds on a handheld scanner. How should the app behave?', 'QR', 'Debounce + batch session dedup + audio/haptic error + server idempotency key.', '0.5 வினாடியில் ஒரே QR மீண்டும் வந்தால் beep/vibrate உடன் தடுக்க வேண்டும்.', 'Debounce identical raw scans for 1–2 seconds, reject already-added serials in the current batch with distinct error tone/vibration, lock submit while in flight, and attach an idempotency key to prevent double SAP postings.'),
        ('Handheld UX', 'How do industrial handheld scanners (DataWedge/HID) differ functionally from phone camera scanning?', 'handheld', 'Intent/keyboard wedge input, soft keyboard hidden, gloved targets, audio/haptic cues.', 'DataWedge/HID input, பெரிய பொத்தான், சத்தம்/vibration feedback அவசியம்.', 'Industrial scanners emit text + Enter instantly via broadcast intent or HID wedge—keep focus active without constantly opening the soft keyboard, use high-contrast gloved touch targets, and play pass/fail tones so operators need not stare at the screen.'),
        ('SAP Partial Fail', 'What should happen if an operator scans 15 pallets and item #7 fails because its SAP order is already TECO/closed?', 'SAP', 'Preserve all 15 scans, display item-level SAP error, let user remove/fix #7.', '15 item-களையும் அழிக்காமல், #7-இன் SAP செய்தியை மட்டும் காட்டி சரி செய்ய விட வேண்டும்.', 'Never discard the batch with a generic error. Parse item-level `RETURN` messages, highlight only failing rows, let the operator edit/remove item #7, and clearly indicate whether the SAP call rolled back completely or posted partially.'),
        ('Barcode Formats', 'How do you handle damaged labels, GS1 delimiters, leading zeros, and manual fallback entry in warehouse workflows?', 'barcode', 'Trim/sanitize control chars, preserve leading zeros (String!), allow supervised manual entry.', 'leading zero போய்விடாமல் String ஆக வைத்து, manual entry fallback தரவும்.', 'Always store material/batch/QR codes as `String` (never `int`), strip trailing `\\r\\n` or GS1 separators properly, show a clear retry prompt for unreadable labels, and provide a logged manual-entry fallback.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in sapFunc) {
        addQ(
          type: ResumeQuestionType.functional,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Senior',
        );
      }
    }

    if (lowerDomains.any((d) => d.contains('ticket') || d.contains('workflow'))) {
      final ticketFunc = <(String, String, String, String, String, String)>[
        ('RBAC Matrix', 'Define the allowed status transitions and permissions for Requester, Technician, and Approver in a ticketing workflow.', 'RBAC', 'State machine + server-side enforcement (UI hiding is only UX).', 'யார் எந்த status மாற்றலாம் என்பதை state machine + backend-ல் கட்டாயப்படுத்த வேண்டும்.', 'Requester creates (`Pending`), cancels pending, and closes/reopens `Resolved` (reason required). Technician moves `Pending → In Progress ↔ On Hold → Resolved` with resolution notes. Approver reassigns/overrides. Backend enforces every rule.'),
        ('Offline Ticket ID', 'A user creates a ticket offline and attaches 2 photos and a comment before regaining signal. How do you sync it safely?', 'offline', 'UUID local_id → sync parent → map serverId → upload photos → post comments.', 'local UUID வைத்து parent ticket முதலில் sync ஆன பிறகே photo/comment அனுப்ப வேண்டும்.', 'Assign a client UUID `local_id` as primary key, link photos and comments to `local_id`, and sync strictly in dependency order inside a transaction once `serverId` is returned.'),
        ('Stale Reopen', 'User A opens a `Resolved` ticket and taps Close while User B just reopened it 2 minutes earlier. What happens?', 'conflict', 'Send `expectedVersion`; server returns `409 Conflict` with latest status.', 'பழைய திரையிலிருந்து மாற்றினால் 409 Conflict காட்டி புதிய நிலையை refresh செய்ய வேண்டும்.', 'Pass `expectedVersion` (or ETag) on every transition. If status/version drifted, reject with `409`, refresh local cache, and ask the user to review the updated `Reopened` state before acting.'),
        ('SLA Rules', 'How should SLA timers behave when a ticket is moved to `On Hold` waiting for spare parts?', 'SLA', 'Pause SLA clock on hold, record pause/resume audit timestamps, resume accurately.', 'On Hold நிலையில் SLA timer நிற்க வேண்டும்; audit log-ல் நேரம் பதிவு செய்ய வேண்டும்.', 'Store status-change audit logs on the server, pause SLA accumulation during `On Hold` (with mandatory hold reason), notify approvers before breach thresholds, and compute remaining minutes server-side.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in ticketFunc) {
        addQ(
          type: ResumeQuestionType.functional,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Senior',
        );
      }
    }

    if (lowerDomains.any((d) => d.contains('workforce') || d.contains('attendance'))) {
      final hrFunc = <(String, String, String, String, String, String)>[
        ('Attendance Edge', 'List 4 functional edge cases for Check-In / Check-Out (night shift, clock tampering, double punch, GPS).', 'attendance', 'Tie night shifts to shiftDate, trust server UTC time, block orphan punches, flag mock GPS.', 'இரவு shift, தவறான device நேரம், double punch, fake GPS அனைத்தையும் சமாளிக்க வேண்டும்.', 'Prevent consecutive check-ins; tie overnight punches to a `shiftDate` instead of calendar date; record authoritative server UTC timestamps (flagging offline punches); and handle denied/low-accuracy/mock GPS transparently.'),
        ('Leave Rules', 'What validation rules prevent inconsistent Leave, Permission, and WFH requests?', 'leave', 'No overlaps, reserve pending balance, holiday calendar, no self-approval.', 'ஒரே நாளில் Leave+WFH மோதல், pending balance, holiday கணக்கீடு ஆகியவற்றைச் சரிபார்க்கவும்.', 'Block overlapping leave/WFH windows; calculate available balance as `total - used - pending`; compute working days server-side using branch holidays; cap monthly permissions; and prohibit self-approval.'),
        ('Approval Push', 'A manager taps a push notification for a leave request—but HR already approved it 10 minutes earlier. How should the screen behave?', 'approval', 'Always fetch fresh state; show read-only status + approver name & timestamp.', 'Notification வழியாக திறந்ததும் fresh API call செய்து தற்போதைய நிலையைக் காட்ட வேண்டும்.', 'Preserve the deep-link route across login if needed, fetch fresh server status on open, and hide Approve/Reject buttons if already decided—displaying *"Approved by HR at 10:12 AM"*.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in hrFunc) {
        addQ(
          type: ResumeQuestionType.functional,
          category: cat,
          question: q,
          focus: focus,
          tip: tip,
          tamilTip: ta,
          answer: ans,
          difficulty: 'Mid',
        );
      }
    }

    if (lowerDomains.any((d) => d.contains('multi-platform') || d.contains('web'))) {
      addQ(
        type: ResumeQuestionType.functional,
        category: 'Multi-Platform',
        focus: 'web',
        question: 'What functional behaviors differ when running the same app on Android/iOS, Web (Netlify), and Desktop?',
        tip: 'Cover URL routing + refresh `_redirects`, `dart:io`, downloads, cookies vs mobile storage, keyboard UX.',
        tamilTip: 'Web-இல் page refresh (_redirects), CORS, file download, keyboard shortcut ஆகியவற்றை விளக்குங்கள்.',
        answer: 'Avoid `dart:io` on web, configure SPA fallback redirects (`/* /index.html 200`), prefer `HttpOnly` cookies on web against XSS, adapt file exports (blob download vs share sheet), and add desktop keyboard/table UX.',
        difficulty: 'Mid',
      );
    }

    if (lowerDomains.any((d) => d.contains('e-commerce'))) {
      addQ(
        type: ResumeQuestionType.functional,
        category: 'Checkout Flow',
        focus: 'checkout',
        question: 'What happens functionally if an item goes out of stock or price changes while the user is on the payment screen?',
        tip: 'Re-validate inventory & price server-side before charging; never trust client totals.',
        tamilTip: 'Client மொத்தத்தை நம்பாமல், payment-க்கு முன் server-இல் stock மற்றும் விலையை மீண்டும் சரிபார்க்கவும்.',
        answer: 'Always recompute prices/taxes server-side, reserve stock briefly during checkout, handle webhook confirmation idempotently, and reconcile pending payments if the app closes mid-UPI/card redirect.',
        difficulty: 'Senior',
      );
    }

    if (lowerDomains.any((d) => d.contains('healthcare'))) {
      addQ(
        type: ResumeQuestionType.functional,
        category: 'Booking Flow',
        focus: 'booking',
        question: 'How do you prevent double-booking the exact same doctor slot across two users?',
        tip: 'Atomic DB unique constraint + temporary slot hold expiry.',
        tamilTip: 'DB unique constraint மற்றும் தற்காலிக slot hold மூலம் double-booking தடுக்கலாம்.',
        answer: 'Enforce a unique constraint on `(doctor_id, slot_start)` in the database, place a short-lived hold during confirmation, store clinic timezone explicitly, and return `409` with alternate slots on collision.',
        difficulty: 'Senior',
      );
    }

    if (lowerDomains.any((d) => d.contains('fintech') || d.contains('payments'))) {
      addQ(
        type: ResumeQuestionType.functional,
        category: 'Ledger Rules',
        focus: 'ledger',
        question: 'Why must financial totals or weights never be calculated with standard IEEE-754 floating-point `double`?',
        tip: '`0.1 + 0.2 == 0.30000000000000004` — use integer minor units or Decimal.',
        tamilTip: 'பணம்/எடை கணக்கீட்டுக்கு double தவிர்த்து integer paise அல்லது Decimal பயன்படுத்த வேண்டும்.',
        answer: 'Use integer minor units (paise/cents/grams) or a `Decimal` type, enforce append-only ledger entries instead of mutating balances, and confirm payment states via signed server webhooks.',
        difficulty: 'Senior',
      );
    }

    // Universal enterprise functional workflow questions to reach 18
    final universalFunc = <(String, String, String, String, String, String)>[
      ('Form Validation', 'How do you split client-side vs server-side validations for a critical submission form?', 'validation', 'Client = instant UX feedback; Server = authoritative security & business rules.', 'வேகமான UX-க்கு client validation; பாதுகாப்பு/விதிகளுக்கு server validation கட்டாயம்.', 'Validate format, required fields, lengths, and numeric bounds on the client for fast feedback, while the server enforces stock, permissions, balances, duplicates, and state transitions.'),
      ('Double Submit', 'A user taps Submit twice quickly on a slow 3G connection. Design both UI and backend protection.', 'idempotency', 'Disable button + show spinner + event drop + server idempotency key.', 'பட்டனை lock செய்து, server-இலும் idempotency key மூலம் duplicate தடுக்கவும்.', 'Disable the button immediately, guard handlers with `droppable()`/in-flight flags, show clear progress feedback, and send a client UUID idempotency key enforced by a unique DB constraint on the server.'),
      ('Audit Trail', 'Why is an audit trail vital in enterprise workflows, and what 5 fields belong on every record?', 'audit', 'Who, what, when (UTC), old→new value, and reason/request ID.', 'யார், எப்போது, பழைய→புதிய மதிப்பு, காரணம் ஆகியவற்றை பதிவு செய்ய வேண்டும்.', 'Store `actorId`, `action`, `previousState`/`newState`, `timestampUtc`, and `reason`/`sourceDevice` so disputes, rollbacks, and compliance audits are traceable.'),
      ('Empty & Error UX', 'Design all 5 UI states for a data-driven screen in "${pj(0)}" so users never see a blank white page.', 'states', 'Loading skeleton, Data, Empty (+ CTA), Offline-cached banner, Error (+ Retry).', 'வெற்று வெள்ளைத் திரை வராமல் 5 நிலைகளையும் தெளிவாக வடிவமைக்க வேண்டும்.', 'Handle Initial/Loading (skeleton), Loaded, Empty (helpful guidance + primary action), Stale/Offline (banner with last-synced time), and Actionable Error (clear message + Retry button).'),
      ('Role Security', 'A QA tester intercepts an API call and triggers an "Approve" endpoint using a regular employee token. What should happen?', 'RBAC', 'UI hiding is NOT security—backend returns `403 Forbidden`.', 'பட்டனை மறைப்பது பாதுகாப்பு அல்ல; server கட்டாயம் 403 திரும்பத் தர வேண்டும்.', 'Every privileged API endpoint must independently validate role and resource ownership server-side, returning `403 Forbidden` and logging the unauthorized attempt.'),
      ('Undo & Soft Delete', 'When should an enterprise record be soft-deleted (`isDeleted`) instead of permanently `DELETE`d?', 'soft delete', 'Preserve referential integrity, offline tombstones, and audit history.', 'offline sync மற்றும் audit history-க்கு soft delete/tombstone அவசியம்.', 'Soft-deleting with `deletedAt` lets offline clients learn about deletions during delta sync, preserves historical invoices/tickets, and supports supervised restore workflows.'),
      ('Shared Devices', 'What functional safeguard do you add when a user logs out on a shared company device with 5 unsynced records?', 'logout', 'Warn before wiping AND prevent leaking User A’s data to User B.', 'unsynced data இருந்தால் எச்சரிக்கை காட்டு; ஆனால் அடுத்த பயனருக்குக் காட்டக் கூடாது.', 'Block silent data loss by warning *"5 unsynced items remain—Sync now or Export/Discard"*. On confirmed logout, clear tokens, unlink FCM token, and isolate or wipe User A’s local tables.'),
      ('Timezones', 'A user in India views a timestamp created by a branch in Dubai or Singapore. How do you store and display it?', 'timezone', 'Store UTC ISO-8601 + optional branch offset; format in local UI timezone.', 'DB-இல் எப்போதும் UTC சேமித்து, திரையில் பயனர் timezone-இல் காட்டவும்.', 'Persist all timestamps in UTC ISO-8601 (or epoch ms) on server/DB, include explicit shift/branch timezone when business dates matter, and format into local display time only in Presentation.'),
      ('Partial Batch', 'When submitting 20 items in one bulk action, compare All-or-Nothing vs Partial Success UX.', 'bulk', 'Atomic rollback for financial journals; per-row report when items are independent.', 'நிதிப் பதிவுக்கு all-or-nothing; தனித்தனி பதிவுகளுக்கு வரிவாரி முடிவு சிறந்தது.', 'Use atomic transactions when lines depend on each other (ledger/invoice). For independent entries, return per-item status so valid items succeed and only failing rows stay editable for retry.'),
      ('Accessibility', 'How do you design workflows usable with bright sunlight, one hand, screen readers, and large system fonts?', 'accessibility', 'Contrast, semantics labels, dynamic font scaling, >=48dp touch targets.', 'குறைந்தது 48dp தொடு பகுதி, நல்ல contrast, பெரிய font ஆதரவு அவசியம்.', 'Respect system text scaling without clipping, maintain >=48dp hit targets, add semantic labels for icons, never rely on color alone (pair icon + text), and test high-contrast readability.'),
      ('Search UX', 'How should search and filters behave functionally across 5,000 records (debounce, clear, empty, persistence)?', 'search', '300–400ms debounce, min query length, active-filter chips, clear-all button.', 'debounce, filter chips, clear-all மற்றும் தெளிவான no-results செய்தி.', 'Debounce typing 300–400ms, cancel stale requests, reflect active filters as removable chips, preserve scroll/filters returning from detail screens, and show a one-tap "Reset filters" empty state.'),
      ('Notification Rules', 'How do you prevent notification fatigue while ensuring urgent approvals or failures are never missed?', 'notifications', 'Priority channels, user preferences, digest grouping, actionable buttons.', 'முக்கிய alert-களுக்கு மட்டும் உயர் priority; மற்றவற்றை group/mute செய்ய விடவும்.', 'Separate urgent alerts from informational updates using Android notification channels, batch repetitive events into digests, honor opt-out settings, and keep payloads concise with direct deep links.'),
      ('Onboarding & Empty', 'A brand-new user opens your app for the first time with zero records. How do you guide them to their first success?', 'onboarding', 'Clear empty-state CTA, minimal permissions asked just-in-time.', 'permission-ஐ தேவையான நேரத்தில் மட்டும் கேட்டு, தெளிவான அடுத்த படி காட்டவும்.', 'Request camera/location/notification permissions only when the user taps the relevant feature (with a clear rationale), and provide a one-tap starter action inside empty states.'),
      ('Export & Print', 'What functional checks matter when generating PDF/CSV reports for business stakeholders?', 'export', 'Consistent timezone/currency, pagination headers, formula-injection escaping, large-set async.', 'CSV injection தவிர்த்து, பெரிய report-ஐ background-இல் உருவாக்குங்கள்.', 'Match screen filters exactly, format currency/dates consistently, escape CSV cells starting with `= + - @`, generate large PDFs off the UI thread, and expose share/download feedback.'),
      ('Version Gate', 'Backend makes a breaking change only supported by app v2.0+. How do older v1.x installs behave functionally?', 'force update', 'Remote config / minSupportedVersion check with soft vs hard update dialog.', 'பழைய app crash ஆகாமல் இருக்க minSupportedVersion update dialog தேவை.', 'Expose `minSupportedVersion` and `latestVersion` from the server; show dismissible prompts for optional updates and a clean blocking Update screen with Play/App Store link for breaking releases.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in universalFunc) {
      if (buckets[ResumeQuestionType.functional]!.length >= 18) break;
      addQ(
        type: ResumeQuestionType.functional,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Mid',
      );
    }

    // =========================================================================
    // 6. CODING & DEBUGGING WITH REAL CODE SNIPPETS (target 22)
    // =========================================================================
    if (isFlutter) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Dart Async',
        difficulty: 'Mid',
        focus: 'event loop',
        question: 'Predict the exact console output order of this Dart snippet and explain why.',
        tip: 'Trace sync → microtask queue (including completed Future.sync.then) → event queue.',
        tamilTip: 'முதலில் sync (1, 8, 7), பிறகு microtasks (4, 5, 9), இறுதியில் event queue (2, 3, 6).',
        answer: 'Output: `1, 8, 7, 4, 5, 9, 2, 3, 6`. `Future.sync` runs immediately (`8`) and completes before `.then` schedules `9` as a microtask. All microtasks drain before `Future` and `Future.delayed`.',
        code: r'''void main() {
  print('1');
  Future(() => print('2')).then((_) => print('3'));
  Future.microtask(() => print('4'));
  scheduleMicrotask(() => print('5'));
  Future.delayed(Duration.zero, () => print('6'));
  print('7');
  Future<String>.sync(() {
    print('8');
    return '9';
  }).then(print);
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'BLoC + Dart 3',
        difficulty: 'Senior',
        focus: 'BLoC',
        question: 'Implement a BLoC event handler with Dart 3 `sealed` states that ignores duplicate rapid taps/scans while a request is in flight.',
        tip: 'Use `transformer: droppable()` from `bloc_concurrency` plus exhaustive `switch`.',
        tamilTip: 'droppable() பயன்படுத்தி API நடக்கும்போது வரும் கூடுதல் tap/scan-ஐ புறக்கணிக்கவும்.',
        answer: 'Register `on<ScanSubmitted>(_onSubmitted, transformer: droppable())`, emit `ScanSubmitting`, await the use case, and handle the sealed `Result` exhaustively so no failure path is missed.',
        code: r'''sealed class ScanState extends Equatable {
  const ScanState();
  @override
  List<Object?> get props => [];
}
final class ScanIdle extends ScanState { const ScanIdle(); }
final class ScanLoading extends ScanState { const ScanLoading(); }
final class ScanDone extends ScanState {
  const ScanDone(this.docNo);
  final String docNo;
  @override
  List<Object?> get props => [docNo];
}
final class ScanErr extends ScanState {
  const ScanErr(this.msg);
  final String msg;
  @override
  List<Object?> get props => [msg];
}

class ScanBloc extends Bloc<ScanEvent, ScanState> {
  ScanBloc(this._useCase) : super(const ScanIdle()) {
    on<ScanSubmitted>(_onSubmit, transformer: droppable());
  }
  final SubmitUseCase _useCase;

  Future<void> _onSubmit(ScanSubmitted e, Emitter<ScanState> emit) async {
    emit(const ScanLoading());
    final res = await _useCase(e.code, e.idempotencyKey);
    emit(switch (res) {
      Ok(:final value) => ScanDone(value),
      Err(:final failure) => ScanErr(failure.message),
    });
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Dio Interceptor',
        difficulty: 'Senior',
        focus: 'Dio',
        question: 'Write a Dio `QueuedInterceptor` that refreshes an expired JWT once when 5 requests hit `401`, retries them, and prevents infinite loops.',
        tip: 'Separate `_refreshDio`, compare failed vs current token, add `_retried` extra flag.',
        tamilTip: 'தனி _refreshDio, token ஒப்பீடு, retry flag இம்மூன்றும் மிக முக்கியம்.',
        answer: 'Serialize `401` errors via `QueuedInterceptor`. Reuse the new token if another queued error already refreshed it. Only clear session on `401`/`403` from refresh—never on network timeout.',
        code: r'''class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor(this._dio, this._refreshDio, this._store, this._logout);
  final Dio _dio, _refreshDio;
  final TokenStorage _store;
  final Future<void> Function() _logout;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler h) async {
    final req = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        req.path.contains('/auth/refresh') ||
        req.extra['_retried'] == true) {
      return h.next(err);
    }
    try {
      final current = await _store.readAccess();
      final failed = req.headers['Authorization'] as String?;
      String token;
      if (current != null && failed != null && failed != 'Bearer $current') {
        token = current; // Already refreshed by earlier queued 401
      } else {
        final rt = await _store.readRefresh();
        if (rt == null) { await _logout(); return h.next(err); }
        final res = await _refreshDio.post('/auth/refresh', data: {'rt': rt});
        token = res.data['accessToken'] as String;
        await _store.save(token, res.data['refreshToken'] as String? ?? rt);
      }
      final retry = req.copyWith(
        headers: {...req.headers, 'Authorization': 'Bearer $token'},
        extra: {...req.extra, '_retried': true},
      );
      return h.resolve(await _dio.fetch(retry));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        await _logout();
      }
      return h.next(err);
    }
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Widget Debug',
        difficulty: 'Mid',
        focus: 'Flutter',
        question: 'Code review: spot and fix ALL 6 bugs hidden in this Flutter widget snippet.',
        tip: 'Check build() side effects, dispose(), mounted after await, Column+ListView, and Keys.',
        tamilTip: 'build()-இல் setState, dispose இல்லை, mounted check இல்லை, unbounded ListView, Key இல்லை.',
        answer: '1) `setState` inside `build()` loops forever; 2) `_ctrl` never disposed; 3) `ScaffoldMessenger.of(context)` after `await` without `if (!mounted) return;`; 4) `setState` after `await` without `mounted`; 5) `ListView` inside `Column` needs `Expanded`; 6) use `ListView.builder` with `ValueKey(item.id)`.',
        code: r'''class _BadState extends State<BadList> {
  final _ctrl = TextEditingController();
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty && !_saved) setState(() => _saved = true);
    return Column(children: [
      TextField(controller: _ctrl),
      ElevatedButton(
        onPressed: () async {
          await Future.delayed(const Duration(seconds: 2));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Saved')),
          );
          setState(() => _saved = true);
        },
        child: const Text('Save'),
      ),
      ListView(children: widget.items.map((e) => Tile(e)).toList()),
    ]);
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Search & Page',
        difficulty: 'Senior',
        focus: 'pagination',
        question: 'Implement debounced search that cancels/ignores stale out-of-order API responses.',
        tip: 'Cancel previous `Timer`, increment `_requestId`, drop any response where `req != _requestId`.',
        tamilTip: 'பழைய query response தாமதமாக வந்தால் _requestId ஒப்பீடு மூலம் புறக்கணிக்கவும்.',
        answer: 'Debounce input 350ms, bump `_requestId` per request, and compare it after `await` so a slow earlier query never overwrites newer search results. (Or use BLoC `restartable()`).',
        code: r'''Timer? _debounce;
int _requestId = 0;

void onSearchChanged(String query) {
  _debounce?.cancel();
  _debounce = Timer(const Duration(milliseconds: 350), () async {
    final req = ++_requestId;
    final items = await repo.search(query.trim());
    if (req != _requestId) return; // Ignore stale response!
    emit(SearchLoaded(items));
  });
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Isolate Parse',
        difficulty: 'Mid',
        focus: 'Isolate',
        question: 'Move parsing of a 15 MB JSON string off the main Flutter UI isolate cleanly.',
        tip: 'Keep the parser top-level/static and use `Isolate.run`.',
        tamilTip: 'பெரிய JSON decode-ஐ UI freeze ஆகாமல் Isolate.run-க்கு மாற்றுங்கள்.',
        answer: 'Run `jsonDecode` and DTO mapping in a pure top-level function via `Isolate.run`. Never capture `BuildContext`, open DB handles, or sockets inside the closure. (Also consider Dio `BackgroundTransformer` or backend pagination.)',
        code: r'''List<ItemDto> _parse(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return list
      .map((e) => ItemDto.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

Future<List<ItemDto>> parseOffMainThread(String rawJson) {
  return Isolate.run(() => _parse(rawJson));
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Clean Repo',
        difficulty: 'Mid',
        focus: 'Clean Architecture',
        question: 'Write a cache-fallback Repository method returning a sealed `Result<T>` without throwing raw Dio exceptions to the UI.',
        tip: 'Catch `NetworkException` → return cached list; translate server errors to `Err(BusinessFailure)`.',
        tamilTip: 'Network இல்லை என்றால் cache காட்டு; raw exception UI-க்கு போக விடாதே.',
        answer: 'Return `Ok(data)` on API success (after caching locally) or non-empty offline cache fallback. Return typed `Err(Failure)` when neither succeeds so the UI displays actionable guidance.',
        code: r'''sealed class Result<T> { const Result(); }
final class Ok<T> extends Result<T> { const Ok(this.value); final T value; }
final class Err<T> extends Result<T> { const Err(this.msg); final String msg; }

Future<Result<List<Ticket>>> getTickets() async {
  try {
    final remote = await _api.fetchTickets();
    await _dao.replaceAll(remote.map((d) => d.toEntity()).toList());
    return Ok(remote.map((d) => d.toDomain()).toList());
  } on NetworkException {
    final cached = await _dao.getAll();
    return cached.isNotEmpty
        ? Ok(cached.map((e) => e.toDomain()).toList())
        : const Err('Offline and no cached data available.');
  } on ServerException catch (e) {
    return Err(e.message);
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Floor Migration',
        difficulty: 'Senior',
        focus: 'Floor',
        question: 'Write a Floor/SQLite offline queue DAO with FIFO fetch, duplicate-safe insert, and a non-destructive v1→v2 migration.',
        tip: 'Unique index on `idempotencyKey`, `OnConflictStrategy.ignore`, `ORDER BY createdAtMs ASC`.',
        tamilTip: 'idempotencyKey unique index + FIFO order + Migration மூலம் data இழப்பு இன்றி update.',
        answer: 'Index `idempotencyKey` uniquely so double-taps cannot queue duplicate writes, replay oldest-first (`ASC`), and use an explicit `Migration(1, 2)` rather than destructive fallback.',
        code: r'''@dao
abstract class PendingScanDao {
  @Insert(onConflict: OnConflictStrategy.ignore)
  Future<int> insertIfAbsent(PendingScanEntity scan);

  @Query("SELECT * FROM pending_scans WHERE status != 'SYNCED' ORDER BY createdAtMs ASC LIMIT 20")
  Future<List<PendingScanEntity>> nextBatch();
}

final migration1to2 = Migration(1, 2, (db) async {
  await db.execute('ALTER TABLE pending_scans ADD COLUMN lastError TEXT');
  await db.execute(
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_scan_key ON pending_scans (idempotencyKey)',
  );
});''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'BLoC Test',
        difficulty: 'Mid',
        focus: 'Unit Testing',
        question: 'Write a `bloc_test` verifying `[Loading, Success]` emissions and mocking the use case with `mocktail`.',
        tip: 'Arrange stub in `build()`, trigger event in `act:`, assert exact states + `verify()`.',
        tamilTip: 'build, act, expect, verify ஆகிய நான்கு பகுதிகளையும் தெளிவாக எழுதுங்கள்.',
        answer: 'Stub the use case cleanly, assert the exact emitted state sequence including value equality via `Equatable`, and verify the use case ran exactly once with expected arguments.',
        code: r'''blocTest<ScanBloc, ScanState>(
  'emits [Loading, Done] on confirmed scan',
  build: () {
    when(() => mockUseCase('WO-101', 'k1'))
        .thenAnswer((_) async => const Ok('DOC-9'));
    return ScanBloc(mockUseCase);
  },
  act: (bloc) => bloc.add(const ScanSubmitted('WO-101', 'k1')),
  expect: () => const [ScanLoading(), ScanDone('DOC-9')],
  verify: (_) => verify(() => mockUseCase('WO-101', 'k1')).called(1),
);''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Widget Test',
        difficulty: 'Core',
        focus: 'Widget Testing',
        question: 'Write a Flutter widget test proving the Submit button is disabled and shows a spinner while loading.',
        tip: 'Assert `button.onPressed == null` and `find.byType(CircularProgressIndicator)`.',
        tamilTip: 'loading நிலையில் button.onPressed null ஆக இருப்பதையும் spinner-ஐயும் சரிபார்க்கவும்.',
        answer: 'Pump the widget in `ScanLoading` state, locate the `ElevatedButton`, assert `onPressed` is `null`, and confirm the progress indicator is rendered.',
        code: r'''testWidgets('disables submit while loading', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SubmitBtn(isLoading: true, onTap: () {}),
      ),
    ),
  );
  final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
  expect(btn.onPressed, isNull);
  expect(find.byType(CircularProgressIndicator), findsOneWidget);
});''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Dart DSA',
        difficulty: 'Core',
        focus: 'Dart',
        question: 'Write an O(n) Dart function that deduplicates records by `id`, skips null/non-positive qty, and totals qty per uppercase SKU sorted descending.',
        tip: 'Use a `Set<String>` for dedup and a `Map<String, double>` for grouping.',
        tamilTip: 'Set மூலம் duplicate நீக்கி, Map மூலம் மொத்தம் கூட்டி, descending sort செய்யவும்.',
        answer: 'O(n) grouping + O(k log k) sort over unique SKUs. Check `seen.add(r.id)` in O(1), normalize SKU keys with `.trim().toUpperCase()`, and guard nulls cleanly.',
        code: r'''List<MapEntry<String, double>> totalBySku(List<ScanRec> rows) {
  final seen = <String>{};
  final totals = <String, double>{};
  for (final r in rows) {
    if (!seen.add(r.id)) continue;
    final q = r.qty;
    if (q == null || q <= 0) continue;
    final sku = r.sku.trim().toUpperCase();
    totals[sku] = (totals[sku] ?? 0) + q;
  }
  return totals.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Equatable Fix',
        difficulty: 'Mid',
        focus: 'Equatable',
        question: 'Why does the second `emit` in this Cubit NOT update the UI? Fix it in one line.',
        tip: 'Never mutate a list in place before emitting with `Equatable`.',
        tamilTip: 'state.items.add() செய்தால் பழைய/புதிய reference ஒன்றாகிவிடும்; புதிய list copy உருவாக்கவும்.',
        answer: 'Because `state.items.add(x)` mutates the existing `List` instance, `Equatable` sees identical references and suppresses the emit. Emit `copyWith(items: [...state.items, x])` instead.',
        code: r'''// BUGGY:
void addItem(String x) {
  state.items.add(x);
  emit(state.copyWith(items: state.items)); // Skipped by Equatable!
}

// FIXED:
void addItemFixed(String x) {
  emit(state.copyWith(items: List.unmodifiable([...state.items, x])));
}''',
      );
    }

    if (isAndroid) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Kotlin Flow',
        difficulty: 'Senior',
        focus: 'Coroutines',
        question: 'Load Attendance and Approvals in parallel inside a `ViewModel` so one API failure never cancels the other—and collect safely in UI.',
        tip: 'Use `supervisorScope` + `async` + `runCatching` (rethrow `CancellationException`) + `repeatOnLifecycle`.',
        tamilTip: 'coroutineScope-க்கு பதில் supervisorScope வைத்தால் ஒரு API தோல்வி மற்றொன்றை நிறுத்தாது.',
        answer: 'Inside `viewModelScope.launch`, wrap both `async` calls inside `supervisorScope`, catch non-cancellation failures independently, update `StateFlow`, and collect using `repeatOnLifecycle(STARTED)`.',
        code: r'''viewModelScope.launch {
  supervisorScope {
    val att = async { runCatching { attRepo.today() } }
    val app = async { runCatching { appRepo.pending() } }
    _ui.update {
      it.copy(
        today = att.await().getOrNull(),
        approvals = app.await().getOrDefault(emptyList()),
      )
    }
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Room + Worker',
        difficulty: 'Senior',
        focus: 'WorkManager',
        question: 'Write a Room `@Transaction` + `WorkManager` `CoroutineWorker` that syncs pending ticket actions with exponential backoff.',
        tip: 'Retry on `IOException`/`5xx`; flag conflict on `409`; mark permanent fail on `400`.',
        tamilTip: 'IOException/5xx-க்கு Result.retry(); 409 conflict-க்கு பயனர் review flag செய்யவும்.',
        answer: 'Keep upsert + outbox delete atomic inside `@Transaction`. Return `Result.retry()` only for transient network/5xx errors; flag `409` for user review and enqueue with `ExistingWorkPolicy.KEEP`.',
        code: r'''@Transaction
suspend fun markSynced(actionId: String, latest: TicketEntity) {
  upsertTicket(latest)
  deleteAction(actionId)
}

class SyncWorker(c: Context, p: WorkerParameters, val dao: TicketDao, val api: TicketApi)
  : CoroutineWorker(c, p) {
  override suspend fun doWork(): Result {
    for (a in dao.pending()) {
      try {
        dao.markSynced(a.id, api.apply(a.ticketId, a.id, a.body()).toEntity())
      } catch (_: IOException) {
        return Result.retry()
      } catch (e: HttpException) {
        if (e.code() == 409) dao.flagConflict(a.id)
        else if (e.code() in 500..599) return Result.retry()
        else dao.flagFailed(a.id, e.message())
      }
    }
    return Result.success()
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'OkHttp Auth',
        difficulty: 'Senior',
        focus: 'Retrofit',
        question: 'Write an OkHttp `Authenticator` for Retrofit that prevents infinite `401` retry loops and concurrent double-refreshes.',
        tip: 'Guard `responseCount(response) >= 2`, `synchronized(this)`, and compare tokens.',
        tamilTip: 'responseCount >= 2 மற்றும் synchronized lock மூலம் infinite loop தடுக்கவும்.',
        answer: 'Cap retries at 2 attempts, serialize refresh inside `synchronized(this)`, reuse a token if another thread already refreshed it, and use a separate OkHttpClient for the refresh call.',
        code: r'''override fun authenticate(route: Route?, res: Response): Request? {
  if (responseCount(res) >= 2) return null
  synchronized(this) {
    val sent = res.request.header("Authorization")?.removePrefix("Bearer ")
    val cur = store.access()
    if (cur != null && cur != sent) {
      return res.request.newBuilder().header("Authorization", "Bearer $cur").build()
    }
    val fresh = refreshApi.refresh(store.refresh() ?: return null).execute().body()
      ?: return null
    store.save(fresh.access, fresh.refresh)
    return res.request.newBuilder()
      .header("Authorization", "Bearer ${fresh.access}").build()
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'DiffUtil',
        difficulty: 'Mid',
        focus: 'Android',
        question: 'Implement a `DiffUtil.ItemCallback` for a Ticket list—what breaks if `areContentsTheSame` checks only `id`?',
        tip: '`areItemsTheSame` compares IDs; `areContentsTheSame` compares full data equality.',
        tamilTip: 'areItemsTheSame-இல் ID; areContentsTheSame-இல் முழு object ஒப்பீடு தேவை.',
        answer: 'If `areContentsTheSame` checks only `id`, status/title changes never redraw on screen! Compare stable IDs in `areItemsTheSame` and Kotlin `data class` equality (`old == new`) in `areContentsTheSame`.',
        code: r'''class TicketDiff : DiffUtil.ItemCallback<Ticket>() {
  override fun areItemsTheSame(a: Ticket, b: Ticket) = a.id == b.id
  override fun areContentsTheSame(a: Ticket, b: Ticket) = a == b
}''',
      );
    }

    if (hasSql || isBackend || isFlutter || isAndroid) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'SQL Audit',
        difficulty: 'Mid',
        focus: 'SQL',
        question: 'Write a SQL query to find duplicate barcode/event submissions for the same item within 10 seconds.',
        tip: 'Self-join on matching code, different IDs, and time delta `<= 10000` ms.',
        tamilTip: 'ஒரே table-ஐ self-join செய்து 10 வினாடிக்குள் வந்த duplicate பதிவுகளைக் கண்டறியலாம்.',
        answer: 'Self-join `pending_scans` matching `barcode`, excluding identical `idempotency_key`, and filtering `0 <= (a.created_at_ms - b.created_at_ms) <= 10000`. Index `(barcode, created_at_ms)`.',
        code: r'''SELECT a.idempotency_key, a.barcode, a.created_at_ms,
       b.created_at_ms AS prev_ms
FROM pending_scans a
JOIN pending_scans b
  ON a.barcode = b.barcode
 AND a.idempotency_key <> b.idempotency_key
 AND a.created_at_ms >= b.created_at_ms
 AND (a.created_at_ms - b.created_at_ms) <= 10000;''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'SQL SLA',
        difficulty: 'Core',
        focus: 'SQL',
        question: 'Write a SQL query listing open tickets past their SLA deadline, sorted most overdue first, plus the best index.',
        tip: 'Filter `status IN (...) AND sla_due_ms < :nowMs` and add composite index.',
        tamilTip: 'status மற்றும் sla_due_ms-க்கு composite index போட்டால் query மிக வேகமாக ஓடும்.',
        answer: 'Filter active statuses before comparing `sla_due_ms < :nowMs`, compute `overdue_minutes`, order descending, and add `CREATE INDEX idx_status_sla ON tickets(status, sla_due_ms)`.',
        code: r'''SELECT id, title, status, assigned_to,
       (:nowMs - sla_due_ms) / 60000 AS overdue_minutes
FROM tickets
WHERE status IN ('PENDING', 'IN_PROGRESS')
  AND sla_due_ms < :nowMs
ORDER BY overdue_minutes DESC;

CREATE INDEX idx_tickets_status_sla ON tickets(status, sla_due_ms);''',
      );
    }

    if (isWebFrontend) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'React Fetch',
        difficulty: 'Mid',
        focus: 'React',
        question: 'Fix race conditions when a React search component fires API calls on every keystroke.',
        tip: 'Return cleanup calling `controller.abort()` and ignore `AbortError`.',
        tamilTip: 'useEffect cleanup-இல் AbortController.abort() அழைத்து பழைய response-ஐ நிறுத்தவும்.',
        answer: 'Debounce input and pass `AbortController.signal` to `fetch`, returning `() => controller.abort()` in cleanup so unmounted components or slow prior queries never overwrite newer results.',
        code: r'''useEffect(() => {
  const ctrl = new AbortController();
  const t = setTimeout(async () => {
    try {
      const res = await fetch(`/api/items?q=${encodeURIComponent(q)}`, { signal: ctrl.signal });
      setItems(await res.json());
    } catch (e) {
      if (e.name !== 'AbortError') setError(e.message);
    }
  }, 300);
  return () => { clearTimeout(t); ctrl.abort(); };
}, [q]);''',
      );
    }

    // Universal coding fallbacks so ANY resume (Java-only, Backend, QA, Data, minimal) hits 22 unique coding questions!
    final universalCoding = <(String, String, String, String, String, String, String, String)>[
      ('SQL Locking', 'Optimistic Lock', 'Write an atomic SQL `UPDATE` preventing two approvers from approving/rejecting the same request simultaneously.', 'optimistic lock', 'Check `status = \'PENDING\' AND version = ?` inside WHERE; 0 rows affected → HTTP 409.', 'WHERE-இல் status மற்றும் version சரிபார்த்தால் 0 rows வந்தால் 409 திரும்பத் தரலாம்.', 'Check affected row count: 1 means success, 0 means another approver changed it first so return `409 Conflict` with latest record.', r'''UPDATE leave_requests
SET status = :nextStatus,
    approved_by = :actorId,
    version = version + 1
WHERE id = :requestId
  AND status = 'PENDING'
  AND version = :expectedVersion;
-- If affectedRows == 0 -> return HTTP 409 Conflict'''),
      ('SQL Injection', 'Security Fix', 'Spot the critical vulnerability in this query string and rewrite it safely.', 'security', 'Never concatenate user input into SQL—always use parameterized bindings.', 'user input-ஐ SQL string-இல் இணைக்காமல் parameter binding பயன்படுத்தவும்.', 'Direct string concatenation allows SQL injection (`\' OR 1=1 --`). Replace with bound placeholders (`?` / `:param`).', r'''// VULNERABLE:
"SELECT * FROM users WHERE email = '" + email + "'";

// SAFE (parameterized):
db.query("SELECT id, name, role FROM users WHERE email = ?", [email]);'''),
      ('Backoff', 'Retry Helper', 'Write pseudo-code/logic for exponential backoff with jitter when retrying transient `5xx`/network errors.', 'retry', 'Double wait each attempt, cap max delay, add random jitter to avoid thundering herd.', 'ஒவ்வொரு retry-க்கும் wait நேரத்தை இரட்டிப்பாக்கி சிறிய random jitter சேர்க்கவும்.', 'Retry only transient failures (`IOException`, `429`, `502–504`) up to N attempts with capped exponential backoff plus random jitter.', r'''Future<T> retryWithBackoff<T>(Future<T> Function() fn, {int max = 4}) async {
  for (var attempt = 0; attempt < max; attempt++) {
    try {
      return await fn();
    } on TransientException {
      if (attempt == max - 1) rethrow;
      final baseMs = min(8000, 500 * pow(2, attempt).toInt());
      final jitter = Random().nextInt(250);
      await Future.delayed(Duration(milliseconds: baseMs + jitter));
    }
  }
  throw StateError('Unreachable');
}'''),
      ('Algorithm', 'Two Sum O(n)', 'Solve Two Sum in O(n) time: return indices of two numbers adding to `target`. Explain edge cases.', 'DSA', 'Single-pass HashMap stores value → index; check `target - n` before inserting.', 'HashMap வைத்து ஒவ்வொரு எண்ணுக்கும் (target - n) ஏற்கனவே உள்ளதா எனப் பாருங்கள்.', 'One-pass HashMap achieves O(n) time and O(n) space—handle negative numbers, duplicates (`[3,3], target=6`), and no-solution case.', r'''List<int>? twoSum(List<int> nums, int target) {
  final seen = <int, int>{};
  for (var i = 0; i < nums.length; i++) {
    final need = target - nums[i];
    if (seen.containsKey(need)) return [seen[need]!, i];
    seen[nums[i]] = i;
  }
  return null;
}'''),
      ('Algorithm', 'LRU Cache', 'How do you implement an O(1) LRU cache conceptually, and what data structures combine to do it?', 'LRU', 'HashMap + Doubly Linked List (or LinkedHashMap in Dart/Java).', 'HashMap + Doubly Linked List இணைத்தால் get மற்றும் put இரண்டும் O(1).', 'Store key→node in a HashMap and maintain recency order in a Doubly Linked List (evict tail on capacity overflow). In Dart/Java `LinkedHashMap` preserves insertion order.', r'''// Move hit to MRU end using LinkedHashMap:
V? get(K key) {
  final val = _map.remove(key);
  if (val != null) _map[key] = val;
  return val;
}
void put(K key, V value) {
  _map.remove(key);
  _map[key] = value;
  if (_map.length > capacity) _map.remove(_map.keys.first);
}'''),
      ('Algorithm', 'String Clean', r'Write a clean validator checking if a scanned barcode matches `^[A-Z]{2,4}-\d{4,8}$` after stripping control characters.', 'regex', 'Strip `\\r\\n`/spaces, uppercase, preserve leading zeros as String.', 'newline/whitespace நீக்கி uppercase மாற்றி String ஆகவே சரிபார்க்கவும்.', 'Industrial scanners append `\\r\\n` or stray spaces. Always normalize control characters while preserving leading zeros in numeric IDs.', r'''final _codePattern = RegExp(r'^[A-Z]{2,4}-\d{4,8}$');
String? normalizeBarcode(String raw) {
  final clean = raw.replaceAll(RegExp(r'[\r\n\t\s]+'), '').toUpperCase();
  return _codePattern.hasMatch(clean) ? clean : null;
}'''),
      ('Pagination', 'Cursor Page', 'Show the response contract and SQL query for stable cursor-based pagination.', 'cursor', 'Fetch `limit + 1` rows to compute `hasMore` without running a slow `COUNT(*)`.', 'limit + 1 வரிசை எடுத்தால் COUNT(*) இல்லாமலே hasMore தெரியும்.', 'Ordering by `(created_at DESC, id DESC)` breaks ties deterministically, and fetching `limit + 1` rows tells you `hasMore` cheaply.', r'''SELECT id, title, created_at
FROM tickets
WHERE (created_at, id) < (:cursorTime, :cursorId)
ORDER BY created_at DESC, id DESC
LIMIT :limitPlusOne;'''),
      ('Validation', 'Safe Parse', 'Write a defensive JSON helper parsing an integer count whether backend sends `42`, `"42"`, `42.0`, or `null`.', 'JSON', 'Handle `int`, `num`, `String`, and default fallback safely.', 'backend 42 அல்லது "42" அல்லது null அனுப்பினாலும் crash ஆகாமல் மாற்றும் helper.', 'Legacy APIs often change types silently. A tiny defensive parser prevents sudden type-cast crashes in production.', r'''int parseInt(dynamic v, {int fallback = 0}) => switch (v) {
  int i => i,
  num n => n.toInt(),
  String s => int.tryParse(s.trim()) ?? fallback,
  _ => fallback,
};'''),
      ('Concurrency', 'Parallel Guard', 'Explain what happens if one future fails in `Future.wait([...])`—and how to collect partial successes.', 'Future.wait', 'Wrap each branch or catch individually so one failure does not abort all.', 'ஒரு API தோல்வி மற்ற முடிவுகளை அழிக்காமல் இருக்க தனித்தனியே catch செய்யவும்.', 'By default `Future.wait` rejects on the first error. Wrap each task to return a `Result` object so you render healthy widgets alongside a localized error card.', r'''Future<Result<T>> _safe<T>(Future<T> Function() fn) async {
  try { return Ok(await fn()); }
  catch (e) { return Err(e.toString()); }
}
final [orders, alerts] = await Future.wait([
  _safe(repo.getOrders),
  _safe(repo.getAlerts),
]);'''),
      ('Java OOP', 'Equals Hash', 'In Java/Kotlin/Dart, what breaks inside a `HashSet` or `HashMap` if you override `equals()` without `hashCode()`?', 'hashCode', 'Equal objects may land in different buckets and lookups fail silently!', 'equals override செய்தால் hashCode-ம் கட்டாயம் match ஆக வேண்டும்.', 'The hash contract requires equal objects to share the exact same `hashCode`. Violating it breaks `Set.contains`, `Map` lookups, and `Equatable`/BLoC comparisons.', r'''// Contract rule:
// If a == b, then a.hashCode == b.hashCode MUST be true.
// Mutating fields used in hashCode while inside a Set loses the item!'''),
      ('Rate Limit', 'Throttle Tap', 'Write a simple reusable `Throttle` helper limiting button presses to once per 800ms.', 'throttle', 'Record `_lastRun`, skip calls within cooldown window.', 'cooldown நேரத்திற்குள் மீண்டும் அழுத்தினால் புறக்கணிக்கும் சிறிய helper.', 'Unlike debounce (waits until user stops), throttle executes immediately on the first tap and ignores rapid follow-up taps for 800ms.', r'''class TapThrottler {
  TapThrottler([this.window = const Duration(milliseconds: 800)]);
  final Duration window;
  DateTime? _last;
  void run(VoidCallback action) {
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < window) return;
    _last = now;
    action();
  }
}'''),
    ];
    for (final (cat, shortLabel, q, focus, tip, ta, ans, code) in universalCoding) {
      if (buckets[ResumeQuestionType.coding]!.length >= 22) break;
      addQ(
        type: ResumeQuestionType.coding,
        category: '$cat • $shortLabel',
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        code: code,
        difficulty: 'Mid',
      );
    }

    // Extra coding items in case a non-Flutter, non-Android resume still needs to reach 22
    final extraCoding = <(String, String, String, String, String, String, String)>[
      ('State Machine', 'Write a strict transition guard function rejecting invalid jumps like `PENDING → CLOSED`.', 'state machine', 'Map each status to its allowed next statuses using a `Set`.', 'ஒவ்வொரு நிலைக்கும் அனுமதிக்கப்பட்ட அடுத்த நிலைகளை Map-ல் வையுங்கள்.', 'A lookup table makes allowed workflow transitions explicit, self-documenting, and trivial to unit-test for every illegal jump.', r'''const allowed = {
  'PENDING': {'IN_PROGRESS', 'CANCELLED'},
  'IN_PROGRESS': {'ON_HOLD', 'RESOLVED'},
  'ON_HOLD': {'IN_PROGRESS'},
  'RESOLVED': {'CLOSED', 'IN_PROGRESS'},
  'CLOSED': <String>{},
};
bool canMove(String from, String to) => allowed[from]?.contains(to) ?? false;'''),
      ('JSON Merge', 'Write a pure function merging fresh server rows into cached rows without wiping pending offline edits.', 'sync', 'Keep local rows where `isDirty == true`; update all clean rows from server.', 'isDirty=true உள்ள offline மாற்றங்களை overwrite செய்யாமல் server தரவை merge செய்யவும்.', 'Never blind-replace local tables when pending offline mutations exist. Merge server updates only onto clean rows and flag conflicts where both changed.', r'''List<Row> merge(List<Row> local, List<Row> server) {
  final map = {for (final r in server) r.id: r};
  for (final l in local) {
    if (l.isDirty) map[l.id] = l; // Preserve unsynced local edit
  }
  return map.values.toList();
}'''),
      ('Chunk Batch', 'Split a list of 500 offline items into chunks of 50 before uploading sequentially to the server.', 'batching', 'Iterate with `i += size` and clamp `min(i + size, list.length)`.', '500 item-களை ஒரே payload-க்கு பதில் 50-50 ஆக பிரித்து அனுப்புங்கள்.', 'Chunking prevents huge payloads, server timeouts, and all-or-nothing retries.', r'''Iterable<List<T>> chunk<T>(List<T> items, int size) sync* {
  for (var i = 0; i < items.length; i += size) {
    yield items.sublist(i, min(i + size, items.length));
  }
}'''),
      ('Redaction', 'Write a tiny log sanitizer masking `Authorization`, `password`, and `token` keys before writing crash logs.', 'security', 'Case-insensitive key check replacing values with `[REDACTED]`.', 'log-ல் token, password போன்ற முக்கிய விவரங்களை [REDACTED] என மறைக்கவும்.', 'Never print secrets in production diagnostics. Recursively redact sensitive keys before shipping breadcrumbs to Crashlytics or log files.', r'''Map<String, dynamic> redact(Map<String, dynamic> m) => {
  for (final e in m.entries)
    e.key: RegExp('token|password|auth|secret', caseSensitive: false)
            .hasMatch(e.key)
        ? '[REDACTED]'
        : e.value,
};'''),
      ('Test Mock', 'Show how Arrange–Act–Assert structures a clean unit test for validating a business rule.', 'testing', 'One behavior per test, deterministic inputs, clear failure message.', 'ஒரு test = ஒரு விதி; Arrange → Act → Assert வரிசை தெளிவாக இருக்க வேண்டும்.', 'Keep tests fast, isolated from network/clock, and named after the exact rule being protected.', r'''test('rejects zero or negative quantity', () {
  // Arrange
  final input = ConfirmRequest(orderId: '1001', qty: 0);
  // Act
  final result = validateConfirm(input);
  // Assert
  expect(result.isValid, isFalse);
});'''),
      ('Frequency', 'Find the top 3 most frequent error codes from a list of 10,000 log entries.', 'DSA', 'Count in Map in O(n), sort entries descending, take 3.', 'Map-இல் count செய்து descending sort செய்து முதல் 3-ஐ எடுக்கவும்.', 'Single pass counts codes in O(n), then sort unique error codes (`k << n`) descending and return the top 3.', r'''List<String> top3Errors(List<String> codes) {
  final freq = <String, int>{};
  for (final c in codes) { freq[c] = (freq[c] ?? 0) + 1; }
  final sorted = freq.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return sorted.take(3).map((e) => e.key).toList();
}'''),
      ('Null Guard', 'Rewrite deeply nested null checks cleanly with guard clauses (early returns).', 'readability', 'Fail fast at top of function to keep happy path unindented.', 'ஆழமான if nesting-ஐ தவிர்த்து early return மூலம் சுத்தமாக எழுதவும்.', 'Early returns cut nesting depth, make edge cases obvious, and prevent forgotten `else` branches.', r'''String displayName(User? user) {
  if (user == null) return 'Guest';
  final name = user.fullName?.trim();
  if (name == null || name.isEmpty) return user.email;
  return name;
}'''),
      ('Date Diff', 'Compute overdue SLA minutes safely in UTC without DST/timezone bugs.', 'timezone', 'Compare epoch ms or UTC `DateTime` values strictly.', 'local time தவிர்த்து UTC epoch milliseconds-ஐ ஒப்பிட்டு வித்தியாசம் கணக்கிடுங்கள்.', 'Converting both instants to UTC before subtracting prevents 1-hour DST jumps or device timezone mismatches.', r'''int overdueMinutes(int dueUtcMs, int nowUtcMs) {
  final diffMs = nowUtcMs - dueUtcMs;
  return diffMs <= 0 ? 0 : diffMs ~/ 60000;
}'''),
      ('Debounce', 'Implement a clean `Debouncer` class that delays search callbacks until the user pauses typing for 350ms.', 'debounce', 'Cancel previous timer before scheduling new one, plus `dispose()`.', 'பழைய Timer-ஐ cancel செய்து புதியது அமைத்து, dispose-இல் சுத்தம் செய்யவும்.', 'Debouncing cuts noisy API calls by 80–90% on search boxes; always expose `dispose()` to cancel dangling timers.', r'''class Debouncer {
  Debouncer([this.delay = const Duration(milliseconds: 350)]);
  final Duration delay;
  Timer? _t;
  void run(VoidCallback fn) { _t?.cancel(); _t = Timer(delay, fn); }
  void dispose() => _t?.cancel();
}'''),
      ('Singleton', 'Explain the thread-safety risk in naive lazy singletons and show safe construction.', 'design pattern', 'Prefer constructor DI over global mutable singletons; static final is atomic.', 'global mutable singleton விட DI + constructor injection test செய்ய எளிது.', 'Global singletons hide dependencies and complicate parallel tests. When truly needed, rely on language-guaranteed lazy-final initialization or DI scopes.', r'''class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._(); // Thread-safe lazy init
}'''),
    ];
    for (final (cat, q, focus, tip, ta, ans, code) in extraCoding) {
      if (buckets[ResumeQuestionType.coding]!.length >= 22) break;
      addQ(
        type: ResumeQuestionType.coding,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        code: code,
        difficulty: 'Core',
      );
    }

    // =========================================================================
    // 7. REAL-TIME PRODUCTION SCENARIOS (target 22)
    // =========================================================================
    final scenarios = <(String, String, String, String, String, String)>[
      ('HTTP 200 Error', 'An enterprise/SAP API returns HTTP `200 OK`, yet the action actually failed with `"TYPE": "E"` inside JSON. How do you handle it?', 'SAP', 'Inspect BOTH HTTP status and business envelope status inside the DTO parser.', 'HTTP 200 வந்தாலும் JSON-இல் business error code உள்ளதா எனப் பார்க்க வேண்டும்.', 'Never treat `statusCode == 200` as automatic success in enterprise integrations. Parse the inner envelope (`TYPE == E/A`, `success == false`) and throw a typed `BusinessException` with the exact server message.'),
      ('POST Timeout', 'A critical `POST` submission times out at 30 seconds. How do you avoid double-posting data?', 'timeout', 'Set status to `VERIFY_PENDING`, never blind-retry without an idempotency key.', 'POST timeout ஆனால் வெற்றியா தோல்வியா எனத் தெரியாது; verify endpoint மூலம் சரிபார்க்கவும்.', 'Mark the submission `UNKNOWN / VERIFY_PENDING` instead of green success or blind retry. Query the server by client reference/idempotency key (or let supervisor confirm) before allowing resubmission.'),
      ('Poison Pill', 'Item #3 of a 40-item offline queue keeps returning HTTP `400`. How do you stop it from blocking items #4–#40?', 'offline', 'Separate retryable (`5xx`/network) from non-retryable (`400`/`422`).', 'Item #3-ஐ FAILED_ACTION_REQUIRED எனக் குறித்து மற்ற independent item-களை sync செய்யுங்கள்.', 'Only halt/backoff the queue on transient errors. Mark permanent `400`/`422` items `FAILED_ACTION_REQUIRED` with the server message, alert the user to fix/skip it, and keep draining independent entries.'),
      ('OS Crash Spike', 'After a release, Crashlytics shows a crash spike ONLY on the latest Android 14/iOS version. Walk through your first 30 minutes.', 'Crashlytics', 'Check Vitals, symbolicate stack trace, inspect OS breaking changes, halt rollout.', 'Staged rollout-ஐ நிறுத்தி, mapping.txt மூலம் crash trace கண்டுபிடித்து hotfix வெளியிடுங்கள்.', 'Pause staged rollout (e.g., at 10%). Check affected version/OS/device, ensure `mapping.txt`/dSYM symbols are uploaded, audit breaking changes (`POST_NOTIFICATIONS`, foreground service types, R8 Gson stripping), reproduce, add regression test, and ramp hotfix slowly.'),
      ('25 FPS List', 'A list with 2,000 items stutters at 25 FPS on a budget phone. How do you diagnose and fix it?', 'performance', 'Profile mode only! DevTools Frame Chart → UI vs Raster thread.', 'Debug-இல் அல்ல, Profile mode-இல் DevTools மூலம் UI vs Raster bottleneck கண்டுபிடிக்கவும்.', 'Measure in `--profile` mode using DevTools Performance. If UI thread spikes, switch to `ListView.builder`, `itemExtent`, `BlocSelector`, and lighter `build()`. If Raster spikes, resize images (`cacheWidth`), cut `Opacity`/`BackdropFilter`/`BoxShadow`, and add `RepaintBoundary`.'),
      ('Memory Leak', 'Opening and closing a scanner/camera screen 30 times causes an OOM crash. How do you find the leak?', 'memory', 'Compare DevTools Heap Snapshots before/after 10 cycles + force GC.', 'Heap Snapshot diff எடுத்து dispose ஆகாத Controller/Subscription-ஐக் கண்டறியவும்.', 'Capture heap snapshot #1 on Home, navigate in/out 10×, force GC, capture snapshot #2, and check retained instances (`CameraController`, `StreamSubscription`, `TextEditingController`, `WidgetsBindingObserver`, `OverlayEntry`, or singleton-scoped BLoC).'),
      ('Security Audit', 'A pen-test flags 3 issues: tokens in `SharedPreferences`, full HTTP logs in release, and hidden Admin button. How do you fix all 3?', 'security', 'Keystore/Keychain, gate logs behind debug + redact, enforce RBAC server-side.', 'Secure storage, kDebugMode log gate, மற்றும் backend RBAC என மூன்றையும் சரி செய்யவும்.', 'Move tokens to `flutter_secure_storage`/Keystore with backups disabled, guard loggers with `kDebugMode`/`BuildConfig.DEBUG` + header redaction, and enforce every role check on the backend API.'),
      ('Race Approvers', 'Two managers tap Approve and Reject on the exact same request at the same second. Prevent silent overwrite.', '409', 'Atomic conditional UPDATE with `version` column → return `409 Conflict`.', 'Optimistic locking மூலம் இரண்டாவது மாற்றத்திற்கு 409 Conflict காட்டுங்கள்.', 'Use optimistic locking (`WHERE id=? AND status=\'PENDING\' AND version=?`). The loser gets `409`, refreshes local data, and sees who already decided the request.'),
      ('CORS Failure', 'Your web app works in Postman and mobile apps, yet fails in Chrome with a CORS error on Netlify/Render.', 'CORS', 'Check DevTools Network for OPTIONS status AND cold-start 502 masking as CORS.', 'OPTIONS preflight header சரிபார்க்கவும்; Render 502 cold-start-ம் CORS பிழை போலக் காட்டும்.', 'Inspect the actual `OPTIONS` request in Chrome DevTools. Return `200`/`204` without auth plus `Access-Control-Allow-Origin` (exact origin), `Allow-Headers: Content-Type, Authorization`, and `Allow-Methods`—and verify Render/AWS isn’t returning a `502` lacking headers.'),
      ('Store Rejection', 'Name 3 real-world App Store / Play Store blockers that happen right before launch and how you prevent them.', 'release', 'iOS privacy plist/account deletion; Android target SDK, Data Safety, R8 release test.', 'Privacy string, account deletion, Data Safety, மற்றும் Release build சோதனை அவசியம்.', 'iOS: missing `NSCameraUsageDescription`, `PrivacyInfo.xcprivacy`, or in-app account deletion. Android: stale target SDK, Data Safety mismatch with Firebase SDKs, and R8 stripping Gson/Retrofit models—always test the signed release AAB/IPA.'),
      ('Shared Logout', 'On a shared warehouse/office handheld, User A logs out and User B logs in—suddenly User B sees User A’s push notifications and cached data.', 'FCM', 'Unlink FCM token on logout + clear/namespace local DB per userId.', 'Logout-இல் FCM token unlink செய்து, local data-வை userId அடிப்படையில் பிரிக்கவும்.', 'On logout, call backend to dissociate the device FCM token, clear secure storage and in-memory state, and wipe or strictly partition local DB tables by `userId`.'),
      ('Silent API Drift', 'Backend renames `user_name` to `full_name` in production without notifying mobile. How do you recover and prevent it?', 'API', 'Graceful fallback UI, hotfix/server alias, contract tests + API versioning.', 'API contract test மற்றும் versioning வைத்து திடீர் மாற்றங்களைத் தடுக்கலாம்.', 'Ask backend to restore backward-compatible alias temporarily (faster than store review!), ship defensive parser update, and prevent recurrence with OpenAPI contract checks and versioned endpoints (`/v2/`).'),
      ('Cold Start Slow', 'App takes 6 seconds to show the first interactive screen. How do you cut cold start in half?', 'startup', 'Defer non-critical SDK init, drop blocking awaits before `runApp()`, optimize splash.', 'runApp()-க்கு முன் முக்கியமில்லாத SDK await-களைத் தவிர்த்து lazy init செய்யவும்.', 'Profile startup timeline, remove heavy synchronous work and sequential network calls before `runApp()`, initialize analytics/non-critical SDKs after the first frame, and cache minimal bootstrap state locally.'),
      ('Upgrade Wipe', 'After shipping DB v3, 5% of upgrading users report missing offline records. What likely broke?', 'migration', 'Broken migration script, skipped v1→v3 path, or fallbackToDestructiveMigration.', 'v1→v2→v3 பாதைகளையும் destructive fallback இல்லாததையும் சரிபார்க்கவும்.', 'Audit migration paths (especially users jumping v1→v3!), check column defaults and constraints, remove destructive fallbacks, ship a safe recovery migration immediately, and add migration unit tests using real older DB files.'),
      ('SSL Expiry', 'All API calls suddenly fail with `HandshakeException` for every user at 12:00 AM. Diagnose and prevent.', 'TLS', 'Expired/incomplete TLS certificate chain or wrong device clock.', 'Certificate காலாவதி அல்லது chain பிழையைச் சரிபார்த்து auto-renewal + alert அமைக்கவும்.', 'Inspect certificate expiry and intermediate chain immediately, renew/deploy via CDN/load balancer, check whether single users simply have wrong device date, and add 30-day expiry alerts.'),
      ('Battery Drain', 'Users complain your workforce/tracking app drains 25% battery in 2 hours. What do you inspect?', 'battery', 'GPS accuracy/interval, aggressive polling, wake locks, background loops.', 'அடிக்கடி GPS/polling/wake-lock ஓடுகிறதா எனப் பார்த்து battery-friendly mode அமைக்கவும்.', 'Switch continuous high-accuracy GPS to balanced/significant-change updates, stop timers/streams in background (`AppLifecycleState`), replace tight polling with FCM/SSE/adaptive backoff, and check Android Profiler Energy view.'),
      ('VIP Single Bug', 'One client reports a random crash on a single device model that your team cannot reproduce. How do you triage?', 'debugging', 'Check device model/RAM/OS/breadcrumbs, log safely, inspect vendor quirks, remote flag.', 'Device RAM/OS/vendor விவரங்களும் non-PII breadcrumbs-உம் சேகரித்து ஆராயவும்.', 'Gather app version, OS/OEM (battery killers, WebView version), free RAM/storage, and non-PII action breadcrumbs in Crashlytics; reproduce via cloud device lab; wrap risky native plugin calls defensively.'),
      ('Data Missing', 'A user complains *"I reinstalled the app and all my drafts disappeared."* How do you respond?', 'offline', 'Distinguish local-only drafts vs server-synced data; explain clearly and fix architecture.', 'Local draft-ஐ server-க்கு sync செய்யாவிட்டால் reinstall-இல் போய்விடும்.', 'Verify if drafts were local-only vs synced. Communicate honestly, avoid false promises, and propose periodic server draft autosave + clear "Not synced yet" indicator in the UI.'),
      ('10x Traffic', 'An announcement brings 10× normal users at 9 AM and APIs slow to 12s. How does the mobile client protect both users and backend?', 'scaling', 'Exponential backoff + jitter, request coalescing, cached fallback, circuit breaker.', 'retry storm தவிர்க்க jitter backoff, local cache மற்றும் request deduplication.', 'Avoid retry storms! Add jittered backoff, honor `Retry-After` on `429`/`503`, serve cached read screens, coalesce duplicate in-flight requests, and paginate aggressively.'),
      ('Hotfix Split', 'A critical bug hits production while the team is halfway through a big risky sprint feature. How do you ship the hotfix safely?', 'git', 'Branch from release tag, minimal cherry-pick fix, tag & merge back to main.', 'release tag-இலிருந்து தனி hotfix branch உருவாக்கி குறைந்த மாற்றத்துடன் வெளியிடவும்.', 'Cut a `hotfix/` branch straight from the production release tag, apply the minimal targeted fix + regression test, test release build, ship immediately, then merge back into `main`/`develop`.'),
      ('Flaky Network', 'In a steel yard or factory basement, signal flips between 4G and Offline every 15 seconds. How should the app behave?', 'network', 'Don’t trust connectivity flag alone; actual request result decides offline fallback.', 'connectivity icon-ஐ மட்டும் நம்பாமல், உண்மையான request முடிவை வைத்து முடிவு செய்யவும்.', 'A "connected" Wi-Fi icon doesn’t mean internet works (captive portal/packet loss). Trigger sync cautiously on real reachability, cancel lingering requests quickly with short timeouts, keep cached UI responsive, and avoid annoying popup storms.'),
      ('Data Corruption', 'An API returns `200` with duplicate IDs inside a paginated list causing Flutter `ValueKey` crash / RecyclerView glitch. How do you handle it?', 'dedup', 'Deduplicate merged pages by stable ID in the repository + log backend anomaly.', 'pages இணைக்கும்போது ID அடிப்படையில் deduplicate செய்தால் duplicate key crash வராது.', 'Deduplicate merged pages by ID (`LinkedHashMap`) inside the repository/BLoC while keeping order, notify backend about unstable ordering/offset drift, and switch toward cursor pagination.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in scenarios) {
      if (buckets[ResumeQuestionType.realTimeScenario]!.length >= 22) break;
      addQ(
        type: ResumeQuestionType.realTimeScenario,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Senior',
      );
    }

    // =========================================================================
    // 8. PROJECT DEEP DIVES (target 16)
    // =========================================================================
    final projectItems = <(String, String, String, String, String, String)>[
      ('Project Ownership', 'Walk me through "${pj(0)}" from problem statement to release—clearly separating your personal work from the team’s.', 'project', 'Name modules you owned (UI, state, API, DB, tests, release).', 'குழு வேலையையும் உங்கள் நேரடிப் பங்களிப்பையும் தெளிவாகப் பிரித்துக் கூறுங்கள்.', 'Summarize the business problem, users, your exact modules, architecture flow (`UI → State → Repo → API/DB`), and the final production outcome.'),
      ('Project Flow', 'Trace one complete end-to-end user action inside "${pj(0)}"—from tap/scan to backend response to UI state update.', 'flow', 'Be ready to whiteboard every layer and error branch.', 'tap/scan → state → repo → API/DB → UI update என முழுப் பயணத்தைச் சொல்லுங்கள்.', 'Step through input validation, event dispatch, loading state, DTO mapping, server validation/persistence, success UI update, and failure/offline branch.'),
      ('Project Challenge', 'What was the single hardest technical bug or blocker in "${pj(0)}", and how did you prove the root cause?', 'blocker', 'Use Symptom → Investigation → Root cause → Fix → Verification.', 'பிரச்சனை → ஆய்வு → மூல காரணம் → தீர்வு → சரிபார்ப்பு எனச் சொல்லுங்கள்.', 'Focus on a concrete issue (race condition, SAP quirk, memory leak, CORS, or migration), describe logs/tools used, and state how you verified it wouldn’t regress.'),
      ('Project Redesign', 'If you rebuilt "${pj(1)}" from scratch today, what ONE architectural decision would you change and why?', 'redesign', 'Show reflection and growth without trashing your past team.', 'இன்று புதிதாக எழுதினால் மாற்றும் ஒரு முடிவையும், காரணத்தையும் கூறுங்கள்.', 'Pick a realistic upgrade—such as adding sealed states/Dart 3, automated `bloc_test`/CI early, cursor pagination, or stricter idempotency/offline queue design.'),
      ('Project Scale', 'If active users on "${pj(0)}" grew 10× overnight, what part of your mobile app or backend would bottleneck first?', 'scale', 'Discuss payload size, list rendering, DB indexes, polling, and rate limits.', '10 மடங்கு பயனர்கள் வந்தால் முதலில் மெதுவாகும் பகுதியையும் தீர்வையும் சொல்லுங்கள்.', 'Identify the real bottleneck (unindexed queries, unpaginated payloads, aggressive polling, cold-starting host), then outline targeted optimizations.'),
      ('Project Offline', 'How does "${pj(1)}" behave when connectivity drops midway through a critical operation?', 'offline', 'State truthfully whether offline mode exists—and how you would harden it.', 'உண்மையாக உள்ள offline வசதியைச் சொல்லி, மேலும் மேம்படுத்தும் வழியையும் கூறுங்கள்.', 'Explain cache read behavior, pending queue/retry limits if supported, or clear failure state with zero false-success messages if online-only.'),
      ('Project Testing', 'How did you actually test "${pj(0)}" before release across edge cases and real devices?', 'testing', 'Mention unit/widget tests, Postman, manual matrix, and release-mode checks.', 'unit test, Postman, real device, release build சோதனைகளை விளக்குங்கள்.', 'Cover happy path + error/timeout/empty cases, real hardware/screen sizes, release-mode obfuscation smoke test, and regression checks after bug fixes.'),
      ('Project Trade-off', 'Share one practical trade-off you made in "${pj(1)}" to hit a launch deadline cleanly.', 'trade-off', 'Explain what you deferred, risk accepted, and follow-up plan.', 'வேகத்திற்காக எதை ஒத்திவைத்தீர்கள், பிறகு எப்படிச் சரி செய்தீர்கள் எனக் கூறுங்கள்.', 'Show pragmatic judgment: shipping core reliable workflows first while tracking deferred polish/optimizations explicitly as tech debt.'),
      ('Project Metrics', 'What measurable result, user feedback, or reliability improvement came from "${pj(0)}"?', 'metrics', 'Only cite true metrics—never invent percentages on the spot!', 'உண்மையான எண்ணிக்கை/பயனர் பயனை மட்டும் கூறுங்கள்; கற்பனை வேண்டாம்.', 'Highlight concrete impact you can defend (reduced manual entry time, crash-free stability, faster sync, downloads, or smoother release cadence).'),
      ('Project API', 'Walk through a tricky API request/response contract in "${pj(0)}" and how you handled unexpected responses.', 'API', 'Explain auth headers, payload fields, error envelopes, and Postman debugging.', 'API payload, auth, error format மற்றும் unexpected response கையாளுதலைக் கூறுங்கள்.', 'Describe auth mechanism, key fields, typed error mapping, and how you coordinated contract fixes with the backend team using Postman.'),
      ('Project Security', 'How did you protect sensitive tokens, user data, and role permissions in "${pj(1)}"?', 'security', 'Mention HTTPS, secure storage, no hardcoded secrets, redacted logs, backend auth.', 'Token பாதுகாப்பு, HTTPS, log மறைத்தல், server-side RBAC ஆகியவற்றைக் கூறுங்கள்.', 'Confirm zero hardcoded secrets, HTTPS transport, secure token storage, debug-only logging, and server-enforced authorization.'),
      ('Project Release', 'Describe your release checklist and post-release monitoring for "${pj(0)}".', 'release', 'Versioning, signing, prod env, release smoke test, Crashlytics/store vitals.', 'Version, signing, prod URL, release test மற்றும் Crashlytics கண்காணிப்பு.', 'Verify version codes, signing keys, production base URLs, permissions, run release smoke checks, use staged rollout where available, and watch Crashlytics immediately after launch.'),
      ('Project Handoff', 'If a new developer joined your team tomorrow to maintain "${pj(0)}", what would confuse them first?', 'handoff', 'Honest answer: naming, setup docs, hidden business rules, missing tests.', 'புதியவருக்கு குழப்பமான இடத்தையும், அதை எளிதாக்கும் வழியையும் கூறுங்கள்.', 'Identify the trickiest setup step (flavors, API envs, scanner setup, SAP codes) and explain how concise README docs and modular code speed up onboarding.'),
      ('Project Tech Debt', 'What technical debt exists in "${pj(1)}" today, and how would you convince your manager to allocate time to fix it?', 'tech debt', 'Frame debt in business terms: bug rate, release speed, crash risk.', 'manager-க்கு தொழில்நுட்பச் சொல்லல்ல, bug/நேர சேமிப்பு அடிப்படையில் விளக்குங்கள்.', 'Link the refactor directly to fewer production bugs, faster feature delivery, or lower onboarding cost, and propose doing it incrementally alongside features.'),
      ('Project Pitch', 'Give a crisp 60-second executive pitch explaining "${pj(0)}" to a non-technical CEO.', 'pitch', 'Skip jargon—focus on who uses it, pain solved, and business value.', 'தொழில்நுட்பச் சொற்கள் தவிர்த்து, வணிகப் பயனை 60 வினாடியில் கூறுங்கள்.', 'Lead with the operational problem it removed, how teams use it daily in one line, and the tangible speed/accuracy benefit delivered.'),
      ('Project Next', 'If given 2 extra weeks on "${pj(0)}" with zero new UI screens, what high-impact engineering upgrade would you ship?', 'improvement', 'Pick one evidence-backed improvement: tests, offline sync, profiling, or CI.', 'ஆதார அடிப்படையில் (Crashlytics/profiling) அதிகப் பயன் தரும் மேம்பாட்டைக் கூறுங்கள்.', 'Prioritize using crash logs, profiling, and support tickets—for example raising test coverage on core workflows, hardening offline retries, or eliminating top rebuild/memory bottlenecks.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in projectItems) {
      addQ(
        type: ResumeQuestionType.projectDeepDive,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Mid',
      );
    }

    // For **All (Basic → Adv)** master mode, keep EVERY unique question across
    // Basic, Mid, and Senior ordered Basic → Mid → Senior for structured study!
    if (seniority == ResumeSeniority.all) {
      int rank(String difficulty) => switch (difficulty) {
        'Basic' => 0,
        'Mid' => 1,
        'Senior' => 2,
        _ => 1,
      };
      final allUnique = <ResumeInterviewQuestion>[
        for (final type in ResumeQuestionType.values) ...buckets[type]!,
      ]..sort((a, b) => rank(a.difficulty).compareTo(rank(b.difficulty)));

      return <ResumeInterviewQuestion>[
        selfIntro,
        for (var i = 0; i < allUnique.length; i++)
          ResumeInterviewQuestion(
            index: i + 1,
            category: allUnique[i].category,
            type: allUnique[i].type,
            question: allUnique[i].question,
            focusKeyword: allUnique[i].focusKeyword,
            tip: allUnique[i].tip,
            tamilTip: allUnique[i].tamilTip,
            modelAnswerHint: allUnique[i].modelAnswerHint,
            codeSnippet: allUnique[i].codeSnippet,
            difficulty: allUnique[i].difficulty,
            followUpQuestion: allUnique[i].followUpQuestion,
            isResumeGrounded: allUnique[i].isResumeGrounded,
          ),
      ];
    }

    // Flatten while honoring balanced bucket quotas up to 149 items (+ Q1 Self Intro = 150)
    final targetQuotas = <ResumeQuestionType, int>{
      ResumeQuestionType.introBehavioral: 15,
      ResumeQuestionType.fundamentals: 20,
      ResumeQuestionType.architecture: 18,
      ResumeQuestionType.apisAndData: 18,
      ResumeQuestionType.functional: 18,
      ResumeQuestionType.coding: 22,
      ResumeQuestionType.realTimeScenario: 22,
      ResumeQuestionType.projectDeepDive: 16,
    };

    final combined = <ResumeInterviewQuestion>[];
    for (final type in ResumeQuestionType.values) {
      final quota = targetQuotas[type] ?? 0;
      combined.addAll(buckets[type]!.take(quota));
    }

    // Add any leftover unique items from buckets that exceeded quota before topping up.
    if (combined.length < totalBankSize - 1) {
      for (final type in ResumeQuestionType.values) {
        final quota = targetQuotas[type] ?? 0;
        for (final extra in buckets[type]!.skip(quota)) {
          if (combined.length >= totalBankSize - 1) break;
          combined.add(extra);
        }
      }
    }

    // Safety top-up guaranteeing EXACT 150 unique questions even on 1-line resumes.
    var topUp = 1;
    while (combined.length < totalBankSize - 1) {
      final n = topUp++;
      final skill = sk(n);
      final type = ResumeQuestionType.values[n % ResumeQuestionType.values.length];
      final candidate = ResumeInterviewQuestion(
        index: 0,
        category: 'Resume Deep Dive',
        type: type,
        question:
            'Scenario #$n: How does your experience with $skill prepare you to solve a high-impact production issue as a $role?',
        focusKeyword: skill,
        tip: 'Structure as: diagnose with data → isolate root cause → ship safe fix → prevent repeat.',
        tamilTip: 'தரவு ஆய்வு → மூல காரணம் → பாதுகாப்பான தீர்வு → தடுப்பு நடவடிக்கை என விளக்குங்கள்.',
        modelAnswerHint:
            'With $skill, I reproduce the issue cleanly, check logs/metrics, ship a tested minimal fix, and add a safeguard against regressions.',
      );
      final normQ = candidate.question.toLowerCase().trim();
      final key = '${candidate.category.toLowerCase()}|$normQ';
      if (seenQuestions.add(normQ) && seenKeys.add(key)) {
        combined.add(candidate);
      }
    }

    final trimmed = combined.take(totalBankSize - 1).toList();
    return <ResumeInterviewQuestion>[
      selfIntro,
      for (var i = 0; i < trimmed.length; i++)
        ResumeInterviewQuestion(
          index: i + 1,
          category: trimmed[i].category,
          type: trimmed[i].type,
          question: trimmed[i].question,
          focusKeyword: trimmed[i].focusKeyword,
          tip: trimmed[i].tip,
          tamilTip: trimmed[i].tamilTip,
          modelAnswerHint: trimmed[i].modelAnswerHint,
          codeSnippet: trimmed[i].codeSnippet,
          difficulty: trimmed[i].difficulty,
          followUpQuestion: trimmed[i].followUpQuestion,
          isResumeGrounded: trimmed[i].isResumeGrounded,
        ),
    ];
  }
}
