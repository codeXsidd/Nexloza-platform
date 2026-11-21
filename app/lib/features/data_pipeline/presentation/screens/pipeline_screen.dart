import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/data_pipeline_entity.dart';
import '../providers/pipeline_provider.dart';

class PipelineScreen extends ConsumerStatefulWidget {
  final String projectId;
  const PipelineScreen({super.key, required this.projectId});

  @override
  ConsumerState<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends ConsumerState<PipelineScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pipelineProvider.notifier).load(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(pipelineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Data Pipelines')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateDialog(context),
        child: const Icon(Icons.add),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.pipelines.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_tree_outlined,
                    size: 64,
                    color: theme.colorScheme.outline,
                  ),
                  AppSpacing.verticalMd,
                  Text('No pipelines yet', style: theme.textTheme.titleMedium),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.sm),
              itemCount: state.pipelines.length,
              itemBuilder: (context, index) {
                final p = state.pipelines[index];
                final statusColor = switch (p.status) {
                  PipelineStatus.active => AppColors.success,
                  PipelineStatus.paused => AppColors.warning,
                  PipelineStatus.error => AppColors.error,
                  PipelineStatus.draft => AppColors.offline,
                };
                return Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: statusColor.withAlpha(25),
                      child: Icon(
                        Icons.account_tree,
                        color: statusColor,
                        size: 20,
                      ),
                    ),
                    title: Text(p.name),
                    subtitle: Text(
                      '${p.stages.length} stages · ${p.status.displayName}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: p.status.isRunning,
                          onChanged: (_) => ref
                              .read(pipelineProvider.notifier)
                              .toggleStatus(p.id),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: theme.colorScheme.error,
                            size: 20,
                          ),
                          onPressed: () =>
                              ref.read(pipelineProvider.notifier).delete(p.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final nameCtl = TextEditingController();
    final descCtl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Pipeline'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            AppSpacing.verticalSm,
            TextField(
              controller: descCtl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              ref
                  .read(pipelineProvider.notifier)
                  .create(
                    name: nameCtl.text.trim(),
                    description: descCtl.text.trim().isEmpty
                        ? null
                        : descCtl.text.trim(),
                  );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
