import '../data/models/resume_models.dart';

typedef AddResumeQuestion = void Function({
  required ResumeQuestionType type,
  required String category,
  required String question,
  required String focus,
  required String tip,
  required String tamilTip,
  required String answer,
  String code,
  String difficulty,
  String followUp,
  bool isResumeGrounded,
});

/// True **6+ year Senior / Lead Flutter Developer** question pack dynamically
/// grounded in the candidate's uploaded resume (`role`, `skills`, `projects`,
/// `experienceHighlights`, `domains`, and `claims`).
class SeniorFlutterQuestions {
  const SeniorFlutterQuestions._();

  static ResumeInterviewQuestion buildSeniorSelfIntro({
    required String role,
    required String yearsLabel,
    required String experienceSummary,
    required List<String> skills,
    required String leadProject,
  }) {
    final top = skills.take(5).join(', ');
    final skillLine = top.isNotEmpty ? top : role;
    return ResumeInterviewQuestion(
      index: 0,
      category: 'Senior Self Intro',
      type: ResumeQuestionType.introBehavioral,
      difficulty: 'Senior',
      question:
          "Hi! You're interviewing for a Senior $role role ($yearsLabel). Walk me through your architectural ownership, the scale of apps you've led—such as \"$leadProject\"—your core stack, and how you raise engineering quality across a team.",
      focusKeyword: role,
      tip: 'Hit 4 pillars in 90s: Scale & Years → Architecture Ownership (e.g. "$leadProject") → Reliability/Performance Impact → Mentoring & Why Next.',
      tamilTip:
          '90 வினாடியில்: மொத்த அனுபவம் & அளவு → architecture தலைமை → performance/crash மேம்பாடு → team mentoring என 4 புள்ளிகளில் கூறுங்கள்.',
      modelAnswerHint:
          'I am a Senior $role ($experienceSummary) specializing in $skillLine. Recently I architected and owned key modules in "$leadProject", focusing on predictable state management, resilient offline/API sync, profiling, and release reliability. Beyond delivery, I mentor engineers through PR reviews, set testing and lint standards, and partner closely with product and backend teams on trade-offs.',
    );
  }

  /// Populates senior-level questions across ALL 8 [ResumeQuestionType] buckets,
  /// injecting parsed resume projects, skills, experience highlights, and claims.
  static void populate({
    required AddResumeQuestion addQ,
    required String role,
    required String yearsLabel,
    required String Function(int) sk,
    required String Function(int) pj,
    required String Function(int) ex,
    required List<String> allProjects,
    required Set<String> lowerSkills,
    required List<String> claims,
    required bool isFlutter,
    required bool isAndroid,
  }) {
    String cleanProj(String raw) =>
        raw.length > 68 ? '${raw.substring(0, 68)}...' : raw;
    bool hasSkill(String s) => lowerSkills.contains(s.toLowerCase());

    // -------------------------------------------------------------------------
    // 0. HYPER-PERSONALIZED RESUME SKILL-PAIR & MULTI-PROJECT GRILLING
    // -------------------------------------------------------------------------
    final pairChecks = <(bool, String, String, String, String, String, String, String)>[
      (
        isFlutter && (hasSkill('kotlin') || hasSkill('java') || hasSkill('android')),
        'Flutter vs Native',
        'Your resume lists BOTH Flutter and native Android (Kotlin/Java). As a $yearsLabel architect, how do you decide Flutter vs Add-to-App (`FlutterEngineGroup`) vs fully native?',
        'Flutter',
        'Weigh UI parity, shared logic, native SDK intensity, team skill, and `FlutterEngineGroup` memory overhead.',
        'UI ஒற்றுமை, native SDK ஆழம், குழு திறன், மற்றும் FlutterEngineGroup memory செலவை ஒப்பிட்டு முடிவு எடுங்கள்.',
        'Default to Flutter for shared UI/business workflows. Use `FlutterEngineGroup` (Add-to-App) when embedding isolated Flutter modules inside an existing native host with minimal shared-VM RAM cost. Choose pure native for ultra-tight OS hardware/background services.',
        'If embedding 3 Flutter screens inside a native Android app, how does `FlutterEngineGroup` save memory vs creating 3 separate `FlutterEngine`s?',
      ),
      (
        hasSkill('bloc') && hasSkill('provider'),
        'BLoC + Provider',
        'Your resume lists both **BLoC/Cubit** and **Provider**. Why maintain both, and where would mixing them inside one feature create bugs?',
        'BLoC',
        'Clarify DI/simple-state role of Provider vs event-driven business state in BLoC.',
        'Provider-ஐ DI/எளிய state-க்கும், BLoC-ஐ சிக்கலான flow-க்கும் பிரித்துப் பயன்படுத்துங்கள்.',
        'Use Provider (`RepositoryProvider`/DI or theme/locale) for static/simple shared dependencies and BLoC/Cubit for feature state machines. Mixing `ChangeNotifier` mutations with immutable BLoC emissions inside one screen creates dual sources of truth and stale rebuilds.',
        'What exact bug happens if a `ChangeNotifier` mutates a list that a BLoC state also references inside `Equatable.props`?',
      ),
      (
        hasSkill('bloc') && (hasSkill('dio') || hasSkill('rest api')),
        'BLoC + Dio',
        'Trace a cancellation flow from **BLoC → UseCase → Dio** when the user navigates away mid-request inside "${pj(0)}".',
        'Dio',
        'Pass `CancelToken` (or `restartable()`) and cancel in `close()` / ignore `CancelException` cleanly.',
        'பக்கத்தை விட்டு வெளியேறியதும் CancelToken மூலம் API call-ஐ நிறுத்தி state leak தவிர்க்கவும்.',
        'Cancel in-flight HTTP calls with a Dio `CancelToken` scoped to the operation/BLoC lifecycle, catch `DioExceptionType.cancel` silently without emitting false failure UI, and verify `!isClosed` (or use `bloc_concurrency`).',
        'How does Dio behave if the user cancels a `POST` request after the bytes already left the phone?',
      ),
      (
        (hasSkill('floor') || hasSkill('sqlite') || hasSkill('room')) && hasSkill('offline sync'),
        'Local DB + Sync',
        'Since your resume mentions local DB persistence plus offline sync, how do you prevent **UI frame drops** during large bulk sync inserts?',
        'SQLite',
        'Wrap bulk upserts in ONE transaction/batch, parse off the UI isolate, and emit throttled stream updates.',
        'பெரிய sync insert-களை ஒரே transaction/batch ஆக background-இல் நடத்துங்கள்.',
        'Never run 500 individual `INSERT` statements on separate transactions! Parse payloads off the main isolate, apply one atomic DB batch transaction, and debounce reactive `Stream`/`Flow` emissions so the UI doesn’t rebuild 500 times.',
        'What pragma/WAL mode helps SQLite allow concurrent reads while a background sync writes?',
      ),
      (
        hasSkill('crashlytics') && hasSkill('fcm'),
        'FCM + Crashlytics',
        'You list both **FCM** and **Crashlytics**. Walk through debugging a silent crash that happens ONLY when a user taps a push notification while the app is terminated.',
        'FCM',
        'Cold-start `getInitialMessage()` race before DI/Router/Auth initialization completes!',
        'Terminated நிலையில் getInitialMessage() DI/Router/Auth ready ஆகும் முன் இயங்காமல் பார்த்துக்கொள்ளுங்கள்.',
        'Cold-start notification taps fire before auth/DI/router graphs are ready, triggering null route/state crashes. Buffer the pending payload until DI + auth resolve, validate IDs defensively, log non-PII breadcrumbs, and upload dSYM/`mapping.txt` to read the crash trace.',
        'How do you test a terminated-state FCM deep link reliably in CI or on a real device?',
      ),
      (
        hasSkill('unit testing') && hasSkill('widget testing'),
        'Test Gaps',
        'With Unit and Widget tests on your resume, what critical production bugs did those tests **MISS**—and how do Patrol/Golden/Contract tests close the gap?',
        'testing',
        'Unit/widget mocks miss native permissions, OS background kills, real R8 obfuscation, and API drift.',
        'Native permission, R8 release crash, மற்றும் API மாற்றத்தை Patrol/Contract test பிடிக்கும்.',
        'Mocked unit/widget tests cannot catch R8 stripping DTOs, iOS permission plist crashes, native plugin upgrades, or backend contract renames. Pair them with golden tests (UI/font scale), contract tests (OpenAPI), and Patrol E2E smoke tests on signed release builds.',
        'When a widget test passes locally yet fails inconsistently on CI, what are the top 3 causes?',
      ),
    ];
    for (final (cond, cat, q, focus, tip, ta, ans, fu) in pairChecks) {
      if (!cond) continue;
      addQ(
        type: ResumeQuestionType.functional,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        followUp: fu,
        difficulty: 'Senior',
        isResumeGrounded: true,
      );
    }

    // Add true Staff/Senior (6+ yr) platform & lifecycle scenarios
    final staffFlutterScenarios = <(String, String, String, String, String, String, String)>[
      (
        'Render Phase Bug',
        'Explain when Flutter calls `markNeedsBuild()`, `markNeedsLayout()`, and `markNeedsPaint()`—and how a careless `MediaQuery.of(context)` triggers unnecessary layout/build work.',
        'MediaQuery',
        'Use `MediaQuery.sizeOf(context)` / `paddingOf(context)` (`InheritedModel` aspects) instead of `.of(context)`.',
        'MediaQuery.of-க்கு பதில் sizeOf/paddingOf பயன்படுத்தினால் keyboard அனிமேஷனில் முழு திரையும் rebuild ஆகாது.',
        '`markNeedsBuild` re-runs Element `build()`, `markNeedsLayout` invalidates geometry up to the relayout boundary, and `markNeedsPaint` repaints up to the `RepaintBoundary`. Calling `MediaQuery.of(context)` subscribes to *every* field (including keyboard `viewInsets`), rebuilding whole pages every animation frame—use `.sizeOf()` / `.viewInsetsOf()` instead.',
        'Which `SchedulerPhase` throws *"setState() or markNeedsBuild() called during build"* and why?',
      ),
      (
        'Biometric & OWASP',
        'Why is `final ok = await localAuth.authenticate(); if (ok) login();` insecure in a banking/enterprise app, and how do you harden it with hardware crypto?',
        'security',
        'Boolean client check is hookable via Frida; bind biometric unlock to Keystore/Keychain `CryptoObject`.',
        'Boolean biometric check bypass செய்யலாம்; Keystore CryptoObject உடன் இணைக்க வேண்டும்.',
        'A plain boolean return can be patched on rooted/jailbroken devices via Frida. True biometric hardening binds unlock to a Keystore/Secure Enclave key (`CryptoObject`) that decrypts a stored token or signs a server challenge—plus `FLAG_SECURE` against sensitive screenshots and clipboard timeouts.',
        'Which OWASP Mobile Top 10 risks hit Flutter apps most frequently in real audits?',
      ),
      (
        'i18n & RTL Scale',
        'Architect localization for **English, Tamil, and Arabic (RTL)** inside "${pj(0)}" without clipped layouts or hardcoded directional margins.',
        'localization',
        'Use `arb`/`intl` plurals, `EdgeInsetsDirectional`/`AlignmentDirectional`, test longest strings + RTL.',
        'EdgeInsetsDirectional மற்றும் ARB plural/gender rules வைத்து RTL/Tamil UI சிதையாமல் பாருங்கள்.',
        'Replace `left`/`right` with `start`/`end` (`EdgeInsetsDirectional`, `PositionedDirectional`), store all copy and ICU plural/gender rules in `.arb` files, keep widgets flexible for 30–50% longer Tamil/German text, and add RTL golden tests in CI.',
        'What breaks when formatting currency or dates if you hardcode `MM/dd/yyyy` or `"\$price"`?',
      ),
      (
        'Lifecycle Listener',
        'How does Flutter’s modern `AppLifecycleListener` improve on `WidgetsBindingObserver`, and how do you prevent double timers or leaks on app resume?',
        'lifecycle',
        'Explicit state-transition callbacks (`onResume`, `onHide`, `onPause`, `onDetach`, `onExitRequested`).',
        'AppLifecycleListener தெளிவான callbacks தரும்; dispose-இல் கட்டாயம் மூட வேண்டும்.',
        '`AppLifecycleListener` provides granular callbacks (including desktop exit interception via `onExitRequested` and `onShow`/`onHide` beyond mobile `paused`/`resumed`). Always pair pause/resume cleanly so background WebSockets/timers never stack duplicates, and call `.dispose()`.',
        'When switching apps on iOS, what exact lifecycle sequence fires before `paused`?',
      ),
      (
        'Timeline Trace',
        'How do you instrument a slow multi-step checkout/scan flow with `dart:developer` `Timeline.startSync` so bottlenecks jump out in DevTools?',
        'profiling',
        'Wrap suspect Dart phases in `Timeline.startSync` / `finishSync` (or `Timeline.timeSync`).',
        'Timeline.startSync/finishSync சேர்த்தால் DevTools CPU/Frame Chart-இல் துல்லிய நேரம் தெரியும்.',
        'Wrap suspicious parse, DB write, and mapping stages in `Timeline.startSync("label")` ... `Timeline.finishSync()` (inside `try/finally`) and run `--profile` mode. DevTools Flame Chart renders named spans alongside UI/Raster frames, pinpointing exact millisecond culprits.',
        'Why do timings collected in Debug mode mislead you on Flutter performance by 3–10×?',
      ),
    ];
    for (final (cat, q, focus, tip, ta, ans, fu) in staffFlutterScenarios) {
      addQ(
        type: ResumeQuestionType.realTimeScenario,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        followUp: fu,
        difficulty: 'Senior',
        isResumeGrounded: cat == 'i18n & RTL Scale',
      );
    }

    // Per-project Senior Grilling — grills EVERY parsed project (up to 4!)
    for (var i = 0; i < allProjects.length && i < 4; i++) {
      final pName = cleanProj(allProjects[i]);
      addQ(
        type: ResumeQuestionType.projectDeepDive,
        category: 'Project #${i + 1} Audit',
        focus: pName,
        isResumeGrounded: true,
        difficulty: 'Senior',
        question:
            'Walk through the hardest architectural decision you personally owned inside "$pName"—what alternative did you reject, and what broke or slowed down in production?',
        tip: 'Compare Option A vs Option B, state the constraint that decided it, and share one real prod lesson.',
        tamilTip:
            '"$pName"-இல் எடுத்த முக்கிய architecture முடிவும், நிராகரித்த மாற்றமும், production அனுபவமும் கூறுங்கள்.',
        answer:
            'Anchor on "$pName"’s actual requirements (offline, latency, team skill, native SDKs), explain why the chosen pattern beat the rejected option over a 2-year horizon, and describe one honest production edge case it exposed.',
        followUp:
            'If "$pName" had to support 10× more concurrent users tomorrow with zero downtime, which exact layer changes first?',
      );
      addQ(
        type: ResumeQuestionType.projectDeepDive,
        category: 'Project #${i + 1} Test',
        focus: pName,
        isResumeGrounded: true,
        difficulty: 'Senior',
        question:
            'How did you verify edge cases, offline/network failures, and release-mode regressions in "$pName" before calling it production-ready?',
        tip: 'State exact unit/widget/integration checks, manual device matrix, and post-launch Crashlytics checks.',
        tamilTip:
            '"$pName"-ஐ release செய்யும் முன் செய்த சோதனைகளும், production-இல் கண்காணித்த அளவுகளும் கூறுங்கள்.',
        answer:
            'List the highest-risk failure paths in "$pName" (invalid input, timeout, `401`, offline drop, OS upgrade), how each was covered by automated tests vs real-device release smoke testing, and what Crashlytics/vitals proved stability after launch.',
        followUp:
            'What single automated test would you add to "$pName" first if you only had 30 minutes?',
      );
    }
    // -------------------------------------------------------------------------
    // 1. SENIOR INTRO, LEADERSHIP & RESUME CLAIM GRILLING
    // -------------------------------------------------------------------------
    for (final claim in claims.take(3)) {
      addQ(
        type: ResumeQuestionType.introBehavioral,
        category: 'Claim Audit',
        difficulty: 'Senior',
        focus: claim,
        question:
            'Your resume states "$claim". As a $yearsLabel engineer, how was that measured, what was your exact architectural decision behind it, and what did NOT work on the first try?',
        tip: 'Give exact numerator/denominator, telemetry tool, your direct decision, and one lesson learned.',
        tamilTip:
            '"$claim" எப்படி அளவிடப்பட்டது, உங்கள் நேரடி architecture முடிவு என்ன, முதலில் தோற்றது எது என நேர்மையாகக் கூறுங்கள்.',
        answer:
            'Define the baseline metric and tracking tool (Crashlytics/Play Vitals/APM), isolate the specific decisions you drove vs team effort, and explain the iterative trade-off that delivered the gain.',
        isResumeGrounded: true,
        followUp:
            'If an interviewer checked that metric with your former manager tomorrow, what exact dashboard or report backs it up?',
      );
    }

    final seniorIntro = <(String, String, String, String, String, String)>[
      ('Lead Ownership', 'In "${ex(0)}", which technical decision did you make that influenced the entire team—and how did you get buy-in?', 'leadership', 'Show RFC/ADR thinking: options compared, risks, prototype, consensus.', 'குழுவை சம்மதிக்க வைத்த விதம்: விருப்பங்கள், அபாயங்கள், prototype மற்றும் முடிவு.', 'I wrote a short RFC comparing options against maintainability, team skill, and migration risk, built a small vertical pilot to prove ergonomics, addressed reviewer concerns objectively, and documented the final ADR.'),
      ('Mentoring Bar', 'How do you mentor mid-level and junior developers through code reviews without becoming a bottleneck or rewriting their PRs?', 'mentoring', 'Review architecture/correctness first, automate formatting, teach the "why".', 'formatting-ஐ linter-க்கு விட்டுவிட்டு, architecture மற்றும் "ஏன்" என்பதைக் கற்றுக்கொடுங்கள்.', 'Automate style via strict lints/CI so PR comments focus on correctness, state invariants, edge cases, and readability. Label nitpicks clearly, pair on tricky designs, and explain the reasoning behind suggested changes.'),
      ('Tech Debt ROI', 'How do you convince a product manager to invest 2 sprints paying down technical debt in "${pj(0)}" instead of shipping new features?', 'tech debt', 'Translate debt into lost velocity, crash rate, regression bugs, and incident hours.', 'manager-க்கு தொழில்நுட்பம் அல்லாமல் crash rate, bug நேரம், release வேகம் அடிப்படையில் விளக்குங்கள்.', 'Bring evidence—regression frequency, slow build/feature lead times, and Crashlytics hotspots—and propose an incremental slice alongside roadmap work with measurable success criteria.'),
      ('Post-Mortem', 'Describe a blameless post-mortem you led after a painful production incident. What systemic safeguard did you ship?', 'post-mortem', 'Timeline → contributing factors → systemic fix (never blame individuals).', 'தனிநபரைக் குறை சொல்லாமல், செயல்முறை மற்றும் தானியங்கிப் பாதுகாப்பைச் சேர்த்ததைக் கூறுங்கள்.', 'Reconstruct the factual timeline, ask "how did our system allow this to reach users?", ship concrete guardrails (contract test, canary gate, alert, rollback script), and track owners to completion.'),
      ('Package Eval', 'Before adding a critical third-party package to "${pj(0)}" for ${sk(0)}, what 6 senior checks do you run?', 'dependencies', 'Maintenance, open issues, native/16KB support, bundle size, license, abstraction wrapper.', 'Package பராமரிப்பு, license, native ஆதரவு, bundle size, wrapper interface ஆகியவற்றைச் சரிபாருங்கள்.', 'Check commit cadence, transitive deps, Dart 3/null-safety, Android 16 KB & iOS PrivacyInfo compatibility, license, and wrap it behind your own interface so swapping later stays cheap.'),
      ('Buy vs Build', 'Tell me about a time you pushed back on building a custom framework or package—or chose to build instead of relying on a flaky plugin.', 'judgment', 'Weigh maintenance cost over 3 years, not just week 1 coding speed.', 'முதல் வார வேகத்தை விட 3 ஆண்டு பராமரிப்பு செலவை ஒப்பிட்டு முடிவு எடுங்கள்.', 'Compare 3-year total ownership cost: build custom when a capability is core differentiator or plugins lag behind OS upgrades; adopt mature OSS behind an adapter for solved commodities.'),
      ('Push Back', 'A VP demands a complex feature in "${pj(1)}" in 2 weeks when your honest estimate is 5 weeks. How do you handle the conversation?', 'stakeholders', 'Never just say "no"—offer phased scope options with explicit trade-offs.', 'வெறும் "முடியாது" சொல்லாமல், scope பிரித்து 3 தெளிவான விருப்பங்களைக் கொடுங்கள்.', 'Break the scope into core vs deferred milestones, expose concrete risks (testing/offline/edge cases), and present options: ship v1 core in 2 weeks, drop lower-value polish, or add capacity with ramp-up caveat.'),
      ('Cross-Team', 'How do you align Flutter, native iOS/Android, backend, and QA teams when a major contract changes mid-quarter?', 'alignment', 'Versioned APIs, OpenAPI mocks, feature flags, shared acceptance matrix.', 'API versioning, mock contracts, feature flags மூலம் குழுக்கள் சுதந்திரமாக வேலை செய்யலாம்.', 'Freeze a versioned OpenAPI spec early so mobile develops against mocks while backend builds, decouple launch from release via feature flags, and share an explicit error/edge-case test matrix with QA.'),
      ('Estimation', 'How do you estimate a 6-week ambiguous epic in "${pj(0)}" without giving a false single number?', 'estimation', 'Use spikes, confidence ranges (P50/P90), dependency callouts, and assumptions.', 'spike + range estimate + dependencies + assumptions மூலம் நேர்மையாகக் கணக்கிடுங்கள்.', 'Time-box a short spike on unknowns (native SDKs, SAP quirks, offline rules), estimate components across dev/test/release, state dependencies explicitly, and communicate a confidence range rather than a brittle deadline.'),
      ('Hiring Bar', 'As a $yearsLabel $role, what signals separate a strong senior candidate from someone with 6 years of repeated junior experience?', 'leadership', 'Trade-off reasoning, ownership under ambiguity, debugging depth, raising others.', 'Trade-off சிந்தனை, debugging ஆழம், குழப்பமான தேவையில் தலைமை, குழுவை உயர்த்துதல்.', 'Look for clear ownership beyond UI tickets, profiling before optimizing, honest discussion of failures and trade-offs, designing for failure modes, and multiplying teammates’ effectiveness.'),
      ('Regret Decision', 'What is one architectural choice from your earlier career (maybe in "${pj(1)}") that you genuinely regret—and what principle came out of it?', 'reflection', 'Pick a real technical over-engineering or coupling mistake + concrete habit gained.', 'உண்மையான ஒரு தவறான முடிவையும், அதிலிருந்து கற்ற கொள்கையையும் கூறுங்கள்.', 'Admit an honest mistake (e.g., premature abstraction, global mutable singleton, skipping release-mode tests), explain how it hurt iteration, and state the simpler rule you apply today.'),
      ('Scale Change', 'How do you evolve your role as a senior engineer from "fastest coder" to "force multiplier" across a 6–10 developer squad?', 'leadership', 'Unblocking, clear architecture templates, observability, reducing toil in CI.', 'வேகமாக code எழுதுவதை விட மற்றவர்கள் வேகமாகவும் பாதுகாப்பாகவும் வெளியிட உதவுங்கள்.', 'Invest in golden vertical slices, fast deterministic CI, actionable crash dashboards, clear ADRs, and pairing on high-risk changes so the whole team ships faster with fewer defects.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in seniorIntro) {
      addQ(
        type: ResumeQuestionType.introBehavioral,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Senior',
      );
    }

    // -------------------------------------------------------------------------
    // 2. FLUTTER ENGINE, RENDERING & DART INTERNALS (Senior 6+ yrs)
    // -------------------------------------------------------------------------
    if (isFlutter) {
      final engineFund = <(String, String, String, String, String, String)>[
        ('Impeller vs Skia', 'Explain how Impeller eliminates Skia’s shader-compilation jank on Metal/Vulkan—and what rendering costs STILL exist under Impeller.', 'Impeller', 'AOT pre-compiled shaders fix first-frame stutter, NOT saveLayer/overdraw/huge textures.', 'Impeller shader jank-ஐத் தீர்க்கும்; ஆனால் saveLayer, overdraw, பெரிய image இன்னும் மெதுவாக்கும்.', 'Skia compiled GLSL shaders lazily on first draw causing jank; Impeller pre-compiles a fixed shader set ahead of time during engine build. Heavy `saveLayer` passes (`Opacity`, `BackdropFilter`, `ClipPath`), overdraw, and oversized decoded bitmaps still hit the raster thread.'),
        ('Constraints Protocol', 'Walk through Flutter’s single-pass layout rule, relayout boundaries, and why `IntrinsicHeight` can trigger O(n²) jank inside a list.', 'layout', '"Constraints go down, sizes go up, parent sets position"; Intrinsic does double speculative pass.', 'Constraints கீழே, Sizes மேலே, Position parent-இல்; IntrinsicHeight இரட்டை pass எடுக்கும்.', 'Parent passes `BoxConstraints`, child returns `Size`, parent positions child. A relayout boundary (`SizedBox` fixed size, `ListView` item) stops dirty layout bubbling up. `IntrinsicHeight` runs a speculative dry pass before actual layout—nested intrinsics explode quadratically.'),
        ('Element Reuse', 'Inspect `Widget.canUpdate(oldWidget, newWidget)`—exactly what happens inside the Element tree when a conditional swaps two `Container`s vs two different widgets?', 'Element', 'Matches `runtimeType && key`. Mismatch tears down Element + State + RenderObject.', 'runtimeType மற்றும் key இரண்டும் பொருந்தினால் தான் Element மீண்டும் பயன்படுத்தப்படும்.', 'Flutter reuses an Element (and its `State`/`RenderObject`) only when `oldWidget.runtimeType == newWidget.runtimeType && oldWidget.key == newWidget.key`. Swapping widget types discards old State; adding mismatched keys reparents/recreates Elements.'),
        ('Layer & Raster Cache', 'How does `RepaintBoundary` work at the Layer tree level, and when does adding TOO many `RepaintBoundary` widgets actually hurt performance?', 'RepaintBoundary', 'Creates a dedicated `OffsetLayer` GPU surface; overusing wastes VRAM & composite time.', 'ஒவ்வொரு RepaintBoundary-ம் தனி GPU layer; அதிகமானால் memory & composite செலவு கூடும்.', 'It isolates dirty paints into their own composited layer so animating children don’t repaint static siblings. Over-applying it fragments GPU textures, bloats memory, and adds compositing passes—always verify in DevTools "Highlight Repaint Rainbow".'),
        ('Channel vs FFI', 'Compare `MethodChannel`, `EventChannel`, **Pigeon**, and **Dart FFI (`ffigen`/`jnigen`)**—when is FFI actually required?', 'FFI', 'Codec/async serialization vs compile-time typed Pigeon vs zero-copy sync C/native FFI.', 'Type-safe native call-க்கு Pigeon; அதிக throughput/zero-copy C library-க்கு Dart FFI.', '`MethodChannel` uses runtime string names + async codec serialization on the main platform thread. `Pigeon` generates compile-time type-safe Kotlin/Swift/Dart contracts. `Dart FFI` calls C/native libs synchronously with zero serialization overhead—ideal for audio, DSP, crypto, or SQLite engines.'),
        ('Bg Isolate Channel', 'Can you invoke a native plugin (`MethodChannel` / `shared_preferences` / camera) from a background Dart isolate? How does modern Flutter handle it?', 'isolate', 'Use `BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken)`.', 'Background isolate-லிருந்து native plugin அழைக்க RootIsolateToken அவசியம்.', 'Capture `RootIsolateToken.instance!` on the root isolate, pass it into the spawned isolate, and call `BackgroundIsolateBinaryMessenger.ensureInitialized(token)` before calling platform channels (plugins must also support background execution).'),
        ('Platform Views', 'Compare Hybrid Composition, Texture Layer Hybrid Composition, and Virtual Display for embedding native Maps/WebView/Camera in Flutter.', 'PlatformView', 'Memory, frame sync, scrolling smoothness, keyboard/accessibility trade-offs.', 'Maps/WebView/Camera சேர்க்கும்போது frame sync, memory, accessibility trade-offs-ஐ விளக்குங்கள்.', 'Texture Layer avoids heavy view-hierarchy overlays and scrolls smoothly but needs compatible SurfaceTexture rendering. Hybrid Composition integrates native views directly for full accessibility/keyboard support at higher frame-synchronization cost. Virtual Display had input/a11y bugs.'),
        ('GC & GPU Memory', 'How does Dart’s generational GC (New vs Old space) interact with `ui.Image`, `Picture`, and `PaintingBinding.instance.imageCache`?', 'memory', 'Dart GC doesn’t see large native GPU textures immediately; explicitly `.dispose()` `ui.Image`!', 'GPU memory Dart heap-க்கு வெளியே இருக்கும்; ui.Image/Picture-ஐ கைப்பட dispose செய்யுங்கள்.', 'Short-lived widgets die cheaply in New Space (scavenger); retained objects promote to Old Space (mark-sweep). Native textures like `ui.Image` and `Picture` sit outside Dart heap metrics—leaving them undisposed triggers OS OOM/Jetsam kills. Cap `imageCache.maximumSizeBytes` and decode with `ResizeImage`/`cacheWidth`.'),
        ('Error Boundaries', 'Why does `runZonedGuarded` alone NOT catch Flutter layout/build errors, and how do you wire ALL 3 global error hooks correctly?', 'error handling', '1) `FlutterError.onError`, 2) `PlatformDispatcher.instance.onError`, 3) `ErrorWidget.builder`.', 'FlutterError, PlatformDispatcher.onError, ErrorWidget.builder என மூன்றையும் இணைக்க வேண்டும்.', 'Wire `FlutterError.onError` for framework build/layout/paint exceptions, `PlatformDispatcher.instance.onError` for uncaught async/isolate errors (returning `true`), and a friendly `ErrorWidget.builder` for release builds instead of the red/grey crash box.'),
        ('AOT & Obfuscation', 'Explain Dart JIT vs AOT, tree shaking, `--obfuscate`, why `dart:mirrors` is disallowed in Flutter, and deferred loading on Web.', 'AOT', 'Static reachability enables tree-shaking & fast ARM startup; reflection breaks it.', 'AOT/tree shaking காரணமாக runtime reflection (dart:mirrors) Flutter-ல் அனுமதியில்லை.', 'JIT powers fast debug hot-reload via the Dart VM; AOT compiles straight to native ARM instructions for predictable startup. Because `dart:mirrors` blocks static tree shaking, Flutter uses codegen (`json_serializable`, `freezed`, `injectable`). On Web, `deferred as` splits bundles for faster initial load.'),
        ('Extension Types', 'How do Dart 3.3+ `extension type`s prevent subtle production bugs in "${pj(0)}" with zero runtime wrapper allocation?', 'Dart 3', 'Compile-time distinct types (`OrderId` vs `UserId`) erased to raw `String` at runtime.', 'UserId மற்றும் OrderId மாறிப் போகாமல் runtime செலவு இல்லாமல் extension type பாதுகாக்கும்.', '`extension type const OrderId(String value)` stops accidentally swapping `(orderId, userId)` parameters while erasing completely to `String` at runtime—zero extra heap objects unlike wrapper classes.'),
        ('Spawn vs Run', 'When do you replace `Isolate.run` with a long-lived `Isolate.spawn` worker pool + `SendPort`/`ReceivePort`?', 'Isolate', 'Avoid per-call isolate startup cost when processing high-frequency streams (video/crypto/DB).', 'அடிக்கடி வரும் சிறிய CPU வேலைகளுக்கு long-lived Isolate.spawn + SendPort சிறந்தது.', '`Isolate.run` spawns and tears down a worker per call—great for occasional heavy JSON. For continuous streams (live barcode/image processing, encryption, audio DSP), maintain a warm `Isolate.spawn` worker routing jobs via correlation IDs + `Completer`s.'),
        ('CustomPainter', 'What happens inside `CustomPainter.shouldRepaint`, `shouldRebuildSemantics`, and `paint` when driven by a 60 FPS animation?', 'CustomPainter', 'Pass `repaint: animationController` to `super(repaint:)` so the Widget tree never rebuilds!', 'Animation-ஐ repaint Listenable ஆகக் கொடுத்தால் build() மீண்டும் ஓடாது.', 'Passing `Animation`/`Listenable` directly to `super(repaint: animation)` triggers only the paint phase at 60/120 FPS—skipping widget rebuild and layout completely. Keep allocations out of `paint()`.'),
        ('Semantics Tree', 'How does Flutter’s Semantics tree work for TalkBack/VoiceOver, and when do `MergeSemantics` and `ExcludeSemantics` matter?', 'accessibility', 'Group multi-text card tiles into one announcement; hide purely decorative icons.', 'MergeSemantics மூலம் ஒரு card-ஐ ஒரே வாக்கியமாக screen reader படிக்கும்.', 'Screen readers walk the Semantics tree, not raw Widgets. Use `MergeSemantics` so icon+title+price read as one coherent item, `ExcludeSemantics` for decorative graphics, explicit `Semantics(button: true, label: ...)` on custom gestures, and test text scaling up to 2.0×.'),
        ('Build Lifecycle', 'Why does storing a `Future` created inside `build()` (`FutureBuilder(future: api.get())`) cause infinite API storms on unrelated parent rebuilds?', 'FutureBuilder', 'Cache the Future in `initState()`/`didUpdateWidget()`—or prefer BLoC/Riverpod.', 'build()-க்குள் Future உருவாக்கினால் ஒவ்வொரு rebuild-லும் API மீண்டும் அழைக்கப்படும்.', 'Every parent rebuild allocates a brand-new `Future`, resetting `FutureBuilder` to `waiting` and firing another HTTP request. Store it in State (or manage async lifecycles explicitly inside BLoC/Riverpod).'),
        ('KeyedSubtree', 'How does `GlobalKey.currentState` vs `OverlayEntry` vs `NavigatorState` work internally, and why can keeping a `GlobalKey` inside a list item crash the framework?', 'GlobalKey', 'Duplicate GlobalKeys in the same active tree throw instant runtime assertion.', 'ஒரே நேரத்தில் இரண்டு இடத்தில் ஒரே GlobalKey இருந்தால் app crash ஆகும்.', '`GlobalKey` registers globally inside `WidgetsBinding.buildOwner`. It enables reparenting an Element across branches, but duplicates during route transitions or list rebuilds throw exceptions—and it prevents local garbage collection if leaked.'),
        ('120Hz Jank', 'On 120 Hz ProMotion / Android LTPO screens, what is the frame budget, and how do you hit it consistently?', '120Hz', '8.3 ms total (UI + Raster) — half of 60 Hz’s 16.6 ms!', '120Hz திரையில் 8.3ms மட்டுமே budget (UI + Raster சேர்த்து)!', 'At 120 FPS each frame has only `8.33 ms` total across UI and Raster threads. Pre-size list items, avoid runtime blurs/shadows in scrollables, use `const` + narrow selectors, test on real 120 Hz hardware, and watch worst-frame p99—not average FPS.'),
        ('Web Renderers', 'Compare Flutter Web **CanvasKit** vs **Skwasm (WASM)** rendering trade-offs for an enterprise SaaS app.', 'Flutter Web', 'Initial download size, multi-threaded WASM speed, font/CJK loading, SEO limitations.', 'Initial bundle size, WASM வேகம், font loading, SEO வரம்புகளை விளக்குங்கள்.', 'CanvasKit gives pixel-perfect fidelity across browsers at a larger initial WASM payload. Skwasm accelerates rendering via WebAssembly GC/threads where COOP/COEP headers allow. Note Flutter Web suits authenticated SaaS/dashboards more than SEO-heavy content sites.'),
        ('InheritedModel', 'How does `InheritedModel` outperform plain `InheritedWidget` when a big config object has 10 independent fields?', 'InheritedModel', 'Aspect-based dependency tracking notifies ONLY dependents subscribed to the changed field.', 'aspect மூலம் மாறிய field-ஐ listen செய்த widget மட்டுமே rebuild ஆகும்.', 'Plain `InheritedWidget` notifies every dependent on any field change. `InheritedModel<Aspect>` records which aspect each child queried (`of(context, aspect: ...)`) and skips rebuilding unaffected subtrees—the mechanism powering `MediaQuery.sizeOf(context)`!'),
        ('Build Owner', 'Explain `addPostFrameCallback`, `scheduleMicrotask`, and `Ticker`—when is each the RIGHT tool?', 'Scheduler', 'PostFrame = read `RenderBox` size/show dialog after paint; Ticker = frame-synced animation.', 'RenderBox அளவு அறிய PostFrame; frame-synced அனிமேஷனுக்கு Ticker.', '`scheduleMicrotask` runs before the next frame paint; `addPostFrameCallback` runs right *after* layout & paint (safe for reading `context.size` or opening sheets); `Ticker` fires on every vsync driving animations smoothly without timer drift.'),
      ];
      for (final (cat, q, focus, tip, ta, ans) in engineFund) {
        addQ(
          type: ResumeQuestionType.fundamentals,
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

    // -------------------------------------------------------------------------
    // 3. SENIOR ARCHITECTURE & STATE AT SCALE (6+ yrs)
    // -------------------------------------------------------------------------
    final seniorArch = <(String, String, String, String, String, String)>[
      ('Monorepo Melos', 'Design a multi-package **Melos** monorepo for a large Flutter product like "${pj(0)}" with 8+ developers. How do you enforce dependency boundaries?', 'Melos', 'Separate `core`, `design_system`, `data`, pure-Dart `domain`, and isolated `features/*`.', 'features ஒன்றை ஒன்று நேரடியாக import செய்யாமல் core/domain/router வழியாக இணைக்கவும்.', 'Split into `packages/core`, `packages/design_system`, `packages/network`, pure-Dart domain packages, and `packages/feature_*`. Ban cross-feature imports via `custom_lint`/CI, bootstrap via Melos, and run selective tests only on affected packages.'),
      ('State Governance', 'If 10 developers join "${pj(0)}" tomorrow, how would you choose and enforce ONE state-management pattern (BLoC vs Riverpod vs MVVM)?', 'state', 'Pick clarity + team skill + lint rules + golden reference slice + `BlocObserver`.', 'அணியின் திறனும் lint/golden slice-உம் சேர்ந்து ஒரே நிலையான முறையைத் தேர்ந்தெடுக்கவும்.', 'Standardize on one pattern per app (e.g., BLoC for complex event-driven workflows, Riverpod if functional DI/caching fits better). Publish one reference feature slice, wire `BlocObserver` for centralized logging/error tracking, and block mixed ad-hoc state in PR review.'),
      ('Cross-Feature', 'Two independent feature packages (`cart` and `profile`, or `scanner` and `tickets`) must react to logout or session changes without importing each other. How?', 'architecture', 'Domain event bus/stream in `core` OR router/coordinator orchestration at `app` shell.', 'features நேராக இணைக்காமல் app shell அல்லது core domain stream வழியாகத் தொடர்பு கொள்ளவும்.', 'Expose a narrow immutable `AuthSessionStream` inside `core_contracts` (never feature→feature imports!), or orchestrate side effects in the top-level app shell that composes features together.'),
      ('DI Scoping', 'How do you manage `get_it` / Riverpod dependency scopes on **Login → Tenant Switch → Logout** so zero stale user state leaks?', 'DI', 'Push a user-scoped DI container on login, `popScope()` + dispose on logout!', 'Logout-இல் user scope-ஐ pop/dispose செய்தால் பழைய user data தப்பித்து வராது.', 'Keep app-wide singletons (theme, logger, secure storage) in root scope, push authenticated repos/caches/BLoCs into a session scope (`pushNewScope`) on login, and dispose/pop the entire scope atomically on logout or tenant switch.'),
      ('Deep Linking', 'Architect Universal Links (iOS) + App Links (Android) with `GoRouter` `StatefulShellRoute` including **cold-start links while logged out**.', 'deep link', 'Host `assetlinks.json` + `apple-app-site-association`, preserve `redirect` target across auth.', 'logged-out user deep link திறந்தால் login முடிந்ததும் அதே பக்கத்திற்கு அழைத்துச் செல்லவும்.', 'Configure verified HTTPS domains (`assetlinks.json`, `AASA` with exact Team ID/SHA-256), maintain persistent bottom-tab stacks via `StatefulShellRoute.indexedStack`, validate link IDs defensively, and save pending target URI in router redirect until auth resolves.'),
      ('Design System', 'How do you build a reusable **Design System** package supporting light/dark mode, dynamic text scaling, white-label themes, and **golden tests**?', 'design system', 'Use `ThemeExtension<AppTokens>`, semantic names (`surfaceElevated` not `grey200`), CI goldens.', 'ThemeExtension + semantic token பெயர்கள் + multi-size golden tests.', 'Define semantic colors, spacing, radii, and typography via `ThemeExtension`, prohibit raw hex literals in feature UI via lints, keep atomic widgets accessible (48dp+), and verify visual regressions with golden tests across 1×/1.5× font scale.'),
      ('Test Pyramid', 'Design the CI test pyramid for a mission-critical Flutter app: unit, widget, golden, **Patrol** E2E, and contract tests—what runs on PR vs nightly?', 'testing', 'Fast unit/BLoC/widget on every PR (<5 min); Patrol E2E + release build nightly/pre-release.', 'PR-இல் வேகமான unit/widget/golden test; nightly-இல் Patrol E2E & release build.', 'Run static analysis, unit/use-case/BLoC tests, and critical widget/golden tests on every PR. Run Patrol/integration tests (real native permission dialogs, notifications!) and signed release builds nightly or on release branches, quarantining flaky tests immediately.'),
      ('Static Governance', 'What `analysis_options.yaml` strict flags and custom rules do you enable on a senior team to catch bugs at compile time?', 'lints', '`strict-casts`, `strict-raw-types`, `strict-inference`, `use_build_context_synchronously`, `unawaited_futures`.', 'strict-casts, strict-raw-types, unawaited_futures போன்ற கடுமையான lint-கள்.', 'Turn on analyzer `strict-casts`, `strict-inference`, `strict-raw-types`, treat critical rules as errors (`use_build_context_synchronously`, `cancel_subscriptions`, `close_sinks`, `unawaited_futures`), and add `custom_lint` for layer-import boundaries.'),
      ('Flavors & Flags', 'Design **dev / staging / prod** flavors across Flutter, Android, iOS, and Firebase—plus runtime feature flags & kill switches.', 'flavors', 'Separate bundle IDs, Firebase projects, `--dart-define-from-file`, Remote Config kill switch.', 'தனி Firebase project, bundle ID, --dart-define-from-file, மற்றும் kill switch.', 'Use distinct applicationIds/bundleIDs so dev & prod coexist on one device, separate Firebase configs, inject env vars via `--dart-define-from-file` (no secrets!), and gate risky features behind server/Remote Config flags with safe offline defaults.'),
      ('Hydrated Risks', 'What breaks when using `HydratedBloc` or persisted Redux/Provider state across app upgrades—and how do you version it safely?', 'persistence', 'Schema renames crash `fromJson` on launch; always include `schemaVersion` + try/catch reset.', 'schema மாறும்போது பழைய persisted JSON crash ஆகாமல் version + safe fallback வையுங்கள்.', 'Embed a `schemaVersion` inside every persisted blob, write explicit migrations in `fromJson`, guard deserialization with safe fallback to initial state (never brick startup!), and never persist secrets or giant lists.'),
      ('Telemetry SLOs', 'Define the 5 production SLOs you monitor as a Senior Flutter Lead for "${pj(0)}" and how you instrument them.', 'SLO', 'Crash-free users (>=99.5%), ANR (<0.4%), p95 cold start, frame jank %, API error rate.', 'Crash-free, ANR, cold start, jank %, API error rate என 5 அளவுகளைக் கண்காணியுங்கள்.', 'Track crash-free sessions/users (`99.5%+`), Play Console ANR rate (`<0.47%` bad-behavior threshold), cold start p95, `addTimingsCallback` slow-frame % (`>16.6ms`/`>8.3ms`), and business funnel completion (login/scan/submit success).'),
      ('Plugin Wrapping', 'A critical package inside "${pj(0)}" (scanner/auth/DB/maps) stops getting maintained and breaks on the new Xcode/Gradle. How does your architecture absorb it?', 'architecture', 'Port-and-adapter interface in Domain/Core + contract test suite verifying replacement.', 'Package-ஐ நேரடியாக feature-இல் import செய்யாமல் interface wrapper-க்குள் வையுங்கள்.', 'Never leak third-party plugin types into UI or Domain. Expose a thin project-owned interface + adapter, run identical contract tests against the replacement library (or temporary fork), and swap inside DI with zero feature rewrites.'),
      ('API Evolution', 'How do you support **3 old app versions in the wild** simultaneously while backend ships new features every sprint?', 'versioning', 'Additive changes only, unknown-enum fallbacks, versioned `/v2/` paths, `minSupportedVersion` gate.', 'புதிய field-களை additive ஆக சேர்த்து, unknown enum fallback மற்றும் minSupportedVersion வைக்கவும்.', 'Mobile users upgrade slowly. Keep API changes additive/nullable, handle unknown enum values gracefully, run `/v2/` for breaking shifts, and expose a server `minSupportedVersion` config for controlled soft/hard upgrade prompts.'),
      ('Offline Architecture', 'Compare **local-first (reactive DB stream)** vs **network-first with cache fallback** for "${pj(0)}". When does each win?', 'offline', 'Local-first = instant UI + complex sync; network-first = simpler freshness for read-heavy apps.', 'விரைவான offline UI-க்கு local-first; எளிய read-heavy data-க்கு network-first cache fallback.', 'Local-first (UI observes SQLite/Floor/Room `Stream` while sync updates DB in background) gives zero-spinner UX and offline edits, at higher sync complexity. Network-first + fallback cache suits simpler apps where server truth must be strictly fresh.'),
      ('100k LOC Legacy', 'You inherit a 100k-LOC Flutter monolith with 3,000-line StatefulWidgets and zero tests. Map your first 90 days.', 'legacy', 'Stabilize (Crashlytics/CI) → characterization tests → pilot slice → incremental Strangler Fig.', 'முதல் 30 நாள் stability/CI → அடுத்த 30 நாள் characterization test + pilot → பிறகு Strangler Fig.', 'Days 1–30: instrument Crashlytics, add lint baseline (fix new code only), and build CI release checks. Days 31–60: write golden/integration smoke tests on critical flows and extract one clean reference slice. Days 61–90: refactor highest-churn bug hotspots incrementally.'),
      ('Web & Mobile Parity', 'When sharing a Flutter codebase across mobile and web (like multi-platform dashboards), what logic belongs in shared packages vs platform adapters?', 'multi-platform', 'Share Domain/Validation/BLoC/DTOs; abstract storage, file download, printing, auth cookies, nav.', 'Domain/BLoC/DTO-ஐ share செய்து, storage/download/auth/nav-ஐ platform adapter ஆகப் பிரிக்கவும்.', 'Keep business rules, DTOs, and state machines 100% platform-agnostic. Swap storage (`Keychain/Keystore` vs `HttpOnly` cookie), `dart:io` file ops vs browser blob download, printing, and conditional imports behind clean adapters.'),
      ('Clean Boundaries', 'Explain why putting `BuildContext`, `Navigator`, or `ScaffoldMessenger` inside a BLoC/Cubit/ViewModel is an architectural red flag.', 'architecture', 'Breaks pure unit testing, leaks mounted lifecycles, couples logic to widget tree.', 'BLoC-இல் BuildContext வந்தால் unit test உடைந்து memory leak ஏற்படும்.', 'State classes should remain pure Dart emitting data/effects—UI listens via `BlocListener` and executes navigation/dialogs safely with its active `BuildContext`. This keeps BLoCs headless and trivially testable.'),
      ('Module Perf', 'Your CI build and `build_runner` codegen now take 9 minutes per PR. How do you speed up developer feedback loops?', 'DX', 'Scope `build.yaml` `generate_for`, split packages, cache pub/Gradle/CocoaPods, selective Melos tests.', 'build.yaml generate_for வரம்பிட்டு, package பிரித்து, CI cache பயன்படுத்தினால் வேகம் கூடும்.', 'Restrict `build_runner` inputs via `build.yaml` (`generate_for`), move DTOs/models into smaller packages, enable Gradle build cache & CocoaPods/SPM caching, run `melos exec --since` tests, and skip unnecessary full-app rebuilds for doc/UI edits.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in seniorArch) {
      addQ(
        type: ResumeQuestionType.architecture,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Senior',
      );
    }

    // -------------------------------------------------------------------------
    // 4. SENIOR APIS, OFFLINE SYNC, SECURITY & RELEASE ENGINEERING
    // -------------------------------------------------------------------------
    final seniorApis = <(String, String, String, String, String, String)>[
      ('Sync Engine', 'Design an end-to-end **Offline-First Sync Engine** for "${pj(0)}": delta pulls, outbox queue, tombstones, conflict resolution, and backoff.', 'offline sync', 'Cursor `updatedSince` + tombstones + atomic FIFO outbox + idempotency + `409` conflict UX.', 'Delta cursor, soft-delete tombstones, atomic FIFO outbox, idempotency, 409 UI.', 'Pull deltas via monotonic server cursor (`updatedAt, id`) including soft-delete tombstones so deletions propagate. Push local writes from an atomic outbox table with client UUID idempotency keys, version checks (`409`), exponential backoff + jitter, and poison-pill isolation.'),
      ('TLS Pinning', 'How do you implement **Certificate Pinning** safely in Flutter/Dio—and avoid bricking 100% of installed apps when the cert rotates?', 'security', 'Pin **SPKI public key hash** (not leaf cert!) + **at least 1 backup pin** + expiry alert.', 'Leaf cert அல்ல SPKI public key pin + backup pin + முன்கூட்டியே rotation திட்டம்.', 'Pin the Subject Public Key Info (SPKI) hash—not the short-lived leaf cert—ship a backup pin for the next keypair, test rotation in staging before switching prod, and alert 60 days ahead so users update before old pins retire.'),
      ('OAuth2 PKCE', 'Why should mobile apps use **OAuth 2.0 + PKCE** inside `Custom Tabs` / `ASWebAuthenticationSession` instead of an embedded `WebView`?', 'OAuth', 'Embedded WebViews expose creds to host app & break SSO; PKCE defeats auth-code interception.', 'WebView-இல் password பாதுகாப்பற்றது; system browser + PKCE பயன்படுத்த வேண்டும்.', 'System auth sessions protect user credentials from the app itself, reuse device SSO cookies, and comply with OAuth RFC 8252. PKCE (`code_verifier` + SHA-256 `code_challenge`) prevents intercepted authorization codes from being exchanged without the verifier.'),
      ('DB Encryption', 'How do you encrypt a sensitive local SQLite/Floor/Drift DB on device (`SQLCipher`), and where does the encryption key live?', 'security', 'Generate random 256-bit key once → store inside Keystore/Keychain → handle rotation/reset.', 'Random encryption key-ஐ Keystore/Keychain-இல் வைத்து SQLCipher மூலம் DB-ஐ encrypt செய்யுங்கள்.', 'Generate a cryptographically random key on first launch, store it exclusively in Android Keystore / iOS Keychain (never hardcoded, never backed up to cloud!), pass it to SQLCipher, and handle corrupted/inaccessible keystore errors gracefully after device restore.'),
      ('HTTP Caching', 'How do `ETag`, `If-None-Match`, `304 Not Modified`, `gzip`/`brotli`, and **request coalescing** slash mobile bandwidth?', 'caching', 'Validate freshness cheaply with 304; coalesce concurrent identical GETs into 1 call.', 'ETag/304 மூலம் அதே data மீண்டும் பதிவிறக்கம் ஆவதைத் தடுத்து bandwidth சேமிக்கலாம்.', 'Send `If-None-Match` so unchanged resources return empty `304` saving payload + decode CPU. Enable compression and coalesce identical concurrent `GET`s so 5 dashboard widgets trigger exactly 1 network round-trip.'),
      ('Bg Execution', 'Compare real-world background execution reliability on **Android (`WorkManager`, Doze, OEM killers)** vs **iOS (`BGTaskScheduler`, silent push)**.', 'background', 'Never promise exact-time background sync; trigger opportunistically + foreground catch-up.', 'iOS & OEM Android-ல் துல்லியமான background நேரத்தை நம்பாமல், foreground catch-up வையுங்கள்.', 'Android `WorkManager` handles constraints and backoff well, though aggressive OEMs may kill jobs. iOS `BGTaskScheduler` is strictly OS-budgeted/opportunistic and throttles silent pushes if users force-quit. Always trigger reliable sync on app foreground resume too!'),
      ('CI/CD Pipeline', 'Walk through a zero-manual-touch **CI/CD pipeline** (GitHub Actions / Codemagic + Fastlane) from PR merge to TestFlight & Play Internal Track.', 'CI/CD', 'Test → bump build → sign (Match/keystore secret) → obfuscate → upload symbols → deploy.', 'Sign secrets, --obfuscate, symbol upload, Fastlane வழியாக TestFlight/Play track.', 'PR: analyze + unit/widget/golden tests. Release tag: decrypt keystore/Fastlane Match certs from vault, build `--obfuscate --split-debug-info`, upload `mapping.txt`/dSYM/Flutter symbols to Crashlytics/Sentry, submit to Play Internal & TestFlight, and gate prod via staged rollout.'),
      ('Shorebird OTA', 'Where does **Shorebird / OTA Dart patching** shine—and what are its strict technical and App Store policy boundaries?', 'Shorebird', 'Fast Dart-only bugfix patches; CANNOT change native plugins, permissions, or assets safely.', 'Shorebird Dart bugfix-க்கு மட்டுமே; native code/plugin மாற்றத்திற்கு store release கட்டாயம்.', 'OTA patches speed up urgent Dart-only regressions without waiting days for store review. It cannot modify native Kotlin/Swift code, manifests, or permissions, and must never alter core app purpose (respecting Apple/Google guidelines). Keep patch smoke tests mandatory.'),
      ('Native 16KB', 'What breaking native store requirements hit senior Flutter devs on **Android 15/16 (16 KB page size)** and **iOS (`PrivacyInfo.xcprivacy`)**?', 'release', 'Unaligned `.so` native libraries crash on 16 KB devices; missing privacy reasons reject iOS.', 'Android 16 KB page size `.so` alignment மற்றும் iOS PrivacyInfo.xcprivacy சரிபார்க்க வேண்டும்.', 'Audit every plugin’s `.so` native libs for 16 KB ELF alignment (upgrading NDK/AGP/Flutter engine), verify iOS `PrivacyInfo.xcprivacy` required-reason APIs + XCFramework signatures, and test signed release artifacts on API 35+/iOS simulators.'),
      ('Auth Hardening', 'Explain **rotating refresh tokens with reuse detection**—what happens if an attacker steals and replays a previously used refresh token?', 'JWT', 'Each refresh invalidates old token; replay revokes entire token family & alerts user.', 'பழைய refresh token மீண்டும் வந்தால் முழு session family-ஐயும் revoke செய்ய வேண்டும்.', 'Every `/auth/refresh` mints a new access + refresh token pair and invalidates the old one. If an already-used token arrives again (outside a tiny network grace window), backend assumes compromise and revokes the entire session family.'),
      ('Token Queued Gap', 'Subtle Dio trap: `QueuedInterceptor` serializes `onError` calls among themselves—but what about NEW `onRequest` calls firing mid-refresh?', 'Dio', 'Separate FIFO queues per hook! Use a shared `Completer` lock if `onRequest` must wait.', 'QueuedInterceptor-இல் onRequest/onError தனித்தனி queue; Completer lock இன்னும் பாதுகாப்பானது.', 'In Dio, `onRequest`, `onResponse`, and `onError` run in separate queues—so a brand-new `onRequest` can still attach the expired token while `onError` is refreshing. A shared `Completer<String?>` refresh mutex guarantees *all* outbound calls await the single active refresh.'),
      ('Attestation', 'Why are root/jailbreak checks bypassable on mobile, and how do **Play Integrity / Apple App Attest** raise the security bar?', 'security', 'Client checks can be hooked via Frida; server-verified hardware attestation is far stronger.', 'Client root check bypass செய்யலாம்; Play Integrity / App Attest server-verified பாதுகாப்பு.', 'Local root detection only deters casual tampering (easily hooked via Frida/Magisk). Combine server-side rate limits, authorization, and hardware-backed Play Integrity / App Attest tokens on high-value endpoints (payments, attendance, approvals).'),
      ('WS Reliability', 'Design a production **WebSocket client** for real-time tracking in "${pj(0)}": heartbeat, backpressure, gaps, and lifecycle pause.', 'WebSocket', 'Ping/pong timeout, jittered backoff, `lastSeqId` gap catch-up via REST, pause in background.', 'Heartbeat, sequence ID gap catch-up, background pause, மற்றும் UI emit throttle.', 'Send periodic ping/pong to detect zombie sockets, reconnect with jittered exponential backoff, attach monotonic `lastSeq` on reconnect to backfill missed messages via REST, throttle high-rate UI emits (e.g., 250ms), and tear down cleanly when backgrounded if push suffices.'),
      ('Multipart Edge', 'Why can retrying a failed Dio `FormData` upload throw *"FormData has already been finalized"*—and how do you fix huge file uploads?', 'upload', 'Store a factory `() => FormData.fromMap(...)` + chunked/resumable tus/S3 presigned URLs.', 'FormData ஒருமுறை மட்டுமே அனுப்ப முடியும்; பெரிய file-க்கு S3 presigned URL சிறந்தது.', 'Dio finalizes multipart streams on first transmission, so retry factories must rebuild `FormData` cleanly. For large videos/PDFs, upload directly to object storage using short-lived **S3/GCS presigned URLs** with chunked resume instead of proxying through your API server.'),
      ('Log Correlation', 'How do you trace ONE user’s failed action across Flutter Crashlytics, API gateway, and backend logs without logging PII?', 'observability', 'Attach generated `X-Request-Id` / W3C `traceparent` header + log ID in non-fatal report.', 'X-Request-Id header அனுப்பி Crashlytics மற்றும் backend log-ஐ எளிதாக இணைக்கலாம்.', 'Generate a UUID `X-Request-Id` (or OpenTelemetry `traceparent`) per call inside an interceptor, echo it from the backend, attach it to Crashlytics custom keys on failure, and scrub all emails/tokens/passwords before shipping logs.'),
      ('Vector vs LWW', 'Compare **last-write-wins**, **field-level merge**, **optimistic locking (`version`)**, and **CRDTs** for mobile sync conflicts.', 'sync', 'Match mechanism to domain risk: CRDTs for collab docs, optimistic lock for approvals/stock.', 'எளிய notes-க்கு field merge; stock/approval-க்கு strict optimistic locking (409).', 'LWW silently drops concurrent edits. Field-level merge works when distinct fields change. Optimistic locking (`version`→`409`) protects critical business transitions (tickets, stock, leave). Reserve CRDTs for true multiplayer text/canvas collaboration.'),
      ('Schema Test', 'How do you **automatically test SQLite/Floor/Room migrations** from v1→v2→v3→v4 in CI before releasing?', 'migration', 'Commit exported historical DB snapshots/schemas, open with new app version, assert rows intact.', 'பழைய v1/v2 DB snapshot-களை CI-இல் open செய்து data சிதையாமல் migrate ஆவதைச் சரிபாருங்கள்.', 'Keep sample v1/v2/v3 DB fixtures (or exported schema JSON) in `test/fixtures/`, execute migration code against every ancestor version (including jumping `v1 → v4`!), verify row counts/values/defaults, and fail CI on any schema mismatch.'),
      ('Multi-Region', 'How does your Flutter client handle server maintenance windows, regional failover, and `503 Retry-After` cleanly?', 'resilience', 'Honor `Retry-After` header, show non-scary maintenance banner, preserve unsent drafts.', 'Retry-After header-ஐ மதித்து, offline/draft தரவைப் பாதுகாத்து தெளிவான banner காட்டுங்கள்.', 'Surface a graceful maintenance view from remote config or `503` payload, honor `Retry-After` instead of hammering servers, keep read-only cached views usable, and retain user form drafts so nothing is lost during planned downtime.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in seniorApis) {
      addQ(
        type: ResumeQuestionType.apisAndData,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Senior',
      );
    }

    // -------------------------------------------------------------------------
    // 5. SENIOR LIVE CODING & ARCHITECTURE SNIPPETS (ALL WITH CODE!)
    // -------------------------------------------------------------------------
    if (isFlutter) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Completer Lock',
        difficulty: 'Senior',
        focus: 'Dio',
        question: 'Fix the subtle `QueuedInterceptor` gap: write a shared `Completer` mutex so BOTH queued `401` errors AND brand-new `onRequest` calls wait for a single active JWT refresh.',
        tip: 'Keep `Completer<String?>? _refreshing`; await it in `onRequest` AND `onError`.',
        tamilTip: 'Completer mutex வைத்தால் onRequest மற்றும் onError இரண்டும் ஒரே refresh-க்காகக் காத்திருக்கும்.',
        answer: 'While `_refreshing != null`, new requests wait on `_refreshing!.future` instead of firing with an expired token. Complete the `Completer` in a `finally`-safe path so queued callers never deadlock!',
        code: r'''class RefreshCoordinator {
  RefreshCoordinator(this._refreshCall);
  final Future<String?> Function() _refreshCall;
  Completer<String?>? _inFlight;

  Future<String?> refreshOnce() {
    final existing = _inFlight;
    if (existing != null) return existing.future;
    final c = Completer<String?>();
    _inFlight = c;
    () async {
      try {
        c.complete(await _refreshCall());
      } catch (e, st) {
        c.completeError(e, st);
      } finally {
        _inFlight = null;
      }
    }();
    return c.future;
  }

  Future<void> waitIfRefreshing() async {
    if (_inFlight != null) await _inFlight!.future.catchError((_) => null);
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Worker Isolate',
        difficulty: 'Senior',
        focus: 'Isolate',
        question: 'Implement a reusable long-lived `Isolate.spawn` worker that multiplexes concurrent requests using correlation IDs and `Completer`s.',
        tip: 'Send `{id, payload}` over `SendPort`; resolve matching `Completer` when response returns.',
        tamilTip: 'id + Completer map வைத்து ஒரே warm isolate-இல் பல வேலைகளை வரிசையாக/இணையாக அனுப்பலாம்.',
        answer: 'Avoid spawning a fresh isolate per message on high-frequency streams. Route responses back by integer `id` into `_pending[id]` and always kill the isolate + fail pending completers inside `dispose()`.',
        code: r'''class WorkerPool {
  late final Isolate _iso;
  late final SendPort _tx;
  final _rx = ReceivePort();
  final _pending = <int, Completer<Object?>>{};
  int _nextId = 0;

  Future<void> start() async {
    final ready = Completer<SendPort>();
    _rx.listen((msg) {
      if (msg is SendPort) { ready.complete(msg); return; }
      final (int id, Object? res) = msg as (int, Object?);
      _pending.remove(id)?.complete(res);
    });
    _iso = await Isolate.spawn(_entry, _rx.sendPort);
    _tx = await ready.future;
  }

  Future<Object?> run(String job) {
    final id = _nextId++;
    final c = Completer<Object?>();
    _pending[id] = c;
    _tx.send((id, job));
    return c.future;
  }

  void dispose() {
    for (final c in _pending.values) { c.completeError(StateError('Closed')); }
    _pending.clear();
    _rx.close();
    _iso.kill(priority: Isolate.immediate);
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Frame Telemetry',
        difficulty: 'Senior',
        focus: 'performance',
        question: 'Instrument real production frame jank using `SchedulerBinding.instance.addTimingsCallback` separating UI build vs Raster stalls.',
        tip: 'Compare `buildDuration` and `rasterDuration` against 16.67 ms (or 8.33 ms on 120 Hz).',
        tamilTip: 'buildDuration மற்றும் rasterDuration தனித்தனியே அளந்தால் UI vs GPU bottleneck புரியும்.',
        answer: 'Register once after binding init, bucket slow frames beyond `16.67 ms`, sample/aggregate before shipping metrics (never emit per-frame analytics!), and remove the callback cleanly in tests/dispose.',
        code: r'''void startJankMonitor(void Function(String thread, int ms) report) {
  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final t in timings) {
      final uiMs = t.buildDuration.inMilliseconds;
      final gpuMs = t.rasterDuration.inMilliseconds;
      if (uiMs > 16) report('ui', uiMs);
      if (gpuMs > 16) report('raster', gpuMs);
    }
  });
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Single-Flight',
        difficulty: 'Senior',
        focus: 'caching',
        question: 'Write a generic **Single-Flight** request coalescer so 5 widgets requesting the same key simultaneously share exactly 1 network call.',
        tip: 'Cache the in-flight `Future<T>` in a `Map<String, Future<T>>` and remove it in `whenComplete`.',
        tamilTip: 'ஒரே key-க்கு 5 widget கேட்டாலும் Map-ல் உள்ள ஒரே Future-ஐ பகிர்ந்து 1 HTTP call மட்டுமே அனுப்பும்.',
        answer: 'Store active futures keyed by request signature and remove in `whenComplete` so subsequent calls refresh cleanly once completed (or keep a short TTL cache entry on success).',
        code: r'''class SingleFlight {
  final _active = <String, Future<dynamic>>{};

  Future<T> run<T>(String key, Future<T> Function() loader) {
    final existing = _active[key];
    if (existing != null) return existing as Future<T>;
    final future = loader().whenComplete(() => _active.remove(key));
    _active[key] = future;
    return future;
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Global Errors',
        difficulty: 'Senior',
        focus: 'Crashlytics',
        question: 'Wire ALL 3 global Flutter error hooks so sync build errors, uncaught async errors, and broken widgets never silently crash or show a red screen in prod.',
        tip: 'Combine `FlutterError.onError`, `PlatformDispatcher.instance.onError`, and `ErrorWidget.builder`.',
        tamilTip: 'மூன்று error hook-களையும் இணைத்தால் அனைத்து production crash-களும் Crashlytics-க்குப் போகும்.',
        answer: 'Capture framework errors, async/platform errors (returning `true` marks handled), and swap `ErrorWidget.builder` only in release mode (`kReleaseMode`) with a graceful retry UI.',
        code: r'''void initErrorHandlers(CrashReporter crash) {
  FlutterError.onError = (details) {
    crash.recordFlutterError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crash.recordError(error, stack, fatal: true);
    return true;
  };
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const FriendlyErrorPlaceholder();
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Extension Types',
        difficulty: 'Senior',
        focus: 'Dart 3',
        question: 'Use Dart 3.3+ `extension type` to make swapping `(orderId, userId)` a **compile-time error** with zero heap allocation.',
        tip: 'Define distinct `extension type const` wrappers around `String`.',
        tamilTip: 'runtime memory செலவு இல்லாமல் compile-time-ல் ID மாறிப் போவதைத் தடுக்கலாம்.',
        answer: 'Extension types are erased at runtime (`OrderId` is just a `String` in compiled code) yet enforce strict parameter separation across Domain and Repository APIs.',
        code: r'''extension type const OrderId(String value) {}
extension type const UserId(String value) {}

Future<void> confirmOrder({required OrderId orderId, required UserId actor}) async {}
// confirmOrder(orderId: UserId('u1'), actor: OrderId('o1')); // COMPILE ERROR!''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Pigeon Contract',
        difficulty: 'Senior',
        focus: 'Pigeon',
        question: 'Define a type-safe **Pigeon** host API contract replacing stringly-typed `MethodChannel` calls to a hardware scanner SDK.',
        tip: 'Annotate `@HostApi()` and `@async` with typed DTO classes instead of `Map<String, dynamic>`.',
        tamilTip: 'String channel பெயர் மற்றும் Map cast பிழைகளை நீக்க Pigeon @HostApi() பயன்படுத்துங்கள்.',
        answer: 'Pigeon generates matching Kotlin, Swift, and Dart interfaces from one contract file—eliminating typos, unsafe map casts, and silent codec mismatches across platforms.',
        code: r'''class ScanPayload {
  ScanPayload({required this.rawCode, required this.symbology, required this.epochMs});
  String rawCode;
  String symbology;
  int epochMs;
}

@HostApi()
abstract class ScannerHostApi {
  @async
  ScanPayload triggerScan(int timeoutMs);
  void playFeedback(bool isSuccess);
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'CustomPainter',
        difficulty: 'Senior',
        focus: 'CustomPainter',
        question: 'Optimize a 60/120 FPS live waveform or progress ring `CustomPainter` so the surrounding widget tree NEVER rebuilds on animation ticks.',
        tip: 'Pass the `Animation<double>` into `super(repaint: progress)` and keep `Paint()` reusable.',
        tamilTip: 'super(repaint: progress) கொடுத்தால் widget build தவிர்த்து paint மட்டுமே ஓடும்.',
        answer: 'Connecting the `Animation` directly to `super(repaint:)` triggers only the paint stage inside its own `RepaintBoundary`—zero `setState`, zero widget rebuilds, zero GC churn.',
        code: r'''class RingPainter extends CustomPainter {
  RingPainter(this.progress, Color color)
      : _paint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
        super(repaint: progress);

  final Animation<double> progress;
  final Paint _paint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawArc(rect.deflate(3), -pi / 2, 2 * pi * progress.value, false, _paint);
  }

  @override
  bool shouldRepaint(RingPainter old) => old.progress != progress;
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'ThemeExtension',
        difficulty: 'Mid',
        focus: 'Design System',
        question: 'Write a `ThemeExtension` design-token class supporting smooth dark/light theme interpolation (`lerp`).',
        tip: 'Implement `copyWith` and `lerp` returning `this` if `other is! AppTokens`.',
        tamilTip: 'copyWith மற்றும் lerp செயல்படுத்தினால் theme மாற்றம் smooth ஆக இருக்கும்.',
        answer: '`ThemeExtension` eliminates raw hex colors across feature packages and animates seamlessly between light, dark, and white-label client themes.',
        code: r'''class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({required this.successBg, required this.radiusCard});
  final Color successBg;
  final double radiusCard;

  @override
  AppTokens copyWith({Color? successBg, double? radiusCard}) => AppTokens(
    successBg: successBg ?? this.successBg,
    radiusCard: radiusCard ?? this.radiusCard,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) => other is! AppTokens
      ? this
      : AppTokens(
          successBg: Color.lerp(successBg, other.successBg, t)!,
          radiusCard: lerpDouble(radiusCard, other.radiusCard, t)!,
        );
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'BLoC Observer',
        difficulty: 'Mid',
        focus: 'BLoC',
        question: 'Write a global `BlocObserver` that logs state transitions safely in debug and forwards unhandled errors to Crashlytics in prod.',
        tip: 'Override `onError` and `onTransition`, guard verbose logs with `kDebugMode`.',
        tamilTip: 'onError-ஐ Crashlytics-க்கு அனுப்பி, debug-இல் மட்டும் transition log செய்யுங்கள்.',
        answer: 'Centralizes observability across dozens of feature BLoCs without repeating try/catch logging boilerplate inside every screen.',
        code: r'''class AppBlocObserver extends BlocObserver {
  AppBlocObserver(this._crash);
  final CrashReporter _crash;

  @override
  void onTransition(Bloc<dynamic, dynamic> bloc, Transition<dynamic, dynamic> t) {
    super.onTransition(bloc, t);
    if (kDebugMode) debugPrint('[${bloc.runtimeType}] ${t.event.runtimeType} -> ${t.nextState.runtimeType}');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _crash.recordError(error, stackTrace, reason: 'Bloc:${bloc.runtimeType}');
    super.onError(bloc, error, stackTrace);
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Stream SwitchMap',
        difficulty: 'Senior',
        focus: 'Stream',
        question: 'Implement a dependency-free `switchMap` extension on `Stream<T>` that cancels the previous inner subscription whenever a new event arrives.',
        tip: 'Store active inner `StreamSubscription?`, cancel it on every new outer event and `onCancel`.',
        tamilTip: 'புதிய outer event வந்தவுடன் பழைய inner subscription-ஐ cancel செய்ய வேண்டும்.',
        answer: 'Avoids pulling in full RxDart solely for `switchMap`—cancel the prior inner stream cleanly, wait to close until both outer & inner finish, and cancel both on downstream unsubscribe.',
        code: r'''extension SwitchMapX<T> on Stream<T> {
  Stream<R> switchMapLite<R>(Stream<R> Function(T) mapper) {
    final out = StreamController<R>();
    StreamSubscription<T>? outer;
    StreamSubscription<R>? inner;
    var outerDone = false;
    out.onListen = () {
      outer = listen(
        (event) {
          inner?.cancel();
          inner = mapper(event).listen(
            out.add,
            onError: out.addError,
            onDone: () { inner = null; if (outerDone) out.close(); },
          );
        },
        onError: out.addError,
        onDone: () { outerDone = true; if (inner == null) out.close(); },
      );
    };
    out.onCancel = () async { await inner?.cancel(); await outer?.cancel(); };
    return out.stream;
  }
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Outbox Sync Merge',
        difficulty: 'Senior',
        focus: 'offline',
        question: 'Write a pure sync merge function combining delta server rows (including soft-delete tombstones) with dirty local records—emitting conflicts instead of overwriting.',
        tip: 'Never overwrite `isDirty == true` rows silently; compare `server.version` vs `local.baseVersion`.',
        tamilTip: 'isDirty=true மற்றும் server version மாறியிருந்தால் overwrite செய்யாமல் conflict பட்டியலில் சேர்க்கவும்.',
        answer: 'Clean local rows accept server updates (or deletions via tombstone). Dirty rows with unchanged base version stay dirty to push next; diverged versions emit explicit conflicts for UI resolution.',
        code: r'''({List<Item> merged, List<Item> conflicts}) mergeDelta(
  Map<String, Item> local,
  List<Item> serverDeltas,
) {
  final merged = Map<String, Item>.of(local);
  final conflicts = <Item>[];
  for (final s in serverDeltas) {
    final l = merged[s.id];
    if (l == null || !l.isDirty) {
      s.isDeleted ? merged.remove(s.id) : merged[s.id] = s;
    } else if (s.version != l.baseVersion) {
      conflicts.add(s); // Both edited offline -> ask user / policy
    }
  }
  return (merged: merged.values.toList(), conflicts: conflicts);
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'RenderBox Layout',
        difficulty: 'Senior',
        focus: 'RenderBox',
        question: 'Explain what goes wrong if a custom `RenderBox.performLayout()` forgets to assign `size`—and show the minimal contract.',
        tip: 'Always call `child.layout(constraints, parentUsesSize: true)` and set `size = constraints.constrain(...)`.',
        tamilTip: 'child.layout() அழைத்து constraints.constrain() மூலம் size அமைப்பது கட்டாயம்.',
        answer: 'Omitting `size` throws a debug assertion / corrupts parent layout. Set `size` strictly within incoming `constraints`, and only pass `parentUsesSize: true` when your own size depends on the child.',
        code: r'''@override
void performLayout() {
  final c = child;
  if (c == null) {
    size = constraints.smallest;
    return;
  }
  c.layout(constraints.loosen(), parentUsesSize: true);
  size = constraints.constrain(c.size);
}''',
      );
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Golden Test',
        difficulty: 'Mid',
        focus: 'Golden Testing',
        question: 'Write a Flutter widget golden test checking a critical card under **2.0× accessibility font scale**.',
        tip: 'Wrap with `MediaQuery(data: ... textScaler: TextScaler.linear(2.0))` and call `matchesGoldenFile`.',
        tamilTip: 'TextScaler.linear(2.0) உடன் golden test எடுத்தால் overflow பிழைகளை CI-லேயே பிடிக்கலாம்.',
        answer: 'Catches clipped text, broken button alignment, and dark-mode contrast regressions automatically in CI before shipping.',
        code: r'''testWidgets('ticket card handles 2x font scale', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: const Scaffold(body: Center(child: TicketCard(sampleTicket))),
      ),
    ),
  );
  await expectLater(
    find.byType(TicketCard),
    matchesGoldenFile('goldens/ticket_card_2x.png'),
  );
});''',
      );
    }

    if (isAndroid) {
      addQ(
        type: ResumeQuestionType.coding,
        category: 'Kotlin Bridge',
        difficulty: 'Senior',
        focus: 'Platform Channels',
        question: 'Ensure a native Android `MethodChannel` callback always posts results back on the **main thread** after running heavy SDK work on `Dispatchers.IO`.',
        tip: 'Android throws if `result.success()` runs off the UI thread!',
        tamilTip: 'IO வேலை முடிந்த பின் withContext(Dispatchers.Main) மூலம் தான் result.success() அழைக்க வேண்டும்.',
        answer: 'Never block the Android main thread with hardware/disk calls (ANR!). Execute work on `Dispatchers.IO`, then hop back to `Dispatchers.Main` before invoking `result.success`/`result.error`.',
        code: r'''scope.launch(Dispatchers.IO) {
  try {
    val payload = scannerSdk.readBlocking()
    withContext(Dispatchers.Main) { result.success(payload) }
  } catch (e: Exception) {
    withContext(Dispatchers.Main) { result.error("SCAN_ERR", e.message, null) }
  }
}''',
      );
    }

    // -------------------------------------------------------------------------
    // 6. SENIOR REAL-TIME SCENARIOS & SYSTEM DESIGN (6+ yrs)
    // -------------------------------------------------------------------------
    final seniorScenarios = <(String, String, String, String, String, String)>[
      ('Sync Design', 'System Design: Architect an **offline-first multi-user sync engine** for "${pj(0)}" serving 50,000 daily field workers on flaky 3G.', 'system design', 'Cover local DB stream, outbox, delta cursor, tombstones, conflicts, batching, logout wipe.', 'Local DB stream, outbox, delta cursor, tombstone, conflict UI, logout பாதுகாப்பு.', 'Local SQLite/Drift acts as single source of truth. Writes append to a FIFO outbox with UUID idempotency keys in one transaction. Reads pull cursor deltas + soft-delete tombstones, chunking uploads (25–50/batch), isolating poison pills, and encrypting DB via SQLCipher.'),
      ('Live Feed Design', 'System Design: Architect a **real-time tracking dashboard** for "${pj(0)}" receiving 20 updates/sec without draining battery or stalling the UI.', 'WebSocket', 'Throttle UI updates (250ms), seq-number gap backfill, background disconnect, diff updates.', '20 updates/sec-ஐ UI-க்கு 250ms throttle செய்து, background-இல் disconnect செய்யுங்கள்.', 'Maintain one WebSocket in the Data layer with ping/pong heartbeat + jittered reconnect, catch up missed `seq` gaps via REST, buffer updates into a 250ms window before emitting immutable diffs, and switch to push/paused state in background.'),
      ('Pin Rotation Bug', 'Disaster scenario: DevOps rotated the TLS certificate without your backup pin—100% of installed Flutter apps just lost API connectivity!', 'TLS', 'Prevent via SPKI + backup pin; recover via DNS/cert rollback + urgent hotfix + store notice.', 'உடனே பழைய cert-க்கு rollback செய்து, SPKI + backup pin கொண்ட update வெளியிடுங்கள்.', 'Immediately ask infra to restore the previous key/cert (fastest cure—avoids multi-day store review!). Push an urgent update pinning the new + backup SPKI hashes (or remote config kill-switch fallback with strict care) and add 60-day automated expiry alerts.'),
      ('Retry Storm', 'A 20-second backend blip causes 50,000 mobile clients to retry simultaneously—taking the API down for 40 minutes. Fix client behavior.', 'resilience', 'Full jitter exponential backoff + circuit breaker + honor `Retry-After` + read cache.', 'retry storm தவிர்க்க full jitter backoff, circuit breaker, மற்றும் Retry-After.', 'Switch from fixed retries to capped exponential backoff with **full jitter**, cap concurrent retries, stop auto-retrying after consecutive failures via a client circuit breaker, honor `Retry-After` on `429`/`503`, and serve stale read caches seamlessly.'),
      ('iOS Jetsam Kill', 'On iOS, scrolling a heavy list/camera screen silently kills the app at 1.2 GB RAM—with **zero Dart stack trace** in Crashlytics!', 'memory', 'Jetsam kills instantly; inspect Xcode Instruments/Allocations, `cacheWidth`, `ui.Image.dispose()`.', 'Jetsam crash-க்கு Dart trace இருக்காது; Xcode Instruments & imageCache limit பாருங்கள்.', 'iOS Jetsam terminates over-memory apps without running Dart error handlers. Profile with Xcode Instruments (Allocations/VM Tracker) + MetricKit, cap `PaintingBinding.imageCache`, decode images at display resolution (`cacheWidth`/`ResizeImage`), and explicitly dispose `ui.Image`/`CameraController`.'),
      ('Impeller Jank', 'After upgrading Flutter, mid-tier Android phones show frame spikes/visual glitches on blurred cards in "${pj(0)}" under Impeller.', 'Impeller', 'Measure UI vs Raster in Profile mode; test Skia vs Impeller A/B; remove heavy `saveLayer`.', 'Profile mode-இல் Raster pass பார்த்து, BackdropFilter/Opacity-ஐ குறைக்கவும்.', 'Capture DevTools timeline & GPU traces on the exact device (check Mali/Adreno driver!), isolate `saveLayer`-heavy widgets (`BackdropFilter`, `Opacity`, `ClipPath`), replace with cheaper tint/alpha colors, file reproducible shader bug upstream if engine-level, and gate rollout.'),
      ('Channel ANR', 'Play Console flags your ANR rate jumping above 0.47% after adding a native scanner/printer SDK over `MethodChannel`. Diagnose & fix.', 'ANR', 'Native SDK blocking Android main thread! Move SDK calls to `Dispatchers.IO` / background executor.', 'MethodChannel native handler main thread-ஐ block செய்வதால் ANR; Dispatchers.IO-க்கு மாற்றுங்கள்.', 'Pull Play Console ANR stack traces to spot the blocked main thread frame. Offload synchronous vendor SDK I/O onto a background executor/`Dispatchers.IO`, marshal `result.success()` back to main thread, add timeouts, and keep startup free of heavy SDK init.'),
      ('Hydrated Brick', 'You shipped a renamed field inside a `HydratedBloc` state—now 100% of returning users crash on splash before seeing Login!', 'persistence', 'Add versioned JSON envelope + try/catch safe fallback + hotfix immediately.', 'பழைய persisted state-ஐ parse செய்யும்போது try/catch fallback வைத்தால் startup crash வராது.', 'Roll out a hotfix wrapping `fromJson` with safe migration + fallback to initial state (returning `null` clears corrupt box without crashing), add `schemaVersion`, and include old-version fixture tests in CI before every release.'),
      ('Process Death', 'A user minimizes "${pj(0)}" mid-form on Android, switches to WhatsApp, OS kills the process, and they reopen your app to a blank screen!', 'lifecycle', 'Save lightweight form draft/route IDs in DB/`RestorationMixin`/`SavedStateHandle`.', 'OS app-ஐ kill செய்தாலும் draft/route ID-ஐ RestorationMixin/local DB-இலிருந்து மீட்டெடுங்கள்.', 'Test with Developer Options → "Don\'t keep activities" + `adb shell am kill`. Persist critical in-progress drafts and active workflow IDs to local storage/RestorationScope so reopening restores the exact screen cleanly instead of dropping users at Home.'),
      ('Upgrade Crash', 'Your team jumped Flutter 2 major versions + AGP + Xcode 2 days before a client launch and iOS/Android builds fail everywhere. Manage it.', 'release', 'Freeze release branch on prior working SDK; isolate upgrade in separate spike branch.', 'Launch-க்கு 2 நாள் முன் upgrade ஆபத்து; பழைய SDK branch-இல் launch செய்து தனியாக migrate செய்யுங்கள்.', 'Never mix big SDK/AGP upgrades with deadline launches. Cut the release from the known-good tag/FVM version, keep the upgrade isolated on a spike branch with plugin-by-plugin verification, and ship once green across release smoke tests.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in seniorScenarios) {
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

    // -------------------------------------------------------------------------
    // 7. SENIOR PROJECT GRILLING (tightly tied to parsed resume projects!)
    // -------------------------------------------------------------------------
    final seniorProjects = <(String, String, String, String, String, String)>[
      ('Arch Whiteboard', 'Whiteboard the full architecture of "${pj(0)}" for me—layers, state flow, error boundary, caching, and the single riskiest coupling inside it.', 'architecture', 'Walk UI → BLoC/VM → UseCase → Repo → API/DB AND name one real flaw openly.', 'UI → State → Repo → API/DB ஓட்டத்துடன், ஒரு உண்மையான பலவீனத்தையும் நேர்மையாகக் கூறுங்கள்.', 'Draw data/event flow cleanly including offline & error paths, explain where third-party SDKs sit behind adapters, and candidly highlight one coupling or bottleneck you would decouple next.'),
      ('Design Critique', 'If I brought a Principal Engineer to tear apart "${pj(0)}", what 3 honest architectural weaknesses would they find first?', 'critique', 'Self-awareness screams seniority: tests, offline conflict gaps, build/CI speed, god classes.', 'நேர்மையான 3 குறைகளை (test, offline, CI, coupling) தீர்வுடன் கூறுங்கள்.', 'Name concrete real flaws—not fake strengths—paired with prioritized fixes grounded in crash/bug impact and cost-benefit.'),
      ('Zero-Downtime Shift', 'Suppose "${pj(0)}" needs a breaking local DB migration AND a breaking API v2 rollout next month with zero user downtime. Sequence it.', 'migration', 'Expand–Contract pattern: ship dual-read/additive backend first → mobile update → clean up.', 'Expand–Contract: முதலில் additive API v2 → app update → பிறகு பழையதை நீக்கவும்.', 'Phase 1: Backend serves v1+v2 additively. Phase 2: Mobile ships explicit non-destructive DB migration + switches to v2 behind remote flag. Phase 3: Deprecate v1 only once analytics confirms <1% active traffic remains.'),
      ('100x Scale', 'If "${pj(0)}" jumped from hundreds to 100,000 daily active users next quarter, what breaks FIRST on client, API, and DB—and how do you fix each?', 'scale', 'Think payload size, polling storms, DB composite indexes, CDN images, telemetry cost.', 'Client memory/jank, API rate-limits/polling, DB index & payload அளவுகளை வரிசையாகக் கூறுங்கள்.', 'On client: virtualized lists, image resize/CDN, throttled sync. On network: cursor pagination, ETag/304, WebSocket vs polling, jittered backoff. On backend/DB: composite indexes, read replicas, async queues.'),
      ('Security Threat', 'Run a 2-minute threat model on "${pj(1)}": top 3 realistic attacks against your mobile app and how each is mitigated.', 'security', 'Token theft, tampered client/API replay, insecure local DB/logs/MITM.', 'Token திருட்டு, API replay/RBAC bypass, local DB/log leak ஆகிய 3 அபாயங்களைக் கூறுங்கள்.', 'Cover credential/token storage (Keystore/Keychain + rotation), unauthorized API access/replay (server RBAC, idempotency, Play Integrity/App Attest), and transport/device exposure (HTTPS/SPKI pinning, SQLCipher, zero prod body logs).'),
      ('Failure Matrix', 'Walk through what happens in "${pj(0)}" when: (a) disk is full, (b) token expires mid-upload, (c) user denies camera/location permanently.', 'resilience', 'Never crash silently—surface guided settings CTA, preserve drafts, safe cleanup.', 'Disk full, upload நடுவில் token expire, permission permanently denied — மூன்றையும் விளக்குங்கள்.', 'Guard disk writes catching `FileSystemException` + evict cache; queue uploads with retryable auth refresh; handle permanent permission denial cleanly with `openAppSettings()` rationale without looping popups.'),
      ('Release Autonomy', 'How did you guarantee "${pj(0)}" releases stayed boring and reversible—zero late-night panics on launch day?', 'release', 'Automated release build, staged rollout, feature flags, kill switch, Crashlytics watch.', 'Staged rollout, kill switch, release smoke test, symbol upload, rollback plan.', 'Verify signed release builds in CI with symbol upload, hide risky modules behind kill switches, release to 5%→25%→100% while watching Crashlytics/ANR vitals, and keep a tested rollback playbook ready.'),
      ('Cost & Perf Audit', 'How did you cut cloud/API cost or runtime latency in "${pj(1)}"—or where would you look first to cut it by 40%?', 'optimization', 'Eliminate polling/N+1, paginate, gzip/brotli, cache-control headers, batch telemetry.', 'Polling, N+1, pagination, compression, caching மூலம் 40% செலவு/தாமதம் குறைக்கலாம்.', 'Profile top-volume endpoints first: replace polling with push/SSE/ETag `304`, batch writes, paginate list payloads, compress images before upload, and sample verbose analytics logs.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in seniorProjects) {
      addQ(
        type: ResumeQuestionType.projectDeepDive,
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
}
