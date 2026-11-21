import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_spacing.dart';

class VoiceIntegrationsScreen extends ConsumerWidget {
  const VoiceIntegrationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Voice Integrations')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _IntegrationCard(
            theme: theme,
            icon: Icons.smart_toy,
            title: 'Amazon Alexa',
            description:
                'Control NexIoza devices with Alexa voice commands. '
                'Requires the NexIoza Alexa Smart Home skill.',
            status: 'Not Linked',
            statusColor: theme.colorScheme.outline,
            features: const [
              'Power on/off',
              'Brightness control',
              'Fan speed (percentage)',
              'Color control',
              'State reporting',
              'Device discovery',
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _IntegrationCard(
            theme: theme,
            icon: Icons.home,
            title: 'Google Home',
            description:
                'Control NexIoza devices with Google Assistant. '
                'Requires NexIoza action in the Google Home app.',
            status: 'Not Linked',
            statusColor: theme.colorScheme.outline,
            features: const [
              'On/Off control',
              'Brightness control',
              'Fan speed',
              'Color setting',
              'Temperature setting',
              'Lock/Unlock',
              'Open/Close',
              'Device sync',
              'State query',
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            color: theme.colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'External assistant integrations are in development preview. '
                      'They require Alexa/Google certification before public availability.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntegrationCard extends StatelessWidget {
  final ThemeData theme;
  final IconData icon;
  final String title;
  final String description;
  final String status;
  final Color statusColor;
  final List<String> features;

  const _IntegrationCard({
    required this.theme,
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
    required this.statusColor,
    required this.features,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 28),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      Text(
                        status,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () {},
                  child: const Text('Link Account'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Supported Features',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: features
                  .map(
                    (f) => Chip(
                      label: Text(f),
                      labelStyle: theme.textTheme.bodySmall,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
