import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../core/config/app_config.dart';
import '../core/utils/pcm_audio_utils.dart';

/// Streams incoming 24 kHz mono signed 16-bit PCM audio chunks through
/// `flutter_soloud` with instant buffer clearing for barge-in interruptions.
class SoLoudPlaybackService {
  AudioSource? _streamSource;
  SoundHandle? _streamHandle;
  AudioSource? _replaySource;
  SoundHandle? _replayHandle;
  bool _initialized = false;
  bool _available = true;

  bool get isReady => _initialized && _available;

  Future<void> initialize() async {
    if (_initialized || !_available) {
      return;
    }
    try {
      if (!SoLoud.instance.isInitialized) {
        // Use the device's native output sample rate/channels (e.g. 48 kHz
        // stereo on Android AAudio/OpenSL) so playback stays loud and clear.
        // SoLoud resamples incoming 24 kHz mono PCM chunks automatically.
        await SoLoud.instance.init();
      }
      SoLoud.instance.setGlobalVolume(1.0);
      _initialized = true;
    } catch (error) {
      // Safe fallback in headless tests / unsupported simulators.
      _available = false;
      debugPrint('SoLoud init unavailable: $error');
    }
  }

  Future<void> _ensureBufferStream() async {
    if (_streamSource != null) {
      return;
    }
    final source = SoLoud.instance.setBufferStream(
      sampleRate: AppConfig.outputSampleRateHz,
      channels: Channels.mono,
      format: BufferType.s16le,
      bufferingType: BufferingType.released,
      bufferingTimeNeeds: 0.08,
      maxBufferSizeDuration: const Duration(seconds: 60),
    );
    _streamSource = source;
    _streamHandle = await SoLoud.instance.play(source, volume: 1.0);
  }

  /// Feeds raw 24 kHz mono s16le PCM bytes into the low-latency playback ring.
  Future<void> feedPcmChunk(Uint8List pcmChunk) async {
    if (pcmChunk.isEmpty) {
      return;
    }
    await initialize();
    if (!isReady) {
      return;
    }
    try {
      await _ensureBufferStream();
      final source = _streamSource!;
      SoLoud.instance.addAudioDataStream(source, pcmChunk);
      if (_streamHandle == null ||
          !SoLoud.instance.getIsValidVoiceHandle(_streamHandle!)) {
        _streamHandle = await SoLoud.instance.play(source, volume: 1.0);
      }
    } catch (error) {
      debugPrint('SoLoud feed chunk error: $error');
      // Recover cleanly with a fresh stream on overflow/ended buffer.
      await clearAndStopImmediate();
    }
  }

  /// Immediately clears and stops the local playback buffer on barge-in
  /// (`serverContent.interrupted == true`).
  Future<void> clearAndStopImmediate() async {
    if (!isReady) {
      return;
    }
    try {
      if (_streamHandle != null) {
        if (SoLoud.instance.getIsValidVoiceHandle(_streamHandle!)) {
          await SoLoud.instance.stop(_streamHandle!);
        }
        _streamHandle = null;
      }
      if (_streamSource != null) {
        await SoLoud.instance.disposeSource(_streamSource!);
        _streamSource = null;
      }
    } catch (error) {
      debugPrint('SoLoud barge-in clear error: $error');
    }
  }

  /// Replays a saved 24 kHz mono s16le PCM clip.
  ///
  /// Uses `maxBufferSizeDuration` (with generous headroom) because SoLoud
  /// converts s16le samples internally to float32 (`4` bytes/sample).
  Future<void> playBufferedClip(Uint8List pcmBytes) async {
    if (pcmBytes.isEmpty) {
      return;
    }
    await initialize();
    if (!isReady) {
      return;
    }
    try {
      await stopReplay();
      final clipDuration = PcmAudioUtils.estimateDuration(
        pcmBytes.length,
        sampleRateHz: AppConfig.outputSampleRateHz,
      );
      final source = SoLoud.instance.setBufferStream(
        sampleRate: AppConfig.outputSampleRateHz,
        channels: Channels.mono,
        format: BufferType.s16le,
        bufferingType: BufferingType.preserved,
        bufferingTimeNeeds: 0.0,
        maxBufferSizeDuration: clipDuration + const Duration(seconds: 4),
      );
      SoLoud.instance.addAudioDataStream(source, pcmBytes);
      SoLoud.instance.setDataIsEnded(source);
      _replaySource = source;
      _replayHandle = await SoLoud.instance.play(source, volume: 1.0);
    } catch (error) {
      debugPrint('SoLoud replay error: $error');
    }
  }

  Future<void> stopReplay() async {
    if (!isReady) {
      return;
    }
    try {
      if (_replayHandle != null &&
          SoLoud.instance.getIsValidVoiceHandle(_replayHandle!)) {
        await SoLoud.instance.stop(_replayHandle!);
      }
      _replayHandle = null;
      if (_replaySource != null) {
        await SoLoud.instance.disposeSource(_replaySource!);
        _replaySource = null;
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    await clearAndStopImmediate();
    await stopReplay();
  }
}
