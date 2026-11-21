import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/rbac_entity.dart';
import '../providers/rbac_provider.dart';

class RbacScreen extends ConsumerStatefulWidget {
  const RbacScreen({super.key});

  @override
  ConsumerState<RbacScreen> createState() => _RbacScreenState();
}

class _RbacScreenState extends ConsumerState<RbacScreen>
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
    final state = ref.watch(rbacProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Role Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Assignments'),
            Tab(text: 'Permission Matrix'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Assign role',
            onPressed: () => _showAssignRoleDialog(context),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _AssignmentsTab(assignments: state.assignments),
                const _PermissionMatrixTab(),
              ],
            ),
    );
  }

  void _showAssignRoleDialog(BuildContext context) {
    final userIdCtl = TextEditingController();
    PlatformRole selectedRole = PlatformRole.projectViewer;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Assign Role'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userIdCtl,
                decoration: const InputDecoration(
                  labelText: 'User ID',
                  hintText: 'UUID of the user',
                ),
              ),
              AppSpacing.verticalMd,
              DropdownButtonFormField<PlatformRole>(
                initialValue: selectedRole,
                decoration: const InputDecoration(labelText: 'Role'),
                items: PlatformRole.values
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.displayName),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setDialogState(() => selectedRole = v);
                  }
                },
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
                if (userIdCtl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ref
                    .read(rbacProvider.notifier)
                    .assignRole(
                      userId: userIdCtl.text.trim(),
                      role: selectedRole,
                    );
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentsTab extends ConsumerWidget {
  final List<RoleAssignment> assignments;

  const _AssignmentsTab({required this.assignments});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    if (assignments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.group_outlined,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            AppSpacing.verticalMd,
            Text('No role assignments', style: theme.textTheme.titleMedium),
            AppSpacing.verticalSm,
            Text(
              'Assign roles to team members to control access',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: assignments.length,
      itemBuilder: (context, index) {
        final a = assignments[index];
        final roleColor = switch (a.role) {
          PlatformRole.superAdmin => AppColors.error,
          PlatformRole.orgOwner || PlatformRole.orgAdmin => AppColors.warning,
          PlatformRole.projectAdmin => AppColors.info,
          _ => AppColors.primary,
        };

        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: roleColor.withAlpha(25),
              child: Icon(Icons.person, color: roleColor, size: 20),
            ),
            title: Text(a.userName ?? a.userId),
            subtitle: Text(a.email ?? '${a.resourceType}: ${a.resourceId}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: roleColor.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                a.role.displayName,
                style: TextStyle(color: roleColor, fontSize: 12),
              ),
            ),
            onLongPress: () {
              ref.read(rbacProvider.notifier).removeRole(a.id);
            },
          ),
        );
      },
    );
  }
}

class _PermissionMatrixTab extends StatelessWidget {
  const _PermissionMatrixTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: PlatformRole.values.length,
      itemBuilder: (context, index) {
        final role = PlatformRole.values[index];
        final perms = RolePermissionMatrix.permissionsFor(role);

        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withAlpha(25),
              child: Text(
                '${perms.length}',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(role.displayName),
            subtitle: Text(
              'Level ${role.level} · ${perms.length} permissions',
              style: theme.textTheme.bodySmall,
            ),
            children: Permission.values.map((p) {
              final has = perms.contains(p);
              return ListTile(
                dense: true,
                leading: Icon(
                  has ? Icons.check_circle : Icons.cancel,
                  color: has ? AppColors.success : AppColors.offline,
                  size: 18,
                ),
                title: Text(
                  p.displayName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: has
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.outline,
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
