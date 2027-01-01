import '../../features/ai_assistant/presentation/providers/ai_provider.dart';

export '../../features/ai_assistant/presentation/providers/ai_provider.dart'
    show AiProviderType, AiProviderStatus;

class GrokModelConfig {
  final String modelId;
  final String displayName;
  final int maxContextTokens;
  final int maxOutputTokens;
  final bool supportsStreaming;
  final bool supportsFunctionCalling;

  const GrokModelConfig({
    this.modelId = 'grok-3',
    this.displayName = 'Grok 3',
    this.maxContextTokens = 131072,
    this.maxOutputTokens = 131072,
    this.supportsStreaming = true,
    this.supportsFunctionCalling = true,
  });

  Map<String, dynamic> toJson() => {
    'model_id': modelId,
    'display_name': displayName,
    'max_context_tokens': maxContextTokens,
    'max_output_tokens': maxOutputTokens,
    'supports_streaming': supportsStreaming,
    'supports_function_calling': supportsFunctionCalling,
  };
}

class AiProviderConfig {
  final AiProviderType provider;
  final String apiEndpoint;
  final GrokModelConfig model;
  final int requestTimeoutSeconds;
  final int maxRetries;
  final int retryDelayMs;

  const AiProviderConfig({
    this.provider = AiProviderType.grok,
    this.apiEndpoint = 'https://api.x.ai/v1',
    this.model = const GrokModelConfig(),
    this.requestTimeoutSeconds = 60,
    this.maxRetries = 3,
    this.retryDelayMs = 1000,
  });

  factory AiProviderConfig.defaultGrok() => const AiProviderConfig();

  Map<String, dynamic> toJson() => {
    'provider': provider.name,
    'api_endpoint': apiEndpoint,
    'model': model.toJson(),
    'request_timeout_seconds': requestTimeoutSeconds,
    'max_retries': maxRetries,
    'retry_delay_ms': retryDelayMs,
  };
}
