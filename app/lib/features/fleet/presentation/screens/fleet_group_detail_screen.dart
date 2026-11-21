import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../../devices/domain/entities/device_entity.dart';
import '../../../devices/presentation/providers/device_provider.dart';
import '../providers/fleet_provider.dart';

class FleetGroupDetailScreen extends ConsumerWidget {
  final String projectId;
  final String groupId;

  const FleetGroupDetailScreen({
    super.key,
    required this.projectId,
    required this.groupId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final groupAsync = ref.watch(fleetGroupDetailProvider(groupId));

    return groupAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Group')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Group')),
        body: Center(child: Text('Error: $e')),
      ),
      data: (group) {
        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Group')),
            body: const Center(child: Text('Group not found')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(group.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _showEditDialog(
                  context,
                  ref,
                  group.name,
                  group.description,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showAddDevicesSheet(context, ref, group.devices),
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (group.description != null) ...[
                Text(
                  group.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                AppSpacing.verticalMd,
              ],
              _buildSummaryRow(theme, group.devices),
              AppSpacing.verticalMd,
              Text(
                'Devices (${group.devices.length})',
                style: theme.textTheme.titleSmall,
              ),
              AppSpacing.verticalSm,
              if (group.devices.isEmpty)
                Card(
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Center(
                      child: Text(
                        'No devices in this group',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
              else
                ...group.devices.map(
                  (device) => _DeviceTile(
                    device: device,
                    onRemove: () async {
                      await ref
                          .read(fleetProvider.notifier)
                          .removeDeviceFromGroup(
                            groupId: groupId,
                            deviceId: device.id,
                          );
                      ref.invalidate(fleetGroupDetailProvider(groupId));
                    },
                  ),
                ),
              AppSpacing.verticalXl,
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(ThemeData theme, List<Device> devices) {
    final online = devices.where((d) => d.isOnline).length;
    final offline = devices.length - online;
    final pct = devices.isEmpty ? 0.0 : online / devices.length;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$online',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                  Text('Online', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$offline',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                  Text('Offline', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${(pct * 100).toStringAsFixed(0)}%',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: pct >= 0.9
                          ? AppColors.success
                          : pct >= 0.5
                          ? AppColors.warning
                          : AppColors.error,
                    ),
                  ),
                  Text('Health', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
    String? currentDesc,
  ) async {
    final nameCtrl = TextEditingController(text: currentName);
    final descCtrl = TextEditingController(text: currentDesc ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            AppSpacing.verticalSm,
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && nameCtrl.text.trim().isNotEmpty) {
      await ref
          .read(fleetProvider.notifier)
          .updateGroup(
            groupId: groupId,
            name: nameCtrl.text.trim(),
            description: descCtrl.text.trim().isNotEmpty
                ? descCtrl.text.trim()
                : null,
          );
      ref.invalidate(fleetGroupDetailProvider(groupId));
    }

    nameCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _showAddDevicesSheet(
    BuildContext context,
    WidgetRef ref,
    List<Device> currentDevices,
  ) async {
    final allDevicesAsync = ref.read(projectDevicesProvider(projectId));
    final allDevices = allDevicesAsync.valueOrNull ?? [];
    final currentIds = currentDevices.map((d) => d.id).toSet();
    final available = allDevices
        .where((d) => !currentIds.contains(d.id))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All devices are already in this group')),
      );
      return;
    }

    final selected = <String>{};

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add Devices',
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                    FilledButton(
                      onPressed: selected.isEmpty
                          ? null
                          : () async {
                              await ref
                                  .read(fleetProvider.notifier)
                                  .addDevicesToGroup(
                                    groupId: groupId,
                                    deviceIds: selected.toList(),
                                  );
                              ref.invalidate(fleetGroupDetailProvider(groupId));
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                      child: Text('Add ${selected.length}'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: available.length,
                  itemBuilder: (_, i) {
                    final device = available[i];
                    return CheckboxListTile(
                      value: selected.contains(device.id),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            selected.add(device.id);
                          } else {
                            selected.remove(device.id);
                          }
                        });
                      },
                      title: Text(device.name),
                      subtitle: Text(device.deviceType),
                      secondary: Icon(
                        device.isOnline ? Icons.wifi : Icons.wifi_off,
                        color: device.isOnline
                            ? AppColors.online
                            : AppColors.offline,
                        size: 20,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final Device device;
  final VoidCallback onRemove;

  const _DeviceTile({required this.device, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Icon(
          device.isOnline ? Icons.wifi : Icons.wifi_off,
          color: device.isOnline ? AppColors.online : AppColors.offline,
        ),
        title: Text(device.name),
        subtitle: Text(
          '${device.deviceType} · ${device.hardwarePlatform.name}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: 'Remove from group',
          onPressed: onRemove,
        ),
      ),
    );
  }
}
