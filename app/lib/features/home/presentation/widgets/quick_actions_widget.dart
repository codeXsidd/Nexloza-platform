import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/route_names.dart';
import '../../../../theme/app_spacing.dart';

class QuickActionsWidget extends StatelessWidget {
  const QuickActionsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick Actions', style: theme.textTheme.titleMedium),
            AppSpacing.verticalMd,
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ActionChip(
                  icon: Icons.add_circle_outline,
                  label: 'New Project',
                  onTap: () => context.pushNamed(RouteNames.createProject),
                ),
                _ActionChip(
                  icon: Icons.add_to_queue,
                  label: 'Add Device',
                  onTap: () => context.pushNamed(RouteNames.addDevice),
                ),
                _ActionChip(
                  icon: Icons.auto_awesome,
                  label: 'Automation',
                  onTap: () => context.pushNamed(RouteNames.createAutomation),
                ),
                _ActionChip(
                  icon: Icons.smart_toy,
                  label: 'Ask AI',
                  onTap: () => context.pushNamed(RouteNames.aiAssistant),
                ),
                _ActionChip(
                  icon: Icons.dashboard,
                  label: 'Dashboards',
                  onTap: () => context.pushNamed(RouteNames.dashboards),
                ),
                _ActionChip(
                  icon: Icons.memory,
                  label: 'Device Studio',
                  onTap: () => context.pushNamed(RouteNames.deviceStudio),
                ),
                _ActionChip(
                  icon: Icons.theater_comedy,
                  label: 'Scenes',
                  onTap: () => context.pushNamed(RouteNames.scenes),
                ),
                _ActionChip(
                  icon: Icons.analytics,
                  label: 'Analytics',
                  onTap: () => context.pushNamed(RouteNames.analytics),
                ),
                _ActionChip(
                  icon: Icons.account_tree,
                  label: 'Rules',
                  onTap: () => context.pushNamed(RouteNames.rules),
                ),
                _ActionChip(
                  icon: Icons.notifications_active,
                  label: 'Alarms',
                  onTap: () => context.pushNamed(RouteNames.alarms),
                ),
                _ActionChip(
                  icon: Icons.devices_other,
                  label: 'Fleet',
                  onTap: () => context.pushNamed(
                    RouteNames.fleetDashboard,
                    pathParameters: {'projectId': ''},
                  ),
                ),
                _ActionChip(
                  icon: Icons.mic,
                  label: 'Voice',
                  onTap: () => context.pushNamed(RouteNames.voiceCommand),
                ),
                _ActionChip(
                  icon: Icons.system_update,
                  label: 'Firmware',
                  onTap: () => context.pushNamed(RouteNames.firmware),
                ),
                _ActionChip(
                  icon: Icons.history,
                  label: 'Audit Log',
                  onTap: () => context.pushNamed(
                    RouteNames.auditLogs,
                    pathParameters: {'projectId': ''},
                  ),
                ),
                _ActionChip(
                  icon: Icons.api,
                  label: 'API Gateway',
                  onTap: () => context.pushNamed(RouteNames.apiGateway),
                ),
                _ActionChip(
                  icon: Icons.code,
                  label: 'SDK Portal',
                  onTap: () => context.pushNamed(RouteNames.sdkPortal),
                ),
                _ActionChip(
                  icon: Icons.security,
                  label: 'Security',
                  onTap: () => context.pushNamed(RouteNames.security),
                ),
                _ActionChip(
                  icon: Icons.monitor_heart,
                  label: 'App Health',
                  onTap: () => context.pushNamed(RouteNames.appHealth),
                ),
                _ActionChip(
                  icon: Icons.receipt_long,
                  label: 'Billing',
                  onTap: () => context.pushNamed(RouteNames.billing),
                ),
                _ActionChip(
                  icon: Icons.admin_panel_settings,
                  label: 'RBAC',
                  onTap: () => context.pushNamed(RouteNames.rbac),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ActionChip(
      avatar: Icon(icon, size: 18, color: theme.colorScheme.primary),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
