import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/app_health_entity.dart';
import '../providers/app_health_provider.dart';

class AppHealthScreen extends ConsumerWidget {
  const AppHealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(appHealthProvider);
    final report = state.report;

    return Scaffold(
      appBar: AppBar(
        title: const Text('System Health'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(appHealthProvider.notifier).refresh(),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _OverallStatusCard(report: report),
                AppSpacing.verticalMd,
                Text('Services', style: theme.textTheme.titleMedium),
                AppSpacing.verticalSm,
                ...report.services.map((s) => _ServiceHealthTile(service: s)),
                AppSpacing.verticalMd,
                Row(
                  children: [
                    Text('Recent Errors', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    if (state.recentErrors.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            ref.read(appHealthProvider.notifier).clearErrors(),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                AppSpacing.verticalSm,
                if (state.recentErrors.isEmpty)
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                          ),
                          AppSpacing.horizontalSm,
                          Text(
                            'No recent errors',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...state.recentErrors
                      .take(20)
                      .map((e) => _ErrorTile(error: e)),
                AppSpacing.verticalMd,
                Text('App Info', style: theme.textTheme.titleMedium),
                AppSpacing.verticalSm,
                Card(
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      children: [
                        _InfoRow('Version', report.appVersion),
                        _InfoRow('Build', report.buildNumber),
                        _InfoRow('Platform', Theme.of(context).platform.name),
                        _InfoRow(
                          'Health',
                          '${report.healthPercent.toStringAsFixed(0)}%',
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.verticalLg,
              ],
            ),
    );
  }
}

class _OverallStatusCard extends StatelessWidget {
  final AppHealthReport report;

  const _OverallStatusCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (report.overall) {
      HealthCheckStatus.healthy => AppColors.success,
      HealthCheckStatus.degraded => AppColors.warning,
      HealthCheckStatus.down => AppColors.error,
      HealthCheckStatus.unknown => AppColors.offline,
    };

    return Card(
      color: color.withAlpha(15),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          children: [
            Icon(
              report.overall.isOk ? Icons.check_circle : Icons.warning_amber,
              color: color,
              size: 48,
            ),
            AppSpacing.horizontalMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'System ${report.overall.displayName}',
                    style: theme.textTheme.titleLarge?.copyWith(color: color),
                  ),
                  Text(
                    '${report.healthyCount}/${report.totalCount} services operational',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceHealthTile extends StatelessWidget {
  final ServiceHealth service;

  const _ServiceHealthTile({required this.service});

  @override
  Widget build(BuildContext context) {
    final color = switch (service.status) {
      HealthCheckStatus.healthy => AppColors.success,
      HealthCheckStatus.degraded => AppColors.warning,
      HealthCheckStatus.down => AppColors.error,
      HealthCheckStatus.unknown => AppColors.offline,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Icon(Icons.circle, size: 12, color: color),
        title: Text(service.name),
        subtitle: service.latencyMs != null
            ? Text('${service.latencyMs}ms')
            : null,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            service.status.displayName,
            style: TextStyle(color: color, fontSize: 12),
          ),
        ),
      ),
    );
  }
}

class _ErrorTile extends StatelessWidget {
  final ErrorReport error;

  const _ErrorTile({required this.error});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Icon(
          error.isFatal ? Icons.error : Icons.warning_amber,
          color: error.isFatal ? AppColors.error : AppColors.warning,
          size: 20,
        ),
        title: Text(
          error.message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${error.screen ?? 'Unknown'} · ${_formatTime(error.occurredAt)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
