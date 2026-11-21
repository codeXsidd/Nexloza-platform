import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/nex_stat_card.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/responsive/responsive_builder.dart';
import '../../../../routing/route_names.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/device_group_entity.dart';
import '../providers/fleet_provider.dart';

class FleetDashboardScreen extends ConsumerStatefulWidget {
  final String projectId;

  const FleetDashboardScreen({super.key, required this.projectId});

  @override
  ConsumerState<FleetDashboardScreen> createState() =>
      _FleetDashboardScreenState();
}

class _FleetDashboardScreenState extends ConsumerState<FleetDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(fleetProvider.notifier).loadFleet(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fleet = ref.watch(fleetProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fleet Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Device Map',
            onPressed: () => context.pushNamed(
              RouteNames.fleetMap,
              pathParameters: {'projectId': widget.projectId},
            ),
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export Data',
            onPressed: () => context.pushNamed(
              RouteNames.fleetDataExport,
              pathParameters: {'projectId': widget.projectId},
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateGroupDialog(context),
        child: const Icon(Icons.add),
      ),
      body: fleet.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(fleetProvider.notifier).loadFleet(widget.projectId),
              child: ListView(
                padding: AppBreakpoints.screenPadding(context),
                children: [
                  _buildHealthSection(theme, fleet),
                  AppSpacing.verticalLg,
                  _buildGroupsSection(theme, fleet),
                  AppSpacing.verticalLg,
                  _buildLocationsSection(theme, fleet),
                  AppSpacing.verticalXl,
                ],
              ),
            ),
    );
  }

  Widget _buildHealthSection(ThemeData theme, FleetState fleet) {
    final health = fleet.healthSummary;
    if (health == null) return const SizedBox.shrink();

    final statusColor = switch (health.status) {
      FleetHealthStatus.healthy => AppColors.success,
      FleetHealthStatus.degraded => AppColors.warning,
      FleetHealthStatus.critical => AppColors.error,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Fleet Health', style: theme.textTheme.titleMedium),
            AppSpacing.horizontalSm,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                health.status.displayName,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        AppSpacing.verticalSm,
        ResponsiveGrid(
          children: [
            NexStatCard(
              label: 'Total Devices',
              value: '${health.totalDevices}',
              icon: Icons.devices_other,
              iconColor: AppColors.primary,
            ),
            NexStatCard(
              label: 'Online',
              value: '${health.onlineDevices}',
              icon: Icons.wifi,
              iconColor: AppColors.success,
              subtitle: '${health.uptimePercent.toStringAsFixed(1)}% uptime',
            ),
            NexStatCard(
              label: 'Offline',
              value: '${health.offlineDevices}',
              icon: Icons.wifi_off,
              iconColor: AppColors.error,
            ),
            NexStatCard(
              label: 'Groups',
              value: '${health.totalGroups}',
              icon: Icons.workspaces_outlined,
              iconColor: AppColors.secondary,
            ),
          ],
        ),
        if (health.devicesByPlatform.isNotEmpty) ...[
          AppSpacing.verticalMd,
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Devices by Platform',
                    style: theme.textTheme.titleSmall,
                  ),
                  AppSpacing.verticalSm,
                  ...health.devicesByPlatform.entries.map((e) {
                    final pct = health.totalDevices > 0
                        ? e.value / health.totalDevices
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 100,
                            child: Text(
                              e.key,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 10,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                              ),
                            ),
                          ),
                          AppSpacing.horizontalSm,
                          Text('${e.value}', style: theme.textTheme.labelSmall),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGroupsSection(ThemeData theme, FleetState fleet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Device Groups', style: theme.textTheme.titleMedium),
        AppSpacing.verticalSm,
        if (fleet.groups.isEmpty)
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.workspaces_outlined,
                      size: 48,
                      color: theme.colorScheme.outline,
                    ),
                    AppSpacing.verticalSm,
                    Text(
                      'No device groups yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    AppSpacing.verticalSm,
                    FilledButton.icon(
                      onPressed: () => _showCreateGroupDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Group'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...fleet.groups.map((group) => _GroupCard(
                group: group,
                onTap: () => context.pushNamed(
                  RouteNames.fleetGroupDetail,
                  pathParameters: {
                    'projectId': widget.projectId,
                    'groupId': group.id,
                  },
                ),
                onDelete: () => _confirmDeleteGroup(group),
              )),
      ],
    );
  }

  Widget _buildLocationsSection(ThemeData theme, FleetState fleet) {
    if (fleet.deviceLocations.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Device Locations', style: theme.textTheme.titleMedium),
            TextButton.icon(
              onPressed: () => context.pushNamed(
                RouteNames.fleetMap,
                pathParameters: {'projectId': widget.projectId},
              ),
              icon: const Icon(Icons.map, size: 18),
              label: const Text('View Map'),
            ),
          ],
        ),
        AppSpacing.verticalSm,
        Text(
          '${fleet.deviceLocations.length} devices with location data',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        AppSpacing.verticalSm,
        ...fleet.deviceLocations.take(5).map(
              (loc) => ListTile(
                leading: Icon(
                  Icons.location_on,
                  color: loc.isOnline ? AppColors.online : AppColors.offline,
                ),
                title: Text(loc.deviceName),
                subtitle: Text(
                  '${loc.latitude.toStringAsFixed(4)}, '
                  '${loc.longitude.toStringAsFixed(4)}',
                ),
                trailing: loc.isOnline
                    ? const Chip(label: Text('Online'))
                    : const Chip(label: Text('Offline')),
              ),
            ),
        if (fleet.deviceLocations.length > 5)
          Center(
            child: TextButton(
              onPressed: () => context.pushNamed(
                RouteNames.fleetMap,
                pathParameters: {'projectId': widget.projectId},
              ),
              child: Text(
                'View all ${fleet.deviceLocations.length} locations',
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showCreateGroupDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Device Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g., Floor 2 Sensors',
              ),
              autofocus: true,
            ),
            AppSpacing.verticalSm,
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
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
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == true && nameController.text.trim().isNotEmpty) {
      await ref.read(fleetProvider.notifier).createGroup(
            name: nameController.text.trim(),
            description: descController.text.trim().isNotEmpty
                ? descController.text.trim()
                : null,
          );
    }

    nameController.dispose();
    descController.dispose();
  }

  Future<void> _confirmDeleteGroup(DeviceGroup group) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text(
          'Are you sure you want to delete "${group.name}"? '
          'This will not delete the devices in the group.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(fleetProvider.notifier).deleteGroup(group.id);
    }
  }
}

class _GroupCard extends StatelessWidget {
  final DeviceGroup group;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _GroupCard({
    required this.group,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final healthColor = group.healthPercent >= 90
        ? AppColors.success
        : group.healthPercent >= 50
            ? AppColors.warning
            : AppColors.error;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.workspaces_outlined,
                  color: AppColors.primary,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (group.description != null)
                      Text(
                        group.description!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    AppSpacing.verticalXs,
                    Row(
                      children: [
                        Text(
                          '${group.devices.length} devices',
                          style: theme.textTheme.labelSmall,
                        ),
                        AppSpacing.horizontalSm,
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: healthColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        AppSpacing.horizontalSm,
                        Text(
                          '${group.onlineCount} online',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
