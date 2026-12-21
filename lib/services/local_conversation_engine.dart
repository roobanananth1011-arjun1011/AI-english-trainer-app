import '../data/models/conversation_turn.dart';
import '../data/models/mistake_record.dart';
import '../data/models/scenario.dart';

/// Response emitted by [LocalConversationEngine] for free on-device voice calls.
class KavyaLocalResponse {
  const KavyaLocalResponse({
    required this.replyText,
    this.feedback,
    this.nextHint,
    this.speechRateOverride,
    this.repeatLastMessage = false,
  });

  final String replyText;
  final BetterWayFeedback? feedback;
  final String? nextHint;
  final double? speechRateOverride;
  final bool repeatLastMessage;
}

/// Rich offline two-way conversation, Q&A, interview coaching, and
/// Tamil+EN grammar correction engine used by on-device voice mode.
///
/// Handles both directions:
/// 1. When Kavya asks questions and the learner responds (topic-aware replies +
///    20+ grammar/phrasing corrections with Tamil tips).
/// 2. When the learner asks Kavya ANY question (greetings, persona, English
///    grammar differences, HR interview answers, workplace phrases, fluency
///    tips, time/date, jokes, tongue twisters, speed/repeat commands).
class LocalConversationEngine {
  int _scenarioTurnCursor = 0;
  int _generalTipCursor = 0;
  int _jokeCursor = 0;
  int _factCursor = 0;

  void reset() {
    _scenarioTurnCursor = 0;
    _generalTipCursor = 0;
    _jokeCursor = 0;
    _factCursor = 0;
  }

  KavyaLocalResponse respond({
    required String input,
    required PracticeScenario scenario,
    required bool tamilModeEnabled,
    String? userName,
    MistakeRecord? focusMistake,
    String? lastKavyaReply,
  }) {
    final trimmed = input.trim();
    final lower = trimmed.toLowerCase();
    final name = (userName != null && userName.trim().isNotEmpty)
        ? userName.trim()
        : 'friend';

    // 1. Voice / pacing commands.
    if (_matchesAny(lower, const <String>[
      'repeat that',
      'say that again',
      'say again',
      'come again',
      'pardon',
      'i didn\'t hear',
      'did not hear',
    ])) {
      return KavyaLocalResponse(
        replyText: (lastKavyaReply != null && lastKavyaReply.trim().isNotEmpty)
            ? 'Sure, I said: $lastKavyaReply'
            : 'Of course! ${scenario.openingPrompt}',
        repeatLastMessage: true,
      );
    }

    if (_matchesAny(lower, const <String>[
      'speak slower',
      'talk slower',
      'slow down',
      'too fast',
      'a bit slow',
      'slowly please',
    ])) {
      return const KavyaLocalResponse(
        replyText:
            'Got it! I will speak a little slower now. Take your time and ask me anything or continue your answer.',
        speechRateOverride: 0.39,
      );
    }

    if (_matchesAny(lower, const <String>[
      'speak faster',
      'normal speed',
      'faster please',
      'too slow',
    ])) {
      return const KavyaLocalResponse(
        replyText:
            'Sure! Switching back to natural conversation speed. What would you like to talk about next?',
        speechRateOverride: 0.49,
      );
    }

    if (_matchesAny(lower, const <String>['give me a hint', 'need a hint', 'help me']) ||
        lower == 'hint') {
      return KavyaLocalResponse(
        replyText: 'Take your time! ${scenario.sampleHint}',
        feedback: tamilModeEnabled
            ? BetterWayFeedback(
                originalPhrase: trimmed,
                betterWay: scenario.sampleHint.replaceFirst('Try: ', '').replaceAll('"', ''),
                tip: 'Try saying this sentence smoothly in your own words.',
                tamilTip: scenario.sampleTamilHint,
                category: MistakeCategory.vocabulary,
                isMistake: false,
              )
            : null,
      );
    }

    // 2. Always check for phrasing/grammar improvements so the user still gets
    //    live Better Way + Tamil Tip coaching even inside rich Q&A.
    final correction = _detectMistake(
      trimmed: trimmed,
      lower: lower,
      tamilModeEnabled: tamilModeEnabled,
    );

    // 3. Re-practice focus mistake check.
    if (focusMistake != null) {
      final targetWords = focusMistake.betterWay
          .toLowerCase()
          .replaceAll(RegExp(r'[^\w\s]'), '')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .take(4)
          .toList();
      final hits = targetWords.where((w) => lower.contains(w)).length;
      if (targetWords.isNotEmpty && hits >= (targetWords.length * 0.75).ceil()) {
        return KavyaLocalResponse(
          replyText:
              'Oh nice, $name — you nailed it! That sounded confident and super natural. Want to ask me a question now or try one more sentence?',
          nextHint: 'Ask: "Can you give me another example?"',
        );
      }
    }

    // 4. Direct user questions & Q&A knowledge base ("I ask, AI answers").
    final qaResponse = _answerQuestion(
      trimmed: trimmed,
      lower: lower,
      scenario: scenario,
      tamilModeEnabled: tamilModeEnabled,
      userName: name,
    );
    if (qaResponse != null) {
      return KavyaLocalResponse(
        replyText: qaResponse.replyText,
        feedback: correction ?? qaResponse.feedback,
        nextHint: qaResponse.nextHint,
      );
    }

    // 5. Topic-aware natural conversational responses matching what the user said.
    final topicReply = _topicAwareReply(
      lower: lower,
      scenario: scenario,
      userName: name,
    );
    if (topicReply != null) {
      return KavyaLocalResponse(
        replyText: topicReply,
        feedback: correction,
        nextHint: 'Try asking Kavya: "Was my sentence correct?"',
      );
    }

    // 6. If the user asked an open/general question we didn't match specifically,
    //    respond directly as an answer instead of awkwardly ignoring it!
    if (_looksLikeQuestion(trimmed, lower)) {
      return KavyaLocalResponse(
        replyText: _smartOpenQuestionReply(
          trimmed: trimmed,
          lower: lower,
          scenario: scenario,
        ),
        feedback: correction,
        nextHint: 'Try: "Can you give me an example?"',
      );
    }

    // 7. Rich multi-turn scenario follow-ups (10+ varied lines per scenario).
    final followUp = _nextScenarioFollowUp(scenario);
    return KavyaLocalResponse(
      replyText: followUp,
      feedback: correction ?? _positiveFeedbackIfLongEnough(trimmed, tamilModeEnabled),
      nextHint: 'Ask me a question too — like "How do I say this politely?"',
    );
  }

  KavyaLocalResponse? _answerQuestion({
    required String trimmed,
    required String lower,
    required PracticeScenario scenario,
    required bool tamilModeEnabled,
    required String userName,
  }) {
    // --- Greetings & Kavya identity ---
    if (_matchesAny(lower, const <String>[
      'how are you',
      'how r u',
      'how are you doing',
      'how is your day',
      'how\'s it going',
    ])) {
      return KavyaLocalResponse(
        replyText:
            "I'm doing great, thank you for asking, $userName! Really happy to practice English with you today. How has your day been so far?",
        nextHint: 'Try: "My day has been busy, how do I improve fluency?"',
      );
    }

    if (_matchesAny(lower, const <String>[
      'what is your name',
      'who are you',
      'tell me about yourself',
      'introduce yourself',
    ])) {
      return const KavyaLocalResponse(
        replyText:
            "I'm Kavya, your friendly AI English speaking partner! You can answer my questions or ask me anything about grammar, HR interviews, office emails, or everyday phrases.",
        nextHint: 'Ask: "How should I introduce myself in an interview?"',
      );
    }

    if (_matchesAny(lower, const <String>[
      'what can you do',
      'how can you help',
      'what can i ask',
      'how does this work',
    ])) {
      return const KavyaLocalResponse(
        replyText:
            'We can have two-way conversations! Answer my questions, or ask me grammar doubts like "since vs for", interview answers like "what is your weakness?", or polite office phrases.',
        nextHint: 'Ask: "What is the difference between since and for?"',
      );
    }

    if (_matchesAny(lower, const <String>['good morning', 'good afternoon', 'good evening', 'good night'])) {
      final greeting = lower.contains('morning')
          ? 'Good morning'
          : lower.contains('afternoon')
          ? 'Good afternoon'
          : lower.contains('evening')
          ? 'Good evening'
          : 'Good night';
      return KavyaLocalResponse(
        replyText: lower.contains('night')
            ? "Good night, $userName! Great job practicing today — rest well and let's talk again tomorrow."
            : '$greeting, $userName! Ready for a fun English chat? Tell me what is on your mind or ask me anything.',
      );
    }

    if (_matchesAny(lower, const <String>['thank you', 'thanks a lot', 'thanks kavya', 'thank u'])) {
      return KavyaLocalResponse(
        replyText:
            "You're very welcome, $userName! Keep asking questions and speaking freely — that's the fastest way to become fluent.",
      );
    }

    if (_matchesAny(lower, const <String>['sorry', 'excuse me'])) {
      return const KavyaLocalResponse(
        replyText:
            'No worries at all! Making mistakes while learning is completely normal. Go ahead whenever you are ready.',
      );
    }

    if (_matchesAny(lower, const <String>['bye', 'goodbye', 'see you later', 'talk later'])) {
      return KavyaLocalResponse(
        replyText:
            'Bye $userName! It was lovely chatting with you. Tap the red End button whenever you want to save your progress.',
      );
    }

    // --- Time & Date ---
    if (_matchesAny(lower, const <String>['what time', 'current time', 'tell me the time'])) {
      final now = DateTime.now();
      final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
      final minute = now.minute.toString().padLeft(2, '0');
      final period = now.hour >= 12 ? 'PM' : 'AM';
      return KavyaLocalResponse(
        replyText: "It's $hour12:$minute $period right now. What's the plan for the rest of your day?",
      );
    }

    if (_matchesAny(lower, const <String>['what day is today', 'what is today', 'today\'s date', 'what date'])) {
      final now = DateTime.now();
      const weekdays = <String>[
        'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
      ];
      const months = <String>[
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December',
      ];
      final weekday = weekdays[now.weekday - 1];
      final month = months[now.month - 1];
      return KavyaLocalResponse(
        replyText:
            'Today is $weekday, $month ${now.day}, ${now.year}. Notice how we say "on $weekday" and "in $month"!',
      );
    }

    // --- Grammar & English doubts (Q&A!) ---
    if (lower.contains('since') && lower.contains('for')) {
      return KavyaLocalResponse(
        replyText:
            'Great question! Use "for" with a duration like "for three years" or "for two hours". Use "since" with a starting point like "since 2022" or "since Monday".',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'I have lived here for 3 years. / I have lived here since 2023.',
          tip: 'For = total duration. Since = exact starting point.',
          tamilTip: tamilModeEnabled
              ? '"for" = கால அளவு (for 3 years). "since" = தொடங்கிய நேரம் (since 2023).'
              : '',
          category: MistakeCategory.prepositions,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('in') && lower.contains('on') && lower.contains('at')) {
      return KavyaLocalResponse(
        replyText:
            'Easy trick! Use "in" for big periods like months or years, "on" for days and dates like "on Monday", and "at" for exact times like "at 9 AM".',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'The meeting is in January, on Monday, at 10 AM.',
          tip: 'IN (months/years) → ON (days/dates) → AT (clock time).',
          tamilTip: tamilModeEnabled
              ? 'IN = மாதம்/வருடம், ON = கிழமை/தேதி, AT = துல்லியமான நேரம்.'
              : '',
          category: MistakeCategory.prepositions,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('say') && lower.contains('tell')) {
      return KavyaLocalResponse(
        replyText:
            'We "tell someone" something, and we "say" something directly. For example: "She told me the news" versus "She said hello".',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'He told me the truth. / He said it was true.',
          tip: 'Use "tell" followed by a person (me/him/us); use "say" without one.',
          tamilTip: tamilModeEnabled
              ? '"tell" பிறகு ஒரு நபர் வருவார் (tell me). "say" நேரடியாகச் சொல்லும்போது வரும்.'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('make') && lower.contains('do')) {
      return KavyaLocalResponse(
        replyText:
            'Use "make" when you create or produce something, like "make coffee" or "make a decision". Use "do" for tasks and actions, like "do homework" or "do a great job".',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'I made breakfast and did my morning workout.',
          tip: 'Make = create/build. Do = task/action.',
          tamilTip: tamilModeEnabled
              ? '"make" = உருவாக்குதல் (make coffee). "do" = வேலை/செயல் செய்தல் (do work).'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('much') && lower.contains('many')) {
      return KavyaLocalResponse(
        replyText:
            'Use "many" for countable things like "many books" or "many friends". Use "much" for uncountable things like "much water" or "much time".',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'How many emails do you have? / How much time is left?',
          tip: 'Many = countable nouns. Much = uncountable nouns.',
          tamilTip: tamilModeEnabled
              ? 'எண்ணக்கூடியவை = "many" (many books). எண்ண முடியாதவை = "much" (much time).'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('borrow') && lower.contains('lend')) {
      return KavyaLocalResponse(
        replyText:
            '"Borrow" means to take something temporarily, and "lend" means to give it temporarily. For example: "Can I borrow your pen?" and "Could you lend me your pen?"',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'Can I borrow your charger? / I can lend you mine.',
          tip: 'Borrow = receive. Lend = give.',
          tamilTip: tamilModeEnabled
              ? '"borrow" = கடன் வாங்குதல். "lend" = கடன் கொடுத்தல்.'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (lower.contains('affect') && lower.contains('effect')) {
      return KavyaLocalResponse(
        replyText:
            '"Affect" is usually a verb meaning to influence, like "Rain affected traffic." "Effect" is usually a noun meaning the result, like "The rain had a big effect."',
      );
    }

    if (lower.contains('will') && lower.contains('going to')) {
      return KavyaLocalResponse(
        replyText:
            'Use "will" for quick decisions made right now, like "I\'ll answer the call." Use "going to" for plans you already decided, like "I\'m going to visit Chennai next week."',
      );
    }

    if (lower.contains('can') && lower.contains('could')) {
      return KavyaLocalResponse(
        replyText:
            '"Can" is friendly and direct, while "could" sounds softer and more polite — especially at work! Try "Could you please share the file?" instead of "Can you share it?"',
      );
    }

    if (lower.contains('present perfect') || lower.contains('past tense')) {
      return KavyaLocalResponse(
        replyText:
            'Use Simple Past for finished times like "I visited Madurai yesterday." Use Present Perfect when the exact time isn\'t mentioned or connects to now, like "I have visited Madurai twice."',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'I sent the email yesterday. / I have already sent the email.',
          tip: 'Specific past time ("yesterday") → Simple Past.',
          tamilTip: tamilModeEnabled
              ? 'குறிப்பிட்ட கடந்த காலம் ("yesterday") = Simple Past. தற்போதைய தொடர்பு = Present Perfect.'
              : '',
          category: MistakeCategory.tenses,
          isMistake: false,
        ),
      );
    }

    if (_matchesAny(lower, const <String>['was my sentence correct', 'is my english good', 'is that correct', 'did i make a mistake', 'any mistake'])) {
      return const KavyaLocalResponse(
        replyText:
            'You are communicating really clearly! Whenever I spot a tense, preposition, or phrasing upgrade, I will drop a green Better Way card right below your line so you can see it instantly.',
      );
    }

    // --- HR Interview Q&A ---
    if (_matchesAny(lower, const <String>[
      'introduce myself',
      'tell me about yourself answer',
      'self introduction',
      'how to start interview',
    ])) {
      return KavyaLocalResponse(
        replyText:
            'Use the 3-step Present-Past-Future formula! Say your current role, one key achievement from your past work, and why you are excited about this new role.',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay:
              "I'm a software developer with 3 years of experience building mobile apps, and I'm excited to bring my skills to a larger product team.",
          tip: 'Keep self-introductions crisp — around 30 to 45 seconds.',
          tamilTip: tamilModeEnabled
              ? 'தற்போதைய பணி → கடந்த சாதனை → இந்த வேலைக்கான ஆர்வம் என 3 வரியில் சுருக்கமாகக் கூறுங்கள்.'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (_matchesAny(lower, const <String>['weakness', 'biggest weakness'])) {
      return KavyaLocalResponse(
        replyText:
            'Pick a real but harmless skill you are actively improving! For example: "Sometimes I take on too many tasks myself, so now I prioritize daily and delegate earlier."',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay:
              'I used to spend too long perfecting details, so now I set clear time boxes to deliver on schedule.',
          tip: 'Always pair a weakness with the step you are taking to fix it.',
          tamilTip: tamilModeEnabled
              ? 'குறையைச் சொல்லிவிட்டு, அதைத் திருத்த நீங்கள் எடுக்கும் நடவடிக்கையையும் சேர்த்துச் சொல்லுங்கள்.'
              : '',
          category: MistakeCategory.vocabulary,
          isMistake: false,
        ),
      );
    }

    if (_matchesAny(lower, const <String>['strength', 'why should we hire'])) {
      return const KavyaLocalResponse(
        replyText:
            'Tie one strength directly to a result! For example: "My biggest strength is staying calm under tight deadlines — last quarter I helped deliver a release two days early."',
      );
    }

    if (_matchesAny(lower, const <String>['salary expectation', 'expected salary', 'ctc'])) {
      return const KavyaLocalResponse(
        replyText:
            'Keep it flexible and professional! Say: "I\'m looking for a fair package aligned with market standards and the responsibilities of this role — I\'m happy to discuss once we align on the scope."',
      );
    }

    // --- Workplace / Polite English Q&A ---
    if (_matchesAny(lower, const <String>['ask for leave', 'leave politely', 'apply leave', 'take a day off'])) {
      return KavyaLocalResponse(
        replyText:
            'Keep it short and responsible! Try: "Hi, I need to take leave on Friday for a personal commitment. I\'ll finish my pending tasks beforehand and stay reachable for anything urgent."',
        feedback: BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: 'Could I please take leave on Friday? I will wrap up my tasks early.',
          tip: 'Mentioning task handover makes leave requests sound professional.',
          tamilTip: tamilModeEnabled
              ? 'விடுப்பு கேட்கும்போது "on Friday" என்றும், பணியை முடித்துத் தருவதையும் சேர்த்துக் கூறுங்கள்.'
              : '',
          category: MistakeCategory.prepositions,
          isMistake: false,
        ),
      );
    }

    if (_matchesAny(lower, const <String>['follow up', 'polite email', 'reminder email', 'ask for update'])) {
      return const KavyaLocalResponse(
        replyText:
            'Instead of "any update?", try saying: "Hi, just following up on the proposal shared on Monday — please let me know if you need any extra details."',
      );
    }

    if (_matchesAny(lower, const <String>['delay', 'miss deadline', 'late submission', 'extend deadline'])) {
      return const KavyaLocalResponse(
        replyText:
            'Be proactive and give a new time! Say: "I need a few extra hours to ensure quality — I\'ll share the updated build by 5 PM today."',
      );
    }

    if (_matchesAny(lower, const <String>['how to disagree', 'politely disagree'])) {
      return const KavyaLocalResponse(
        replyText:
            'Start by valuing their view, then share yours: "I see your point, and another angle we could consider is..." — that sounds calm and collaborative.',
      );
    }

    // --- Fluency, confidence, vocabulary & tips ---
    if (_matchesAny(lower, const <String>[
      'improve my english',
      'improve english',
      'speak fluently',
      'more fluent',
      'build confidence',
      'speak confidently',
      'english tips',
      'how to learn english',
      'give me a tip',
    ])) {
      const tips = <String>[
        'Speak in short, clear sentences for 10 minutes every day without pausing to translate word-for-word from Tamil.',
        'Record yourself answering one question a day, listen back, and notice one word or tense you can make smoother.',
        'Shadowing works wonders! Listen to one English sentence from a podcast or movie and repeat it aloud matching the rhythm.',
        'Replace basic words gradually — like saying "exhausted" instead of "very tired", or "excellent" instead of "very good".',
      ];
      final tip = tips[_generalTipCursor++ % tips.length];
      return KavyaLocalResponse(
        replyText: "Here's a powerful tip: $tip Would you like to try one sentence right now?",
      );
    }

    if (_matchesAny(lower, const <String>['another example', 'give me an example', 'example please'])) {
      return KavyaLocalResponse(
        replyText:
            'Sure! Here is a natural sentence for ${scenario.title}: ${scenario.sampleHint.replaceFirst('Try: ', '')} Now try making one version about your own day!',
      );
    }

    if (_matchesAny(lower, const <String>['meaning of procrastinate', 'what is procrastinate'])) {
      return const KavyaLocalResponse(
        replyText:
            '"Procrastinate" means delaying an important task even when you know you should do it now. Example: "I stopped procrastinating and finished my presentation early."',
      );
    }

    // --- Fun extras: joke, fact, tongue twister, motivation ---
    if (_matchesAny(lower, const <String>['tell me a joke', 'make me laugh', 'say a joke', 'joke'])) {
      const jokes = <String>[
        "Why did the English teacher bring a ladder to class? Because they wanted to go to a higher level!",
        'Why do programmers prefer dark mode? Because light attracts bugs!',
        'What do you call a fake noodle? An impasta! Good way to remember the word "imposter" too.',
      ];
      return KavyaLocalResponse(
        replyText: '${jokes[_jokeCursor++ % jokes.length]} Your turn — tell me something fun from your week!',
      );
    }

    if (_matchesAny(lower, const <String>['tongue twister', 'pronunciation practice'])) {
      return const KavyaLocalResponse(
        replyText:
            'Try this fun tongue twister slowly: "Red lorry, yellow lorry, red lorry, yellow lorry." Go ahead — give it a try!',
      );
    }

    if (_matchesAny(lower, const <String>['fun fact', 'interesting fact', 'tell me a fact'])) {
      const facts = <String>[
        'Fun fact! The word "alphabet" comes from the first two Greek letters, alpha and beta.',
        'Did you know? The shortest complete sentence in English is "Go!" — it has an implied subject "you".',
        'Cool English fact: "Queue" is pronounced the exact same way even if you remove the last four letters!',
      ];
      return KavyaLocalResponse(
        replyText: '${facts[_factCursor++ % facts.length]} Pretty cool, right?',
      );
    }

    if (_matchesAny(lower, const <String>['motivate me', 'motivational quote', 'quote'])) {
      return const KavyaLocalResponse(
        replyText:
            'Here is a quote I love: "Fluency isn\'t about speaking without mistakes — it\'s about speaking with confidence anyway." You\'re doing great!',
      );
    }

    return null;
  }

  String? _topicAwareReply({
    required String lower,
    required PracticeScenario scenario,
    required String userName,
  }) {
    if (_matchesAny(lower, const <String>['coffee', 'tea', 'chai', 'breakfast', 'biryani', 'dosa', 'food', 'lunch', 'dinner', 'cook'])) {
      return "Mmm, that sounds delicious, $userName! Do you usually enjoy eating out with friends or homemade food more?";
    }
    if (_matchesAny(lower, const <String>['movie', 'film', 'netflix', 'series', 'song', 'music', 'podcast'])) {
      return 'Oh nice! I love talking about entertainment. What was the best movie or show you watched recently, and why did you like it?';
    }
    if (_matchesAny(lower, const <String>['flutter', 'coding', 'developer', 'software', 'app', 'programming', 'engineer', 'tech', 'python', 'java'])) {
      return 'That sounds awesome! What is the trickiest feature or bug you solved recently? Try explaining it in two simple English sentences.';
    }
    if (_matchesAny(lower, const <String>['gym', 'walk', 'run', 'workout', 'exercise', 'cricket', 'badminton', 'yoga'])) {
      return 'Love that healthy habit! How many days a week do you usually stay active, and do you prefer mornings or evenings?';
    }
    if (_matchesAny(lower, const <String>['ooty', 'chennai', 'bangalore', 'bengaluru', 'trip', 'travel', 'vacation', 'beach', 'mountain', 'flight'])) {
      return 'Oh nice, traveling always makes great stories! What is your dream destination to visit next, and who would you go with?';
    }
    if (_matchesAny(lower, const <String>['family', 'parents', 'friend', 'college', 'weekend'])) {
      return 'Spending time with people we care about is the best! What is your favorite thing to do together on a relaxed weekend?';
    }
    if (_matchesAny(lower, const <String>['boss', 'manager', 'client', 'deadline', 'meeting', 'sprint', 'qa', 'project', 'team'])) {
      return 'Sounds like a busy work schedule! How do you usually communicate updates when a deadline gets tight?';
    }
    if (_matchesAny(lower, const <String>['nervous', 'afraid', 'shy', 'hesitate', 'stuck', 'hard'])) {
      return "Totally understandable, $userName — almost everyone feels that way at first! Take a breath and start with one short sentence. I'm right here listening.";
    }
    return null;
  }

  String _smartOpenQuestionReply({
    required String trimmed,
    required String lower,
    required PracticeScenario scenario,
  }) {
    final topic = trimmed.replaceAll('?', '').trim();
    if (lower.startsWith('how do i') || lower.startsWith('how to')) {
      return 'That is a really smart question about "$topic". Start with one simple, clear English sentence, use polite words like "could" or "please", and build up step by step. Want to practice saying it once aloud?';
    }
    if (lower.startsWith('what is') || lower.startsWith('what does')) {
      return 'Great curiosity! When explaining "$topic" in English, aim for one plain definition followed by one everyday example. How would you explain it in your own words?';
    }
    if (lower.startsWith('why')) {
      return 'Thoughtful question! In conversations, answering "why" smoothly with "Because..." or "The main reason is..." makes your English sound natural and structured. What is your view on it?';
    }
    if (lower.startsWith('should i') || lower.startsWith('can i') || lower.startsWith('is it')) {
      return 'Yes, go for what feels natural and clear! In polite English, starting with "I think it helps to..." or "In my opinion..." sounds super confident. Try sharing your own thoughts!';
    }
    return "Good question! I love that you're asking too. In my on-device mode I can answer grammar, interview, office English, and daily chat questions directly — and if you connect a Gemini Live key, I can dive even deeper on any topic!";
  }

  String _nextScenarioFollowUp(PracticeScenario scenario) {
    final pool = switch (scenario.id) {
      'hr_interview' => const <String>[
        "That's a strong start! Could you tell me about a challenging project you handled recently?",
        'Nice answer! What motivates you most when working with a cross-functional team?',
        'Got it! How do you handle tight deadlines without hurting quality?',
        'Interesting! Where do you see your career growing in the next two to three years?',
        'Oh nice! What do you think makes you a great fit for this role?',
        'Good point! Tell me about a time you learned a new skill quickly.',
        'Well said! Do you have any questions you would like to ask me about the team?',
        'Great clarity! How do you usually respond to constructive feedback?',
      ],
      'daily_routine' => const <String>[
        'Got it, sounds like a nice rhythm! What part of your evening helps you unwind after work?',
        'Oh nice! Do you usually start your morning calmly or in a rush?',
        'That sounds super organized! What hobby would you love to spend more time on?',
        'Fun! What is one small habit you want to build this month?',
        'Nice! How does your Sunday routine look different from weekdays?',
        'Makes sense! Do you prefer waking up early or staying up late?',
        'Cool! Tell me about the best moment of your day so far.',
        'Sounds refreshing! What music or podcast do you enjoy while commuting?',
      ],
      'office_calls' => const <String>[
        'Sounds clear and well organized! Are there any blockers you need help with before Monday?',
        'Got it, thanks for the update. Should we schedule a quick review call tomorrow afternoon?',
        'Makes total sense! Could you share the ETA with the QA team by evening?',
        'Great progress! Is the client aligned with the updated delivery timeline?',
        'Good callout! Who is handling the documentation update for this sprint?',
        'Appreciated! Let me know if we should escalate that dependency early.',
        'Understood! How can we reduce review turnaround time next week?',
        'Nice clarity! Could you send a quick two-line summary after this call?',
      ],
      'travel_airport' => const <String>[
        "Of course, I've saved a window seat for you. How many bags are you checking in today?",
        'Great! Your boarding gate is B12. Would you like directions to the coffee lounge?',
        'All set! Is this your first time visiting that city, or have you been before?',
        'Lovely! Are you traveling for business or a relaxing holiday?',
        'Safe travels! Do you prefer planning every detail or exploring spontaneously?',
        'Nice! Would you like any recommendations for local food or places to see?',
        'No problem! Remember to keep your boarding pass handy near security.',
        'Wonderful! What is the most memorable trip you have ever taken?',
      ],
      'public_speaking' => const <String>[
        'Nice crisp opening! What key takeaway do you want the audience to remember most?',
        'Good energy! How would you handle a tough question from a stakeholder during Q&A?',
        'Strong point! Try summarizing that idea in one short punchy sentence.',
        'Well structured! What real example could make that slide even more convincing?',
        'Clear voice! How would you smoothly transition into your next topic?',
        'Love the clarity! Try pausing for one second before your biggest metric.',
        'Compelling! Who is the main audience for this presentation?',
        'Solid finish! How would you invite questions warmly at the end?',
      ],
      _ => const <String>[
        "Oh nice! I'd love to hear more about that — what made it special for you?",
        'That sounds fun! What is something small that made you smile today?',
        'Got it! What are you most looking forward to this week?',
        'Cool story! Have you learned anything interesting lately?',
        'Nice! If you had a free afternoon tomorrow, how would you spend it?',
        'Interesting! Do you enjoy trying new places or sticking to your favorites?',
        'Haha, love that! Ask me a question too if you are curious about anything.',
        'Makes total sense! How do you usually recharge after a busy week?',
      ],
    };

    return pool[_scenarioTurnCursor++ % pool.length];
  }

  BetterWayFeedback? _detectMistake({
    required String trimmed,
    required String lower,
    required bool tamilModeEnabled,
  }) {
    String t(String tamil) => tamilModeEnabled ? tamil : '';

    // Pattern list of 18+ common spoken / Tamil-to-English upgrades.
    if (lower.contains('am having') &&
        (lower.contains('experience') ||
            lower.contains('brother') ||
            lower.contains('sister') ||
            lower.contains('doubt') ||
            lower.contains('car') ||
            lower.contains('idea'))) {
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceAll(
          RegExp(r'\bam having\b', caseSensitive: false),
          'have',
        ),
        tip: 'Use "I have" instead of "I am having" for experience, family, or possessions.',
        tamilTip: t(
          'அனுபவம், உடைமை அல்லது சந்தேகத்தைக் கூற "I have" பயன்படுத்த வேண்டும், "I am having" அல்ல.',
        ),
        category: MistakeCategory.tenses,
      );
    }

    final inDayMatch = RegExp(
      r'\bin\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (inDayMatch != null) {
      final day = inDayMatch.group(1)!;
      final cap = '${day[0].toUpperCase()}${day.substring(1).toLowerCase()}';
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: trimmed.replaceRange(inDayMatch.start, inDayMatch.end, 'on $cap'),
        tip: 'Use "on" before days of the week (e.g. on $cap).',
        tamilTip: t('கிழமைகளுக்கு முன் எப்போதும் "on" பயன்படுத்த வேண்டும் ("on $cap").'),
        category: MistakeCategory.prepositions,
      );
    }

    if (lower.contains('yesterday') &&
        (lower.contains('am going') ||
            lower.contains('i go ') ||
            lower.contains('am waking') ||
            lower.contains('i wake ') ||
            lower.contains('i eat ') ||
            lower.contains('i see '))) {
      final corrected = trimmed
          .replaceAll(RegExp(r'\bam going\b', caseSensitive: false), 'went')
          .replaceAll(RegExp(r'\bi go\b', caseSensitive: false), 'I went')
          .replaceAll(RegExp(r'\bam waking\b', caseSensitive: false), 'woke')
          .replaceAll(RegExp(r'\bi wake\b', caseSensitive: false), 'I woke')
          .replaceAll(RegExp(r'\bi eat\b', caseSensitive: false), 'I ate')
          .replaceAll(RegExp(r'\bi see\b', caseSensitive: false), 'I saw');
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: corrected,
        tip: 'Use past tense with past markers like "yesterday".',
        tamilTip: t('"yesterday" போன்ற கடந்த கால சொற்களுக்கு Past Tense பயன்படுத்த வேண்டும்.'),
        category: MistakeCategory.tenses,
      );
    }

    if (RegExp(r'\bdidn.?t\s+(went|came|ate|saw|took|gave|spoke|made|did)\b', caseSensitive: false).hasMatch(trimmed)) {
      final corrected = trimmed
          .replaceAll(RegExp(r'\bdidn.?t went\b', caseSensitive: false), "didn't go")
          .replaceAll(RegExp(r'\bdidn.?t came\b', caseSensitive: false), "didn't come")
          .replaceAll(RegExp(r'\bdidn.?t ate\b', caseSensitive: false), "didn't eat")
          .replaceAll(RegExp(r'\bdidn.?t saw\b', caseSensitive: false), "didn't see")
          .replaceAll(RegExp(r'\bdidn.?t took\b', caseSensitive: false), "didn't take")
          .replaceAll(RegExp(r'\bdidn.?t gave\b', caseSensitive: false), "didn't give")
          .replaceAll(RegExp(r'\bdidn.?t spoke\b', caseSensitive: false), "didn't speak")
          .replaceAll(RegExp(r'\bdidn.?t made\b', caseSensitive: false), "didn't make")
          .replaceAll(RegExp(r'\bdidn.?t did\b', caseSensitive: false), "didn't do");
      return BetterWayFeedback(
        originalPhrase: trimmed,
        betterWay: corrected,
        tip: 'After "didn\'t", always use the base verb (e.g. "didn\'t go", not "didn\'t went").',
        tamilTip: t('"didn\'t" பிறகு எப்போதும் அடிப்படை வினைச்சொல் (go, come, eat) வர வேண்டும்.'),
        category: MistakeCategory.tenses,
      );
    }

    final rules = <(RegExp, String, String, String, MistakeCategory)>[
      (
        RegExp(r'\bdiscuss about\b', caseSensitive: false),
        'discuss',
        'Skip "about" after the verb "discuss".',
        '"discuss" என்ற சொல்லுக்கு பிறகு "about" தேவையில்லை.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\brevert back\b', caseSensitive: false),
        'reply',
        'Use "reply" or "get back to me" instead of "revert back".',
        '"revert back" என்பதற்கு பதிலாக எளிமையாக "reply" என்று சொல்லலாம்.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\brepeat back\b', caseSensitive: false),
        'repeat',
        'Drop "back" after "repeat".',
        '"repeat back" என்பதற்கு பதிலாக "repeat" மட்டும் சொன்னால் போதும்.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\breturn back\b', caseSensitive: false),
        'return',
        'Drop "back" after "return" — it already means going back.',
        '"return" என்ற சொல்லிலேயே "திரும்ப" என்ற அர்த்தம் உள்ளது; "back" தேவையில்லை.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bgo for walking\b', caseSensitive: false),
        'go for a walk',
        'Say "go for a walk" instead of "go for walking".',
        'நடைபயிற்சி செல்ல "go for a walk" என்று சொல்வது இயல்பானது.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bsuggest me\b', caseSensitive: false),
        'suggest',
        'Use "suggest something to me" or simply "suggest".',
        '"suggest me" என்பதற்கு பதிலாக "suggest" அல்லது "suggest to me" பயன்படுத்துங்கள்.',
        MistakeCategory.prepositions,
      ),
      (
        RegExp(r'\bgood in\b', caseSensitive: false),
        'good at',
        'Use "good at" for skills and subjects (e.g. "good at coding").',
        'திறமையைக் கூற "good at" பயன்படுத்த வேண்டும் ("good in" அல்ல).',
        MistakeCategory.prepositions,
      ),
      (
        RegExp(r'\bmarried with\b', caseSensitive: false),
        'married to',
        'Use "married to", not "married with".',
        '"married to" என்பதே சரியான பயன்பாடு ("married with" அல்ல).',
        MistakeCategory.prepositions,
      ),
      (
        RegExp(r'\bcousin brother\b|\bcousin sister\b', caseSensitive: false),
        'cousin',
        'Simply say "cousin" (without "brother" or "sister").',
        '"cousin" என்று மட்டும் சொன்னால் போதும்; brother/sister தேவையில்லை.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bdo the needful\b', caseSensitive: false),
        'take care of this',
        'Modern natural English prefers "please take care of this" or "please handle this".',
        '"do the needful" என்பதற்கு பதிலாக "please take care of this" இயல்பானது.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bprepone\b', caseSensitive: false),
        'move earlier',
        'In global English, say "move the meeting earlier" or "bring it forward".',
        '"prepone" என்பதற்கு பதிலாக "move earlier" என்று சொல்வது உலகளவில் இயல்பானது.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bvery much passionate\b', caseSensitive: false),
        'really passionate',
        'Say "really passionate" instead of "very much passionate".',
        '"really passionate" என்று சொல்வது இயல்பான ஆங்கிலம்.',
        MistakeCategory.vocabulary,
      ),
      (
        RegExp(r'\bcope up with\b', caseSensitive: false),
        'cope with',
        'Drop "up" — say "cope with" instead of "cope up with".',
        '"cope up with" அல்ல, "cope with" என்பதே சரி.',
        MistakeCategory.prepositions,
      ),
    ];

    for (final (pattern, replacement, tip, tamilTip, category) in rules) {
      if (pattern.hasMatch(trimmed)) {
        return BetterWayFeedback(
          originalPhrase: trimmed,
          betterWay: trimmed.replaceAll(pattern, replacement),
          tip: tip,
          tamilTip: t(tamilTip),
          category: category,
        );
      }
    }

    return null;
  }

  BetterWayFeedback? _positiveFeedbackIfLongEnough(
    String trimmed,
    bool tamilModeEnabled,
  ) {
    if (trimmed.split(RegExp(r'\s+')).length < 4) {
      return null;
    }
    return BetterWayFeedback(
      originalPhrase: trimmed,
      betterWay: trimmed,
      tip: 'Nice natural phrasing! Keep speaking with steady pauses.',
      tamilTip: tamilModeEnabled
          ? 'அருமை! உங்கள் வாக்கியம் தெளிவாக உள்ளது. இதே வேகத்தில் தொடருங்கள்.'
          : '',
      category: MistakeCategory.vocabulary,
      isMistake: false,
    );
  }

  bool _looksLikeQuestion(String trimmed, String lower) {
    if (trimmed.endsWith('?')) {
      return true;
    }
    const prefixes = <String>[
      'what ',
      'why ',
      'how ',
      'when ',
      'where ',
      'who ',
      'which ',
      'can you',
      'could you',
      'would you',
      'will you',
      'should i',
      'can i',
      'could i',
      'is it',
      'are you',
      'do you',
      'does ',
      'did you',
      'tell me',
      'explain ',
    ];
    return prefixes.any(lower.startsWith);
  }

  bool _matchesAny(String lower, List<String> phrases) {
    for (final phrase in phrases) {
      if (lower.contains(phrase)) {
        return true;
      }
    }
    return false;
  }
}
