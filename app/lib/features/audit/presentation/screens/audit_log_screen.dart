import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/audit_log_entity.dart';
import '../providers/audit_provider.dart';

class AuditLogScreen extends ConsumerStatefulWidget {
  final String projectId;

  const AuditLogScreen({super.key, required this.projectId});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(auditProvider.notifier).loadLogs(widget.projectId);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(auditProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final audit = ref.watch(auditProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Log'),
        actions: [
          if (audit.filterAction != null || audit.filterResourceType != null)
            IconButton(
              icon: const Icon(Icons.filter_alt_off),
              tooltip: 'Clear filters',
              onPressed: () =>
                  ref.read(auditProvider.notifier).clearFilters(),
            ),
          PopupMenuButton<AuditResourceType?>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter by type',
            onSelected: (type) =>
                ref.read(auditProvider.notifier).setResourceFilter(type),
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All Types')),
              ...AuditResourceType.values.map(
                (t) => PopupMenuItem(
                  value: t,
                  child: Text(t.displayName),
                ),
              ),
            ],
          ),
        ],
      ),
      body: audit.isLoading && audit.logs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : audit.logs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history,
                          size: 64, color: theme.colorScheme.outline),
                      AppSpacing.verticalMd,
                      Text(
                        'No audit logs found',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  itemCount: audit.logs.length + (audit.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == audit.logs.length) {
                      return const Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return _AuditLogTile(entry: audit.logs[index]);
                  },
                ),
    );
  }
}

class _AuditLogTile extends StatelessWidget {
  final AuditLogEntry entry;

  const _AuditLogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionColor = switch (entry.action) {
      AuditAction.create => AppColors.success,
      AuditAction.delete => AppColors.error,
      AuditAction.command || AuditAction.deploy => AppColors.info,
      _ => AppColors.primary,
    };

    final actionIcon = switch (entry.action) {
      AuditAction.create => Icons.add_circle_outline,
      AuditAction.update => Icons.edit_outlined,
      AuditAction.delete => Icons.delete_outline,
      AuditAction.login => Icons.login,
      AuditAction.logout => Icons.logout,
      AuditAction.invite => Icons.person_add_outlined,
      AuditAction.deploy => Icons.rocket_launch_outlined,
      AuditAction.command => Icons.send_outlined,
      AuditAction.export => Icons.download_outlined,
      AuditAction.configChange => Icons.settings_outlined,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: actionColor.withAlpha(25),
          child: Icon(actionIcon, color: actionColor, size: 20),
        ),
        title: Text(
          entry.summary,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          '${entry.userName ?? 'System'} · ${_formatTime(entry.createdAt)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            entry.resourceType.displayName,
            style: theme.textTheme.labelSmall,
          ),
        ),
        onTap: entry.details.isNotEmpty
            ? () => _showDetails(context, entry)
            : null,
      ),
    );
  }

  void _showDetails(BuildContext context, AuditLogEntry entry) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.summary,
                style: Theme.of(ctx).textTheme.titleMedium),
            AppSpacing.verticalSm,
            if (entry.userName != null)
              Text('User: ${entry.userName}'),
            if (entry.resourceId != null)
              Text('Resource ID: ${entry.resourceId}'),
            if (entry.ipAddress != null)
              Text('IP: ${entry.ipAddress}'),
            Text('Time: ${entry.createdAt.toLocal()}'),
            if (entry.details.isNotEmpty) ...[
              AppSpacing.verticalMd,
              Text('Details',
                  style: Theme.of(ctx).textTheme.titleSmall),
              AppSpacing.verticalXs,
              ...entry.details.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${e.key}: ${e.value}',
                      style: Theme.of(ctx).textTheme.bodySmall),
                ),
              ),
            ],
            AppSpacing.verticalMd,
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
