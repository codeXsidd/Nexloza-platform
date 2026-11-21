import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/voice/speech_service.dart';
import '../../../../theme/app_spacing.dart';
import '../providers/voice_control_provider.dart';

class VoiceControlScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String userId;

  const VoiceControlScreen({
    super.key,
    required this.projectId,
    required this.userId,
  });

  @override
  ConsumerState<VoiceControlScreen> createState() => _VoiceControlScreenState();
}

class _VoiceControlScreenState extends ConsumerState<VoiceControlScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(voiceControlProvider.notifier)
          .initialize(
            projectId: widget.projectId,
            userId: widget.userId,
            capabilities: [],
          );
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final voiceState = ref.watch(voiceControlProvider);

    ref.listen<VoiceControlState>(voiceControlProvider, (prev, next) {
      if ((prev?.messages.length ?? 0) < next.messages.length) {
        _scrollToBottom();
      }
      if (next.speechStatus == SpeechStatus.listening) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
        _pulseController.reset();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Control'),
        actions: [
          if (!voiceState.micPermissionGranted)
            IconButton(
              icon: const Icon(Icons.mic_off),
              tooltip: 'Microphone permission required',
              onPressed: () {
                ref
                    .read(voiceControlProvider.notifier)
                    .initialize(
                      projectId: widget.projectId,
                      userId: widget.userId,
                      capabilities: [],
                    );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: voiceState.messages.isEmpty
                ? _buildEmptyState(theme)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: voiceState.messages.length,
                    itemBuilder: (context, index) {
                      final msg = voiceState.messages[index];
                      return _MessageBubble(
                        text: msg.text,
                        isUser: msg.isUser,
                        theme: theme,
                      );
                    },
                  ),
          ),
          if (voiceState.partialTranscript.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              color: theme.colorScheme.surfaceContainerHighest,
              child: Text(
                voiceState.partialTranscript,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (voiceState.isProcessing) const LinearProgressIndicator(),
          _buildBottomBar(theme, voiceState),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.mic_none_rounded,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Tap the microphone to start',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Say "help" to see available commands',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ThemeData theme, VoiceControlState voiceState) {
    final isListening = voiceState.speechStatus == SpeechStatus.listening;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isListening)
              TextButton(
                onPressed: () {
                  ref.read(voiceControlProvider.notifier).cancelListening();
                },
                child: const Text('Cancel'),
              ),
            const SizedBox(width: AppSpacing.md),
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final scale = isListening
                    ? 1.0 + (_pulseController.value * 0.15)
                    : 1.0;
                return Transform.scale(scale: scale, child: child);
              },
              child: SizedBox(
                width: 72,
                height: 72,
                child: FloatingActionButton.large(
                  heroTag: 'voice_mic',
                  backgroundColor: isListening
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                  foregroundColor: isListening
                      ? theme.colorScheme.onError
                      : theme.colorScheme.onPrimary,
                  onPressed: voiceState.micPermissionGranted
                      ? () {
                          if (isListening) {
                            ref
                                .read(voiceControlProvider.notifier)
                                .stopListening();
                          } else {
                            ref
                                .read(voiceControlProvider.notifier)
                                .startListening();
                          }
                        }
                      : null,
                  child: Icon(
                    isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 32,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            if (isListening)
              const SizedBox(width: 72)
            else
              const SizedBox(width: 72),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final ThemeData theme;

  const _MessageBubble({
    required this.text,
    required this.isUser,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser
                ? const Radius.circular(16)
                : const Radius.circular(4),
            bottomRight: isUser
                ? const Radius.circular(4)
                : const Radius.circular(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Icon(
                Icons.smart_toy_outlined,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (isUser) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.mic,
                size: 14,
                color: theme.colorScheme.onPrimaryContainer.withValues(
                  alpha: 0.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
