import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/voice_call/voice_call_bloc.dart';
import '../../bloc/voice_call/voice_call_event.dart';
import '../../bloc/voice_call/voice_call_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/pcm_audio_utils.dart';
import '../../data/models/conversation_turn.dart';
import '../../data/models/mistake_record.dart';
import '../../data/models/scenario.dart';
import '../../data/models/user_settings.dart';
import '../../data/repositories/progress_repository.dart';
import '../widgets/call_summary_sheet.dart';
import '../widgets/conversation_bubbles.dart';
import '../widgets/kavya_waveform_avatar.dart';

/// Screen 02: Full-screen Live Voice Practice & Correction call screen.
class LiveVoiceScreen extends StatefulWidget {
  const LiveVoiceScreen({
    super.key,
    required this.scenario,
    required this.settings,
    required this.progressRepository,
    required this.onCallFinished,
    required this.onOpenMistakesTab,
    this.onSettingsUpdated,
    this.focusMistake,
    this.blocOverride,
  });

  final PracticeScenario scenario;
  final UserSettings settings;
  final ProgressRepository progressRepository;
  final VoidCallback onCallFinished;
  final VoidCallback onOpenMistakesTab;
  final ValueChanged<UserSettings>? onSettingsUpdated;
  final MistakeRecord? focusMistake;
  final VoiceCallBloc? blocOverride;

  @override
  State<LiveVoiceScreen> createState() => _LiveVoiceScreenState();
}

class _LiveVoiceScreenState extends State<LiveVoiceScreen> {
  late final VoiceCallBloc _bloc;
  late final bool _ownsBloc;
  late UserSettings _currentSettings;
  final ScrollController _scrollController = ScrollController();
  bool _summaryShown = false;

  @override
  void initState() {
    super.initState();
    _currentSettings = widget.settings;
    if (widget.blocOverride != null) {
      _bloc = widget.blocOverride!;
      _ownsBloc = false;
    } else {
      _bloc = VoiceCallBloc(
        initialScenario: widget.scenario,
        initialTamilMode: widget.settings.tamilModeEnabled,
        progressRepository: widget.progressRepository,
      );
      _ownsBloc = true;
      _bloc.add(
        StartCallRequested(
          scenario: widget.scenario,
          settings: widget.settings,
          focusMistake: widget.focusMistake,
        ),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _showGeminiKeyDialog() async {
    final controller = TextEditingController(text: _currentSettings.geminiApiKey);
    final savedKey = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Connect Gemini Live Voice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Right now Kavya uses free on-device speech & speaker voice. Paste your Gemini API key to upgrade to ultra-natural real-time Gemini Live speech-to-speech:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key',
                hintText: 'AIza...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Use On-Device Voice'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Connect Live'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (savedKey != null && savedKey.isNotEmpty && mounted) {
      final updated = _currentSettings.copyWith(geminiApiKey: savedKey);
      setState(() => _currentSettings = updated);
      widget.onSettingsUpdated?.call(updated);
      _bloc.add(ReconnectWithNewSettingsRequested(updated));
    }
  }

  void _showSummaryModal(CallEnded state) {
    if (_summaryShown || !mounted) {
      return;
    }
    _summaryShown = true;
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CallSummarySheet(
        summary: state.summary,
        onViewProgress: () {
          Navigator.of(sheetContext).pop();
          widget.onCallFinished();
          Navigator.of(context).pop();
          widget.onOpenMistakesTab();
        },
        onDone: () {
          Navigator.of(sheetContext).pop();
          widget.onCallFinished();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showQuickTrySheet(VoiceCallState state) {
    final askController = TextEditingController();
    final options = widget.focusMistake != null
        ? <String>[
            widget.focusMistake!.youSaid,
            widget.focusMistake!.betterWay,
          ]
        : state.scenario.suggestedReplies;

    const askQuestions = <String>[
      'What is the difference between since and for?',
      'How should I introduce myself in an interview?',
      'How do I ask for leave politely?',
      'Speak slower please',
      'Tell me a joke',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Ask Kavya or Reply',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Speak directly into the mic, type any question below, or pick a quick prompt.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: askController,
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(
                          hintText: 'Ask anything (e.g. "say vs tell?")',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.surfaceSoft,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (value) {
                          final trimmed = value.trim();
                          if (trimmed.isNotEmpty) {
                            Navigator.of(sheetContext).pop();
                            _bloc.add(SendPracticePhraseRequested(trimmed));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        final trimmed = askController.text.trim();
                        if (trimmed.isNotEmpty) {
                          Navigator.of(sheetContext).pop();
                          _bloc.add(SendPracticePhraseRequested(trimmed));
                        }
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.send_rounded, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Ask Kavya a Question',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: askQuestions
                      .map(
                        (question) => ActionChip(
                          label: Text(
                            question,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          backgroundColor: AppColors.primarySoft,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _bloc.add(SendPracticePhraseRequested(question));
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sample Practice Replies',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                ...options.map(
                  (phrase) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _bloc.add(SendPracticePhraseRequested(phrase));
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.userBubble,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.userBubbleBorder),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.mic_none_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                phrase,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(askController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VoiceCallBloc>.value(
      value: _bloc,
      child: BlocConsumer<VoiceCallBloc, VoiceCallState>(
        listenWhen: (previous, current) =>
            previous.entries.length != current.entries.length ||
            current is CallEnded,
        listener: (context, state) {
          if (state is CallEnded) {
            _showSummaryModal(state);
          } else {
            _scrollToBottom();
          }
        },
        builder: (context, state) {
          final isConnecting = state is CallConnecting;
          final isSpeaking =
              state is Streaming && state.phase == StreamingPhase.speaking;
          final isListening =
              state is Streaming && state.phase == StreamingPhase.listening;
          final isInterrupted = state is Interrupted;

          final statusText = switch (state) {
            CallConnecting() => 'Connecting...',
            Interrupted() => 'Listening (barge-in)',
            CallEnded() => 'Call Ended',
            Streaming(phase: StreamingPhase.speaking) => 'Speaking...',
            Streaming(phase: StreamingPhase.listening) =>
              state.isMuted ? 'Mic muted' : 'Listening...',
          };

          final statusColor = isInterrupted
              ? AppColors.accentBlue
              : isSpeaking
              ? AppColors.primaryBright
              : isConnecting
              ? AppColors.amberDark
              : AppColors.primary;

          return Scaffold(
            backgroundColor: AppColors.surface,
            body: SafeArea(
              child: Column(
                children: <Widget>[
                  _CallTopBar(
                    scenarioTitle: state.scenario.title,
                    tamilModeEnabled: state.tamilModeEnabled,
                    isLiveConnected: !isConnecting && state is! CallEnded,
                    onBack: () {
                      if (state is CallEnded) {
                        Navigator.of(context).pop();
                      } else {
                        _bloc.add(const EndCallRequested());
                      }
                    },
                    onToggleTamilMode: () =>
                        _bloc.add(const ToggleTamilModeRequested()),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: <Widget>[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                            child: Column(
                              children: <Widget>[
                                KavyaWaveformAvatar(
                                  audioLevel: state.audioLevel,
                                  isSpeaking: isSpeaking,
                                  isListening: isListening && !state.isMuted,
                                  isInterrupted: isInterrupted,
                                  isConnecting: isConnecting,
                                  avatarSize: 92,
                                ),
                                const Text(
                                  'Kavya • AI English Partner',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            isSpeaking
                                                ? Icons.graphic_eq_rounded
                                                : isInterrupted
                                                ? Icons.flash_on_rounded
                                                : Icons.circle,
                                            size: isSpeaking || isInterrupted
                                                ? 13
                                                : 7,
                                            color: statusColor,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            statusText,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: statusColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      PcmAudioUtils.formatShortDuration(
                                        state.elapsed,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (state.isLiveGemini)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.emeraldSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Gemini Live • ${_currentSettings.liveModel}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  )
                                else
                                  InkWell(
                                    onTap: _showGeminiKeyDialog,
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.amberSoft,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 13,
                                            color: Color(0xFFB45309),
                                          ),
                                          SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              'On-Device Voice • Tap to connect Gemini Live',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF92400E),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (state.errorMessage != null) ...<Widget>[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.coralSoft,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.coralBorder,
                                      ),
                                    ),
                                    child: Text(
                                      state.errorMessage!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.coralDark,
                                      ),
                                    ),
                                  ),
                                ],
                                if (state.showHintBanner) ...<Widget>[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        const Text(
                                          'Speaking Hint',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          state.scenario.sampleHint,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (state.tamilModeEnabled) ...<Widget>[
                                          const SizedBox(height: 4),
                                          Text(
                                            state.scenario.sampleTamilHint,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (state.entries.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 18,
                              ),
                              child: Text(
                                isConnecting
                                    ? 'Opening live voice session with Kavya...'
                                    : 'Speak naturally into your microphone — Kavya is listening and will reply aloud.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                            sliver: SliverList.separated(
                              itemCount: state.entries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 11),
                              itemBuilder: (context, index) {
                                final entry = state.entries[index];
                                return switch (entry.kind) {
                                  ConversationEntryKind.user => UserSpeechBubble(
                                    entry: entry,
                                  ),
                                  ConversationEntryKind.betterWay =>
                                    entry.feedback != null
                                        ? BetterWayCard(
                                            feedback: entry.feedback!,
                                            showTamilTip: state.tamilModeEnabled,
                                          )
                                        : const SizedBox.shrink(),
                                  ConversationEntryKind.kavya =>
                                    KavyaReplyBubble(
                                      entry: entry,
                                      isReplaying:
                                          state.replayingEntryId == entry.id,
                                      onReplay: () => _bloc.add(
                                        ReplayEntryAudioRequested(entry.id),
                                      ),
                                    ),
                                };
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  _BottomCallControls(
                    activeHint: state.activeHint,
                    isMuted: state.isMuted,
                    isSpeaking: isSpeaking,
                    onTapSuggestion: () => _showQuickTrySheet(state),
                    onTapHint: () => _bloc.add(const HintRequested()),
                    onTapCenterMic: () {
                      if (isSpeaking) {
                        // Instant barge-in interruption!
                        _bloc.add(const ManualInterruptRequested());
                      } else {
                        _bloc.add(const ToggleMuteRequested());
                      }
                    },
                    onLongPressMic: () => _showQuickTrySheet(state),
                    onTapEnd: () => _bloc.add(const EndCallRequested()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CallTopBar extends StatelessWidget {
  const _CallTopBar({
    required this.scenarioTitle,
    required this.tamilModeEnabled,
    required this.isLiveConnected,
    required this.onBack,
    required this.onToggleTamilMode,
  });

  final String scenarioTitle;
  final bool tamilModeEnabled;
  final bool isLiveConnected;
  final VoidCallback onBack;
  final VoidCallback onToggleTamilMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
      child: Row(
        children: <Widget>[
          TextButton.icon(
            onPressed: onBack,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
            label: const Text(
              'Live Practice',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    scenarioTitle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLiveConnected
                        ? AppColors.emeraldBright
                        : AppColors.amber,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onToggleTamilMode,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: tamilModeEnabled
                    ? AppColors.bilingualToggleGradient
                    : null,
                color: tamilModeEnabled ? null : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Tamil + EN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: tamilModeEnabled
                      ? Colors.white
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomCallControls extends StatelessWidget {
  const _BottomCallControls({
    required this.activeHint,
    required this.isMuted,
    required this.isSpeaking,
    required this.onTapSuggestion,
    required this.onTapHint,
    required this.onTapCenterMic,
    required this.onLongPressMic,
    required this.onTapEnd,
  });

  final String activeHint;
  final bool isMuted;
  final bool isSpeaking;
  final VoidCallback onTapSuggestion;
  final VoidCallback onTapHint;
  final VoidCallback onTapCenterMic;
  final VoidCallback onLongPressMic;
  final VoidCallback onTapEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          InkWell(
            onTap: onTapSuggestion,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 15,
                    color: AppColors.amberDark,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      activeHint,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              _SideActionCircle(
                icon: Icons.lightbulb_rounded,
                label: 'Hint',
                background: AppColors.surfaceSoft,
                iconColor: AppColors.textSecondary,
                onTap: onTapHint,
              ),
              GestureDetector(
                onTap: onTapCenterMic,
                onLongPress: onLongPressMic,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        gradient: isMuted
                            ? null
                            : AppColors.micButtonGradient,
                        color: isMuted ? AppColors.textMuted : null,
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: (isMuted
                                    ? AppColors.textMuted
                                    : AppColors.primary)
                                .withValues(alpha: 0.34),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        isSpeaking
                            ? Icons.pan_tool_rounded
                            : isMuted
                            ? Icons.mic_off_rounded
                            : Icons.mic_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSpeaking
                          ? 'Interrupt'
                          : isMuted
                          ? 'Tap to Speak'
                          : 'Listening',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              _SideActionCircle(
                icon: Icons.call_end_rounded,
                label: 'End',
                background: AppColors.coral,
                iconColor: Colors.white,
                onTap: onTapEnd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideActionCircle extends StatelessWidget {
  const _SideActionCircle({
    required this.icon,
    required this.label,
    required this.background,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
