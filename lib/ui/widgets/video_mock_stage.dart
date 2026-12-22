import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/resume_models.dart';
import 'kavya_waveform_avatar.dart';

/// Zoom/Meet-style AI Video Mock stage featuring:
/// - **Interviewer stage** (Kavya animated waveform avatar + live status)
/// - **Floating front-camera self-preview PiP** (`enableAudio: false` so it
///   never conflicts with `speech_to_text` mic capture!)
/// - **Lifecycle-safe camera control** via [AppLifecycleListener] (releases
///   camera on background, resumes cleanly on foreground)
/// - **Graceful fallback** when camera is off, denied, or unavailable
/// - **Live question & user-speech caption overlays**
class VideoMockStage extends StatefulWidget {
  const VideoMockStage({
    super.key,
    required this.candidateName,
    required this.detectedRole,
    required this.currentQuestion,
    required this.questionIndex,
    required this.totalQuestions,
    required this.audioLevel,
    required this.isSpeaking,
    required this.isListening,
    required this.isMuted,
    required this.isCameraEnabled,
    required this.cameraFlipToken,
    required this.liveUserSpeech,
    required this.elapsedLabel,
    this.lastTurnScore,
    this.lastTurnReaction,
    this.onToggleCamera,
  });

  final String candidateName;
  final String detectedRole;
  final ResumeInterviewQuestion currentQuestion;
  final int questionIndex;
  final int totalQuestions;
  final double audioLevel;
  final bool isSpeaking;
  final bool isListening;
  final bool isMuted;
  final bool isCameraEnabled;
  final int cameraFlipToken;
  final String liveUserSpeech;
  final String elapsedLabel;
  final int? lastTurnScore;
  final String? lastTurnReaction;
  final VoidCallback? onToggleCamera;

  @override
  State<VideoMockStage> createState() => _VideoMockStageState();
}

class _VideoMockStageState extends State<VideoMockStage> {
  CameraController? _controller;
  List<CameraDescription> _cameras = const <CameraDescription>[];
  AppLifecycleListener? _lifecycleListener;

  bool _useFrontCamera = true;
  bool _isInitializing = false;
  bool _expandedPip = false;
  bool _disposed = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: _releaseCameraForBackground,
      onInactive: _releaseCameraForBackground,
      onResume: _resumeCameraIfNeeded,
    );
    if (widget.isCameraEnabled) {
      unawaited(_initCamera());
    }
  }

  @override
  void didUpdateWidget(covariant VideoMockStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isCameraEnabled != oldWidget.isCameraEnabled) {
      if (widget.isCameraEnabled) {
        unawaited(_initCamera());
      } else {
        unawaited(_disposeController());
      }
    } else if (widget.cameraFlipToken != oldWidget.cameraFlipToken &&
        widget.isCameraEnabled) {
      _useFrontCamera = !_useFrontCamera;
      unawaited(_initCamera());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycleListener?.dispose();
    final ctrl = _controller;
    _controller = null;
    if (ctrl != null) {
      unawaited(ctrl.dispose());
    }
    super.dispose();
  }

  void _releaseCameraForBackground() {
    if (_controller != null) {
      unawaited(_disposeController());
    }
  }

  void _resumeCameraIfNeeded() {
    if (!_disposed && widget.isCameraEnabled && _controller == null) {
      unawaited(_initCamera());
    }
  }

  Future<void> _disposeController() async {
    final ctrl = _controller;
    _controller = null;
    if (mounted) {
      setState(() {});
    }
    if (ctrl != null) {
      try {
        await ctrl.dispose();
      } catch (_) {}
    }
  }

  Future<void> _initCamera() async {
    if (_disposed || _isInitializing) return;
    _isInitializing = true;
    if (mounted) {
      setState(() => _cameraError = null);
    }

    await _disposeController();

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        if (mounted && !_disposed) {
          setState(() => _cameraError = 'No camera detected');
        }
        return;
      }

      final targetLens = _useFrontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final selected = _cameras.firstWhere(
        (c) => c.lensDirection == targetLens,
        orElse: () => _cameras.first,
      );

      // IMPORTANT: enableAudio MUST remain false so speech_to_text owns the mic!
      final ctrl = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await ctrl.initialize();
      if (_disposed || !widget.isCameraEnabled) {
        await ctrl.dispose();
        return;
      }
      _controller = ctrl;
      if (mounted) {
        setState(() => _cameraError = null);
      }
    } on MissingPluginException {
      if (mounted && !_disposed) {
        setState(() => _cameraError = 'Camera unavailable');
      }
    } on CameraException catch (e) {
      if (mounted && !_disposed) {
        setState(
          () => _cameraError = e.code.contains('Denied')
              ? 'Camera permission denied'
              : 'Camera unavailable',
        );
      }
    } catch (_) {
      if (mounted && !_disposed) {
        setState(() => _cameraError = 'Camera unavailable');
      }
    } finally {
      _isInitializing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.currentQuestion;
    final ctrl = _controller;
    final hasLivePreview =
        widget.isCameraEnabled && ctrl != null && ctrl.value.isInitialized;
    final pipWidth = _expandedPip ? 148.0 : 108.0;
    final pipHeight = _expandedPip ? 198.0 : 144.0;
    final initial = widget.candidateName.trim().isNotEmpty
        ? widget.candidateName.trim()[0].toUpperCase()
        : 'Y';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1020),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        gradient: RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.95,
          colors: <Color>[
            widget.isSpeaking
                ? const Color(0xFF281D6B)
                : const Color(0xFF151C36),
            const Color(0xFF0B1020),
          ],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          // Center AI Interviewer stage
          Positioned.fill(
            bottom: 136,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                KavyaWaveformAvatar(
                  audioLevel: widget.audioLevel,
                  isSpeaking: widget.isSpeaking,
                  isListening: widget.isListening && !widget.isMuted,
                  isInterrupted: false,
                  isConnecting: false,
                  avatarSize: 104,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kavya • Senior Interviewer',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.isSpeaking
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : widget.isMuted
                        ? Colors.white.withValues(alpha: 0.12)
                        : AppColors.emerald.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.isSpeaking
                        ? 'Speaking...'
                        : widget.isMuted
                        ? 'Mic Muted'
                        : 'Listening to you...',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Top-left live indicator
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE • ${widget.elapsedLabel}',
                    style: const TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Floating Self-View Camera PiP (top-right)
          Positioned(
            top: 12,
            right: 12,
            child: GestureDetector(
              onTap: () => setState(() => _expandedPip = !_expandedPip),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: pipWidth,
                height: pipHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF171E33),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasLivePreview
                        ? AppColors.emeraldBright.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.22),
                    width: 1.6,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (hasLivePreview)
                      FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: ctrl.value.previewSize?.height ?? 3,
                          height: ctrl.value.previewSize?.width ?? 4,
                          child: CameraPreview(ctrl),
                        ),
                      )
                    else
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.55,
                            ),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              !widget.isCameraEnabled
                                  ? 'Camera Off'
                                  : (_cameraError ?? 'Starting...'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 9.8,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ),
                        ],
                      ),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      right: 6,
                      child: Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'You',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: hasLivePreview
                                    ? AppColors.emeraldBright
                                    : Colors.white,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (widget.isMuted)
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppColors.coral.withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.mic_off_rounded,
                                size: 10,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Caption Overlay (Last turn score + Interviewer question + live user subtitle)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.lastTurnScore != null) ...<Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (widget.lastTurnScore! >= 8
                                ? AppColors.emerald
                                : AppColors.amberDark)
                            .withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Last Turn: ${widget.lastTurnScore}/10 • ${widget.lastTurnReaction ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: q.category == 'Follow-Up Probe'
                                    ? AppColors.amberDark
                                    : AppColors.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Q${widget.questionIndex + 1}/${widget.totalQuestions} • ${q.category}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.detectedRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF94A3B8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        q.question,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.6,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      if (widget.liveUserSpeech.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          'You: "${widget.liveUserSpeech}"',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.4,
                            color: AppColors.emeraldBright,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
