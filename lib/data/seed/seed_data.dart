import 'package:flutter/material.dart';

import '../models/conversation_turn.dart';
import '../models/mistake_record.dart';
import '../models/progress_stats.dart';
import '../models/scenario.dart';

/// Curated scenarios, starter progress metrics, and mistake records matching
/// the Kavya AI Partner PDF specification mockups.
class SeedData {
  const SeedData._();

  static const List<PracticeScenario> scenarios = <PracticeScenario>[
    PracticeScenario(
      id: 'daily_routine',
      title: 'Daily Routine',
      subtitle: 'Talk about your morning, work, habits, and weekend plans.',
      topicCount: 12,
      difficulty: 'Beginner',
      icon: Icons.wb_sunny_rounded,
      iconColor: Color(0xFFEA580C),
      iconBackground: Color(0xFFFFEFE6),
      openingPrompt:
          'Hey! Good to hear from you. Tell me a bit about how your morning started today.',
      systemContext:
          'Practice casual spoken English about daily habits, time expressions, morning routines, and simple past/present tenses.',
      sampleHint: 'Try: "I usually wake up at 6:30 and go for a quick walk."',
      sampleTamilHint:
          'வழக்கமான பழக்கங்களைச் சொல்ல Simple Present ("I usually wake up...") பயன்படுத்துங்கள்.',
      suggestedReplies: <String>[
        'I usually wake up at 6:30 and make coffee before checking emails.',
        'Yesterday I am waking up late because of heavy rain.',
        'After office, I go for walking and listen to podcasts.',
      ],
      isFeaturedOnHome: true,
    ),
    PracticeScenario(
      id: 'hr_interview',
      title: 'HR Interview',
      subtitle: 'Practice self-introductions, experience, and behavioral answers.',
      topicCount: 8,
      difficulty: 'Intermediate',
      icon: Icons.work_rounded,
      iconColor: Color(0xFF4F37C8),
      iconBackground: Color(0xFFEDE9FE),
      openingPrompt:
          "Hi! Let's do a quick HR warm-up. Could you briefly introduce yourself and your work experience?",
      systemContext:
          'Act as a warm, encouraging HR interviewer helping the learner answer interview questions clearly and naturally.',
      sampleHint: 'Try: "Sure, in my previous role I led a small Flutter team..."',
      sampleTamilHint:
          'அனுபவத்தைக் கூற "I have three years of experience..." என்று சொல்லுங்கள் ("I am having" அல்ல).',
      suggestedReplies: <String>[
        'I am having three years experience in software field.',
        'Sure, in my previous role I built mobile apps for healthcare teams.',
        'I am very much passionate about solving real user problems.',
      ],
      isFeaturedOnHome: true,
    ),
    PracticeScenario(
      id: 'office_calls',
      title: 'Office Calls',
      subtitle: 'Stand-up updates, client calls, deadlines, and polite follow-ups.',
      topicCount: 10,
      difficulty: 'Intermediate',
      icon: Icons.headset_mic_rounded,
      iconColor: Color(0xFF0D9488),
      iconBackground: Color(0xFFE6F8F6),
      openingPrompt:
          'Hey, glad you joined the call! Could you give a quick status update on your sprint tasks?',
      systemContext:
          'Role-play a friendly workplace call covering stand-up updates, blockers, scheduling, and polite phrasing.',
      sampleHint: 'Try: "The API integration is on track, and we will test on Monday."',
      sampleTamilHint:
          'நாட்களுக்கு முன் "on Monday", நேரத்திற்கு முன் "at 10 AM" என்று பயன்படுத்துங்கள்.',
      suggestedReplies: <String>[
        'I am waiting for your call in Monday morning.',
        'We completed the login flow and will share the build by evening.',
        'Can you please repeat back the deadline for the QA review?',
      ],
      isFeaturedOnHome: true,
    ),
    PracticeScenario(
      id: 'everyday_chat',
      title: 'Everyday Chat',
      subtitle: 'Natural small talk about movies, food, travel, and weekend plans.',
      topicCount: 15,
      difficulty: 'All Levels',
      icon: Icons.chat_bubble_rounded,
      iconColor: Color(0xFF059669),
      iconBackground: Color(0xFFE6F9F1),
      openingPrompt:
          'Oh nice to talk to you! Any fun plans coming up for this weekend?',
      systemContext:
          'Keep a warm, friendly everyday conversation about food, travel, movies, hobbies, and weekend outings.',
      sampleHint: 'Try: "I am planning to catch up with friends over coffee."',
      sampleTamilHint:
          'நேற்று நடந்ததைப் பேச "I went" அல்லது "I watched" என Past Tense பயன்படுத்துங்கள்.',
      suggestedReplies: <String>[
        'Yesterday I am going to a nice cafe with my college friends.',
        'I am planning to watch a thriller movie with my family tonight.',
        'Could you suggest me some good places to visit in Ooty?',
      ],
      isFeaturedOnHome: true,
    ),
    PracticeScenario(
      id: 'travel_airport',
      title: 'Travel & Airport',
      subtitle: 'Check-in desks, directions, hotel requests, and dining abroad.',
      topicCount: 9,
      difficulty: 'Beginner',
      icon: Icons.flight_takeoff_rounded,
      iconColor: Color(0xFF2563EB),
      iconBackground: Color(0xFFEBF2FF),
      openingPrompt:
          'Welcome to the airport desk! Where are you flying today, and would you prefer a window seat?',
      systemContext:
          'Practice polite travel English for airports, immigration questions, hotels, and asking for directions.',
      sampleHint: 'Try: "I would like a window seat, please."',
      sampleTamilHint:
          'பணிவாகக் கேட்க "Could I have..." அல்லது "I would like..." பயன்படுத்துங்கள்.',
      suggestedReplies: <String>[
        'I am flying to Bengaluru and would prefer a window seat please.',
        'Where is the boarding gate number for my flight?',
        'Can I keep this small bag with me in the cabin?',
      ],
    ),
    PracticeScenario(
      id: 'public_speaking',
      title: 'Presentations',
      subtitle: 'Structure clear openings, transitions, and confident Q&A replies.',
      topicCount: 7,
      difficulty: 'Advanced',
      icon: Icons.record_voice_over_rounded,
      iconColor: Color(0xFF9333EA),
      iconBackground: Color(0xFFF5ECFE),
      openingPrompt:
          "Take your time — imagine the team is listening. How would you open your product demo in two lines?",
      systemContext:
          'Coach the learner on crisp executive phrasing, signposting, pacing, and handling Q&A gracefully.',
      sampleHint: 'Try: "Today I will walk you through three key improvements..."',
      sampleTamilHint:
          'பாயிண்ட்களை வரிசையாகச் சொல்ல "First, ... Next, ... Finally, ..." பயன்படுத்துங்கள்.',
      suggestedReplies: <String>[
        'Today I will walk you through three key metrics from this release.',
        'That is a great question — let me share what our data showed.',
        'Let us discuss about the roadmap in the next slide.',
      ],
    ),
  ];

  static List<PracticeScenario> get homeScenarios =>
      scenarios.where((s) => s.isFeaturedOnHome).toList(growable: false);

  static PracticeScenario findScenario(String id) {
    return scenarios.firstWhere(
      (s) => s.id == id,
      orElse: () => scenarios[1], // HR Interview default
    );
  }

  /// Seed stats matching the PDF mockups (5 Days, 5 / 15 min today,
  /// 120 min total, 42 Fixed, 84% accuracy, Mon-Sun weekly chart).
  static ProgressStats initialStats() {
    return ProgressStats(
      totalSpeakingMinutes: 120,
      todaySpeakingMinutes: 5,
      dailyGoalMinutes: 15,
      streakDays: 5,
      bestStreakDays: 5,
      mistakesFixed: 42,
      accuracyPercent: 84,
      weeklyMinutes: const <int>[15, 22, 18, 25, 12, 28, 0],
      lastPracticeDate: DateTime.now(),
    );
  }

  /// Seed mistakes matching Screen 03 in the PDF mockups.
  static List<MistakeRecord> initialMistakes() {
    final now = DateTime.now();
    return <MistakeRecord>[
      MistakeRecord(
        id: 'm_tenses_1',
        category: MistakeCategory.tenses,
        youSaid: 'I am going to office yesterday.',
        betterWay: 'I went to the office yesterday.',
        tip: 'Use past tense "went" for past time markers like "yesterday".',
        tamilTip:
            '"yesterday" போன்ற கடந்த கால சொற்களுக்கு "went" (past tense) பயன்படுத்த வேண்டும்.',
        scenarioId: 'daily_routine',
        scenarioTitle: 'Daily Routine',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      MistakeRecord(
        id: 'm_prepositions_1',
        category: MistakeCategory.prepositions,
        youSaid: 'I am waiting for your call in Monday.',
        betterWay: 'I am waiting for your call on Monday.',
        tip: 'Use "on" before days of the week (on Monday, on Tuesday).',
        tamilTip:
            'கிழமைகளுக்கு முன் எப்போதும் "on" பயன்படுத்த வேண்டும் ("on Monday").',
        scenarioId: 'office_calls',
        scenarioTitle: 'Office Calls',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      MistakeRecord(
        id: 'm_tenses_2',
        category: MistakeCategory.tenses,
        youSaid: 'I am having three years experience in software field.',
        betterWay: 'I have three years of experience in the software field.',
        tip: 'Use "I have" instead of "I am having" when stating experience.',
        tamilTip:
            'அனுபவத்தைக் கூறும்போது "I have" பயன்படுத்த வேண்டும், "I am having" அல்ல.',
        scenarioId: 'hr_interview',
        scenarioTitle: 'HR Interview',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      MistakeRecord(
        id: 'm_vocabulary_1',
        category: MistakeCategory.vocabulary,
        youSaid: 'Can you please revert back with the final list?',
        betterWay: 'Could you please reply with the final list?',
        tip: 'Skip "back" after "revert", or use the clearer verb "reply".',
        tamilTip:
            '"revert back" என்பதற்கு பதிலாக எளிமையாக "reply" அல்லது "get back to me" என்று சொல்லலாம்.',
        scenarioId: 'office_calls',
        scenarioTitle: 'Office Calls',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  /// Seed HR Interview sample exchange matching Screen 02 visually when a
  /// user opens the live call screen for the first time before speaking.
  static List<ConversationEntry> previewConversationForScenario(
    PracticeScenario scenario,
  ) {
    final now = DateTime.now();
    if (scenario.id == 'hr_interview') {
      return <ConversationEntry>[
        ConversationEntry(
          id: 'seed_u1',
          kind: ConversationEntryKind.user,
          text: 'I am having three years experience in software field.',
          timestamp: now.subtract(const Duration(seconds: 24)),
        ),
        ConversationEntry(
          id: 'seed_bw1',
          kind: ConversationEntryKind.betterWay,
          text: 'I have three years of experience in the software field.',
          timestamp: now.subtract(const Duration(seconds: 20)),
          feedback: const BetterWayFeedback(
            originalPhrase:
                'I am having three years experience in software field.',
            betterWay:
                'I have three years of experience in the software field.',
            tip: 'Use "I have" to state experience, not "I am having".',
            tamilTip:
                'அனுபவத்தைக் கூறும்போது "I have" பயன்படுத்த வேண்டும், "I am having" அல்ல (\'have\' for state/experience, not \'I am having\').',
            category: MistakeCategory.tenses,
          ),
        ),
        ConversationEntry(
          id: 'seed_k1',
          kind: ConversationEntryKind.kavya,
          text:
              "That's great! Could you tell me about a challenging project you worked on during those three years?",
          timestamp: now.subtract(const Duration(seconds: 15)),
          audioDuration: const Duration(seconds: 5),
        ),
      ];
    }

    return <ConversationEntry>[
      ConversationEntry(
        id: 'seed_k_${scenario.id}',
        kind: ConversationEntryKind.kavya,
        text: scenario.openingPrompt,
        timestamp: now,
        audioDuration: const Duration(seconds: 4),
      ),
    ];
  }
}
