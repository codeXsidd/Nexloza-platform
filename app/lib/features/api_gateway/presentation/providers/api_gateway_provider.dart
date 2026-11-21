import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_gateway_repository.dart';
import '../../domain/entities/api_gateway_entity.dart';

class ApiGatewayState {
  final List<ApiEndpoint> endpoints;
  final List<ApiUsageLog> usageLogs;
  final bool isLoading;
  final String? selectedVersion;
  final String? error;

  const ApiGatewayState({
    this.endpoints = const [],
    this.usageLogs = const [],
    this.isLoading = false,
    this.selectedVersion,
    this.error,
  });

  ApiGatewayState copyWith({
    List<ApiEndpoint>? endpoints,
    List<ApiUsageLog>? usageLogs,
    bool? isLoading,
    String? selectedVersion,
    String? error,
    bool clearVersion = false,
  }) =>
      ApiGatewayState(
        endpoints: endpoints ?? this.endpoints,
        usageLogs: usageLogs ?? this.usageLogs,
        isLoading: isLoading ?? this.isLoading,
        selectedVersion:
            clearVersion ? null : (selectedVersion ?? this.selectedVersion),
        error: error,
      );
}

class ApiGatewayNotifier extends StateNotifier<ApiGatewayState> {
  final ApiGatewayRepository _repo;

  ApiGatewayNotifier(this._repo) : super(const ApiGatewayState());

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);

    final result =
        await _repo.getEndpoints(version: state.selectedVersion);

    result.when(
      success: (endpoints) =>
          state = state.copyWith(endpoints: endpoints, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  void selectVersion(String? version) {
    state = state.copyWith(
      selectedVersion: version,
      clearVersion: version == null,
    );
    load();
  }

  Future<void> loadUsageLogs(String apiKeyId) async {
    final result = await _repo.getUsageLogs(apiKeyId: apiKeyId);
    result.when(
      success: (logs) => state = state.copyWith(usageLogs: logs),
      failure: (_) {},
    );
  }
}

final apiGatewayProvider =
    StateNotifierProvider<ApiGatewayNotifier, ApiGatewayState>((ref) {
  return ApiGatewayNotifier(ref.watch(apiGatewayRepositoryProvider));
});
