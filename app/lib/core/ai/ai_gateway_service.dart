import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/providers/supabase_provider.dart';
import '../../shared/models/result.dart';
import '../errors/failures.dart';

enum AiContextType {
  general,
  device,
  alarm,
  telemetry,
  automation,
  digitalTwin;

  String get displayName => switch (this) {
    general => 'General',
    device => 'Device',
    alarm => 'Alarm',
    telemetry => 'Telemetry',
    automation => 'Automation',
    digitalTwin => 'Digital Twin',
  };
}

class AiRequest {
  final String? conversationId;
  final String message;
  final String organizationId;
  final String projectId;
  final String? deviceId;
  final AiContextType contextType;
  final Map<String, dynamic>? metadata;

  const AiRequest({
    this.conversationId,
    required this.message,
    required this.organizationId,
    required this.projectId,
    this.deviceId,
    this.contextType = AiContextType.general,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
    if (conversationId != null) 'conversation_id': conversationId,
    'message': message,
    'organization_id': organizationId,
    'project_id': projectId,
    if (deviceId != null) 'device_id': deviceId,
    'context_type': contextType.name,
    if (metadata != null) 'metadata': metadata,
  };
}

sealed class AiResponseBlock {
  const AiResponseBlock();

  factory AiResponseBlock.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? 'text';
    return switch (type) {
      'text' => TextBlock(text: json['text'] as String? ?? ''),
      'metric' => MetricBlock(
        label: json['label'] as String? ?? '',
        value: json['value']?.toString() ?? '',
        unit: json['unit'] as String?,
        trend: json['trend'] as String?,
      ),
      'device_ref' => DeviceRefBlock(
        deviceId: json['device_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        status: json['status'] as String?,
      ),
      'alarm_ref' => AlarmRefBlock(
        alarmId: json['alarm_id'] as String? ?? '',
        severity: json['severity'] as String? ?? 'warning',
        title: json['title'] as String? ?? '',
      ),
      'chart_data' => ChartDataBlock(
        title: json['title'] as String? ?? '',
        dataPoints:
            (json['data_points'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            [],
        unit: json['unit'] as String?,
      ),
      'warning' => WarningBlock(message: json['message'] as String? ?? ''),
      'suggested_action' => SuggestedActionBlock(
        action: json['action'] as String? ?? '',
        description: json['description'] as String? ?? '',
        routeName: json['route_name'] as String?,
        params: json['params'] as Map<String, dynamic>?,
      ),
      'rule_preview' => RulePreviewBlock(
        nodes:
            (json['nodes'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            [],
        edges:
            (json['edges'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            [],
        description: json['description'] as String? ?? '',
      ),
      'data_source' => DataSourceBlock(
        source: json['source'] as String? ?? '',
        timeRange: json['time_range'] as String?,
        count: json['count'] as int?,
      ),
      _ => TextBlock(text: json['text'] as String? ?? json.toString()),
    };
  }
}

class TextBlock extends AiResponseBlock {
  final String text;
  const TextBlock({required this.text});
}

class MetricBlock extends AiResponseBlock {
  final String label;
  final String value;
  final String? unit;
  final String? trend;
  const MetricBlock({
    required this.label,
    required this.value,
    this.unit,
    this.trend,
  });
}

class DeviceRefBlock extends AiResponseBlock {
  final String deviceId;
  final String name;
  final String? status;
  const DeviceRefBlock({
    required this.deviceId,
    required this.name,
    this.status,
  });
}

class AlarmRefBlock extends AiResponseBlock {
  final String alarmId;
  final String severity;
  final String title;
  const AlarmRefBlock({
    required this.alarmId,
    required this.severity,
    required this.title,
  });
}

class ChartDataBlock extends AiResponseBlock {
  final String title;
  final List<Map<String, dynamic>> dataPoints;
  final String? unit;
  const ChartDataBlock({
    required this.title,
    required this.dataPoints,
    this.unit,
  });
}

class WarningBlock extends AiResponseBlock {
  final String message;
  const WarningBlock({required this.message});
}

class SuggestedActionBlock extends AiResponseBlock {
  final String action;
  final String description;
  final String? routeName;
  final Map<String, dynamic>? params;
  const SuggestedActionBlock({
    required this.action,
    required this.description,
    this.routeName,
    this.params,
  });
}

class RulePreviewBlock extends AiResponseBlock {
  final List<Map<String, dynamic>> nodes;
  final List<Map<String, dynamic>> edges;
  final String description;
  const RulePreviewBlock({
    required this.nodes,
    required this.edges,
    required this.description,
  });
}

class DataSourceBlock extends AiResponseBlock {
  final String source;
  final String? timeRange;
  final int? count;
  const DataSourceBlock({required this.source, this.timeRange, this.count});
}

class AiUsageInfo {
  final int? inputTokens;
  final int? outputTokens;
  final String? model;
  final int? latencyMs;

  const AiUsageInfo({
    this.inputTokens,
    this.outputTokens,
    this.model,
    this.latencyMs,
  });

  factory AiUsageInfo.fromJson(Map<String, dynamic> json) {
    return AiUsageInfo(
      inputTokens: json['input_tokens'] as int?,
      outputTokens: json['output_tokens'] as int?,
      model: json['model'] as String?,
      latencyMs: json['latency_ms'] as int?,
    );
  }
}

class AiResponse {
  final String conversationId;
  final List<AiResponseBlock> blocks;
  final String rawText;
  final AiUsageInfo? usage;
  final String? error;

  const AiResponse({
    required this.conversationId,
    this.blocks = const [],
    this.rawText = '',
    this.usage,
    this.error,
  });

  factory AiResponse.fromJson(Map<String, dynamic> json) {
    final rawBlocks = json['blocks'] as List?;
    final blocks = rawBlocks != null
        ? _parseBlocks(rawBlocks)
        : [TextBlock(text: json['content'] as String? ?? '')];

    return AiResponse(
      conversationId: json['conversation_id'] as String? ?? '',
      blocks: blocks,
      rawText: json['content'] as String? ?? json['raw_text'] as String? ?? '',
      usage: json['usage'] != null
          ? AiUsageInfo.fromJson(json['usage'] as Map<String, dynamic>)
          : null,
      error: json['error'] as String?,
    );
  }

  static List<AiResponseBlock> _parseBlocks(List<dynamic> blocks) {
    final parsed = <AiResponseBlock>[];
    for (final block in blocks) {
      if (block is Map<String, dynamic>) {
        try {
          parsed.add(AiResponseBlock.fromJson(block));
        } catch (_) {
          parsed.add(TextBlock(text: block.toString()));
        }
      }
    }
    return parsed;
  }

  factory AiResponse.error(String message) => AiResponse(
    conversationId: '',
    rawText: message,
    error: message,
    blocks: [TextBlock(text: message)],
  );
}

class AiGatewayService {
  final SupabaseClient _client;

  AiGatewayService(this._client);

  Future<Result<AiResponse>> sendMessage(AiRequest request) async {
    try {
      final response = await _client.functions.invoke(
        'ai-gateway',
        body: request.toJson(),
      );

      if (response.status != 200) {
        final error = response.data is Map
            ? response.data['error'] as String? ?? 'AI request failed'
            : 'AI request failed';
        return Result.failure(ServerFailure(error));
      }

      final data = response.data as Map<String, dynamic>;
      return Result.success(AiResponse.fromJson(data));
    } on FunctionException catch (e) {
      return Result.failure(
        ServerFailure(e.details?.toString() ?? 'AI gateway error'),
      );
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final aiGatewayServiceProvider = Provider<AiGatewayService>((ref) {
  return AiGatewayService(ref.watch(supabaseClientProvider));
});
