import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/usage_repository.dart';
import '../../domain/entities/usage_entity.dart';

class UsageState {
  final UsageSummary? summary;
  final List<UsageRecord> history;
  final bool isLoading;
  final UsageMetric selectedMetric;
  final UsagePeriod selectedPeriod;
  final String? error;

  const UsageState({
    this.summary,
    this.history = const [],
    this.isLoading = false,
    this.selectedMetric = UsageMetric.apiCalls,
    this.selectedPeriod = UsagePeriod.daily,
    this.error,
  });

  UsageState copyWith({
    UsageSummary? summary,
    List<UsageRecord>? history,
    bool? isLoading,
    UsageMetric? selectedMetric,
    UsagePeriod? selectedPeriod,
    String? error,
  }) => UsageState(
    summary: summary ?? this.summary,
    history: history ?? this.history,
    isLoading: isLoading ?? this.isLoading,
    selectedMetric: selectedMetric ?? this.selectedMetric,
    selectedPeriod: selectedPeriod ?? this.selectedPeriod,
    error: error,
  );
}

class UsageNotifier extends StateNotifier<UsageState> {
  final UsageRepository _repo;
  String? _orgId;
  UsageNotifier(this._repo) : super(const UsageState());

  Future<void> load(String organizationId) async {
    _orgId = organizationId;
    state = state.copyWith(isLoading: true);
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 30));
    final result = await _repo.getUsageSummary(
      organizationId: organizationId,
      period: state.selectedPeriod,
      from: from,
      to: now,
    );
    result.when(
      success: (summary) =>
          state = state.copyWith(summary: summary, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  void selectMetric(UsageMetric metric) {
    state = state.copyWith(selectedMetric: metric);
    if (_orgId != null) load(_orgId!);
  }

  void selectPeriod(UsagePeriod period) {
    state = state.copyWith(selectedPeriod: period);
    if (_orgId != null) load(_orgId!);
  }
}

final usageProvider = StateNotifierProvider<UsageNotifier, UsageState>((ref) {
  return UsageNotifier(ref.watch(usageRepositoryProvider));
});
