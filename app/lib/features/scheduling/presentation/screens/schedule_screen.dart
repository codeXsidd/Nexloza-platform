import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/schedule_entity.dart';
import '../providers/schedule_provider.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ScheduleScreen({super.key, required this.projectId});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(scheduleProvider.notifier).load(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(scheduleProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Task Scheduler')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Schedule'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.schedules.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule,
                    size: 64,
                    color: theme.colorScheme.outline,
                  ),
                  AppSpacing.verticalMd,
                  Text(
                    'No scheduled tasks',
                    style: theme.textTheme.titleMedium,
                  ),
                  AppSpacing.verticalSm,
                  Text(
                    'Create recurring tasks for automations, commands, and exports',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.sm),
              itemCount: state.schedules.length,
              itemBuilder: (context, index) {
                final task = state.schedules[index];
                return _ScheduleTaskCard(
                  task: task,
                  onToggle: (active) => ref
                      .read(scheduleProvider.notifier)
                      .toggleStatus(task.id, active),
                  onTap: () => _showExecutionHistory(task),
                  onDelete: () =>
                      ref.read(scheduleProvider.notifier).delete(task.id),
                );
              },
            ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final nameCtl = TextEditingController();
    ScheduleFrequency frequency = ScheduleFrequency.daily;
    String taskType = 'command';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Scheduled Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtl,
                  decoration: const InputDecoration(labelText: 'Task Name'),
                ),
                AppSpacing.verticalSm,
                DropdownButtonFormField<ScheduleFrequency>(
                  initialValue: frequency,
                  decoration: const InputDecoration(labelText: 'Frequency'),
                  items: ScheduleFrequency.values
                      .map(
                        (f) => DropdownMenuItem(
                          value: f,
                          child: Text(f.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => frequency = v);
                  },
                ),
                AppSpacing.verticalSm,
                DropdownButtonFormField<String>(
                  initialValue: taskType,
                  decoration: const InputDecoration(labelText: 'Task Type'),
                  items: const [
                    DropdownMenuItem(value: 'command', child: Text('Command')),
                    DropdownMenuItem(
                      value: 'automation',
                      child: Text('Automation'),
                    ),
                    DropdownMenuItem(
                      value: 'notification',
                      child: Text('Notification'),
                    ),
                    DropdownMenuItem(value: 'export', child: Text('Export')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => taskType = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ref
                    .read(scheduleProvider.notifier)
                    .create(
                      name: nameCtl.text.trim(),
                      frequency: frequency,
                      taskType: taskType,
                    );
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showExecutionHistory(ScheduledTask task) {
    ref.read(scheduleProvider.notifier).loadExecutions(task.id);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final executions = ref.watch(scheduleProvider).executions;
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Execution History — ${task.name}',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                AppSpacing.verticalMd,
                if (executions.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Text('No executions yet'),
                    ),
                  )
                else
                  ...executions
                      .take(10)
                      .map(
                        (e) => ListTile(
                          dense: true,
                          leading: Icon(
                            e.success ? Icons.check_circle : Icons.error,
                            color: e.success
                                ? AppColors.success
                                : AppColors.error,
                            size: 20,
                          ),
                          title: Text(
                            '${e.executedAt.toLocal()}'.split('.').first,
                          ),
                          trailing: Text(e.durationDisplay),
                          subtitle: e.errorMessage != null
                              ? Text(
                                  e.errorMessage!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                        ),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ScheduleTaskCard extends StatelessWidget {
  final ScheduledTask task;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ScheduleTaskCard({
    required this.task,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (task.status) {
      ScheduleStatus.active => AppColors.success,
      ScheduleStatus.paused => AppColors.warning,
      ScheduleStatus.completed => AppColors.primary,
      ScheduleStatus.expired => AppColors.offline,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withAlpha(25),
                child: Icon(Icons.schedule, color: statusColor, size: 20),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            task.frequency.displayName,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                        AppSpacing.horizontalSm,
                        Text(
                          task.taskType,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (task.nextRunAt != null)
                      Text(
                        'Next: ${_formatDateTime(task.nextRunAt!)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                  ],
                ),
              ),
              Switch(value: task.status.isRunnable, onChanged: onToggle),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.month}/${local.day} ${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
