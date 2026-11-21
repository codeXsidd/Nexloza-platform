import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/security_entity.dart';
import '../providers/security_provider.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(securityProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(securityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Security & Privacy')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _SecurityScoreCard(score: state.securityScore),
                AppSpacing.verticalMd,
                _SectionHeader(title: 'Two-Factor Authentication'),
                AppSpacing.verticalSm,
                _TwoFactorCard(config: state.twoFactor),
                AppSpacing.verticalMd,
                _SectionHeader(
                  title: 'Active Sessions',
                  trailing: state.sessions.length > 1
                      ? TextButton(
                          onPressed: () => ref
                              .read(securityProvider.notifier)
                              .revokeAllOther(),
                          child: const Text('Revoke All Others'),
                        )
                      : null,
                ),
                AppSpacing.verticalSm,
                ...state.sessions.map(
                  (s) => _SessionTile(
                    session: s,
                    onRevoke: () =>
                        ref.read(securityProvider.notifier).revokeSession(s.id),
                  ),
                ),
                AppSpacing.verticalMd,
                _SectionHeader(title: 'Data & Privacy (GDPR)'),
                AppSpacing.verticalSm,
                ...GdprAction.values.map(
                  (action) => _GdprActionTile(
                    action: action,
                    onTap: () => _confirmGdprAction(context, action),
                  ),
                ),
                if (state.gdprRequests.isNotEmpty) ...[
                  AppSpacing.verticalMd,
                  _SectionHeader(title: 'GDPR Request History'),
                  AppSpacing.verticalSm,
                  ...state.gdprRequests.map(
                    (r) => _GdprRequestTile(request: r),
                  ),
                ],
                AppSpacing.verticalLg,
              ],
            ),
    );
  }

  void _confirmGdprAction(BuildContext context, GdprAction action) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action.displayName),
        content: Text(
          action == GdprAction.delete
              ? 'This action is irreversible. All your data will be permanently deleted. Are you sure?'
              : 'Are you sure you want to proceed with this request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: action == GdprAction.delete
                ? FilledButton.styleFrom(backgroundColor: AppColors.error)
                : null,
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await ref
                  .read(securityProvider.notifier)
                  .submitGdprRequest(action);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Request submitted'
                          : 'Failed to submit request',
                    ),
                  ),
                );
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _SecurityScoreCard extends StatelessWidget {
  final SecurityScore score;

  const _SecurityScoreCard({required this.score});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = score.score >= 75
        ? AppColors.success
        : score.score >= 50
        ? AppColors.warning
        : AppColors.error;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: score.score / 100,
                    strokeWidth: 6,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    color: color,
                  ),
                  Text(
                    score.grade,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.horizontalMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Security Score', style: theme.textTheme.titleMedium),
                  Text(
                    '${score.score}/100 — ${_recommendation(score)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _recommendation(SecurityScore s) {
    if (!s.has2fa) return 'Enable 2FA for +30 points';
    if (!s.hasStrongPassword) return 'Use a stronger password';
    if (s.activeSessions > 3) return 'Review active sessions';
    return 'Looking good!';
  }
}

class _TwoFactorCard extends StatelessWidget {
  final TwoFactorConfig config;

  const _TwoFactorCard({required this.config});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: config.isEnabled
              ? AppColors.success.withAlpha(25)
              : AppColors.warning.withAlpha(25),
          child: Icon(
            config.isEnabled ? Icons.verified_user : Icons.shield_outlined,
            color: config.isEnabled ? AppColors.success : AppColors.warning,
          ),
        ),
        title: Text(config.isEnabled ? '2FA Enabled' : '2FA Not Enabled'),
        subtitle: Text(
          config.isEnabled
              ? '${config.method.displayName} active'
              : 'Add an extra layer of security',
        ),
        trailing: FilledButton.tonal(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  config.isEnabled
                      ? '2FA management requires backend configuration'
                      : '2FA setup requires backend configuration',
                ),
              ),
            );
          },
          child: Text(config.isEnabled ? 'Manage' : 'Enable'),
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final UserSession session;
  final VoidCallback onRevoke;

  const _SessionTile({required this.session, required this.onRevoke});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = session.status == SessionStatus.active;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Icon(
          _deviceIcon(session.deviceDisplay),
          color: isActive ? AppColors.success : theme.colorScheme.outline,
        ),
        title: Row(
          children: [
            Text(session.deviceDisplay),
            if (session.isCurrent) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Current',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '${session.ipAddress ?? 'Unknown IP'} · '
          '${_formatTime(session.lastActiveAt)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: isActive && !session.isCurrent
            ? IconButton(
                icon: const Icon(Icons.logout, size: 20),
                tooltip: 'Revoke',
                onPressed: onRevoke,
              )
            : null,
      ),
    );
  }

  IconData _deviceIcon(String device) {
    if (device.contains('Android')) return Icons.phone_android;
    if (device.contains('iOS') || device.contains('iPhone')) {
      return Icons.phone_iphone;
    }
    if (device.contains('Windows')) return Icons.desktop_windows;
    if (device.contains('Mac') || device.contains('macOS')) {
      return Icons.laptop_mac;
    }
    if (device.contains('Linux')) return Icons.computer;
    return Icons.devices;
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 5) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _GdprActionTile extends StatelessWidget {
  final GdprAction action;
  final VoidCallback onTap;

  const _GdprActionTile({required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDestructive = action == GdprAction.delete;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Icon(
          _iconFor(action),
          color: isDestructive ? AppColors.error : null,
        ),
        title: Text(
          action.displayName,
          style: isDestructive ? TextStyle(color: AppColors.error) : null,
        ),
        subtitle: Text(action.description),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  IconData _iconFor(GdprAction a) => switch (a) {
    GdprAction.export => Icons.download,
    GdprAction.delete => Icons.delete_forever,
    GdprAction.anonymize => Icons.person_off,
    GdprAction.consent => Icons.policy,
  };
}

class _GdprRequestTile extends StatelessWidget {
  final GdprRequest request;

  const _GdprRequestTile({required this.request});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        title: Text(request.action.displayName),
        subtitle: Text('Requested: ${_formatDate(request.requestedAt)}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: request.isPending
                ? AppColors.warning.withAlpha(25)
                : AppColors.success.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            request.status.toUpperCase(),
            style: TextStyle(
              color: request.isPending ? AppColors.warning : AppColors.success,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}
