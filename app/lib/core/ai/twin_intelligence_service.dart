import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/devices/data/command_repository.dart';
import '../../features/devices/data/device_repository.dart';
import '../../features/devices/data/telemetry_repository.dart';
import '../../features/devices/domain/entities/device_command_entity.dart';
import '../../features/devices/domain/entities/telemetry_entity.dart';
import '../../features/virtual_devices/data/digital_twin_repository.dart';
import '../../features/virtual_devices/domain/entities/digital_twin_state.dart';
import '../../shared/models/result.dart';

class TwinMismatchDetail {
  final String attributeKey;
  final dynamic desiredValue;
  final dynamic reportedValue;
  final DateTime? lastDesiredUpdate;
  final DateTime? lastReportedUpdate;
  final Duration? ageOfMismatch;

  const TwinMismatchDetail({
    required this.attributeKey,
    this.desiredValue,
    this.reportedValue,
    this.lastDesiredUpdate,
    this.lastReportedUpdate,
    this.ageOfMismatch,
  });

  Map<String, dynamic> toJson() => {
    'attribute': attributeKey,
    'desired': desiredValue,
    'reported': reportedValue,
    'age_minutes': ageOfMismatch?.inMinutes,
  };
}

class TwinDiagnosticContext {
  final DigitalTwinState twin;
  final List<TwinMismatchDetail> mismatches;
  final List<DeviceCommand> pendingCommands;
  final List<DeviceCommand> failedCommands;
  final List<TelemetryReading> recentTelemetry;
  final String? deviceName;
  final DateTime? lastSuccessfulSync;
  final List<String> suggestedDiagnostics;

  const TwinDiagnosticContext({
    required this.twin,
    required this.mismatches,
    required this.pendingCommands,
    required this.failedCommands,
    required this.recentTelemetry,
    this.deviceName,
    this.lastSuccessfulSync,
    required this.suggestedDiagnostics,
  });

  Map<String, dynamic> toContextMap() => {
    'device_id': twin.deviceId,
    'device_name': deviceName,
    'sync_status': twin.syncStatus.name,
    'reported_version': twin.reportedVersion,
    'desired_version': twin.desiredVersion,
    'last_sync_at': twin.lastSyncAt?.toIso8601String(),
    'mismatches': mismatches.map((m) => m.toJson()).toList(),
    'pending_commands': pendingCommands.length,
    'failed_commands': failedCommands
        .take(5)
        .map(
          (c) => {
            'type': c.commandType,
            'status': c.status.name,
            'error': c.errorMessage,
            'created_at': c.createdAt.toIso8601String(),
          },
        )
        .toList(),
    'recent_telemetry_count': recentTelemetry.length,
    'suggested_diagnostics': suggestedDiagnostics,
  };
}

class TwinIntelligenceService {
  final DigitalTwinRepository _twinRepo;
  final CommandRepository _commandRepo;
  final TelemetryRepository _telemetryRepo;
  final DeviceRepository _deviceRepo;

  TwinIntelligenceService(
    this._twinRepo,
    this._commandRepo,
    this._telemetryRepo,
    this._deviceRepo,
  );

  Future<Result<TwinDiagnosticContext>> buildDiagnosticContext({
    required String deviceId,
  }) async {
    final twinResult = await _twinRepo.getState(deviceId);
    return twinResult.when(
      success: (twin) async {
        final mismatchKeys = twin.getMismatches();
        final mismatches = mismatchKeys.map((key) {
          final desired = twin.desiredState[key];
          final reported = twin.reportedState[key];
          Duration? age;
          if (twin.desiredAt != null) {
            age = DateTime.now().difference(twin.desiredAt!);
          }
          return TwinMismatchDetail(
            attributeKey: key,
            desiredValue: desired,
            reportedValue: reported,
            lastDesiredUpdate: twin.desiredAt,
            lastReportedUpdate: twin.reportedAt,
            ageOfMismatch: age,
          );
        }).toList();

        final cmdsResult = await _commandRepo.getCommands(
          deviceId: deviceId,
          limit: 20,
        );
        final commands = cmdsResult.when(
          success: (c) => c,
          failure: (_) => <DeviceCommand>[],
        );
        final pending = commands
            .where((c) => c.status == CommandStatus.pending)
            .toList();
        final failed = commands
            .where((c) => c.status == CommandStatus.failed)
            .toList();

        final telResult = await _telemetryRepo.getLatestReadings(
          deviceId: deviceId,
          limit: 50,
        );
        final telemetry = telResult.when(
          success: (r) => r,
          failure: (_) => <TelemetryReading>[],
        );

        String? deviceName;
        final devResult = await _deviceRepo.getDevice(deviceId);
        devResult.when(success: (d) => deviceName = d.name, failure: (_) {});

        final diagnostics = <String>[];
        if (pending.isNotEmpty) {
          diagnostics.add(
            'Check if device is responding to commands (${pending.length} pending)',
          );
        }
        if (failed.isNotEmpty) {
          diagnostics.add(
            'Review failed command error messages (${failed.length} failed)',
          );
        }
        if (twin.syncStatus == TwinSyncStatus.stale) {
          diagnostics.add(
            'Device may be offline or not reporting state — twin is stale',
          );
        }
        if (mismatches.length > 3) {
          diagnostics.add(
            'Multiple attributes out of sync — check network connectivity',
          );
        }
        if (twin.reportedAt != null) {
          final reportedAge = DateTime.now().difference(twin.reportedAt!);
          if (reportedAge.inMinutes > 30) {
            diagnostics.add(
              'Last reported state is ${reportedAge.inMinutes} minutes old',
            );
          }
        }
        if (diagnostics.isEmpty) {
          diagnostics.add('Twin state appears healthy');
        }

        return Result.success(
          TwinDiagnosticContext(
            twin: twin,
            mismatches: mismatches,
            pendingCommands: pending,
            failedCommands: failed,
            recentTelemetry: telemetry,
            deviceName: deviceName,
            lastSuccessfulSync: twin.lastSyncAt,
            suggestedDiagnostics: diagnostics,
          ),
        );
      },
      failure: (f) => Result.failure(f),
    );
  }

  String explainMismatch(TwinMismatchDetail mismatch) {
    final age = mismatch.ageOfMismatch;
    final ageStr = age != null
        ? (age.inHours > 0
              ? '${age.inHours} hours ago'
              : '${age.inMinutes} minutes ago')
        : 'unknown time';
    return 'The desired ${mismatch.attributeKey} is ${mismatch.desiredValue}, '
        'but the device reports ${mismatch.reportedValue}. '
        'The desired state was set $ageStr.';
  }
}

final twinIntelligenceServiceProvider = Provider<TwinIntelligenceService>((
  ref,
) {
  return TwinIntelligenceService(
    ref.watch(digitalTwinRepositoryProvider),
    ref.watch(commandRepositoryProvider),
    ref.watch(telemetryRepositoryProvider),
    ref.watch(deviceRepositoryProvider),
  );
});
