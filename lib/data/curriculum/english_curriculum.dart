import '../models/lesson_topic.dart';
import 'tenses_mastery_data.dart';

/// Complete Basic → Advanced English curriculum including all 12 Tenses,
/// grammar foundations, intermediate structures, and advanced communication.
class EnglishCurriculum {
  const EnglishCurriculum._();

  static List<LessonTopic> get allTopics => _rawTopics
      .map(
        (topic) => topic.isTense
            ? LessonTopic(
                id: topic.id,
                title: topic.title,
                category: topic.category,
                level: topic.level,
                formula: topic.formula,
                summary: topic.summary,
                tamilExplanation: topic.tamilExplanation,
                signalWords: topic.signalWords,
                commonMistake: topic.commonMistake,
                correctVersion: topic.correctVersion,
                examples: topic.examples,
                practicePrompt: topic.practicePrompt,
                isTense: true,
                tenseDetails: TensesMasteryData.forTenseId(topic.id),
              )
            : topic,
      )
      .toList(growable: false);

  static const List<LessonTopic> _rawTopics = <LessonTopic>[
    // ===================== ALL 12 TENSES =====================
    LessonTopic(
      id: 'tense_simple_present',
      title: '1. Simple Present Tense',
      category: 'Present Tenses',
      level: LessonLevel.basic,
      isTense: true,
      formula: 'Subject + V1 (add -s/-es for he/she/it)',
      summary: 'Used for daily habits, routines, general facts, and schedules.',
      tamilExplanation:
          'தினசரி பழக்கவழக்கங்கள், உண்மைகள் மற்றும் வழக்கமான செயல்களைக் கூற Simple Present பயன்படுகிறது.',
      signalWords: <String>['always', 'usually', 'every day', 'often', 'sometimes'],
      commonMistake: 'He go to office every day.',
      correctVersion: 'He goes to the office every day.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I wake up at 6:30 every morning.',
          tamilMeaning: 'நான் தினமும் காலை 6:30 மணிக்கு எழுந்திருக்கிறேன்.',
        ),
        LessonExample(
          sentence: 'She writes clean Flutter code.',
          tamilMeaning: 'அவள் தெளிவான Flutter குறியீட்டை எழுதுகிறாள்.',
        ),
        LessonExample(
          sentence: 'Do you drink coffee after lunch?',
          tamilMeaning: 'மதிய உணவுக்குப் பிறகு நீங்கள் காபி குடிப்பீர்களா?',
        ),
      ],
      practicePrompt: 'Tell Kavya three things you usually do every morning.',
    ),
    LessonTopic(
      id: 'tense_present_continuous',
      title: '2. Present Continuous Tense',
      category: 'Present Tenses',
      level: LessonLevel.basic,
      isTense: true,
      formula: 'Subject + am / is / are + V-ing',
      summary: 'Actions happening right now or temporary projects around today.',
      tamilExplanation:
          'தற்போது நடந்துகொண்டிருக்கும் செயல்கள் அல்லது தற்காலிகப் பணிகளைக் கூற பயன்படுகிறது. (அனுபவத்திற்கு "I am having" அல்ல, "I have" பயன்படுத்தவும்.)',
      signalWords: <String>['now', 'right now', 'at the moment', 'currently', 'today'],
      commonMistake: 'I am having three years experience.',
      correctVersion: 'I have three years of experience.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I am practicing my English right now.',
          tamilMeaning: 'நான் இப்போது என் ஆங்கிலத்தைப் பயிற்சி செய்து கொண்டிருக்கிறேன்.',
        ),
        LessonExample(
          sentence: 'Our team is preparing for Friday\'s release.',
          tamilMeaning: 'எங்கள் குழு வெள்ளிக்கிழமை வெளியீட்டிற்காகத் தயாராகி வருகிறது.',
        ),
        LessonExample(
          sentence: 'Are you working on the new API today?',
          tamilMeaning: 'இன்று நீங்கள் புதிய API-இல் வேலை செய்கிறீர்களா?',
        ),
      ],
      practicePrompt: 'Describe what you and your team are working on this week.',
    ),
    LessonTopic(
      id: 'tense_present_perfect',
      title: '3. Present Perfect Tense',
      category: 'Present Tenses',
      level: LessonLevel.intermediate,
      isTense: true,
      formula: 'Subject + have / has + V3 (past participle)',
      summary: 'Past actions with a result now, life experiences, or unfinished time.',
      tamilExplanation:
          'கடந்த காலத்தில் நடந்து, அதன் தாக்கம் இப்போதும் உள்ள செயல்கள் அல்லது வாழ்க்கை அனுபவங்களைக் கூற பயன்படுகிறது.',
      signalWords: <String>['already', 'just', 'yet', 'ever', 'never', 'since', 'for'],
      commonMistake: 'I have sent the email yesterday.',
      correctVersion: 'I sent the email yesterday. / I have already sent the email.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I have already completed the login module.',
          tamilMeaning: 'நான் ஏற்கனவே லாகின் பகுதியை முடித்துவிட்டேன்.',
        ),
        LessonExample(
          sentence: 'Have you ever attended a client presentation?',
          tamilMeaning: 'நீங்கள் எப்போதாவது கிளையன்ட் விளக்கக்காட்சியில் கலந்துகொண்டிருக்கிறீர்களா?',
        ),
        LessonExample(
          sentence: 'She has worked here for three years.',
          tamilMeaning: 'அவள் இங்கே மூன்று ஆண்டுகளாக வேலை செய்து வருகிறாள்.',
        ),
      ],
      practicePrompt: 'Share two achievements you have completed recently.',
    ),
    LessonTopic(
      id: 'tense_present_perfect_continuous',
      title: '4. Present Perfect Continuous Tense',
      category: 'Present Tenses',
      level: LessonLevel.advanced,
      isTense: true,
      formula: 'Subject + have / has + been + V-ing',
      summary: 'Emphasizes duration of an action that started in the past and continues now.',
      tamilExplanation:
          'கடந்த காலத்தில் தொடங்கி இன்னும் தொடர்ந்து நடந்துகொண்டிருக்கும் செயலின் கால அளவைக் கூற பயன்படுகிறது.',
      signalWords: <String>['for two hours', 'since morning', 'all day', 'lately'],
      commonMistake: 'I am working here since 2022.',
      correctVersion: 'I have been working here since 2022.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I have been learning English for six months.',
          tamilMeaning: 'நான் ஆறு மாதங்களாக ஆங்கிலம் கற்று வருகிறேன்.',
        ),
        LessonExample(
          sentence: 'It has been raining since morning.',
          tamilMeaning: 'காலை முதல் மழை பெய்து கொண்டே இருக்கிறது.',
        ),
        LessonExample(
          sentence: 'We have been testing this feature all afternoon.',
          tamilMeaning: 'மதியம் முழுவதும் இந்த வசதியைச் சோதித்து வருகிறோம்.',
        ),
      ],
      practicePrompt: 'Tell Kavya how long you have been practicing your career skill.',
    ),
    LessonTopic(
      id: 'tense_simple_past',
      title: '5. Simple Past Tense',
      category: 'Past Tenses',
      level: LessonLevel.basic,
      isTense: true,
      formula: 'Subject + V2 (negative/question: did + V1)',
      summary: 'Completed actions at a definite time in the past.',
      tamilExplanation:
          'கடந்த காலத்தில் குறிப்பிட்ட நேரத்தில் முடிந்த செயல்களைக் கூற Simple Past பயன்படுகிறது. ("didn\'t" பிறகு V1 மட்டுமே வர வேண்டும்.)',
      signalWords: <String>['yesterday', 'last week', 'ago', 'in 2023', 'this morning'],
      commonMistake: 'I didn\'t went to office yesterday.',
      correctVersion: 'I didn\'t go to the office yesterday.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I went to the office yesterday.',
          tamilMeaning: 'நான் நேற்று அலுவலகத்திற்குச் சென்றேன்.',
        ),
        LessonExample(
          sentence: 'We finished the demo on time.',
          tamilMeaning: 'நாங்கள் சரியான நேரத்தில் டெமோவை முடித்தோம்.',
        ),
        LessonExample(
          sentence: 'Did you enjoy the movie last night?',
          tamilMeaning: 'நேற்று இரவு படம் பிடித்திருந்ததா?',
        ),
      ],
      practicePrompt: 'Talk about what you did yesterday evening.',
    ),
    LessonTopic(
      id: 'tense_past_continuous',
      title: '6. Past Continuous Tense',
      category: 'Past Tenses',
      level: LessonLevel.intermediate,
      isTense: true,
      formula: 'Subject + was / were + V-ing',
      summary: 'Ongoing action at a specific past moment or interrupted by another event.',
      tamilExplanation:
          'கடந்த காலத்தில் ஒரு குறிப்பிட்ட நேரத்தில் தொடர்ந்து நடந்துகொண்டிருந்த செயலைக் கூற பயன்படுகிறது.',
      signalWords: <String>['while', 'when', 'at 8 PM yesterday', 'all evening'],
      commonMistake: 'When I called, he slept.',
      correctVersion: 'When I called, he was sleeping.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I was driving home when you called.',
          tamilMeaning: 'நீங்கள் அழைத்தபோது நான் வீட்டிற்குக் கார் ஓட்டிக்கொண்டிருந்தேன்.',
        ),
        LessonExample(
          sentence: 'They were discussing the roadmap at 4 PM.',
          tamilMeaning: 'மாலை 4 மணிக்கு அவர்கள் திட்டத்தைப் பற்றிப் பேசிக்கொண்டிருந்தார்கள்.',
        ),
        LessonExample(
          sentence: 'While I was reading, my phone rang.',
          tamilMeaning: 'நான் படித்துக்கொண்டிருந்தபோது என் போன் அடித்தது.',
        ),
      ],
      practicePrompt: 'Describe what you were doing yesterday at 7 PM.',
    ),
    LessonTopic(
      id: 'tense_past_perfect',
      title: '7. Past Perfect Tense',
      category: 'Past Tenses',
      level: LessonLevel.intermediate,
      isTense: true,
      formula: 'Subject + had + V3 (past participle)',
      summary: 'Shows which of two past actions happened first.',
      tamilExplanation:
          'கடந்த காலத்தில் நடந்த இரண்டு செயல்களில், முதலில் முடிந்த செயலைக் கூற "had + V3" பயன்படுகிறது.',
      signalWords: <String>['before', 'after', 'by the time', 'already'],
      commonMistake: 'When I reached the station, the train left.',
      correctVersion: 'When I reached the station, the train had already left.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'She had prepared her notes before the interview started.',
          tamilMeaning: 'நேர்காணல் தொடங்குவதற்கு முன்பே அவள் குறிப்புகளைத் தயாரித்திருந்தாள்.',
        ),
        LessonExample(
          sentence: 'By the time we joined, the meeting had begun.',
          tamilMeaning: 'நாங்கள் இணையும்போது கூட்டம் தொடங்கிவிட்டிருந்தது.',
        ),
        LessonExample(
          sentence: 'I had never used Docker before that project.',
          tamilMeaning: 'அந்தத் திட்டத்திற்கு முன் நான் Docker-ஐப் பயன்படுத்தியதில்லை.',
        ),
      ],
      practicePrompt: 'Tell a short story about what you had finished before a deadline.',
    ),
    LessonTopic(
      id: 'tense_past_perfect_continuous',
      title: '8. Past Perfect Continuous Tense',
      category: 'Past Tenses',
      level: LessonLevel.advanced,
      isTense: true,
      formula: 'Subject + had + been + V-ing',
      summary: 'How long an ongoing action had been happening before another past event.',
      tamilExplanation:
          'கடந்த காலத்தில் மற்றொரு செயல் நடப்பதற்கு முன்பு வரை எவ்வளவு நேரம் ஒரு செயல் தொடர்ந்து நடந்தது என்பதைக் காட்டுகிறது.',
      signalWords: <String>['for hours before', 'since morning when', 'until'],
      commonMistake: 'I was waiting for an hour when he arrived.',
      correctVersion: 'I had been waiting for an hour when he arrived.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I had been debugging that issue for three hours before I found it.',
          tamilMeaning: 'அதைக் கண்டுபிடிப்பதற்கு முன் மூன்று மணி நேரம் பிழைத்திருத்தம் செய்திருந்தேன்.',
        ),
        LessonExample(
          sentence: 'They had been traveling all night, so they looked tired.',
          tamilMeaning: 'இரவு முழுவதும் பயணம் செய்திருந்ததால் அவர்கள் சோர்வாகக் காணப்பட்டனர்.',
        ),
        LessonExample(
          sentence: 'He had been teaching for ten years before moving to London.',
          tamilMeaning: 'லண்டன் செல்வதற்கு முன்பு பத்து ஆண்டுகள் பாடம் நடத்திக்கொண்டிருந்தார்.',
        ),
      ],
      practicePrompt: 'Describe a tough problem you had been working on before solving it.',
    ),
    LessonTopic(
      id: 'tense_simple_future',
      title: '9. Simple Future Tense',
      category: 'Future Tenses',
      level: LessonLevel.basic,
      isTense: true,
      formula: 'Subject + will + V1 (or am/is/are + going to + V1)',
      summary: 'Decisions made now ("will"), predictions, promises, and future plans ("going to").',
      tamilExplanation:
          'எதிர்காலச் செயல்கள், வாக்குறுதிகள் மற்றும் திட்டங்களைக் கூற "will" அல்லது "going to" பயன்படுகிறது.',
      signalWords: <String>['tomorrow', 'next week', 'soon', 'tonight', 'later'],
      commonMistake: 'I will going to call you tomorrow.',
      correctVersion: 'I will call you tomorrow. / I am going to call you tomorrow.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I will share the final build by 5 PM today.',
          tamilMeaning: 'இன்று மாலை 5 மணிக்குள் இறுதி build-ஐப் பகிர்வேன்.',
        ),
        LessonExample(
          sentence: 'We are going to visit Ooty next month.',
          tamilMeaning: 'அடுத்த மாதம் நாங்கள் ஊட்டி செல்லப் போகிறோம்.',
        ),
        LessonExample(
          sentence: 'Will you join the stand-up call tomorrow?',
          tamilMeaning: 'நாளை stand-up அழைப்பில் நீங்கள் கலந்துகொள்வீர்களா?',
        ),
      ],
      practicePrompt: 'Share three plans you will complete this weekend.',
    ),
    LessonTopic(
      id: 'tense_future_continuous',
      title: '10. Future Continuous Tense',
      category: 'Future Tenses',
      level: LessonLevel.intermediate,
      isTense: true,
      formula: 'Subject + will + be + V-ing',
      summary: 'An action that will be in progress at a specific moment in the future.',
      tamilExplanation:
          'எதிர்காலத்தில் ஒரு குறிப்பிட்ட நேரத்தில் தொடர்ந்து நடந்துகொண்டிருக்கப்போகும் செயலைக் கூற பயன்படுகிறது.',
      signalWords: <String>['at this time tomorrow', 'tomorrow at 10 AM', 'next Monday morning'],
      commonMistake: 'At 10 AM tomorrow I will attending the meeting.',
      correctVersion: 'At 10 AM tomorrow I will be attending the meeting.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'This time next week, I will be flying to Bengaluru.',
          tamilMeaning: 'அடுத்த வாரம் இந்த நேரத்தில் நான் பெங்களூரு சென்றுகொண்டிருப்பேன்.',
        ),
        LessonExample(
          sentence: 'I will be working on client feedback all morning.',
          tamilMeaning: 'காலை முழுவதும் கிளையன்ட் கருத்துகளில் வேலை செய்துகொண்டிருப்பேன்.',
        ),
        LessonExample(
          sentence: 'Will you be joining us for dinner tonight?',
          tamilMeaning: 'இன்று இரவு உணவில் எங்களுடன் கலந்துகொள்வீர்களா?',
        ),
      ],
      practicePrompt: 'Tell Kavya what you will be doing tomorrow at 11 AM.',
    ),
    LessonTopic(
      id: 'tense_future_perfect',
      title: '11. Future Perfect Tense',
      category: 'Future Tenses',
      level: LessonLevel.advanced,
      isTense: true,
      formula: 'Subject + will + have + V3',
      summary: 'An action that will be finished before a certain deadline in the future.',
      tamilExplanation:
          'எதிர்காலத்தில் ஒரு குறிப்பிட்ட நேரத்திற்குள் முடிந்துவிடும் செயலைக் கூற பயன்படுகிறது.',
      signalWords: <String>['by tomorrow', 'by Friday', 'by the end of the year'],
      commonMistake: 'By Friday I will finish the report.',
      correctVersion: 'By Friday I will have finished the report.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'By next month, I will have completed my course.',
          tamilMeaning: 'அடுத்த மாதத்திற்குள் என் படிப்பை முடித்திருப்பேன்.',
        ),
        LessonExample(
          sentence: 'We will have deployed the update before noon.',
          tamilMeaning: 'மதியத்திற்கு முன்பே புதுப்பிப்பை வெளியிட்டிருப்போம்.',
        ),
        LessonExample(
          sentence: 'She will have learned 500 new words by December.',
          tamilMeaning: 'டிசம்பர் மாதத்திற்குள் அவள் 500 புதிய சொற்களைக் கற்றிருப்பாள்.',
        ),
      ],
      practicePrompt: 'Share one goal you will have achieved by next year.',
    ),
    LessonTopic(
      id: 'tense_future_perfect_continuous',
      title: '12. Future Perfect Continuous Tense',
      category: 'Future Tenses',
      level: LessonLevel.advanced,
      isTense: true,
      formula: 'Subject + will + have + been + V-ing',
      summary: 'Duration of an ongoing action measured up to a future point.',
      tamilExplanation:
          'எதிர்காலத்தில் ஒரு குறிப்பிட்ட தேதி வரும்போது ஒரு செயல் எவ்வளவு காலமாக நடந்துகொண்டிருக்கும் என்பதைக் காட்டுகிறது.',
      signalWords: <String>['by June, for 3 years', 'for two hours by then'],
      commonMistake: 'By July I will working here for two years.',
      correctVersion: 'By July I will have been working here for two years.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'By December, I will have been working here for four years.',
          tamilMeaning: 'டிசம்பரில் நான் இங்கே நான்கு ஆண்டுகளாக வேலை செய்துகொண்டிருப்பேன்.',
        ),
        LessonExample(
          sentence: 'By 5 PM, she will have been presenting for three hours.',
          tamilMeaning: 'மாலை 5 மணிக்கு அவள் மூன்று மணி நேரமாக விளக்கம் அளித்துக்கொண்டிருப்பாள்.',
        ),
        LessonExample(
          sentence: 'Next week, we will have been running this app for a full year.',
          tamilMeaning: 'அடுத்த வாரம் இந்த செயலியை ஒரு முழு ஆண்டாக இயக்கி வருவோம்.',
        ),
      ],
      practicePrompt: 'Say how long you will have been studying or working by next year.',
    ),

    // ===================== BASIC TOPICS =====================
    LessonTopic(
      id: 'basic_parts_of_speech',
      title: 'Parts of Speech',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'Noun • Pronoun • Verb • Adjective • Adverb • Preposition • Conjunction',
      summary: 'Understand the 7 building blocks that form every English sentence.',
      tamilExplanation:
          'ஆங்கில வாக்கியத்தை உருவாக்கும் பெயர்ச்சொல், பிரதிப்பெயர், வினைச்சொல், உரிச்சொற்கள் போன்ற அடிப்படைப் பிரிவுகள்.',
      signalWords: <String>['clarity', 'sentence order', 'S + V + O'],
      commonMistake: 'She speaks English very fluent.',
      correctVersion: 'She speaks English very fluently.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'Quick runners train daily for big races.',
          tamilMeaning: 'வேகமான ஓட்டப்பந்தய வீரர்கள் தினமும் பெரிய போட்டிகளுக்குப் பயிற்சி செய்கிறார்கள்.',
        ),
        LessonExample(
          sentence: 'Use an adverb ("fluently") to describe a verb ("speaks").',
          tamilMeaning: 'வினையை விவரிக்க adverb ("fluently") பயன்படுத்த வேண்டும்.',
        ),
        LessonExample(
          sentence: 'Conjunctions like "and", "but", and "because" join ideas smoothly.',
          tamilMeaning: '"and", "but", "because" போன்ற இணைப்புச் சொற்கள் வாக்கியங்களை இணைக்கும்.',
        ),
      ],
      practicePrompt: 'Build a clear sentence using one adjective and one adverb.',
    ),
    LessonTopic(
      id: 'basic_articles',
      title: 'Articles: A, An & The',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'a + consonant sound • an + vowel sound • the + specific noun',
      summary: 'Know when to use a, an, the, or no article at all.',
      tamilExplanation:
          'மெய்யொலிக்கு முன் "a", உயிரொலிக்கு முன் "an", குறிப்பிட்ட பொருளுக்கு முன் "the" பயன்படுத்த வேண்டும்.',
      signalWords: <String>['a university', 'an hour', 'the sun'],
      commonMistake: 'I work in a IT company as an unique developer.',
      correctVersion: 'I work in an IT company as a unique developer.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'She is an engineer and a great mentor.',
          tamilMeaning: 'அவள் ஒரு பொறியாளர் மற்றும் சிறந்த வழிகாட்டி.',
        ),
        LessonExample(
          sentence: 'Please open the document I sent on Monday.',
          tamilMeaning: 'திங்கட்கிழமை நான் அனுப்பிய ஆவணத்தைத் திறக்கவும்.',
        ),
        LessonExample(
          sentence: 'It takes an hour to reach the airport.',
          tamilMeaning: 'விமான நிலையம் செல்ல ஒரு மணி நேரம் ஆகும்.',
        ),
      ],
      practicePrompt: 'Describe your job and workspace using a, an, and the.',
    ),
    LessonTopic(
      id: 'basic_subject_verb',
      title: 'Subject–Verb Agreement',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'Singular subject → singular verb • Plural subject → plural verb',
      summary: 'Match every subject cleanly with the right verb form.',
      tamilExplanation:
          'ஒருமை எழுவாய்க்கு ஒருமை வினையும் (He works), பன்மை எழுவாய்க்கு பன்மை வினையும் (They work) வர வேண்டும்.',
      signalWords: <String>['everyone is', 'each student has', 'both are'],
      commonMistake: 'Everyone in the team have completed their work.',
      correctVersion: 'Everyone in the team has completed their work.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'Each of the modules needs careful testing.',
          tamilMeaning: 'ஒவ்வொரு பகுதிக்கும் கவனமான சோதனை தேவை.',
        ),
        LessonExample(
          sentence: 'The quality of these apps is impressive.',
          tamilMeaning: 'இந்தச் செயலிகளின் தரம் மிகச் சிறப்பாக உள்ளது.',
        ),
        LessonExample(
          sentence: 'My colleagues always support new ideas.',
          tamilMeaning: 'என் சக ஊழியர்கள் எப்போதும் புதிய யோசனைகளை ஆதரிக்கிறார்கள்.',
        ),
      ],
      practicePrompt: 'Make two sentences starting with "Everyone" and "My friends".',
    ),
    LessonTopic(
      id: 'basic_prepositions',
      title: 'Prepositions: In, On & At',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'IN (months/years/cities) • ON (days/dates) • AT (clock times/places)',
      summary: 'Master the most commonly confused prepositions in daily English.',
      tamilExplanation:
          'மாதம்/நகரம் = IN, கிழமை/தேதி = ON, துல்லியமான நேரம்/இடம் = AT என எளிதாக நினைவில் கொள்ளலாம்.',
      signalWords: <String>['in January', 'on Monday', 'at 9:30 AM'],
      commonMistake: 'I am waiting for your call in Monday.',
      correctVersion: 'I am waiting for your call on Monday.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'The interview is on Tuesday at 10 AM.',
          tamilMeaning: 'நேர்காணல் செவ்வாய்க்கிழமை காலை 10 மணிக்கு உள்ளது.',
        ),
        LessonExample(
          sentence: 'I graduated in 2022 in Chennai.',
          tamilMeaning: 'நான் 2022-இல் சென்னையில் பட்டம் பெற்றேன்.',
        ),
        LessonExample(
          sentence: 'Let us meet at the coffee shop on MG Road.',
          tamilMeaning: 'எம்.ஜி சாலையில் உள்ள காபி கடையில் சந்திப்போம்.',
        ),
      ],
      practicePrompt: 'Tell Kavya when and where your next meeting or trip is.',
    ),
    LessonTopic(
      id: 'basic_questions',
      title: 'Forming Questions Naturally',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'WH-word + Auxiliary (do/does/did/is/can) + Subject + Verb',
      summary: 'Ask crisp, natural questions instead of statements with rising tone.',
      tamilExplanation:
          'கேள்வி கேட்கும்போது WH சொல்லுக்குப் பிறகு do/does/did/is/can போன்ற துணை வினைச்சொல்லை முதலில் வைக்க வேண்டும்.',
      signalWords: <String>['what do', 'where did', 'how can', 'could you'],
      commonMistake: 'Where you are working now?',
      correctVersion: 'Where are you working now?',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'What time does the meeting start?',
          tamilMeaning: 'கூட்டம் எத்தனை மணிக்குத் தொடங்கும்?',
        ),
        LessonExample(
          sentence: 'How did you solve that bug?',
          tamilMeaning: 'அந்தப் பிழையை நீங்கள் எவ்வாறு சரிசெய்தீர்கள்?',
        ),
        LessonExample(
          sentence: 'Could you explain that one more time?',
          tamilMeaning: 'அதை இன்னொரு முறை விளக்க முடியுமா?',
        ),
      ],
      practicePrompt: 'Ask Kavya three questions starting with What, How, and Could.',
    ),
    LessonTopic(
      id: 'basic_modals',
      title: 'Modal Verbs (Can, Could, Should, Must, Would)',
      category: 'Foundations',
      level: LessonLevel.basic,
      formula: 'Subject + Modal + Base Verb (V1)',
      summary: 'Sound polite, confident, and precise when requesting or advising.',
      tamilExplanation:
          'பணிவாகக் கேட்க, ஆலோசனை கூற, அல்லது கட்டாயத்தைத் தெரிவிக்க modal verbs பயன்படுகின்றன.',
      signalWords: <String>['could you', 'should focus', 'would like', 'must submit'],
      commonMistake: 'You should to practice every day.',
      correctVersion: 'You should practice every day.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I would like to schedule a quick call tomorrow.',
          tamilMeaning: 'நாளை ஒரு சிறிய அழைப்பைத் திட்டமிட விரும்புகிறேன்.',
        ),
        LessonExample(
          sentence: 'Could you share the design link with me?',
          tamilMeaning: 'வடிவமைப்பு இணைப்பை எனக்குப் பகிர முடியுமா?',
        ),
        LessonExample(
          sentence: 'We must test the payment flow before release.',
          tamilMeaning: 'வெளியீட்டிற்கு முன் கட்டண முறையைக் கட்டாயம் சோதிக்க வேண்டும்.',
        ),
      ],
      practicePrompt: 'Practice asking a polite favor using "Could you" and "I would like".',
    ),

    // ===================== INTERMEDIATE TOPICS =====================
    LessonTopic(
      id: 'int_active_passive',
      title: 'Active & Passive Voice',
      category: 'Sentence Structure',
      level: LessonLevel.intermediate,
      formula: 'Passive: Object + be (is/was/has been/will be) + V3 + (by Subject)',
      summary: 'Focus on the action or result in emails, reports, and technical updates.',
      tamilExplanation:
          'செயலைச் செய்தவரை விட, செய்யப்பட்ட செயல் முக்கியமானால் Passive Voice பயன்படுத்துங்கள்.',
      signalWords: <String>['was completed', 'has been fixed', 'will be shared'],
      commonMistake: 'The build has completed by the team.',
      correctVersion: 'The build has been completed by the team.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'The bug was fixed yesterday evening.',
          tamilMeaning: 'பிழை நேற்று மாலை சரிசெய்யப்பட்டது.',
        ),
        LessonExample(
          sentence: 'Your feedback will be reviewed tomorrow.',
          tamilMeaning: 'உங்கள் கருத்து நாளை மதிப்பாய்வு செய்யப்படும்.',
        ),
        LessonExample(
          sentence: 'All invoices have been approved.',
          tamilMeaning: 'அனைத்து ரசீதுகளும் ஒப்புக்கொள்ளப்பட்டுள்ளன.',
        ),
      ],
      practicePrompt: 'Give a work update using "has been fixed" or "will be shared".',
    ),
    LessonTopic(
      id: 'int_reported_speech',
      title: 'Direct & Indirect Speech',
      category: 'Sentence Structure',
      level: LessonLevel.intermediate,
      formula: 'Present → Past • "will" → "would" • "can" → "could"',
      summary: 'Report what a manager, client, or friend said clearly and accurately.',
      tamilExplanation:
          'மற்றவர்கள் சொன்னதை இன்னொருவரிடம் கூறும்போது காலம் (tense) மற்றும் பிரதிப்பெயரை மாற்ற வேண்டும்.',
      signalWords: <String>['said that', 'told me that', 'asked if'],
      commonMistake: 'He said me that he will come tomorrow.',
      correctVersion: 'He told me that he would come the next day.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'My manager said that the deadline had moved.',
          tamilMeaning: 'காலக்கெடு மாற்றப்பட்டுவிட்டதாக என் மேலாளர் கூறினார்.',
        ),
        LessonExample(
          sentence: 'She asked whether I could join the demo.',
          tamilMeaning: 'நான் டெமோவில் இணைய முடியுமா என்று அவள் கேட்டாள்.',
        ),
        LessonExample(
          sentence: 'They told us they were happy with the UI.',
          tamilMeaning: 'UI பிடித்திருந்ததாக அவர்கள் எங்களிடம் தெரிவித்தனர்.',
        ),
      ],
      practicePrompt: 'Tell Kavya one thing a friend or manager told you recently.',
    ),
    LessonTopic(
      id: 'int_conditionals',
      title: 'Conditionals (Type 0, 1, 2 & 3)',
      category: 'Sentence Structure',
      level: LessonLevel.intermediate,
      formula: 'Type 1: If + Present, will + V1 • Type 2: If + Past, would + V1',
      summary: 'Express real possibilities, hypothetical ideas, and past regrets.',
      tamilExplanation:
          '"ஆனால் / நடந்தால்" என்ற நிபந்தனை வாக்கியங்களை இயல்பாகக் கூற conditionals பயன்படுகின்றன.',
      signalWords: <String>['if I practice', 'if I had time', 'unless'],
      commonMistake: 'If I will get time, I will call you.',
      correctVersion: 'If I get time, I will call you.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'If you speak daily, your fluency will grow fast.',
          tamilMeaning: 'நீங்கள் தினமும் பேசினால், உங்கள் சரளமான ஆங்கிலம் விரைவில் வளரும்.',
        ),
        LessonExample(
          sentence: 'If I had more time, I would learn Japanese.',
          tamilMeaning: 'எனக்கு அதிக நேரம் இருந்தால், நான் ஜப்பானிய மொழியைக் கற்றுக்கொள்வேன்.',
        ),
        LessonExample(
          sentence: 'If we had tested earlier, we would have caught the bug.',
          tamilMeaning: 'முன்கூட்டியே சோதித்திருந்தால், அந்தப் பிழையைக் கண்டுபிடித்திருப்போம்.',
        ),
      ],
      practicePrompt: 'Answer: "If you had a week off, what would you do?"',
    ),
    LessonTopic(
      id: 'int_gerunds_infinitives',
      title: 'Gerunds & Infinitives (-ing vs to + V1)',
      category: 'Grammar Upgrades',
      level: LessonLevel.intermediate,
      formula: 'enjoy/avoid/finish + V-ing • want/decide/plan + to V1',
      summary: 'Choose naturally between "enjoy reading" and "want to read".',
      tamilExplanation:
          'சில வினைச்சொற்களுக்குப் பிறகு "-ing" (enjoy doing) வரும்; சிலவற்றிற்குப் பிறகு "to + V1" (plan to do) வரும்.',
      signalWords: <String>['enjoy doing', 'look forward to meeting', 'decide to start'],
      commonMistake: 'I look forward to meet you soon.',
      correctVersion: 'I look forward to meeting you soon.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I enjoy solving challenging design problems.',
          tamilMeaning: 'சவாலான வடிவமைப்பு சிக்கல்களைத் தீர்ப்பதை நான் ரசிக்கிறேன்.',
        ),
        LessonExample(
          sentence: 'We decided to launch the beta next week.',
          tamilMeaning: 'அடுத்த வாரம் பீட்டாவை வெளியிட முடிவு செய்தோம்.',
        ),
        LessonExample(
          sentence: 'I am looking forward to hearing your feedback.',
          tamilMeaning: 'உங்கள் கருத்தைக் கேட்க ஆவலுடன் காத்திருக்கிறேன்.',
        ),
      ],
      practicePrompt: 'Say one thing you enjoy doing and one thing you plan to learn.',
    ),
    LessonTopic(
      id: 'int_phrasal_verbs',
      title: 'Essential Phrasal Verbs',
      category: 'Vocabulary',
      level: LessonLevel.intermediate,
      formula: 'Verb + Particle (e.g. follow up, wrap up, figure out)',
      summary: 'Speak like a natural professional with everyday phrasal verbs.',
      tamilExplanation:
          'அலுவலக மற்றும் அன்றாட உரையாடலில் அடிக்கடி பயன்படுத்தப்படும் எளிமையான phrasal verbs.',
      signalWords: <String>['follow up', 'figure out', 'wrap up', 'bring up'],
      commonMistake: 'Let us finish fast and talk next day.',
      correctVersion: 'Let us wrap up quickly and catch up tomorrow.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I will follow up with the client on Wednesday.',
          tamilMeaning: 'புதன்கிழமை கிளையன்ட்டை மீண்டும் தொடர்புகொள்வேன்.',
        ),
        LessonExample(
          sentence: 'We finally figured out the root cause.',
          tamilMeaning: 'இறுதியாக முக்கியக் காரணத்தைக் கண்டுபிடித்துவிட்டோம்.',
        ),
        LessonExample(
          sentence: 'Let us wrap up the meeting in five minutes.',
          tamilMeaning: 'கூட்டத்தை ஐந்து நிமிடங்களில் முடித்துக்கொள்வோம்.',
        ),
      ],
      practicePrompt: 'Use "follow up" or "figure out" in a work sentence.',
    ),
    LessonTopic(
      id: 'int_connectors',
      title: 'Connectors & Linking Words',
      category: 'Fluency',
      level: LessonLevel.intermediate,
      formula: 'Contrast: however, although • Result: therefore, so • Add: moreover',
      summary: 'Join short thoughts into smooth, confident answers.',
      tamilExplanation:
          'சின்ன வாக்கியங்களைத் தொடர்புபடுத்தி சரளமாகப் பேச இணைப்புச் சொற்கள் உதவுகின்றன.',
      signalWords: <String>['although', 'however', 'therefore', 'as a result'],
      commonMistake: 'Although it rained, but we went out.',
      correctVersion: 'Although it rained, we went out.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'The deadline was tight; however, we delivered on time.',
          tamilMeaning: 'காலக்கெடு குறுகியதாக இருந்தபோதிலும், சரியான நேரத்தில் வழங்கினோம்.',
        ),
        LessonExample(
          sentence: 'Although I felt nervous at first, the interview went well.',
          tamilMeaning: 'முதலில் பதட்டமாக இருந்தாலும், நேர்காணல் நன்றாக நடந்தது.',
        ),
        LessonExample(
          sentence: 'We simplified the flow; as a result, sign-ups doubled.',
          tamilMeaning: 'செயல்முறையை எளிமைப்படுத்தியதால் பதிவுகள் இரட்டிப்பாகின.',
        ),
      ],
      practicePrompt: 'Explain a win using "Although" or "As a result".',
    ),
    LessonTopic(
      id: 'int_comparatives',
      title: 'Comparatives & Superlatives',
      category: 'Grammar Upgrades',
      level: LessonLevel.intermediate,
      formula: 'short: -er / -est • long: more / most + adjective',
      summary: 'Compare ideas, products, and options cleanly without double markers.',
      tamilExplanation:
          'இரண்டு பொருட்களை ஒப்பிட "-er / more", எல்லாவற்றிலும் சிறந்ததைக் கூற "-est / most" பயன்படுத்துங்கள்.',
      signalWords: <String>['better than', 'more efficient', 'the most reliable'],
      commonMistake: 'This approach is more better than the old one.',
      correctVersion: 'This approach is much better than the old one.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'The new screen loads faster than the previous version.',
          tamilMeaning: 'புதிய திரை முந்தைய பதிப்பை விட வேகமாகத் திறக்கிறது.',
        ),
        LessonExample(
          sentence: 'That was the most helpful feedback I received all year.',
          tamilMeaning: 'இந்த ஆண்டில் எனக்குக் கிடைத்த மிகப் பயனுள்ள கருத்து அதுதான்.',
        ),
        LessonExample(
          sentence: 'Speaking aloud is more effective than just reading rules.',
          tamilMeaning: 'விதிகளைப் படிப்பதை விட சத்தமாகப் பேசுவது அதிகப் பயனளிக்கும்.',
        ),
      ],
      practicePrompt: 'Compare two apps or cities you know well.',
    ),

    // ===================== ADVANCED TOPICS =====================
    LessonTopic(
      id: 'adv_indian_to_global',
      title: 'Indian English → Global English',
      category: 'Natural Fluency',
      level: LessonLevel.advanced,
      formula: 'Replace direct translations with crisp international phrasing',
      summary: 'Upgrade everyday habits like "revert back", "prepone", and "do the needful".',
      tamilExplanation:
          'நாம் வழக்கமாகப் பயன்படுத்தும் இந்திய ஆங்கிலச் சொற்றொடர்களை உலகளவில் இயல்பான ஆங்கிலமாக மாற்றும் வழி.',
      signalWords: <String>['reply', 'move earlier', 'take care of', 'cousin'],
      commonMistake: 'Please revert back and do the needful; let us prepone the call.',
      correctVersion: 'Please reply and handle this; let us move the call earlier.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'Could you please reply by tomorrow afternoon?',
          tamilMeaning: 'நாளை மதியத்திற்குள் பதில் அனுப்ப முடியுமா?',
        ),
        LessonExample(
          sentence: 'He is my cousin, and he graduated in 2023.',
          tamilMeaning: 'அவர் என் உறவினர், 2023-இல் பட்டம் பெற்றார்.',
        ),
        LessonExample(
          sentence: 'Let us discuss the roadmap in detail.',
          tamilMeaning: 'திட்டத்தை விரிவாக விவாதிப்போம்.',
        ),
      ],
      practicePrompt: 'Rewrite "Please revert back on Monday and discuss about it" aloud.',
    ),
    LessonTopic(
      id: 'adv_confusing_pairs',
      title: 'Confusing Word Pairs',
      category: 'Vocabulary',
      level: LessonLevel.advanced,
      formula: 'since/for • say/tell • make/do • borrow/lend • affect/effect',
      summary: 'Eliminate high-frequency word mix-ups in interviews and writing.',
      tamilExplanation:
          'அடிக்கடி குழப்பம் தரும் ஆங்கிலச் சொல் ஜோடிகளைத் தெளிவான உதாரணங்களுடன் கற்கலாம்.',
      signalWords: <String>['since vs for', 'say vs tell', 'make vs do'],
      commonMistake: 'She said me to wait since two hours.',
      correctVersion: 'She told me to wait for two hours.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I have lived here for 3 years, since 2023.',
          tamilMeaning: '2023 முதல் மூன்று ஆண்டுகளாக இங்கே வசித்து வருகிறேன்.',
        ),
        LessonExample(
          sentence: 'He told me the truth and made a clear decision.',
          tamilMeaning: 'அவர் உண்மையைச் சொல்லித் தெளிவான முடிவெடுத்தார்.',
        ),
        LessonExample(
          sentence: 'Rain affected traffic, and the effect lasted an hour.',
          tamilMeaning: 'மழை போக்குவரத்தைப் பாதித்தது; அதன் தாக்கம் ஒரு மணி நேரம் நீடித்தது.',
        ),
      ],
      practicePrompt: 'Ask Kavya: "What is the difference between since and for?"',
    ),
    LessonTopic(
      id: 'adv_star_storytelling',
      title: 'STAR Method for Interviews',
      category: 'Career & Speaking',
      level: LessonLevel.advanced,
      formula: 'Situation → Task → Action → Result',
      summary: 'Structure powerful answers for behavioral and HR interview questions.',
      tamilExplanation:
          'நேர்காணலில் திட்டம்/சவால் பற்றிய கேள்விகளுக்கு சூழல் → பொறுப்பு → செயல் → முடிவு என வரிசையாகப் பதிலளிக்கும் முறை.',
      signalWords: <String>['the situation was', 'I took ownership', 'as a result'],
      commonMistake: 'We had a big problem and somehow our team solved it.',
      correctVersion:
          'Our app crashed on checkout (S/T). I profiled the query and added caching (A), cutting errors by 90% (R).',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'As a result, page load time dropped from 4 seconds to under 1 second.',
          tamilMeaning: 'இதன் விளைவாக, பக்கம் திறக்கும் நேரம் 4 வினாடியிலிருந்து 1 வினாடிக்கும் கீழ் குறைந்தது.',
        ),
        LessonExample(
          sentence: 'My specific task was redesigning the onboarding flow in one sprint.',
          tamilMeaning: 'ஒரு ஸ்பிரிண்டில் onboarding பகுதியை மறுவடிவமைப்பது என் பொறுப்பாக இருந்தது.',
        ),
        LessonExample(
          sentence: 'That taught me to communicate blockers early with stakeholders.',
          tamilMeaning: 'தடைகளை முன்கூட்டியே தெரிவிக்கும் பழக்கத்தை அது எனக்குக் கற்றுக்கொடுத்தது.',
        ),
      ],
      practicePrompt: 'Tell a 30-second project story using Situation, Task, Action, and Result.',
    ),
    LessonTopic(
      id: 'adv_idioms_expressions',
      title: 'Idioms & Natural Expressions',
      category: 'Natural Fluency',
      level: LessonLevel.advanced,
      formula: 'Use one idiom naturally where it fits context',
      summary: 'Sound expressive and fluent in meetings and casual conversations.',
      tamilExplanation:
          'உரையாடலை இயல்பாகவும் ஆற்றலுடனும் மாற்றும் நவீன ஆங்கிலப் பழமொழிகள்/சொற்றொடர்கள்.',
      signalWords: <String>['on the same page', 'hit the ground running', 'wrap up'],
      commonMistake: 'We all agree with the exact same understanding.',
      correctVersion: 'Glad we are all on the same page!',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'Let us make sure everyone is on the same page before sprint planning.',
          tamilMeaning: 'திட்டமிடலுக்கு முன் அனைவரும் ஒரே புரிதலில் இருப்பதை உறுதி செய்வோம்.',
        ),
        LessonExample(
          sentence: 'With clear docs, the new developer hit the ground running.',
          tamilMeaning: 'தெளிவான ஆவணங்கள் இருந்ததால் புதிய டெவலப்பர் உடனடியாகச் சிறப்பாகத் தொடங்கினார்.',
        ),
        LessonExample(
          sentence: 'To be honest, taking a short break helped me think clearly.',
          tamilMeaning: 'உண்மையாகச் சொன்னால், சிறிய இடைவேளை தெளிவாகச் சிந்திக்க உதவியது.',
        ),
      ],
      practicePrompt: 'Use "on the same page" in a sentence about your team.',
    ),
    LessonTopic(
      id: 'adv_pronunciation_stress',
      title: 'Word Stress & Intonation',
      category: 'Pronunciation',
      level: LessonLevel.advanced,
      formula: 'Pause between thought groups • Rise slightly for yes/no questions',
      summary: 'Speak clearly and calmly so global listeners understand you effortlessly.',
      tamilExplanation:
          'வேகமாகப் பேசுவதை விட, முக்கியச் சொற்களில் அழுத்தமும் சிறிய இடைவேளையும் கொடுத்துப் பேசினால் தெளிவாகக் கேட்கும்.',
      signalWords: <String>['thought groups', 'pausing', 'clear endings'],
      commonMistake: 'Speaking every word fast in one flat breath.',
      correctVersion: 'Pause after key phrases and stress the most important word.',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'I REALLY enjoyed / working with that team / last year.',
          tamilMeaning: 'முக்கியச் சொல்லை ("REALLY") அழுத்தி, சிறிய இடைவேளையுடன் பேசுங்கள்.',
        ),
        LessonExample(
          sentence: 'PRONUNCIATION is clearer when you slow down by ten percent.',
          tamilMeaning: 'பத்து சதவீதம் மெதுவாகப் பேசினால் உச்சரிப்பு மிகத் தெளிவாக இருக்கும்.',
        ),
        LessonExample(
          sentence: 'Notice the difference: preSENT (verb) vs PREsent (noun).',
          tamilMeaning: 'வினைச்சொல்/பெயர்ச்சொல் அழுத்த வேறுபாட்டைக் கவனியுங்கள்.',
        ),
      ],
      practicePrompt: 'Try a tongue twister or practice speaking slowly with clear pauses.',
    ),
    LessonTopic(
      id: 'adv_negotiation_diplomacy',
      title: 'Diplomatic Disagreement & Presentations',
      category: 'Career & Speaking',
      level: LessonLevel.advanced,
      formula: 'Acknowledge → Soften → Suggest alternative',
      summary: 'Push back, negotiate timelines, and open presentations confidently.',
      tamilExplanation:
          'எதிர் கருத்தை மரியாதையுடனும் உறுதியுடனும் கூறும் தொழில்முறை ஆங்கில முறைகள்.',
      signalWords: <String>['I see your point', 'another angle', 'to summarize'],
      commonMistake: 'No, your idea is wrong and impossible.',
      correctVersion: 'I see your point, though another angle we could explore is...',
      examples: <LessonExample>[
        LessonExample(
          sentence: 'That is a great suggestion; however, our timeline is quite tight this week.',
          tamilMeaning: 'அது சிறந்த யோசனை; இருந்தாலும் இந்த வார காலக்கெடு மிகவும் குறுகியதாக உள்ளது.',
        ),
        LessonExample(
          sentence: 'Today I will walk you through three key metrics from our launch.',
          tamilMeaning: 'இன்று வெளியீட்டின் மூன்று முக்கிய அளவீடுகளை விளக்குவேன்.',
        ),
        LessonExample(
          sentence: 'To wrap up, focusing on stability first will save us rework later.',
          tamilMeaning: 'முடிவாக, முதலில் நிலைத்தன்மையில் கவனம் செலுத்துவது பின்பு வேலைச்சுமையைக் குறைக்கும்.',
        ),
      ],
      practicePrompt: 'Politely disagree with moving a deadline earlier by two days.',
    ),
  ];

  static List<LessonTopic> get tenses =>
      allTopics.where((topic) => topic.isTense).toList(growable: false);
}
