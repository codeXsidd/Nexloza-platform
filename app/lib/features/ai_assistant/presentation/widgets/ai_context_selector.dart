import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_spacing.dart';
import '../../../devices/presentation/providers/device_provider.dart';
import '../../../projects/presentation/providers/project_provider.dart';

class AiContextSelector extends ConsumerStatefulWidget {
  final String? initialProjectId;
  final String? initialDeviceId;
  final String initialContextType;
  final void Function(String? projectId, String? deviceId, String contextType)
  onApply;

  const AiContextSelector({
    super.key,
    this.initialProjectId,
    this.initialDeviceId,
    this.initialContextType = 'general',
    required this.onApply,
  });

  @override
  ConsumerState<AiContextSelector> createState() => _AiContextSelectorState();
}

class _AiContextSelectorState extends ConsumerState<AiContextSelector> {
  late String? _projectId;
  late String? _deviceId;
  late String _contextType;

  static const _contextTypes = [
    ('general', 'General', Icons.chat_outlined),
    ('device', 'Device', Icons.devices_other_outlined),
    ('alarm', 'Alarm', Icons.warning_amber_outlined),
    ('telemetry', 'Telemetry', Icons.sensors_outlined),
    ('automation', 'Automation', Icons.auto_awesome_outlined),
    ('digitalTwin', 'Digital Twin', Icons.cloud_sync_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _projectId = widget.initialProjectId;
    _deviceId = widget.initialDeviceId;
    _contextType = widget.initialContextType;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projects = ref.watch(projectsProvider);
    final devices = _projectId != null
        ? ref.watch(projectDevicesProvider(_projectId!))
        : null;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          AppSpacing.verticalMd,
          Text('AI Context', style: theme.textTheme.titleMedium),
          AppSpacing.verticalMd,

          Text('Project', style: theme.textTheme.labelMedium),
          AppSpacing.verticalXs,
          projects.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('Failed to load projects'),
            data: (list) => DropdownButtonFormField<String>(
              initialValue: _projectId,
              decoration: const InputDecoration(
                hintText: 'Select a project',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All projects'),
                ),
                ...list.map(
                  (p) => DropdownMenuItem(value: p.id, child: Text(p.name)),
                ),
              ],
              onChanged: (v) => setState(() {
                _projectId = v;
                _deviceId = null;
              }),
            ),
          ),
          AppSpacing.verticalMd,

          Text('Device', style: theme.textTheme.labelMedium),
          AppSpacing.verticalXs,
          if (devices != null)
            devices.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Failed to load devices'),
              data: (list) => DropdownButtonFormField<String>(
                initialValue: _deviceId,
                decoration: const InputDecoration(
                  hintText: 'Select a device (optional)',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('No specific device'),
                  ),
                  ...list.map(
                    (d) => DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ),
                ],
                onChanged: (v) => setState(() => _deviceId = v),
              ),
            )
          else
            const InputDecorator(
              decoration: InputDecoration(
                hintText: 'Select a project first',
                isDense: true,
                enabled: false,
              ),
              child: Text('Select a project first'),
            ),
          AppSpacing.verticalMd,

          Text('Context Type', style: theme.textTheme.labelMedium),
          AppSpacing.verticalSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _contextTypes.map((ct) {
              final isSelected = _contextType == ct.$1;
              return ChoiceChip(
                avatar: Icon(ct.$3, size: 16),
                label: Text(ct.$2),
                selected: isSelected,
                onSelected: (_) => setState(() => _contextType = ct.$1),
              );
            }).toList(),
          ),
          AppSpacing.verticalLg,

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                widget.onApply(_projectId, _deviceId, _contextType);
                Navigator.pop(context);
              },
              child: const Text('Apply'),
            ),
          ),
          AppSpacing.verticalSm,
        ],
      ),
    );
  }
}
