import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/firmware_entity.dart';
import '../providers/firmware_provider.dart';

class FirmwareScreen extends ConsumerStatefulWidget {
  const FirmwareScreen({super.key});

  @override
  ConsumerState<FirmwareScreen> createState() => _FirmwareScreenState();
}

class _FirmwareScreenState extends ConsumerState<FirmwareScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(firmwareProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Firmware & OTA'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Versions'),
            Tab(text: 'Deployments'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Upload firmware',
            onPressed: () => _showCreateVersionDialog(context),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _VersionsTab(
                  versions: state.versions,
                  onDeploy: _showDeployDialog,
                  onToggleStable: (id, stable) => ref
                      .read(firmwareProvider.notifier)
                      .toggleStable(id, stable),
                  onDelete: (id) =>
                      ref.read(firmwareProvider.notifier).deleteVersion(id),
                ),
                _DeploymentsTab(deployments: state.deployments),
              ],
            ),
    );
  }

  void _showCreateVersionDialog(BuildContext context) {
    final deviceTypeCtl = TextEditingController();
    final versionCtl = TextEditingController();
    final descriptionCtl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Firmware Version'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: deviceTypeCtl,
                decoration: const InputDecoration(
                  labelText: 'Device Type',
                  hintText: 'e.g., esp32, rpi4',
                ),
              ),
              AppSpacing.verticalSm,
              TextField(
                controller: versionCtl,
                decoration: const InputDecoration(
                  labelText: 'Version',
                  hintText: 'e.g., 1.2.0',
                ),
              ),
              AppSpacing.verticalSm,
              TextField(
                controller: descriptionCtl,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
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
              if (deviceTypeCtl.text.trim().isEmpty ||
                  versionCtl.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(ctx);
              await ref
                  .read(firmwareProvider.notifier)
                  .createVersion(
                    deviceType: deviceTypeCtl.text.trim(),
                    version: versionCtl.text.trim(),
                    description: descriptionCtl.text.trim().isEmpty
                        ? null
                        : descriptionCtl.text.trim(),
                  );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showDeployDialog(FirmwareVersion version) {
    final deviceIdCtl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Deploy v${version.version}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${version.deviceType} — ${version.version}'),
            AppSpacing.verticalMd,
            TextField(
              controller: deviceIdCtl,
              decoration: const InputDecoration(
                labelText: 'Target Device ID',
                hintText: 'UUID of target device',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (deviceIdCtl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              final success = await ref
                  .read(firmwareProvider.notifier)
                  .deployToDevice(
                    firmwareVersionId: version.id,
                    deviceId: deviceIdCtl.text.trim(),
                  );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Deployment initiated' : 'Deployment failed',
                    ),
                  ),
                );
              }
            },
            child: const Text('Deploy'),
          ),
        ],
      ),
    );
  }
}

class _VersionsTab extends StatelessWidget {
  final List<FirmwareVersion> versions;
  final void Function(FirmwareVersion) onDeploy;
  final void Function(String, bool) onToggleStable;
  final void Function(String) onDelete;

  const _VersionsTab({
    required this.versions,
    required this.onDeploy,
    required this.onToggleStable,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (versions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.system_update_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            AppSpacing.verticalMd,
            Text(
              'No firmware versions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            AppSpacing.verticalSm,
            Text(
              'Register a firmware version to start OTA deployments',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: versions.length,
      itemBuilder: (context, index) {
        final v = versions[index];
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: v.isStable
                  ? AppColors.success.withAlpha(25)
                  : AppColors.primary.withAlpha(25),
              child: Icon(
                v.isStable ? Icons.verified : Icons.memory,
                color: v.isStable ? AppColors.success : AppColors.primary,
                size: 20,
              ),
            ),
            title: Text('v${v.version}'),
            subtitle: Text(
              '${v.deviceType}${v.description != null ? ' — ${v.description}' : ''}'
              '\n${v.fileSizeDisplay} · ${_formatDate(v.createdAt)}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                switch (action) {
                  case 'deploy':
                    onDeploy(v);
                  case 'stable':
                    onToggleStable(v.id, !v.isStable);
                  case 'delete':
                    onDelete(v.id);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'deploy',
                  child: Text('Deploy to device'),
                ),
                PopupMenuItem(
                  value: 'stable',
                  child: Text(v.isStable ? 'Unmark stable' : 'Mark stable'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}

class _DeploymentsTab extends StatelessWidget {
  final List<OtaDeployment> deployments;

  const _DeploymentsTab({required this.deployments});

  @override
  Widget build(BuildContext context) {
    if (deployments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.rocket_launch_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            AppSpacing.verticalMd,
            Text(
              'No deployments yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: deployments.length,
      itemBuilder: (context, index) {
        final d = deployments[index];
        final statusColor = switch (d.status) {
          OtaStatus.completed => AppColors.success,
          OtaStatus.failed || OtaStatus.rolledBack => AppColors.error,
          OtaStatus.downloading || OtaStatus.installing => AppColors.info,
          OtaStatus.pending => AppColors.warning,
        };

        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: statusColor.withAlpha(25),
              child: Icon(
                d.status.isTerminal
                    ? (d.status == OtaStatus.completed
                          ? Icons.check_circle
                          : Icons.error)
                    : Icons.downloading,
                color: statusColor,
                size: 20,
              ),
            ),
            title: Text(
              d.firmwareVersion != null
                  ? 'v${d.firmwareVersion!.version} → ${d.isGroupDeploy ? 'Group' : 'Device'}'
                  : 'Deployment ${d.id.substring(0, 8)}',
            ),
            subtitle: Text(
              '${d.status.displayName}'
              '${d.errorMessage != null ? ' — ${d.errorMessage}' : ''}',
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                d.status.displayName,
                style: TextStyle(color: statusColor, fontSize: 12),
              ),
            ),
          ),
        );
      },
    );
  }
}
