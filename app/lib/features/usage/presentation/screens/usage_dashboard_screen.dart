import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/usage_entity.dart';
import '../providers/usage_provider.dart';

class UsageDashboardScreen extends ConsumerWidget {
  const UsageDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(usageProvider);
    final summary = state.summary;

    return Scaffold(
      appBar: AppBar(title: const Text('Usage Analytics')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Row(
                  children: [
                    _StatCard(
                      label: 'API Calls',
                      value: summary?.totalApiCalls.toString() ?? '0',
                      icon: Icons.api,
                      color: AppColors.primary,
                    ),
                    AppSpacing.horizontalSm,
                    _StatCard(
                      label: 'MQTT Msgs',
                      value: summary?.totalMqttMessages.toString() ?? '0',
                      icon: Icons.router,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
                AppSpacing.verticalSm,
                Row(
                  children: [
                    _StatCard(
                      label: 'Storage',
                      value: _formatBytes(summary?.totalStorageBytes ?? 0),
                      icon: Icons.storage,
                      color: AppColors.tertiary,
                    ),
                    AppSpacing.horizontalSm,
                    _StatCard(
                      label: 'Devices',
                      value: summary?.totalDevices.toString() ?? '0',
                      icon: Icons.devices,
                      color: AppColors.success,
                    ),
                  ],
                ),
                AppSpacing.verticalMd,
                Text('Period', style: theme.textTheme.titleMedium),
                AppSpacing.verticalSm,
                Wrap(
                  spacing: 8,
                  children: UsagePeriod.values
                      .map(
                        (p) => ChoiceChip(
                          label: Text(p.displayName),
                          selected: state.selectedPeriod == p,
                          onSelected: (_) =>
                              ref.read(usageProvider.notifier).selectPeriod(p),
                        ),
                      )
                      .toList(),
                ),
                AppSpacing.verticalMd,
                Text('Usage Records', style: theme.textTheme.titleMedium),
                AppSpacing.verticalSm,
                if (summary == null || summary.records.isEmpty)
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Text(
                        'No usage data available',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  ...summary.records
                      .take(20)
                      .map(
                        (r) => Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: ListTile(
                            title: Text(r.metric.displayName),
                            subtitle: Text(
                              r.periodStart.toLocal().toString().substring(
                                0,
                                10,
                              ),
                            ),
                            trailing: Text(
                              '${r.value.toStringAsFixed(0)} ${r.metric.unit}',
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ),
                      ),
              ],
            ),
    );
  }

  String _formatBytes(double bytes) {
    if (bytes < 1024) return '${bytes.toStringAsFixed(0)} B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 24),
              AppSpacing.verticalSm,
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
