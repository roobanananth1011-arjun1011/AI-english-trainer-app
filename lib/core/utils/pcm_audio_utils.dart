import 'dart:math' as math;
import 'dart:typed_data';

/// Helpers for 16-bit little-endian Linear PCM audio chunks.
class PcmAudioUtils {
  const PcmAudioUtils._();

  /// Computes normalized RMS energy in `[0.0, 1.0]` for a signed 16-bit
  /// little-endian PCM buffer so the avatar waveform responds smoothly to
  /// live microphone and Gemini playback audio levels.
  static double computeRmsLevel(Uint8List pcmBytes) {
    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) {
      return 0.0;
    }

    final byteData = ByteData.sublistView(pcmBytes);
    var sumSquares = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      final sample = byteData.getInt16(i * 2, Endian.little) / 32768.0;
      sumSquares += sample * sample;
    }

    final rms = math.sqrt(sumSquares / sampleCount);
    // Boost typical conversational speech levels gently for expressive visuals.
    return (rms * 3.6).clamp(0.0, 1.0);
  }

  /// Estimates playback duration for mono signed 16-bit PCM bytes.
  static Duration estimateDuration(
    int byteLength, {
    required int sampleRateHz,
    int channels = 1,
  }) {
    if (byteLength <= 0 || sampleRateHz <= 0 || channels <= 0) {
      return Duration.zero;
    }
    final bytesPerSecond = sampleRateHz * channels * 2;
    final milliseconds = (byteLength * 1000 / bytesPerSecond).round();
    return Duration(milliseconds: milliseconds);
  }

  /// Formats a duration as `m:ss` (e.g. `0:04`).
  static String formatShortDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 3599);
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Combines multiple PCM chunks into a single contiguous byte array.
  static Uint8List concatChunks(List<Uint8List> chunks) {
    if (chunks.isEmpty) {
      return Uint8List(0);
    }
    var totalLength = 0;
    for (final chunk in chunks) {
      totalLength += chunk.length;
    }
    final builder = BytesBuilder(copy: false);
    for (final chunk in chunks) {
      builder.add(chunk);
    }
    final merged = builder.takeBytes();
    assert(merged.length == totalLength);
    return merged;
  }

  /// Synthesizes a gentle soft sine-wave chime cue in 24 kHz mono PCM16
  /// for demo/replay feedback when live WebSocket audio isn't available.
  static Uint8List generateWarmTonePcm({
    required int sampleRateHz,
    Duration duration = const Duration(milliseconds: 900),
    double baseFrequencyHz = 330.0,
  }) {
    final sampleCount =
        (sampleRateHz * duration.inMilliseconds / 1000.0).round();
    final bytes = Uint8List(sampleCount * 2);
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i < sampleCount; i++) {
      final t = i / sampleRateHz;
      final env = math.sin(math.pi * i / sampleCount).clamp(0.0, 1.0);
      final chord =
          0.55 * math.sin(2 * math.pi * baseFrequencyHz * t) +
          0.30 * math.sin(2 * math.pi * (baseFrequencyHz * 1.25) * t) +
          0.15 * math.sin(2 * math.pi * (baseFrequencyHz * 1.5) * t);
      final sample = (chord * env * 0.16 * 32767).round().clamp(-32768, 32767);
      data.setInt16(i * 2, sample, Endian.little);
    }
    return bytes;
  }
}
