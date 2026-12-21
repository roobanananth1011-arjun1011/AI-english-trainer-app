import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import 'avatar_image.dart';

/// Centered Kavya portrait surrounded by ambient concentric waveform rings
/// driven by live WebSocket PCM RMS audio levels (Screen 02 Avatar Zone).
class KavyaWaveformAvatar extends StatefulWidget {
  const KavyaWaveformAvatar({
    super.key,
    required this.audioLevel,
    required this.isSpeaking,
    required this.isListening,
    required this.isInterrupted,
    required this.isConnecting,
    this.avatarSize = 96,
  });

  final double audioLevel;
  final bool isSpeaking;
  final bool isListening;
  final bool isInterrupted;
  final bool isConnecting;
  final double avatarSize;

  @override
  State<KavyaWaveformAvatar> createState() => _KavyaWaveformAvatarState();
}

class _KavyaWaveformAvatarState extends State<KavyaWaveformAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringBaseColor = widget.isInterrupted
        ? AppColors.accentBlue
        : widget.isSpeaking
        ? AppColors.primaryBright
        : widget.isConnecting
        ? AppColors.amber
        : AppColors.primary;

    final haloExtent = widget.avatarSize + 86;

    return SizedBox(
      width: haloExtent,
      height: haloExtent,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final phase = _pulseController.value * 2 * math.pi;
          final energy = widget.audioLevel.clamp(0.06, 1.0);
          return CustomPaint(
            painter: _ConcentricWaveformPainter(
              phase: phase,
              energy: energy,
              color: ringBaseColor,
              baseRadius: widget.avatarSize / 2,
              active: widget.isSpeaking || widget.isListening,
              interrupted: widget.isInterrupted,
            ),
            child: Center(child: child),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: ringBaseColor.withValues(alpha: 0.24),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: AvatarImage(
            assetPath: AppConfig.kavyaAvatarAsset,
            size: widget.avatarSize,
            fallbackLabel: 'K',
            borderColor: Colors.white,
            borderWidth: 3.5,
          ),
        ),
      ),
    );
  }
}

class _ConcentricWaveformPainter extends CustomPainter {
  const _ConcentricWaveformPainter({
    required this.phase,
    required this.energy,
    required this.color,
    required this.baseRadius,
    required this.active,
    required this.interrupted,
  });

  final double phase;
  final double energy;
  final Color color;
  final double baseRadius;
  final bool active;
  final bool interrupted;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Three soft concentric breathing rings matching Screen 02 mockup.
    final ringSpecs = <(double gap, double alpha, double wobble)>[
      (12, 0.22, 5.0),
      (25, 0.14, 9.0),
      (38, 0.08, 12.0),
    ];

    for (var i = 0; i < ringSpecs.length; i++) {
      final (gap, alpha, wobble) = ringSpecs[i];
      final breathing = math.sin(phase + i * 1.1) * (active ? wobble * energy : 2.0);
      final radius = baseRadius + gap + breathing;

      final fillPaint = Paint()
        ..color = color.withValues(alpha: alpha * (0.7 + energy * 0.6))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, fillPaint);

      final strokePaint = Paint()
        ..color = color.withValues(alpha: alpha * 1.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = interrupted ? 2.0 : 1.1;
      canvas.drawCircle(center, radius, strokePaint);
    }

    // Subtle radial equalizer ticks when actively listening or speaking.
    if (active) {
      const tickCount = 36;
      final tickPaint = Paint()
        ..color = color.withValues(alpha: 0.42)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      for (var i = 0; i < tickCount; i++) {
        final angle = (2 * math.pi / tickCount) * i;
        final wave = (math.sin(angle * 4 + phase * 2) + 1) / 2;
        final length = 3.0 + wave * energy * 10.0;
        final startR = baseRadius + 6.5;
        final endR = startR + length;
        final start = Offset(
          center.dx + math.cos(angle) * startR,
          center.dy + math.sin(angle) * startR,
        );
        final end = Offset(
          center.dx + math.cos(angle) * endR,
          center.dy + math.sin(angle) * endR,
        );
        canvas.drawLine(start, end, tickPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricWaveformPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.energy != energy ||
        oldDelegate.color != color ||
        oldDelegate.active != active ||
        oldDelegate.interrupted != interrupted;
  }
}
