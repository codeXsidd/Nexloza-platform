import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/push_entity.dart';
import '../providers/push_provider.dart';

class PushScreen extends ConsumerStatefulWidget {
  final String projectId;

  const PushScreen({super.key, required this.projectId});

  @override
  ConsumerState<PushScreen> createState() => _PushScreenState();
}

class _PushScreenState extends ConsumerState<PushScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pushProvider.notifier).load(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(pushProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Push Notifications')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSendDialog(context),
        icon: const Icon(Icons.send),
        label: const Text('Send'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_off,
                    size: 64,
                    color: theme.colorScheme.outline,
                  ),
                  AppSpacing.verticalMd,
                  Text(
                    'No notifications sent',
                    style: theme.textTheme.titleMedium,
                  ),
                  AppSpacing.verticalSm,
                  Text(
                    'Send push notifications to devices and users',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.sm),
              itemCount: state.notifications.length,
              itemBuilder: (context, index) {
                final n = state.notifications[index];
                return _NotificationTile(notification: n);
              },
            ),
    );
  }

  void _showSendDialog(BuildContext context) {
    final titleCtl = TextEditingController();
    final bodyCtl = TextEditingController();
    PushChannel channel = PushChannel.fcm;
    PushPriority priority = PushPriority.normal;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Send Notification'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                AppSpacing.verticalSm,
                TextField(
                  controller: bodyCtl,
                  decoration: const InputDecoration(labelText: 'Body'),
                  maxLines: 3,
                ),
                AppSpacing.verticalSm,
                DropdownButtonFormField<PushChannel>(
                  initialValue: channel,
                  decoration: const InputDecoration(labelText: 'Channel'),
                  items: PushChannel.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => channel = v);
                  },
                ),
                AppSpacing.verticalSm,
                DropdownButtonFormField<PushPriority>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: PushPriority.values
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(p.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => priority = v);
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
                if (titleCtl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                final success = await ref
                    .read(pushProvider.notifier)
                    .send(
                      title: titleCtl.text.trim(),
                      body: bodyCtl.text.trim().isEmpty
                          ? null
                          : bodyCtl.text.trim(),
                      channel: channel,
                      priority: priority,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? 'Notification sent' : 'Send failed',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final PushNotification notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priorityColor = switch (notification.priority) {
      PushPriority.critical => AppColors.error,
      PushPriority.high => AppColors.warning,
      PushPriority.normal => AppColors.primary,
      PushPriority.low => AppColors.offline,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: priorityColor.withAlpha(25),
          child: Icon(
            notification.channel.icon,
            color: priorityColor,
            size: 20,
          ),
        ),
        title: Text(
          notification.title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          '${notification.channel.displayName} · '
          '${notification.deliveredCount} delivered, '
          '${notification.failedCount} failed',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: priorityColor.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            notification.priority.displayName,
            style: TextStyle(color: priorityColor, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
