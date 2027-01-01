import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';

enum AiActionStatus { idle, confirming, executing, success, failed }

class AiActionCard extends StatefulWidget {
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback? onCancel;
  final IconData? icon;
  final bool isDestructive;
  final String? affectedTarget;

  const AiActionCard({
    super.key,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.onCancel,
    this.icon,
    this.isDestructive = false,
    this.affectedTarget,
  });

  @override
  State<AiActionCard> createState() => _AiActionCardState();
}

class _AiActionCardState extends State<AiActionCard> {
  AiActionStatus _status = AiActionStatus.idle;

  void _handleAction() {
    if (_status == AiActionStatus.idle) {
      setState(() => _status = AiActionStatus.confirming);
      return;
    }

    if (_status == AiActionStatus.confirming) {
      setState(() => _status = AiActionStatus.executing);
      try {
        widget.onAction();
        setState(() => _status = AiActionStatus.success);
      } catch (_) {
        setState(() => _status = AiActionStatus.failed);
      }
    }
  }

  void _handleCancel() {
    if (_status == AiActionStatus.confirming) {
      setState(() => _status = AiActionStatus.idle);
    } else {
      widget.onCancel?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  widget.icon ?? Icons.smart_toy_outlined,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(widget.title, style: theme.textTheme.titleSmall),
                ),
                _StatusChip(status: _status),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (widget.affectedTarget != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(
                    Icons.device_hub,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.affectedTarget!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
            if (widget.isDestructive &&
                _status == AiActionStatus.confirming) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.warning.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'This action will change device state. '
                        'Please confirm to proceed.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (_status == AiActionStatus.idle ||
                    _status == AiActionStatus.confirming)
                  TextButton(
                    onPressed: _handleCancel,
                    child: Text(
                      _status == AiActionStatus.confirming
                          ? 'Cancel'
                          : 'Dismiss',
                    ),
                  ),
                const SizedBox(width: 8),
                if (_status == AiActionStatus.idle)
                  FilledButton(
                    onPressed: _handleAction,
                    child: Text(widget.actionLabel),
                  ),
                if (_status == AiActionStatus.confirming)
                  FilledButton(
                    onPressed: _handleAction,
                    style: widget.isDestructive
                        ? FilledButton.styleFrom(
                            backgroundColor: AppColors.error,
                          )
                        : null,
                    child: const Text('Confirm'),
                  ),
                if (_status == AiActionStatus.executing)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                if (_status == AiActionStatus.success)
                  const Icon(Icons.check_circle, color: AppColors.success),
                if (_status == AiActionStatus.failed)
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _status = AiActionStatus.idle),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Retry'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final AiActionStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      AiActionStatus.idle => ('Proposed', Colors.grey),
      AiActionStatus.confirming => ('Confirm?', AppColors.warning),
      AiActionStatus.executing => ('Executing', AppColors.primary),
      AiActionStatus.success => ('Done', AppColors.success),
      AiActionStatus.failed => ('Failed', AppColors.error),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
