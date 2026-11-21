import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/devices/data/command_repository.dart';
import '../../features/devices/data/device_repository.dart';
import '../../features/devices/data/telemetry_repository.dart';
import '../../features/virtual_devices/data/digital_twin_repository.dart';
import '../../shared/models/result.dart';
import 'voice_command_adapter.dart';

class VoiceDeviceMatch {
  final String deviceId;
  final String deviceName;
  final bool isOnline;

  const VoiceDeviceMatch({
    required this.deviceId,
    required this.deviceName,
    required this.isOnline,
  });
}

class VoiceDeviceState {
  final String deviceId;
  final String deviceName;
  final bool isOnline;
  final Map<String, dynamic> state;
  final DateTime? lastUpdated;

  const VoiceDeviceState({
    required this.deviceId,
    required this.deviceName,
    required this.isOnline,
    required this.state,
    this.lastUpdated,
  });
}

class VoiceCommandService {
  final DeviceRepository _deviceRepo;
  final CommandRepository _commandRepo;
  final TelemetryRepository _telemetryRepo;
  final DigitalTwinRepository _twinRepo;

  VoiceCommandService(
    this._deviceRepo,
    this._commandRepo,
    this._telemetryRepo,
    this._twinRepo,
  );

  Future<Result<List<VoiceDeviceMatch>>> findDevicesByName({
    required String name,
    required String projectId,
    bool excludeVirtual = true,
  }) async {
    final result = await _deviceRepo.getDevices(
      projectId: projectId,
      pageSize: 100,
    );
    return result.when(
      success: (devices) {
        final normalized = name.toLowerCase().trim();
        final matches = devices.where((d) {
          if (excludeVirtual && d.isVirtual) return false;
          final deviceName = d.name.toLowerCase();
          return deviceName == normalized ||
              deviceName.contains(normalized) ||
              normalized.contains(deviceName);
        }).toList();
        return Result.success(
          matches
              .map(
                (d) => VoiceDeviceMatch(
                  deviceId: d.id,
                  deviceName: d.name,
                  isOnline: d.isOnline,
                ),
              )
              .toList(),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<VoiceCommandResult>> executeCommand(
    VoiceCommandRequest request,
  ) async {
    final deviceResult = await _deviceRepo.getDevice(request.deviceId);
    return await deviceResult.when(
      success: (device) async {
        if (!device.isOnline) {
          return Result.success(
            VoiceCommandResult.error(
              '${device.name} appears to be offline. Command may not be delivered.',
            ),
          );
        }

        final cmdResult = await _commandRepo.sendCommand(
          deviceId: request.deviceId,
          commandType: request.commandType,
          payload: request.commandPayload,
        );

        return cmdResult.when(
          success: (command) => Result.success(
            VoiceCommandResult.ok(
              commandId: command.id,
              message: 'Command sent to ${device.name}',
              isAsync: true,
            ),
          ),
          failure: (f) => Result.success(
            VoiceCommandResult.error('Failed to send command: ${f.message}'),
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<VoiceDeviceState>> queryDeviceState(String deviceId) async {
    final deviceResult = await _deviceRepo.getDevice(deviceId);
    return await deviceResult.when(
      success: (device) async {
        final state = <String, dynamic>{
          'is_online': device.isOnline,
          'device_type': device.deviceType,
        };

        final twinResult = await _twinRepo.getState(deviceId);
        twinResult.when(
          success: (twin) {
            state['reported'] = twin.reportedState;
            state['desired'] = twin.desiredState;
            state['sync_status'] = twin.syncStatus.name;
          },
          failure: (_) {},
        );

        final telResult = await _telemetryRepo.getLatestReadings(
          deviceId: deviceId,
          limit: 10,
        );
        telResult.when(
          success: (readings) {
            final sensorData = <String, dynamic>{};
            for (final r in readings) {
              sensorData[r.sensorKey] = {
                'value': r.value,
                'unit': null,
                'recorded_at': r.recordedAt.toIso8601String(),
              };
            }
            state['sensors'] = sensorData;
          },
          failure: (_) {},
        );

        return Result.success(
          VoiceDeviceState(
            deviceId: device.id,
            deviceName: device.name,
            isOnline: device.isOnline,
            state: state,
            lastUpdated: device.lastSeenAt,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<List<VoiceDeviceState>>> queryProjectDevices({
    required String projectId,
    bool onlineOnly = false,
    bool offlineOnly = false,
  }) async {
    final result = await _deviceRepo.getDevices(
      projectId: projectId,
      pageSize: 50,
    );
    return result.when(
      success: (devices) {
        var filtered = devices.where((d) => !d.isVirtual);
        if (onlineOnly) filtered = filtered.where((d) => d.isOnline);
        if (offlineOnly) filtered = filtered.where((d) => !d.isOnline);
        return Result.success(
          filtered
              .map(
                (d) => VoiceDeviceState(
                  deviceId: d.id,
                  deviceName: d.name,
                  isOnline: d.isOnline,
                  state: {'device_type': d.deviceType},
                  lastUpdated: d.lastSeenAt,
                ),
              )
              .toList(),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  Future<Result<Map<String, dynamic>>> querySensorReading({
    required String deviceId,
    required String sensorKey,
  }) async {
    final result = await _telemetryRepo.getLatestReadings(
      deviceId: deviceId,
      limit: 5,
    );
    return result.when(
      success: (readings) {
        final match = readings.where((r) => r.sensorKey == sensorKey);
        if (match.isEmpty) {
          return Result.success(<String, dynamic>{
            'available': false,
            'message': 'No readings found for sensor $sensorKey',
          });
        }
        final latest = match.first;
        return Result.success(<String, dynamic>{
          'available': true,
          'sensor_key': latest.sensorKey,
          'value': latest.value,
          'recorded_at': latest.recordedAt.toIso8601String(),
        });
      },
      failure: (f) => Result.failure(f),
    );
  }
}

final voiceCommandServiceProvider = Provider<VoiceCommandService>((ref) {
  return VoiceCommandService(
    ref.watch(deviceRepositoryProvider),
    ref.watch(commandRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(digitalTwinRepositoryProvider),
  );
});
