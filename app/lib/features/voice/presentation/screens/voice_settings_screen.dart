import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_spacing.dart';

class VoiceSettingsScreen extends ConsumerWidget {
  const VoiceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Voice Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SectionHeader(title: 'NexIoza Voice', theme: theme),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Voice Control'),
                  subtitle: const Text('Enable native NexIoza voice commands'),
                  value: true,
                  onChanged: (_) {},
                  secondary: const Icon(Icons.mic),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: const Text('Language'),
                  subtitle: const Text('English (US)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Voice Feedback'),
                  subtitle: const Text('Speak command results aloud'),
                  value: true,
                  onChanged: (_) {},
                  secondary: const Icon(Icons.volume_up),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(title: 'External Assistants', theme: theme),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.smart_toy),
                  title: const Text('Amazon Alexa'),
                  subtitle: const Text('Not linked'),
                  trailing: FilledButton.tonal(
                    onPressed: () {},
                    child: const Text('Link'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.home),
                  title: const Text('Google Home'),
                  subtitle: const Text('Not linked'),
                  trailing: FilledButton.tonal(
                    onPressed: () {},
                    child: const Text('Link'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(title: 'Device Exposure', theme: theme),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Auto-Expose Devices'),
                  subtitle: const Text(
                    'Automatically share new physical devices with linked assistants',
                  ),
                  value: false,
                  onChanged: (_) {},
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Expose Virtual Devices'),
                  subtitle: const Text(
                    'Share virtual/simulated devices with external assistants (not recommended)',
                  ),
                  value: false,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(title: 'Privacy & Security', theme: theme),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Voice Command Logging'),
                  subtitle: const Text('Log all voice commands for audit'),
                  value: true,
                  onChanged: (_) {},
                  secondary: const Icon(Icons.history),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Clear Voice History'),
                  subtitle: const Text('Delete all stored voice command logs'),
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final ThemeData theme;

  const _SectionHeader({required this.title, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
