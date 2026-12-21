import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../core/config/app_config.dart';

/// Captures microphone audio as Linear PCM 16-bit, 16,000 Hz mono chunks
/// with hardware echo cancellation, noise suppression, and speakerphone routing.
class MicCaptureService {
  MicCaptureService({AudioRecorder? recorder}) : _recorder = recorder;

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _subscription;
  bool _isCapturing = false;

  AudioRecorder _instance() => _recorder ??= AudioRecorder();

  bool get isCapturing => _isCapturing;

  Future<bool> hasPermission() async {
    try {
      return await _instance().hasPermission();
    } catch (error) {
      debugPrint('Mic permission check error: $error');
      return false;
    }
  }

  Future<Stream<Uint8List>?> startPcmStream({
    bool echoCancellation = true,
    bool noiseSuppression = true,
    required void Function(Uint8List pcmChunk) onChunk,
    void Function(Object error)? onError,
  }) async {
    try {
      final granted = await hasPermission();
      if (!granted) {
        return null;
      }

      if (_isCapturing) {
        await stop();
      }

      final config = RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: AppConfig.inputSampleRateHz,
        numChannels: AppConfig.inputChannels,
        echoCancel: echoCancellation,
        noiseSuppress: noiseSuppression,
        autoGain: true,
        androidConfig: const AndroidRecordConfig(
          audioSource: AndroidAudioSource.voiceCommunication,
          speakerphone: true,
          audioManagerMode: AudioManagerMode.modeInCommunication,
          manageBluetooth: true,
        ),
      );

      final stream = await _instance().startStream(config);
      _isCapturing = true;

      _subscription = stream.listen(
        onChunk,
        onError: (Object error) {
          debugPrint('Mic stream error: $error');
          onError?.call(error);
        },
        cancelOnError: false,
      );
      return stream;
    } catch (error) {
      debugPrint('Failed to start PCM mic stream: $error');
      onError?.call(error);
      return null;
    }
  }

  Future<void> stop() async {
    _isCapturing = false;
    await _subscription?.cancel();
    _subscription = null;
    final recorder = _recorder;
    if (recorder == null) {
      return;
    }
    try {
      if (await recorder.isRecording()) {
        await recorder.stop();
      }
    } catch (error) {
      debugPrint('Mic stop error: $error');
    }
  }

  Future<void> dispose() async {
    await stop();
    final recorder = _recorder;
    _recorder = null;
    if (recorder == null) {
      return;
    }
    try {
      await recorder.dispose();
    } catch (_) {}
  }
}
