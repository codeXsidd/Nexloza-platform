import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/route_names.dart';
import '../../../../theme/app_colors.dart';

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final List<dynamic>? blocks;
  final bool showTimestamp;
  final DateTime? timestamp;

  const ChatBubble({
    super.key,
    required this.text,
    required this.isUser,
    this.blocks,
    this.showTimestamp = false,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasBlocks = blocks != null && blocks!.isNotEmpty;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasBlocks && !isUser)
                    ...blocks!.map(
                      (b) => _buildBlock(context, b as Map<String, dynamic>),
                    )
                  else
                    Text(
                      text,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isUser
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  if (!isUser)
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: text));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Response copied'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Icon(
                            Icons.copy_outlined,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant.withAlpha(
                              120,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (showTimestamp && timestamp != null)
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                child: Text(
                  _formatTime(timestamp!),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withAlpha(120),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlock(BuildContext context, Map<String, dynamic> block) {
    final type = block['type'] as String? ?? 'text';
    return switch (type) {
      'text' => _TextBlockWidget(text: block['text'] as String? ?? ''),
      'metric' => _MetricBlockWidget(data: block),
      'device_ref' => _DeviceRefBlockWidget(data: block),
      'alarm_ref' => _AlarmRefBlockWidget(data: block),
      'chart_data' => _ChartDataBlockWidget(data: block),
      'warning' => _WarningBlockWidget(
        message: block['message'] as String? ?? '',
      ),
      'suggested_action' => _SuggestedActionBlockWidget(data: block),
      'rule_preview' => _RulePreviewBlockWidget(data: block),
      'data_source' => _DataSourceBlockWidget(data: block),
      _ => _TextBlockWidget(text: block['text'] as String? ?? ''),
    };
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _TextBlockWidget extends StatelessWidget {
  final String text;
  const _TextBlockWidget({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

class _MetricBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _MetricBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = data['label'] as String? ?? '';
    final value = data['value']?.toString() ?? '--';
    final unit = data['unit'] as String? ?? '';
    final trend = data['trend'] as String?;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    '$value $unit',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (trend != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      trend == 'up'
                          ? Icons.trending_up
                          : trend == 'down'
                          ? Icons.trending_down
                          : Icons.trending_flat,
                      size: 16,
                      color: trend == 'up'
                          ? AppColors.error
                          : trend == 'down'
                          ? AppColors.success
                          : AppColors.info,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeviceRefBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _DeviceRefBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = data['name'] as String? ?? 'Device';
    final status = data['status'] as String? ?? 'offline';
    final deviceId = data['device_id'] as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ActionChip(
        avatar: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: status == 'online' ? AppColors.online : AppColors.offline,
            shape: BoxShape.circle,
          ),
        ),
        label: Text(name),
        labelStyle: theme.textTheme.bodySmall,
        onPressed: deviceId != null
            ? () => context.pushNamed(
                RouteNames.deviceDetail,
                pathParameters: {'id': deviceId},
              )
            : null,
      ),
    );
  }
}

class _AlarmRefBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _AlarmRefBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = data['title'] as String? ?? 'Alarm';
    final severity = data['severity'] as String? ?? 'warning';
    final alarmId = data['alarm_id'] as String?;

    final severityColor = switch (severity) {
      'critical' => AppColors.alarmCritical,
      'high' => AppColors.alarmHigh,
      'medium' => AppColors.alarmMedium,
      'warning' => AppColors.alarmWarning,
      _ => AppColors.alarmInfo,
    };

    return GestureDetector(
      onTap: alarmId != null
          ? () => context.pushNamed(
              RouteNames.alarmDetail,
              pathParameters: {'id': alarmId},
            )
          : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: severityColor, width: 3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber, size: 16, color: severityColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartDataBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ChartDataBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = data['title'] as String? ?? '';
    final points = data['data_points'] as List<dynamic>? ?? [];
    final unit = data['unit'] as String? ?? '';

    if (points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          'No chart data available',
          style: theme.textTheme.bodySmall,
        ),
      );
    }

    final spots = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final y = p is num
          ? p.toDouble()
          : (p is Map ? (p['value'] as num?)?.toDouble() ?? 0 : 0.0);
      spots.add(FlSpot(i.toDouble(), y));
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '$title ($unit)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: theme.colorScheme.primary,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: theme.colorScheme.primary.withAlpha(30),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningBlockWidget extends StatelessWidget {
  final String message;
  const _WarningBlockWidget({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: AppColors.warningDark,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.warningDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestedActionBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _SuggestedActionBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final action = data['action'] as String? ?? '';
    final description = data['description'] as String? ?? '';
    final routeName = data['route_name'] as String?;
    final params = data['params'] as Map<String, dynamic>?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OutlinedButton.icon(
        onPressed: routeName != null
            ? () => context.pushNamed(
                routeName,
                pathParameters: params?.cast<String, String>() ?? {},
              )
            : null,
        icon: const Icon(Icons.arrow_forward, size: 16),
        label: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(action, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (description.isNotEmpty)
              Text(description, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _RulePreviewBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _RulePreviewBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = data['description'] as String? ?? '';
    final nodes = data['nodes'] as List<dynamic>? ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Rule Preview',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
              const Spacer(),
              Text(
                '${nodes.length} nodes',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(description, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _DataSourceBlockWidget extends StatelessWidget {
  final Map<String, dynamic> data;
  const _DataSourceBlockWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = data['source'] as String? ?? '';
    final timeRange = data['time_range'] as String? ?? '';
    final count = data['count'] as int? ?? 0;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: [
          Chip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            avatar: Icon(
              Icons.storage,
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            label: Text(
              '$source${timeRange.isNotEmpty ? ' · $timeRange' : ''}${count > 0 ? ' · $count records' : ''}',
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
