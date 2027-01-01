import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/provisioning_entity.dart';
import '../providers/provisioning_provider.dart';

class ProvisioningScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ProvisioningScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProvisioningScreen> createState() => _ProvisioningScreenState();
}

class _ProvisioningScreenState extends ConsumerState<ProvisioningScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(provisioningProvider.notifier).load(widget.projectId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(provisioningProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Provisioning'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Requests'),
            Tab(text: 'Templates'),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _RequestsTab(requests: state.requests),
                _TemplatesTab(templates: state.templates),
              ],
            ),
    );
  }
}

class _RequestsTab extends ConsumerWidget {
  final List<ProvisioningRequest> requests;
  const _RequestsTab({required this.requests});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.device_hub,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            AppSpacing.verticalMd,
            Text(
              'No provisioning requests',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final r = requests[index];
        final color = switch (r.status) {
          ProvisioningStatus.pending => AppColors.warning,
          ProvisioningStatus.approved ||
          ProvisioningStatus.provisioned => AppColors.success,
          ProvisioningStatus.rejected ||
          ProvisioningStatus.revoked => AppColors.error,
        };
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withAlpha(25),
              child: Icon(Icons.devices, color: color, size: 20),
            ),
            title: Text(r.deviceName),
            subtitle: Text(
              '${r.deviceType} · ${r.method.displayName} · ${r.status.displayName}',
            ),
            trailing: r.status == ProvisioningStatus.pending
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: AppColors.success),
                        onPressed: () => ref
                            .read(provisioningProvider.notifier)
                            .approve(r.id),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.error),
                        onPressed: () => ref
                            .read(provisioningProvider.notifier)
                            .reject(r.id),
                      ),
                    ],
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      r.status.displayName,
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class _TemplatesTab extends ConsumerWidget {
  final List<ProvisioningTemplate> templates;
  const _TemplatesTab({required this.templates});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (templates.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.copy_all,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            AppSpacing.verticalMd,
            Text(
              'No templates',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: templates.length,
      itemBuilder: (context, index) {
        final t = templates[index];
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.description, size: 20),
            ),
            title: Text(t.name),
            subtitle: Text(
              '${t.deviceType} · ${t.autoApprove ? "Auto-approve" : "Manual"}',
            ),
            trailing: IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
                size: 20,
              ),
              onPressed: () =>
                  ref.read(provisioningProvider.notifier).deleteTemplate(t.id),
            ),
          ),
        );
      },
    );
  }
}
