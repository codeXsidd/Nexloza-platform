import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/supabase_provider.dart';
import '../../data/ai_repository.dart';

enum AiProviderType {
  grok;

  String get displayName => switch (this) {
    AiProviderType.grok => 'Grok (xAI)',
  };

  String get key => switch (this) {
    AiProviderType.grok => 'grok',
  };
}

enum AiProviderStatus {
  notConfigured,
  validating,
  active,
  invalid,
  error,
  rateLimited,
  unavailable;

  String get displayName => switch (this) {
    notConfigured => 'Not Configured',
    validating => 'Validating...',
    active => 'Active',
    invalid => 'Invalid Key',
    error => 'Error',
    rateLimited => 'Rate Limited',
    unavailable => 'Unavailable',
  };

  bool get isUsable => this == active;
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<dynamic>? blocks;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.blocks,
  }) : timestamp = timestamp ?? DateTime.now();
}

class AiChatState {
  final List<ChatMessage> messages;
  final String? conversationId;
  final String? projectId;
  final String? deviceId;
  final String contextType;
  final AiProviderType provider;
  final AiProviderStatus providerStatus;
  final bool isSending;
  final String? error;
  final List<String> suggestedPrompts;

  const AiChatState({
    this.messages = const [],
    this.conversationId,
    this.projectId,
    this.deviceId,
    this.contextType = 'general',
    this.provider = AiProviderType.grok,
    this.providerStatus = AiProviderStatus.notConfigured,
    this.isSending = false,
    this.error,
    this.suggestedPrompts = const [],
  });

  AiChatState copyWith({
    List<ChatMessage>? messages,
    String? conversationId,
    String? projectId,
    String? deviceId,
    String? contextType,
    AiProviderType? provider,
    AiProviderStatus? providerStatus,
    bool? isSending,
    String? error,
    List<String>? suggestedPrompts,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      conversationId: conversationId ?? this.conversationId,
      projectId: projectId ?? this.projectId,
      deviceId: deviceId ?? this.deviceId,
      contextType: contextType ?? this.contextType,
      provider: provider ?? this.provider,
      providerStatus: providerStatus ?? this.providerStatus,
      isSending: isSending ?? this.isSending,
      error: error,
      suggestedPrompts: suggestedPrompts ?? this.suggestedPrompts,
    );
  }
}

List<String> _suggestedPromptsForContext(String contextType) {
  return switch (contextType) {
    'device' => [
      'Summarize this device\'s condition',
      'Show temperature trends',
      'Check sensor health',
      'Explain recent alarms for this device',
    ],
    'alarm' => [
      'Explain the latest critical alarm',
      'Show alarm patterns',
      'Which devices have repeated alarms?',
      'Summarize alarm escalation history',
    ],
    'telemetry' => [
      'Show temperature trends for this week',
      'Find anomalies in sensor data',
      'Compare power usage across devices',
      'Which sensors stopped reporting?',
    ],
    'automation' => [
      'Suggest an automation rule',
      'Explain this rule\'s logic',
      'Find conflicting rules',
      'Create a temperature-based fan control',
    ],
    'digitalTwin' => [
      'Why is the twin state out of sync?',
      'Show desired vs reported state',
      'Explain pending commands',
      'Check for stale attributes',
    ],
    _ => [
      'Summarize my project status',
      'Which devices are offline?',
      'Show active alarms',
      'What\'s my energy consumption trend?',
    ],
  };
}

class AiChatNotifier extends StateNotifier<AiChatState> {
  final AiRepository _repo;

  AiChatNotifier(this._repo)
    : super(
        AiChatState(suggestedPrompts: _suggestedPromptsForContext('general')),
      );

  void setProvider(AiProviderType provider) {
    state = state.copyWith(provider: provider);
  }

  void setProjectId(String? projectId) {
    state = state.copyWith(projectId: projectId);
  }

  void setContext({String? deviceId, String? contextType}) {
    final ctx = contextType ?? state.contextType;
    state = state.copyWith(
      deviceId: deviceId,
      contextType: ctx,
      suggestedPrompts: _suggestedPromptsForContext(ctx),
    );
  }

  void setProviderStatus(AiProviderStatus status) {
    state = state.copyWith(providerStatus: status);
  }

  void clearChat() {
    state = AiChatState(
      providerStatus: state.providerStatus,
      suggestedPrompts: _suggestedPromptsForContext(state.contextType),
      contextType: state.contextType,
      projectId: state.projectId,
      deviceId: state.deviceId,
    );
  }

  Future<void> loadConversation(String conversationId) async {
    final result = await _repo.getMessages(conversationId);
    result.when(
      success: (messages) {
        final chatMessages = messages
            .map(
              (m) => ChatMessage(
                text: m.content,
                isUser: m.role == 'user',
                timestamp: m.createdAt,
              ),
            )
            .toList();
        state = state.copyWith(
          messages: chatMessages,
          conversationId: conversationId,
        );
      },
      failure: (_) {},
    );
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || state.isSending) return;

    final userMsg = ChatMessage(text: text, isUser: true);
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isSending: true,
      error: null,
    );

    final result = await _repo.sendGrokMessage(
      message: text,
      conversationId: state.conversationId,
      projectId: state.projectId,
      deviceId: state.deviceId,
      contextType: state.contextType,
    );

    result.when(
      success: (data) {
        final content = data['content'] as String? ?? 'No response';
        final convId = data['conversation_id'] as String?;
        final blocks = data['blocks'] as List<dynamic>?;
        final assistantMsg = ChatMessage(
          text: content,
          isUser: false,
          blocks: blocks,
        );
        state = state.copyWith(
          messages: [...state.messages, assistantMsg],
          conversationId: convId ?? state.conversationId,
          isSending: false,
        );
      },
      failure: (f) {
        final errorMsg = ChatMessage(
          text: 'Error: ${f.message}',
          isUser: false,
        );
        state = state.copyWith(
          messages: [...state.messages, errorMsg],
          isSending: false,
          error: f.message,
        );
      },
    );
  }

  Future<void> retrySend() async {
    final lastUserIndex = state.messages.lastIndexWhere((m) => m.isUser);
    if (lastUserIndex == -1) return;
    final lastUserMsg = state.messages[lastUserIndex];

    final updated = List<ChatMessage>.from(state.messages);
    if (updated.length > lastUserIndex + 1) {
      updated.removeRange(lastUserIndex + 1, updated.length);
    }
    if (updated.isNotEmpty && updated.last.isUser) {
      updated.removeLast();
    }
    state = state.copyWith(messages: updated, error: null);

    await sendMessage(lastUserMsg.text);
  }

  void copyResponse(int messageIndex) {
    if (messageIndex >= 0 && messageIndex < state.messages.length) {
      final msg = state.messages[messageIndex];
      if (!msg.isUser) {
        Clipboard.setData(ClipboardData(text: msg.text));
      }
    }
  }
}

final aiChatProvider = StateNotifierProvider<AiChatNotifier, AiChatState>((
  ref,
) {
  return AiChatNotifier(ref.watch(aiRepositoryProvider));
});

final aiConversationsProvider = FutureProvider<List<AiConversation>>((
  ref,
) async {
  final repo = ref.watch(aiRepositoryProvider);
  final result = await repo.getConversations();
  return result.when(
    success: (data) => data,
    failure: (f) => throw Exception(f.message),
  );
});

final aiProviderStatusProvider = FutureProvider<AiProviderStatus>((ref) async {
  try {
    final client = ref.watch(supabaseClientProvider);
    final response = await client.functions.invoke(
      'ai-key-info',
      body: {'provider': 'grok'},
    );
    if (response.status == 200 && response.data != null) {
      final data = response.data as Map<String, dynamic>;
      if (data['is_configured'] == true) {
        return AiProviderStatus.active;
      }
    }
    return AiProviderStatus.notConfigured;
  } catch (_) {
    return AiProviderStatus.notConfigured;
  }
});
