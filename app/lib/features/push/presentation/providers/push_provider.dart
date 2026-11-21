import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/push_repository.dart';
import '../../domain/entities/push_entity.dart';

class PushState {
  final List<PushNotification> notifications;
  final bool isLoading;
  final String? error;

  const PushState({
    this.notifications = const [],
    this.isLoading = false,
    this.error,
  });

  PushState copyWith({
    List<PushNotification>? notifications,
    bool? isLoading,
    String? error,
  }) =>
      PushState(
        notifications: notifications ?? this.notifications,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class PushNotifier extends StateNotifier<PushState> {
  final PushRepository _repo;
  String? _projectId;

  PushNotifier(this._repo) : super(const PushState());

  Future<void> load(String projectId) async {
    _projectId = projectId;
    state = state.copyWith(isLoading: true, error: null);

    final result = await _repo.getNotifications(projectId: projectId);
    result.when(
      success: (notifications) =>
          state = state.copyWith(notifications: notifications, isLoading: false),
      failure: (f) =>
          state = state.copyWith(isLoading: false, error: f.message),
    );
  }

  Future<bool> send({
    required String title,
    String? body,
    required PushChannel channel,
    PushPriority priority = PushPriority.normal,
    String? targetTopic,
  }) async {
    if (_projectId == null) return false;

    final result = await _repo.sendNotification(
      projectId: _projectId!,
      title: title,
      body: body,
      channel: channel,
      priority: priority,
      targetTopic: targetTopic,
    );

    return result.when(
      success: (notification) {
        state = state.copyWith(
          notifications: [notification, ...state.notifications],
        );
        return true;
      },
      failure: (_) => false,
    );
  }

  Future<bool> registerToken({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    final result = await _repo.registerToken(
      token: token,
      platform: platform,
      appVersion: appVersion,
    );
    return result.when(success: (_) => true, failure: (_) => false);
  }
}

final pushProvider =
    StateNotifierProvider<PushNotifier, PushState>((ref) {
  return PushNotifier(ref.watch(pushRepositoryProvider));
});
