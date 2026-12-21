import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../models/call_session_summary.dart';
import '../models/mistake_record.dart';
import '../models/progress_stats.dart';
import '../seed/seed_data.dart';

/// Persists speaking duration, daily streak, weekly chart minutes, and
/// permanent mistake records. Syncs with Cloud Firestore whenever Firebase is
/// configured; falls back seamlessly to local persistence otherwise.
abstract class ProgressRepository {
  bool get isCloudSyncActive;

  Future<ProgressStats> loadStats({int? dailyGoalMinutes});
  Future<List<MistakeRecord>> loadMistakes();
  Future<ProgressStats> recordSession(
    CallSessionSummary summary, {
    required int dailyGoalMinutes,
  });
  Future<List<MistakeRecord>> markMistakeFixed(String mistakeId);
  Future<void> deleteMistake(String mistakeId);
  Future<void> resetToSeedData({required int dailyGoalMinutes});
}

class LocalProgressRepository implements ProgressRepository {
  LocalProgressRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _statsKey = 'kavya_progress_stats_v1';
  static const String _mistakesKey = 'kavya_mistakes_ledger_v1';
  static const String _sessionsKey = 'kavya_sessions_history_v1';

  SharedPreferences? _prefs;

  @override
  bool get isCloudSyncActive => false;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<ProgressStats> loadStats({int? dailyGoalMinutes}) async {
    final prefs = await _instance();
    final raw = prefs.getString(_statsKey);
    ProgressStats stats;
    if (raw == null || raw.isEmpty) {
      stats = SeedData.initialStats();
      await prefs.setString(_statsKey, jsonEncode(stats.toJson()));
    } else {
      try {
        stats = ProgressStats.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        stats = SeedData.initialStats();
      }
    }
    if (dailyGoalMinutes != null && stats.dailyGoalMinutes != dailyGoalMinutes) {
      stats = stats.copyWith(dailyGoalMinutes: dailyGoalMinutes);
      await prefs.setString(_statsKey, jsonEncode(stats.toJson()));
    }
    return stats;
  }

  @override
  Future<List<MistakeRecord>> loadMistakes() async {
    final prefs = await _instance();
    final raw = prefs.getString(_mistakesKey);
    if (raw == null || raw.isEmpty) {
      final seed = SeedData.initialMistakes();
      await _saveMistakes(prefs, seed);
      return seed;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map((item) => MistakeRecord.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return parsed;
    } catch (_) {
      return SeedData.initialMistakes();
    }
  }

  @override
  Future<ProgressStats> recordSession(
    CallSessionSummary summary, {
    required int dailyGoalMinutes,
  }) async {
    final prefs = await _instance();
    final currentStats = await loadStats(dailyGoalMinutes: dailyGoalMinutes);
    final currentMistakes = await loadMistakes();

    final minutesAdded = summary.creditedMinutes;
    final todayIndex = (summary.endedAt.weekday - 1).clamp(0, 6);
    final updatedWeekly = List<int>.from(currentStats.weeklyMinutes);
    updatedWeekly[todayIndex] = updatedWeekly[todayIndex] + minutesAdded;

    final updatedStreak = _computeNextStreak(
      currentStats.lastPracticeDate,
      summary.endedAt,
      currentStats.streakDays,
    );

    final updatedStats = currentStats.copyWith(
      totalSpeakingMinutes: currentStats.totalSpeakingMinutes + minutesAdded,
      todaySpeakingMinutes: currentStats.todaySpeakingMinutes + minutesAdded,
      dailyGoalMinutes: dailyGoalMinutes,
      streakDays: updatedStreak,
      bestStreakDays: updatedStreak > currentStats.bestStreakDays
          ? updatedStreak
          : currentStats.bestStreakDays,
      weeklyMinutes: updatedWeekly,
      lastPracticeDate: summary.endedAt,
    );

    await prefs.setString(_statsKey, jsonEncode(updatedStats.toJson()));

    // Merge newly detected mistakes, avoiding duplicate identical phrases.
    final existingKeys = currentMistakes
        .map((m) => '${m.youSaid.trim().toLowerCase()}|${m.betterWay.trim().toLowerCase()}')
        .toSet();
    final mergedMistakes = <MistakeRecord>[...currentMistakes];
    for (final mistake in summary.newMistakes) {
      final key =
          '${mistake.youSaid.trim().toLowerCase()}|${mistake.betterWay.trim().toLowerCase()}';
      if (existingKeys.add(key)) {
        mergedMistakes.insert(0, mistake);
      }
    }
    await _saveMistakes(prefs, mergedMistakes);

    // Save compact session history log locally.
    final rawSessions = prefs.getString(_sessionsKey);
    final sessions = <dynamic>[];
    if (rawSessions != null && rawSessions.isNotEmpty) {
      try {
        sessions.addAll(jsonDecode(rawSessions) as List<dynamic>);
      } catch (_) {}
    }
    sessions.insert(0, summary.toJson());
    await prefs.setString(
      _sessionsKey,
      jsonEncode(sessions.take(50).toList()),
    );

    return updatedStats;
  }

  @override
  Future<List<MistakeRecord>> markMistakeFixed(String mistakeId) async {
    final prefs = await _instance();
    final currentMistakes = await loadMistakes();
    var newlyFixed = false;
    final updated = currentMistakes.map((mistake) {
      if (mistake.id == mistakeId && !mistake.isFixed) {
        newlyFixed = true;
        return mistake.copyWith(isFixed: true);
      }
      return mistake;
    }).toList();

    await _saveMistakes(prefs, updated);

    if (newlyFixed) {
      final stats = await loadStats();
      final totalTracked = stats.mistakesFixed + updated.length + 1;
      final newFixed = stats.mistakesFixed + 1;
      final accuracy = ((newFixed / totalTracked) * 100).round().clamp(50, 99);
      await prefs.setString(
        _statsKey,
        jsonEncode(
          stats
              .copyWith(mistakesFixed: newFixed, accuracyPercent: accuracy)
              .toJson(),
        ),
      );
    }

    return updated;
  }

  @override
  Future<void> deleteMistake(String mistakeId) async {
    final prefs = await _instance();
    final updated = (await loadMistakes())
        .where((mistake) => mistake.id != mistakeId)
        .toList();
    await _saveMistakes(prefs, updated);
  }

  @override
  Future<void> resetToSeedData({required int dailyGoalMinutes}) async {
    final prefs = await _instance();
    final seedStats = SeedData.initialStats().copyWith(
      dailyGoalMinutes: dailyGoalMinutes,
    );
    await prefs.setString(_statsKey, jsonEncode(seedStats.toJson()));
    await _saveMistakes(prefs, SeedData.initialMistakes());
    await prefs.remove(_sessionsKey);
  }

  Future<void> _saveMistakes(
    SharedPreferences prefs,
    List<MistakeRecord> mistakes,
  ) {
    return prefs.setString(
      _mistakesKey,
      jsonEncode(mistakes.map((m) => m.toJson()).toList()),
    );
  }

  int _computeNextStreak(
    DateTime? lastPracticeDate,
    DateTime now,
    int currentStreak,
  ) {
    if (lastPracticeDate == null) {
      return currentStreak > 0 ? currentStreak : 1;
    }
    final lastDay = DateTime(
      lastPracticeDate.year,
      lastPracticeDate.month,
      lastPracticeDate.day,
    );
    final today = DateTime(now.year, now.month, now.day);
    final diffDays = today.difference(lastDay).inDays;
    if (diffDays <= 0) {
      return currentStreak > 0 ? currentStreak : 1;
    }
    if (diffDays == 1) {
      return currentStreak + 1;
    }
    return 1;
  }
}

/// Hybrid repository that keeps fast local storage as primary offline cache
/// and mirrors writes/reads to Firebase Cloud Firestore when initialized.
class FirestoreProgressRepository implements ProgressRepository {
  FirestoreProgressRepository({
    required this.userId,
    LocalProgressRepository? localCache,
  }) : _local = localCache ?? LocalProgressRepository();

  final String userId;
  final LocalProgressRepository _local;

  @override
  bool get isCloudSyncActive => Firebase.apps.isNotEmpty;

  DocumentReference<Map<String, dynamic>> get _userDoc => FirebaseFirestore
      .instance
      .collection(AppConfig.firestoreUsersCollection)
      .doc(userId);

  CollectionReference<Map<String, dynamic>> get _mistakesRef =>
      _userDoc.collection(AppConfig.firestoreMistakesSubcollection);

  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _userDoc.collection(AppConfig.firestoreSessionsSubcollection);

  @override
  Future<ProgressStats> loadStats({int? dailyGoalMinutes}) async {
    final cached = await _local.loadStats(dailyGoalMinutes: dailyGoalMinutes);
    if (!isCloudSyncActive) {
      return cached;
    }
    try {
      final snapshot = await _userDoc.get();
      if (!snapshot.exists || snapshot.data() == null) {
        await _userDoc.set(cached.toJson(), SetOptions(merge: true));
        return cached;
      }
      final remote = ProgressStats.fromJson(snapshot.data()!);
      if (dailyGoalMinutes != null &&
          remote.dailyGoalMinutes != dailyGoalMinutes) {
        return remote.copyWith(dailyGoalMinutes: dailyGoalMinutes);
      }
      return remote;
    } catch (error) {
      debugPrint('Firestore loadStats fallback to local: $error');
      return cached;
    }
  }

  @override
  Future<List<MistakeRecord>> loadMistakes() async {
    final cached = await _local.loadMistakes();
    if (!isCloudSyncActive) {
      return cached;
    }
    try {
      final snapshot = await _mistakesRef
          .orderBy('createdAt', descending: true)
          .get();
      if (snapshot.docs.isEmpty) {
        return cached;
      }
      return snapshot.docs
          .map((doc) => MistakeRecord.fromJson(doc.data()))
          .toList();
    } catch (error) {
      debugPrint('Firestore loadMistakes fallback to local: $error');
      return cached;
    }
  }

  @override
  Future<ProgressStats> recordSession(
    CallSessionSummary summary, {
    required int dailyGoalMinutes,
  }) async {
    final updated = await _local.recordSession(
      summary,
      dailyGoalMinutes: dailyGoalMinutes,
    );
    if (!isCloudSyncActive) {
      return updated;
    }
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.set(_userDoc, updated.toJson(), SetOptions(merge: true));
      batch.set(_sessionsRef.doc(summary.sessionId), summary.toJson());
      for (final mistake in summary.newMistakes) {
        batch.set(
          _mistakesRef.doc(mistake.id),
          mistake.toJson(),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    } catch (error) {
      debugPrint('Firestore recordSession fallback to local: $error');
    }
    return updated;
  }

  @override
  Future<List<MistakeRecord>> markMistakeFixed(String mistakeId) async {
    final updated = await _local.markMistakeFixed(mistakeId);
    if (isCloudSyncActive) {
      try {
        await _mistakesRef.doc(mistakeId).set(
          <String, dynamic>{'isFixed': true},
          SetOptions(merge: true),
        );
      } catch (error) {
        debugPrint('Firestore markMistakeFixed failed: $error');
      }
    }
    return updated;
  }

  @override
  Future<void> deleteMistake(String mistakeId) async {
    await _local.deleteMistake(mistakeId);
    if (isCloudSyncActive) {
      try {
        await _mistakesRef.doc(mistakeId).delete();
      } catch (error) {
        debugPrint('Firestore deleteMistake failed: $error');
      }
    }
  }

  @override
  Future<void> resetToSeedData({required int dailyGoalMinutes}) async {
    await _local.resetToSeedData(dailyGoalMinutes: dailyGoalMinutes);
    if (isCloudSyncActive) {
      try {
        final seedStats = SeedData.initialStats().copyWith(
          dailyGoalMinutes: dailyGoalMinutes,
        );
        await _userDoc.set(seedStats.toJson(), SetOptions(merge: true));
      } catch (error) {
        debugPrint('Firestore reset failed: $error');
      }
    }
  }
}
