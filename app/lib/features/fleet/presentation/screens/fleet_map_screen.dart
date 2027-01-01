import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_spacing.dart';
import '../../domain/entities/device_group_entity.dart';
import '../providers/fleet_provider.dart';

class FleetMapScreen extends ConsumerWidget {
  final String projectId;

  const FleetMapScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fleet = ref.watch(fleetProvider);
    final locations = fleet.deviceLocations;
    final zones = fleet.geofenceZones;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_outlined),
            tooltip: 'Add Geofence',
            onPressed: () => _showCreateGeofenceDialog(context, ref),
          ),
        ],
      ),
      body: locations.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 64,
                    color: theme.colorScheme.outline,
                  ),
                  AppSpacing.verticalMd,
                  Text(
                    'No device locations available',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  AppSpacing.verticalXs,
                  Text(
                    'Set latitude/longitude in device metadata\nto see devices on the map',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                _MapPlaceholder(locations: locations, zones: zones),
                Expanded(
                  child: _DeviceLocationList(
                    locations: locations,
                    zones: zones,
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _showCreateGeofenceDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    final radiusCtrl = TextEditingController(text: '500');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Geofence Zone'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Zone Name'),
                autofocus: true,
              ),
              AppSpacing.verticalSm,
              TextField(
                controller: latCtrl,
                decoration: const InputDecoration(labelText: 'Center Latitude'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              AppSpacing.verticalSm,
              TextField(
                controller: lngCtrl,
                decoration: const InputDecoration(
                  labelText: 'Center Longitude',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              AppSpacing.verticalSm,
              TextField(
                controller: radiusCtrl,
                decoration: const InputDecoration(labelText: 'Radius (meters)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result == true && nameCtrl.text.trim().isNotEmpty) {
      final lat = double.tryParse(latCtrl.text);
      final lng = double.tryParse(lngCtrl.text);
      final radius = double.tryParse(radiusCtrl.text);
      if (lat != null && lng != null && radius != null) {
        await ref
            .read(fleetProvider.notifier)
            .createGeofenceZone(
              name: nameCtrl.text.trim(),
              centerLatitude: lat,
              centerLongitude: lng,
              radiusMeters: radius,
            );
      }
    }

    nameCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
    radiusCtrl.dispose();
  }
}

class _MapPlaceholder extends StatelessWidget {
  final List<DeviceLocation> locations;
  final List<GeofenceZone> zones;

  const _MapPlaceholder({required this.locations, required this.zones});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final online = locations.where((l) => l.isOnline).length;

    return Container(
      height: 280,
      margin: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map, size: 48, color: theme.colorScheme.outline),
                AppSpacing.verticalSm,
                Text(
                  'Interactive map requires map SDK integration',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                Text(
                  '(e.g., flutter_map, google_maps_flutter)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: AppSpacing.sm,
            right: AppSpacing.sm,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.online,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('$online', style: theme.textTheme.labelSmall),
                    const SizedBox(width: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.offline,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${locations.length - online}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (zones.isNotEmpty)
            Positioned(
              bottom: AppSpacing.sm,
              left: AppSpacing.sm,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    '${zones.length} geofence zone${zones.length == 1 ? '' : 's'}',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceLocationList extends StatelessWidget {
  final List<DeviceLocation> locations;
  final List<GeofenceZone> zones;

  const _DeviceLocationList({required this.locations, required this.zones});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: 'Devices (${locations.length})'),
              Tab(text: 'Geofences (${zones.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  itemCount: locations.length,
                  itemBuilder: (_, i) {
                    final loc = locations[i];
                    final insideZones = zones
                        .where(
                          (z) => z.containsPoint(loc.latitude, loc.longitude),
                        )
                        .toList();

                    return ListTile(
                      leading: Icon(
                        Icons.location_on,
                        color: loc.isOnline
                            ? AppColors.online
                            : AppColors.offline,
                      ),
                      title: Text(loc.deviceName),
                      subtitle: Text(
                        '${loc.latitude.toStringAsFixed(4)}, '
                        '${loc.longitude.toStringAsFixed(4)}'
                        '${insideZones.isNotEmpty ? ' · In: ${insideZones.map((z) => z.name).join(', ')}' : ''}',
                      ),
                      trailing: loc.isOnline
                          ? const Icon(
                              Icons.circle,
                              color: AppColors.online,
                              size: 10,
                            )
                          : const Icon(
                              Icons.circle,
                              color: AppColors.offline,
                              size: 10,
                            ),
                    );
                  },
                ),
                ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  itemCount: zones.length,
                  itemBuilder: (_, i) {
                    final zone = zones[i];
                    final devicesInside = locations
                        .where(
                          (l) => zone.containsPoint(l.latitude, l.longitude),
                        )
                        .length;

                    return ListTile(
                      leading: Icon(
                        Icons.fence,
                        color: zone.isActive
                            ? AppColors.primary
                            : theme.colorScheme.outline,
                      ),
                      title: Text(zone.name),
                      subtitle: Text(
                        '${zone.radiusMeters.toStringAsFixed(0)}m radius · '
                        '$devicesInside devices inside',
                      ),
                      trailing: zone.isActive
                          ? const Chip(label: Text('Active'))
                          : const Chip(label: Text('Inactive')),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
