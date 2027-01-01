import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_spacing.dart';
import '../../../devices/domain/entities/device_entity.dart';
import '../../../devices/presentation/providers/device_provider.dart';
import '../providers/fleet_provider.dart';

class FleetDataExportScreen extends ConsumerStatefulWidget {
  final String projectId;

  const FleetDataExportScreen({super.key, required this.projectId});

  @override
  ConsumerState<FleetDataExportScreen> createState() =>
      _FleetDataExportScreenState();
}

class _FleetDataExportScreenState extends ConsumerState<FleetDataExportScreen> {
  String? _selectedDeviceId;
  DateTimeRange? _dateRange;
  bool _isExporting = false;
  List<Map<String, dynamic>>? _exportedData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final devicesAsync = ref.watch(projectDevicesProvider(widget.projectId));

    return Scaffold(
      appBar: AppBar(title: const Text('Data Export')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export Telemetry Data',
                    style: theme.textTheme.titleMedium,
                  ),
                  AppSpacing.verticalMd,
                  devicesAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const Text('Failed to load devices'),
                    data: (devices) => _buildDeviceSelector(theme, devices),
                  ),
                  AppSpacing.verticalMd,
                  _buildDateRangeSelector(theme),
                  AppSpacing.verticalLg,
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isExporting ? null : _exportData,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download),
                      label: Text(
                        _isExporting ? 'Exporting...' : 'Export Data',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_exportedData != null) ...[
            AppSpacing.verticalLg,
            _buildExportResult(theme),
          ],
        ],
      ),
    );
  }

  Widget _buildDeviceSelector(ThemeData theme, List<Device> devices) {
    return DropdownButtonFormField<String?>(
      initialValue: _selectedDeviceId,
      decoration: const InputDecoration(
        labelText: 'Device',
        border: OutlineInputBorder(),
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('All Devices')),
        ...devices.map(
          (d) => DropdownMenuItem(value: d.id, child: Text(d.name)),
        ),
      ],
      onChanged: (value) => setState(() => _selectedDeviceId = value),
    );
  }

  Widget _buildDateRangeSelector(ThemeData theme) {
    return InkWell(
      onTap: () async {
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2024),
          lastDate: DateTime.now(),
          initialDateRange: _dateRange,
        );
        if (range != null) setState(() => _dateRange = range);
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date Range (optional)',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.date_range),
        ),
        child: Text(
          _dateRange != null
              ? '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}'
              : 'All time',
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }

  Widget _buildExportResult(ThemeData theme) {
    final data = _exportedData!;
    final jsonStr = const JsonEncoder.withIndent('  ').convert(data);

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Export Result', style: theme.textTheme.titleMedium),
                Row(
                  children: [
                    Text(
                      '${data.length} rows',
                      style: theme.textTheme.labelMedium,
                    ),
                    AppSpacing.horizontalSm,
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18),
                      tooltip: 'Copy JSON',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: jsonStr));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            AppSpacing.verticalSm,
            Container(
              height: 300,
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: Text(
                  jsonStr.length > 5000
                      ? '${jsonStr.substring(0, 5000)}\n\n... (${data.length} total rows, truncated for display)'
                      : jsonStr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    setState(() => _isExporting = true);

    final data = await ref
        .read(fleetProvider.notifier)
        .exportTelemetry(
          deviceId: _selectedDeviceId,
          from: _dateRange?.start,
          to: _dateRange?.end,
        );

    setState(() {
      _isExporting = false;
      _exportedData = data;
    });

    if (data == null || data.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No data found for the selected filters'),
          ),
        );
      }
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
