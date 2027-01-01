import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_health_entity.dart';

class AppHealthState {
  final AppHealthReport report;
  final List<ErrorReport> recentErrors;
  final bool isLoading;

  const AppHealthState({
    required this.report,
    this.recentErrors = const [],
    this.isLoading = false,
  });

  AppHealthState copyWith({
    AppHealthReport? report,
    List<ErrorReport>? recentErrors,
    bool? isLoading,
  }) => AppHealthState(
    report: report ?? this.report,
    recentErrors: recentErrors ?? this.recentErrors,
    isLoading: isLoading ?? this.isLoading,
  );
}

class AppHealthNotifier extends StateNotifier<AppHealthState> {
  AppHealthNotifier()
    : super(AppHealthState(report: AppHealthReport.defaultReport()));

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      report: AppHealthReport.defaultReport(),
      isLoading: false,
    );
  }

  void reportError(
    String message, {
    String? stackTrace,
    String? screen,
    bool isFatal = false,
  }) {
    final error = ErrorReport(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: message,
      stackTrace: stackTrace,
      screen: screen,
      occurredAt: DateTime.now(),
      isFatal: isFatal,
    );
    state = state.copyWith(
      recentErrors: [error, ...state.recentErrors].take(100).toList(),
    );
  }

  void clearErrors() {
    state = state.copyWith(recentErrors: []);
  }
}

final appHealthProvider =
    StateNotifierProvider<AppHealthNotifier, AppHealthState>((ref) {
      return AppHealthNotifier();
    });
