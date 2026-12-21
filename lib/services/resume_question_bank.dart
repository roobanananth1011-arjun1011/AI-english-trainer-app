import '../data/models/resume_models.dart';

/// Generates a strictly deduplicated **150-question** tailored interview bank
/// for any uploaded or pasted resume.
///
/// Question index `0` is always **Self-Introduction**, and indices `1..149`
/// cover 149 distinct resume-based questions spanning skills, projects,
/// architecture, debugging, testing, performance, security, UX, agile
/// teamwork, behavioral STAR scenarios, leadership, and HR/career topics.
class ResumeQuestionBank {
  const ResumeQuestionBank._();

  static const int totalBankSize = 150;

  static ResumeInterviewQuestion buildSelfIntro({
    required String role,
    required String experienceSummary,
    required List<String> skills,
  }) {
    final s0 = skills.isNotEmpty ? skills.first : role;
    final s1 = skills.length > 1 ? skills[1] : 'problem solving';
    return ResumeInterviewQuestion(
      index: 0,
      category: 'Self Intro',
      question:
          "Hi! Let's start with your self-introduction. Tell me about yourself, your background as a $role, and what excites you about this role.",
      focusKeyword: role,
      tip: 'Use Present → Past → Future: current role, one achievement, and your goal.',
      tamilTip:
          'முதலில் தற்போதைய நிலை, பிறகு கடந்த சாதனை, இறுதியில் எதிர்கால இலக்கு என 3 வரியில் கூறுங்கள்.',
      modelAnswerHint:
          'I am a $role with $experienceSummary, focused on $s0 and $s1, and I am excited to contribute to impactful projects.',
    );
  }

  static List<ResumeInterviewQuestion> generate150({
    required String role,
    required List<String> skills,
    required List<String> projects,
    required String experienceSummary,
    required List<String> experienceHighlights,
    required String education,
  }) {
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
    String pj(int i) => projectList[i % projectList.length];

    final expList = experienceHighlights.isNotEmpty
        ? experienceHighlights
        : <String>[
            '$experienceSummary in $role',
            'your recent role delivering key milestones',
          ];
    String ex(int i) => expList[i % expList.length];

    final selfIntro = buildSelfIntro(
      role: role,
      experienceSummary: experienceSummary,
      skills: skillList,
    );

    final rawPool = <ResumeInterviewQuestion>[];
    final seenNormalized = <String>{
      selfIntro.question.toLowerCase().trim(),
    };

    void addQ(
      String category,
      String question,
      String focus,
      String tip,
      String tamilTip,
      String hint,
    ) {
      final norm = question.toLowerCase().trim();
      if (!seenNormalized.add(norm)) {
        return;
      }
      rawPool.add(
        ResumeInterviewQuestion(
          index: rawPool.length + 1,
          category: category,
          question: question,
          focusKeyword: focus,
          tip: tip,
          tamilTip: tamilTip,
          modelAnswerHint: hint,
        ),
      );
    }

    // 1. Skills Deep Dive (24 tailored questions)
    final skillTemplates = <(String, String, String, String, String)>[
      ('Core Skill', 'What real-world problem did you solve most effectively using {s}?', 'Name the feature, challenge, and measurable result.', '{s} மூலம் தீர்த்த முக்கிய சிக்கலை விளக்குங்கள்.', 'Using {s}, I streamlined a core workflow and improved overall reliability.'),
      ('Skill Depth', 'How would you explain the core concept of {s} to a beginner in two clear lines?', 'Keep jargon minimal and include one simple analogy.', '{s} பற்றிய அடிப்படைக் கருத்தை எளிய தமிழில்/ஆங்கிலத்தில் விளக்குவது போல கூறுங்கள்.', 'At its core, {s} helps teams deliver reliable results faster with clean structure.'),
      ('Skill Trade-offs', 'When would you intentionally avoid using {s} on a new project?', 'Mention scope, team familiarity, or lighter alternatives.', 'எப்போது {s} தேவையில்லை என்பதை நடைமுறைக் காரணங்களுடன் கூறுங்கள்.', 'I skip {s} when a simpler lightweight option solves the requirement cleanly.'),
      ('Best Practices', 'What are the top three best practices you follow whenever working with {s}?', 'Use First, Second, Finally to structure your answer.', 'First, Second, Finally என மூன்று சிறந்த பழக்கங்களைக் கூறுங்கள்.', 'First, clean structure; second, handling edge cases; finally, consistent testing.'),
      ('Common Pitfalls', 'What common mistake do beginners make with {s}, and how do you avoid it?', 'Share one real pitfall and your personal habit to prevent it.', '{s}-இல் தொடக்கநிலையாளர்கள் செய்யும் தவறுகளையும் தவிர்க்கும் வழியையும் கூறுங்கள்.', 'Many beginners skip edge-case checks in {s}, so I always validate early.'),
      ('Recent Learning', 'What newer feature, pattern, or tip in {s} have you adopted recently?', 'Highlight continuous learning and why the change helped.', '{s}-இல் சமீபத்தில் கற்ற புதிய அம்சத்தைக் குறிப்பிடுங்கள்.', 'I recently adopted cleaner patterns in {s} that cut boilerplate and bugs.'),
      ('Debugging Skill', 'How do you quickly diagnose an issue related to {s} when deadlines are tight?', 'Walk through logs, reproduction, and isolating the root cause.', '{s} சார்ந்த பிழையை வேகமாகக் கண்டறியும் முறையைச் சொல்லுங்கள்.', 'I reproduce the issue cleanly, check logs, isolate the root cause, and verify the fix.'),
      ('Hands-On Speed', 'How do you keep your delivery fast without sacrificing quality when using {s}?', 'Mention reusable components, checklists, and clear specs.', '{s} பயன்படுத்தி வேகமும் தரமும் காக்கும் வழியைக் கூறுங்கள்.', 'Reusable modules and clear acceptance checks help me move quickly with fewer bugs.'),
    ];

    for (var sIdx = 0; sIdx < 3; sIdx++) {
      final skill = sk(sIdx);
      for (final (cat, qTpl, tip, ta, hintTpl) in skillTemplates) {
        addQ(
          cat,
          qTpl.replaceAll('{s}', skill),
          skill,
          tip,
          ta.replaceAll('{s}', skill),
          hintTpl.replaceAll('{s}', skill),
        );
      }
    }

    // Extra skill combination & comparison questions (8 questions)
    final comboPrompts = <(String, String)>[
      ('Between ${sk(0)} and ${sk(1)}, which one are you strongest in today, and why?', sk(0)),
      ('How do ${sk(0)} and ${sk(1)} work together inside your typical daily workflow?', sk(1)),
      ('If you had to master one extra skill alongside ${sk(0)} this year, what would it be?', sk(0)),
      ('How do you verify your ${sk(2)} work works reliably before handing it to QA?', sk(2)),
      ('What tool or shortcut saves you the most time while working with ${sk(1)}?', sk(1)),
      ('Have you ever had to migrate or upgrade an older ${sk(0)} setup? What happened?', sk(0)),
      ('How do you balance following strict ${sk(2)} conventions against shipping quickly?', sk(2)),
      ('Which ${sk(3)} concept took you the longest to understand, and how did it click?', sk(3)),
    ];
    for (final (q, focus) in comboPrompts) {
      addQ(
        'Skill Integration',
        q,
        focus,
        'Give a concrete workflow example from your resume.',
        'உங்கள் உண்மையான பணி அனுபவத்திலிருந்து ஒரு சிறிய உதாரணத்துடன் பதிலளியுங்கள்.',
        'I combine ${sk(0)} and ${sk(1)} with clear checklists so features stay easy to maintain.',
      );
    }

    // 2. Projects & Architecture (20 distinct questions)
    final projectQuestions = <(String, String, String)>[
      ('Project Deep Dive', 'Walk me through your exact personal responsibilities inside "${pj(0)}".', 'project'),
      ('Project Architecture', 'How did you structure the folders and main components in "${pj(0)}"?', 'architecture'),
      ('Project Impact', 'What measurable result or user benefit came from launching "${pj(0)}"?', 'metrics'),
      ('Project Redesign', 'If you rebuilt "${pj(1)}" from scratch today, what single decision would you change?', 'redesign'),
      ('Project Scaling', 'If usage on "${pj(0)}" jumped ten times tomorrow, what part would slow down first?', 'scale'),
      ('Project Blocker', 'What was the toughest unexpected blocker in "${pj(0)}", and how did you resolve it?', 'blocker'),
      ('End-to-End Flow', 'Trace one complete user action inside "${pj(1)}" from input to final output.', 'flow'),
      ('Requirements Shift', 'Tell me about a time the scope of "${pj(0)}" changed midway through building it.', 'scope'),
      ('Data Modeling', 'How did you design data storage or state management cleanly in "${pj(0)}"?', 'data'),
      ('Error Handling', 'How did "${pj(0)}" handle network failures, invalid inputs, or empty states?', 'errors'),
      ('Offline Experience', 'What happens in your project if a user temporarily loses internet connectivity?', 'offline'),
      ('Project Trade-off', 'Share one practical trade-off you made between speed and perfection in "${pj(1)}".', 'trade-off'),
      ('User Feedback', 'What feedback did real users or testers give on "${pj(0)}", and what changed?', 'feedback'),
      ('Project Demo', 'If you had 60 seconds to pitch "${pj(0)}" to a CEO, what would you say?', 'pitch'),
      ('Edge Cases', 'Which tricky edge case nearly broke "${pj(0)}" before you caught it?', 'edge case'),
      ('Third-Party Risks', 'How do you handle a third-party library or API breaking unexpectedly in a project?', 'dependency'),
      ('Handoff Clarity', 'How did you make "${pj(1)}" easy for another teammate to take over?', 'handoff'),
      ('Biggest Pride', 'Which screen, module, or feature in "${pj(0)}" are you personally most proud of?', 'pride'),
      ('Technical Debt', 'What technical debt did you intentionally leave behind in "${pj(1)}" to hit launch?', 'debt'),
      ('Future Roadmap', 'What next feature would add the highest value to "${pj(0)}" today?', 'roadmap'),
    ];
    for (final (cat, q, focus) in projectQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Explain using STAR: Situation, Task, Action, and Result.',
        'STAR முறையில் உங்கள் நேரடிப் பங்களிப்பையும் முடிவையும் தெளிவாகக் கூறுங்கள்.',
        'In that project, I owned the core design, solved key edge cases early, and improved reliability noticeably.',
      );
    }

    // 3. Testing, Quality, Security & Performance (20 distinct questions)
    final engineeringQuestions = <(String, String, String)>[
      ('Testing Strategy', 'How do you decide which flows need automated tests versus quick manual testing?', 'testing'),
      ('Unit Testing', 'What makes a unit test trustworthy rather than fragile and annoying to maintain?', 'unit test'),
      ('Regression Safety', 'What do you do after fixing a bug to make sure the exact same bug never returns?', 'regression'),
      ('Performance', 'Walk me through your steps when someone reports your app or service feels sluggish.', 'performance'),
      ('Memory & Leaks', 'How do you spot and eliminate memory leaks or unnecessary background work?', 'memory'),
      ('Security Basics', 'How do you keep API keys, tokens, and user data safe in client and backend code?', 'security'),
      ('Input Validation', 'Why is validating data on both the client and server so important?', 'validation'),
      ('Code Reviews', 'What three things do you always check when reviewing a colleague\'s pull request?', 'review'),
      ('Receiving Reviews', 'How do you react when a senior reviewer leaves ten comments on your pull request?', 'feedback'),
      ('CI/CD Pipeline', 'What checks should run automatically before any branch merges into main?', 'ci/cd'),
      ('Release Checklist', 'What final checklist do you verify right before pushing a release to live users?', 'release'),
      ('Rollback Plan', 'If a brand-new release crashes for 20 percent of users, what is your immediate plan?', 'rollback'),
      ('Logging & Alerts', 'What makes a log message genuinely helpful at 2 AM during an outage?', 'logging'),
      ('Refactoring', 'How do you safely refactor messy legacy code without breaking working features?', 'refactor'),
      ('Clean Naming', 'How do good variable and function names save hours for a growing team?', 'readability'),
      ('API Contracts', 'How do you coordinate safely with backend or frontend peers when an API changes?', 'api'),
      ('Accessibility', 'What simple steps do you follow so your product is comfortable for every user?', 'accessibility'),
      ('Device Variety', 'How do you test reliably across small screens, slow phones, or older OS versions?', 'compatibility'),
      ('Production Triage', 'Walk me through your first 30 minutes when a critical production bug is reported.', 'incident'),
      ('Documentation', 'What separates helpful, concise engineering docs from stale docs nobody reads?', 'docs'),
    ];
    for (final (cat, q, focus) in engineeringQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Be structured and practical — step one, step two, and why it matters.',
        'நடைமுறைக்கு ஏற்ற வகையில் 2–3 படிகளாகத் தெளிவாகப் பதிலளியுங்கள்.',
        'I isolate the highest risk first, verify with clear checks, and communicate status early to the team.',
      );
    }

    // 4. Work Experience & Execution (18 distinct questions)
    final executionQuestions = <(String, String, String)>[
      ('Experience Deep Dive', 'Looking at "${ex(0)}", what single result made the biggest business impact?', 'impact'),
      ('Daily Routine', 'Walk me through how you organize a productive workday from stand-up to wrap-up.', 'routine'),
      ('Prioritization', 'When five urgent requests land on Monday morning, how do you choose what comes first?', 'prioritize'),
      ('Estimation', 'How do you estimate delivery time when facing a task you have never done before?', 'estimate'),
      ('Scope Creep', 'What do you do when small "one more tweak" requests threaten a fixed launch date?', 'scope'),
      ('Blocked Progress', 'How long do you debug a blocker alone before asking a teammate for help?', 'blocker'),
      ('Ambiguous Tasks', 'How do you turn a vague one-line ticket into a crystal-clear implementation plan?', 'clarity'),
      ('Quality vs Speed', 'Tell me about a time you pushed back to protect quality against a rushed deadline.', 'quality'),
      ('Process Fix', 'Describe one repetitive manual step you simplified or automated for your team.', 'automation'),
      ('Cross-Team Work', 'How do you collaborate smoothly with designers, QA, and product managers?', 'collaboration'),
      ('Written Updates', 'What does a great end-of-day status update look like to you?', 'updates'),
      ('Handling Change', 'How do you stay effective when team priorities shift twice in the same week?', 'adaptability'),
      ('First Experience', 'What is the biggest lesson you learned from "${ex(1)}"?', 'lesson'),
      ('Self Management', 'How do you catch yourself when you are spending too much time polishing low-value details?', 'focus'),
      ('Risk Flagging', 'When you sense a milestone is slipping, how early and how clearly do you raise it?', 'risk'),
      ('Sprint Retros', 'What makes a sprint retrospective actually improve the next sprint?', 'retro'),
      ('Remote Work', 'How do you stay aligned and responsive when teammates work in different time zones?', 'remote'),
      ('Focus Time', 'How do you protect deep-focus hours while still staying helpful to teammates?', 'focus'),
    ];
    for (final (cat, q, focus) in executionQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Anchor your reply in real habits and clear communication.',
        'உங்கள் அன்றாட வேலைப் பழக்கங்களையும் தெளிவான தகவல்தொடர்பையும் விளக்குங்கள்.',
        'I break work into clear steps, communicate risks early, and keep stakeholders aligned with short updates.',
      );
    }

    // 5. Behavioral & STAR Stories (24 distinct questions)
    final behavioralQuestions = <(String, String, String)>[
      ('Conflict Resolution', 'Tell me about a disagreement you had with a teammate and how you resolved it calmly.', 'conflict'),
      ('Constructive Feedback', 'Share a time tough feedback stung at first but ultimately made your work stronger.', 'feedback'),
      ('Missed Deadline', 'Describe a time you slipped behind on a deadline and how you rebuilt trust.', 'deadline'),
      ('Ownership', 'Give an example of stepping up for an important task outside your usual responsibilities.', 'ownership'),
      ('Mistake Learned', 'Tell me about an honest mistake you made and the safeguard you added afterward.', 'mistake'),
      ('Fast Learning', 'Share a time you learned an unfamiliar skill quickly enough to ship something real.', 'learning'),
      ('Pressure', 'Describe the most stressful launch or exam week you faced and how you stayed steady.', 'pressure'),
      ('Mentoring', 'Tell me about a time you helped a junior peer or classmate solve a tough problem.', 'mentor'),
      ('Saying No', 'Describe a situation where you politely declined an unrealistic request with options.', 'diplomacy'),
      ('Difficult Decision', 'Tell me about a judgment call you made when you didn\'t have every fact.', 'decision'),
      ('Initiative', 'Share a moment you spotted a hidden problem before anyone else asked you to look.', 'initiative'),
      ('Persuasion', 'Tell me about a time you convinced a skeptical teammate to try your solution.', 'persuasion'),
      ('Customer Win', 'Describe a time your work directly made a customer or end user genuinely happier.', 'customer'),
      ('Team Failure', 'Tell me about a project that fell short of its goal and what you took away from it.', 'reflection'),
      ('Changing Your Mind', 'Share an opinion about your field that changed significantly over the last year.', 'growth'),
      ('Attention to Detail', 'Describe a tiny detail you caught that prevented a much larger problem later.', 'detail'),
      ('Recognition', 'What praise from a manager, teacher, or peer meant the most to you, and why?', 'recognition'),
      ('Empathy', 'Tell me about a time you noticed a teammate was overwhelmed and stepped in to help.', 'empathy'),
      ('Ethics & Honesty', 'Share a moment when being transparent was harder than hiding a small issue.', 'integrity'),
      ('Resourcefulness', 'Describe solving a tough challenge with limited time, tools, or budget.', 'resourceful'),
      ('Managing Up', 'How do you keep a busy manager informed without overwhelming them with details?', 'communication'),
      ('Handling Criticism', 'What do you do when someone criticizes an idea you spent days building?', 'resilience'),
      ('Turning Around Conflict', 'Tell me about building a strong bond with someone you initially struggled to work with.', 'trust'),
      ('Proudest Win', 'What professional or academic win still gives you confidence today?', 'pride'),
    ];
    for (final (cat, q, focus) in behavioralQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Tell a short 3–4 sentence story: Situation, Action, and Result.',
        'சிறிய கதையாக சூழல் → உங்கள் செயல் → கிடைத்த முடிவு என 3–4 வாக்கியத்தில் கூறுங்கள்.',
        'When we faced that challenge, I stayed calm, focused on root causes, communicated clearly, and turned the outcome around.',
      );
    }

    // 6. Product Thinking, Leadership & Communication (16 distinct questions)
    final leadershipQuestions = <(String, String, String)>[
      ('Leadership', 'What does great leadership look like to you without having a formal manager title?', 'leadership'),
      ('User Empathy', 'How do you put yourself in a brand-new user\'s shoes before marking a screen complete?', 'ux'),
      ('Plain Language', 'How do you explain a complex technical risk to a non-technical stakeholder?', 'communication'),
      ('Meeting Hygiene', 'How do you make sure important decisions from a call turn into real action items?', 'follow-up'),
      ('Active Listening', 'What habits help you listen closely rather than just waiting for your turn to speak?', 'listening'),
      ('Handling Silence', 'In a quiet brainstorming call, how do you draw ideas from quieter teammates?', 'inclusion'),
      ('Prioritizing Users', 'If business urgency and user simplicity clash, how do you weigh the right path?', 'judgment'),
      ('Mentoring Style', 'Do you prefer showing answers directly or guiding with questions when mentoring?', 'mentor'),
      ('Knowledge Sharing', 'What is one lesson or shortcut you recently shared with teammates or friends?', 'sharing'),
      ('Innovation', 'Where do you think AI or automation can genuinely improve your everyday role?', 'ai'),
      ('Continuous Habits', 'What weekly habit keeps your skills sharp outside of regular assignments?', 'habits'),
      ('Presenting Clearly', 'How do you open a 5-minute demo so listeners care in the first 20 seconds?', 'presentation'),
      ('Handling Q&A', 'What do you say when someone asks a tough question and you honestly don\'t know?', 'honesty'),
      ('Respectful Debate', 'How do you disagree passionately about ideas while keeping relationships warm?', 'debate'),
      ('Giving Praise', 'Why does specific appreciation matter so much inside a fast-moving team?', 'culture'),
      ('Feedback Loop', 'How often do you ask others how you can improve your own collaboration?', 'growth'),
    ];
    for (final (cat, q, focus) in leadershipQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Show empathy, clarity, and team-first ownership.',
        'மற்றவர்களை மதித்தும் தெளிவாகவும் வழிகாட்டும் மனப்பான்மையுடன் பதிலளியுங்கள்.',
        'I focus on clear communication, listening to every perspective, and aligning decisions around real user value.',
      );
    }

    // 7. HR, Role Fit, Education, Goals & Closing (20 distinct questions)
    final hrQuestions = <(String, String, String)>[
      ('Role Fit', 'Why should we choose you for this $role position over other strong applicants?', role),
      ('Strengths', 'What are your top two strengths as a $role, supported by real examples?', 'strength'),
      ('Weakness', 'What honest weakness or skill gap are you actively working to improve right now?', 'weakness'),
      ('Career Goals', 'Where do you hope your skills and responsibilities will be in two to three years?', 'goals'),
      ('Five-Year Vision', 'What kind of impact do you hope to have made five years from today?', 'vision'),
      ('Why This Move', 'What excites you most about taking the next step in your career right now?', 'motivation'),
      ('Education Link', 'How has your education ($education) helped you tackle practical challenges?', 'education'),
      ('Ideal Culture', 'What kind of team environment brings out your absolute best work?', 'culture'),
      ('First 30 Days', 'What would you focus on learning first during your first 30 days here?', '30 days'),
      ('First 90 Days', 'What meaningful outcome would you hope to ship by day 90 in this role?', '90 days'),
      ('Work-Life Balance', 'How do you recharge after intense sprints so your energy stays consistent?', 'balance'),
      ('Motivation Driver', 'What motivates you more: deep technical craft, user impact, or fast ownership?', 'motivation'),
      ('Compensation', 'How do you like to approach salary expectations thoughtfully and professionally?', 'salary'),
      ('Notice & Readiness', 'How do you ensure a smooth handover before starting a new role?', 'handover'),
      ('Handling Boredom', 'How do you keep high standards during routine maintenance or bug-fix weeks?', 'consistency'),
      ('Manager Style', 'What kind of feedback and support style helps you grow fastest from a manager?', 'manager'),
      ('Values', 'Which single work value would you never compromise on?', 'values'),
      ('Unpopular Choice', 'Tell me about a time you took an approach others doubted at first.', 'conviction'),
      ('Questions for Us', 'What thoughtful questions would you ask the hiring manager at the end of this interview?', 'questions'),
      ('Final Pitch', 'In one memorable sentence, describe the kind of teammate we gain by hiring you.', 'pitch'),
    ];
    for (final (cat, q, focus) in hrQuestions) {
      addQ(
        cat,
        q,
        focus,
        'Stay positive, specific, and aligned with the $role role.',
        'நேர்மறையாகவும் நம்பிக்கையுடனும் உங்கள் திறன்களுடன் இணைத்துப் பதிலளியுங்கள்.',
        'I bring strong hands-on fundamentals, steady ownership, and genuine eagerness to grow with the team.',
      );
    }

    // 8. Additional role-specific & scenario prompts so we ALWAYS reach 150 unique items cleanly.
    var extraIndex = 1;
    final extraPrompts = <String>[
      'What sparked your interest in becoming a $role in the first place?',
      'Which project on your resume taught you the most about teamwork?',
      'If you joined a new codebase tomorrow with zero documentation, what is your first step?',
      'How do you double-check that your solution truly matches what the user asked for?',
      'What habit makes you noticeably better at $role than you were a year ago?',
      'Tell me about a small win from last month that boosted your confidence.',
      'How do you structure a quick two-minute explanation of your resume?',
      'What kind of problem instantly grabs your curiosity when you hear about it?',
      'How do you handle switching quickly between two completely different tasks?',
      'If a teammate asks for your help right before your deadline, how do you respond?',
      'What single book, course, doc, or mentor shaped your thinking the most?',
      'How do you verify assumptions before spending two full days coding a feature?',
      'What signals tell you a design is simple enough for a first-time user?',
      'How do you turn vague negative feedback into clear next steps?',
      'What separates a good $role from a truly great one?',
      'Which task in your weekly routine drains you most, and how do you handle it?',
      'How do you prepare mentally right before an important client or HR call?',
      'Tell me about a time simplicity beat a complex clever idea in your work.',
      'How do you organize notes so you never forget lessons learned from bugs?',
      'If you could mentor your past self from one year ago, what advice would you give?',
    ];
    for (final prompt in extraPrompts) {
      if (rawPool.length >= totalBankSize - 1) {
        break;
      }
      addQ(
        'Role Deep Dive',
        prompt,
        role,
        'Speak naturally in 2–3 clear sentences with one concrete detail.',
        'ஒரு சிறிய உண்மையான உதாரணத்துடன் 2–3 தெளிவான வாக்கியங்களில் பேசுங்கள்.',
        'I stay curious, validate assumptions early, and keep improving step by step with every project.',
      );
      extraIndex++;
    }

    // Safety top-up (never needed normally, guarantees exact 150 length even for unusual resumes).
    while (rawPool.length < totalBankSize - 1) {
      final n = extraIndex++;
      addQ(
        'Resume Reflection',
        'Practice question #$n: How does your experience with ${sk(n)} prepare you to add immediate value as a $role?',
        sk(n),
        'Link your skill directly to a positive team or user result.',
        'உங்கள் திறனை நேர்மறையான குழு அல்லது பயனர் முடிவுடன் இணைத்துக் கூறுங்கள்.',
        'My hands-on experience with ${sk(n)} helps me contribute reliably and communicate clearly from week one.',
      );
    }

    // Trim cleanly to exactly 149 unique follow-up items + Q1 Self Intro = 150!
    final trimmed = rawPool.take(totalBankSize - 1).toList();
    return <ResumeInterviewQuestion>[
      selfIntro,
      for (var i = 0; i < trimmed.length; i++)
        ResumeInterviewQuestion(
          index: i + 1,
          category: trimmed[i].category,
          question: trimmed[i].question,
          focusKeyword: trimmed[i].focusKeyword,
          tip: trimmed[i].tip,
          tamilTip: trimmed[i].tamilTip,
          modelAnswerHint: trimmed[i].modelAnswerHint,
        ),
    ];
  }
}
