import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Shared loud, clear on-device voice helper powered by `flutter_tts`.
/// Used for instant phrase replay and free on-device Kavya voice calls when
/// no `GEMINI_API_KEY` is configured yet.
class TtsHelper {
  TtsHelper({FlutterTts? tts}) : _tts = tts;

  FlutterTts? _tts;
  bool _initialized = false;
  bool _available = true;
  double _speechRate = 0.49;

  FlutterTts _instance() => _tts ??= FlutterTts();

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.32, 0.72);
    if (!_initialized || !_available) {
      return;
    }
    try {
      await _instance().setSpeechRate(_speechRate);
    } catch (_) {}
  }

  Future<void> initialize({
    VoidCallback? onStart,
    VoidCallback? onComplete,
    void Function(String message)? onError,
  }) async {
    if (!_available) {
      return;
    }
    try {
      final tts = _instance();
      if (!_initialized) {
        await tts.setVolume(1.0);
        await tts.setSpeechRate(_speechRate);
        await tts.setPitch(1.04);
        await tts.awaitSpeakCompletion(true);
        await _selectPreferredEnglishVoice(tts);
        _initialized = true;
      }
      if (onStart != null) {
        tts.setStartHandler(onStart);
      }
      if (onComplete != null) {
        tts.setCompletionHandler(onComplete);
      }
      if (onError != null) {
        tts.setErrorHandler((dynamic msg) => onError(msg?.toString() ?? 'TTS error'));
      }
    } catch (error) {
      _available = false;
      debugPrint('TTS unavailable: $error');
    }
  }

  Future<void> _selectPreferredEnglishVoice(FlutterTts tts) async {
    try {
      final rawLanguages = await tts.getLanguages;
      final langs = rawLanguages is List
          ? rawLanguages.map((e) => e.toString()).toSet()
          : const <String>{};

      if (langs.contains('en-IN')) {
        await tts.setLanguage('en-IN');
      } else if (langs.contains('en-GB')) {
        await tts.setLanguage('en-GB');
      } else {
        await tts.setLanguage('en-US');
      }

      // Prefer a natural-sounding female Indian/English voice if available.
      final rawVoices = await tts.getVoices;
      if (rawVoices is List) {
        Map<String, String>? picked;
        for (final entry in rawVoices) {
          if (entry is! Map) continue;
          final name = (entry['name'] ?? '').toString();
          final locale = (entry['locale'] ?? '').toString();
          final lower = name.toLowerCase();
          final isEnglish = locale.toLowerCase().startsWith('en-in') ||
              locale.toLowerCase().startsWith('en-us') ||
              locale.toLowerCase().startsWith('en-gb');
          final looksFemale = lower.contains('female') ||
              lower.contains('ene') ||
              lower.contains('en-in-x-ena') ||
              lower.contains('en-in-x-enc') ||
              lower.contains('samantha') ||
              lower.contains('karen') ||
              lower.contains('tessa');
          if (isEnglish && looksFemale) {
            picked = <String, String>{'name': name, 'locale': locale};
            if (locale.toLowerCase().startsWith('en-in')) {
              break;
            }
          }
        }
        if (picked != null) {
          await tts.setVoice(picked);
        }
      }
    } catch (error) {
      debugPrint('TTS voice selection skipped: $error');
    }
  }

  Future<void> speak(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty || !_available) {
      return;
    }
    try {
      await initialize();
      if (!_available) {
        return;
      }
      await _instance().stop();
      await _instance().speak(cleaned);
    } catch (error) {
      debugPrint('TTS speak error: $error');
    }
  }

  Future<void> stop() async {
    final tts = _tts;
    if (tts == null || !_available) {
      return;
    }
    try {
      await tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
  }
}
