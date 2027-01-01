import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../providers/ai_provider.dart';

class AiStatusBadge extends StatelessWidget {
  final AiProviderStatus status;
  final bool showLabel;

  const AiStatusBadge({
    super.key,
    required this.status,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final (color, tooltip) = switch (status) {
      AiProviderStatus.active => (AppColors.online, 'Grok AI: Active'),
      AiProviderStatus.validating => (AppColors.warning, 'Grok AI: Validating'),
      AiProviderStatus.invalid => (AppColors.error, 'Grok AI: Invalid Key'),
      AiProviderStatus.error => (AppColors.error, 'Grok AI: Error'),
      AiProviderStatus.rateLimited => (
        AppColors.warning,
        'Grok AI: Rate Limited',
      ),
      AiProviderStatus.unavailable => (
        AppColors.offline,
        'Grok AI: Unavailable',
      ),
      AiProviderStatus.notConfigured => (
        AppColors.offline,
        'Grok AI: Not Configured',
      ),
    };

    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          if (showLabel) ...[
            const SizedBox(width: 6),
            Text(
              status.displayName,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: color),
            ),
          ],
        ],
      ),
    );
  }
}
