import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/mqtt_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/live_widget_entity.dart';
import '../providers/realtime_provider.dart';

class RealtimeDashboardScreen extends ConsumerStatefulWidget {
  final String projectId;

  const RealtimeDashboardScreen({super.key, required this.projectId});

  @override
  ConsumerState<RealtimeDashboardScreen> createState() =>
      _RealtimeDashboardScreenState();
}

class _RealtimeDashboardScreenState
    extends ConsumerState<RealtimeDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(realtimeProvider.notifier).loadDevicesForProject(
            widget.projectId,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(realtimeProvider);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Real-Time Monitor'),
        actions: [
          _MqttStatusChip(status: state.mqttStatus),
          AppSpacing.horizontalSm,
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.widgets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sensors_off,
                          size: 64, color: theme.colorScheme.outline),
                      AppSpacing.verticalMd,
                      Text(
                        'No sensors discovered',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      AppSpacing.verticalSm,
                      Text(
                        'Add devices with sensors to see live data',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref
                      .read(realtimeProvider.notifier)
                      .loadDevicesForProject(widget.projectId),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: state.widgets.length,
                    itemBuilder: (context, index) {
                      final config = state.widgets[index];
                      final key = '${config.deviceId}:${config.sensorKey}';
                      final value = state.values[key];
                      return _LiveSensorCard(config: config, value: value);
                    },
                  ),
                ),
    );
  }
}

class _MqttStatusChip extends StatelessWidget {
  final MqttConnectionStatus status;

  const _MqttStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      MqttConnectionStatus.connected => (AppColors.success, 'Live'),
      MqttConnectionStatus.connecting => (AppColors.warning, 'Connecting'),
      MqttConnectionStatus.disconnected => (AppColors.offline, 'Offline'),
      MqttConnectionStatus.error => (AppColors.error, 'Error'),
    };

    return Chip(
      avatar: Icon(Icons.circle, size: 10, color: color),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
    );
  }
}

class _LiveSensorCard extends StatelessWidget {
  final LiveWidgetConfig config;
  final LiveTelemetryValue? value;

  const _LiveSensorCard({required this.config, this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numVal = value?.numericValue;
    final displayVal =
        numVal != null ? numVal.toStringAsFixed(1) : (value?.value?.toString() ?? '--');
    final hasData = value != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(config.icon, size: 18, color: AppColors.primary),
                AppSpacing.horizontalSm,
                Expanded(
                  child: Text(
                    config.label,
                    style: theme.textTheme.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasData)
                  Icon(Icons.circle, size: 6, color: AppColors.success),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    displayVal,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (config.unit != null) ...[
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        config.unit!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppSpacing.verticalXs,
            if (value != null && value!.history.length >= 2)
              SizedBox(
                height: 30,
                child: CustomPaint(
                  size: const Size(double.infinity, 30),
                  painter: _SparklinePainter(
                    values: value!.history.map((h) => h.value).toList(),
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              const SizedBox(height: 30),
            AppSpacing.verticalXs,
            Text(
              config.deviceName,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            if (value != null)
              Text(
                _formatTime(value!.timestamp),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.outline,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _SparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final range = max - min;
    final effectiveRange = range == 0 ? 1.0 : range;

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i / (values.length - 1) * size.width;
      final y = size.height - ((values[i] - min) / effectiveRange * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(40), color.withAlpha(0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fillPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      values.length != old.values.length ||
      (values.isNotEmpty && old.values.isNotEmpty && values.last != old.values.last);
}
