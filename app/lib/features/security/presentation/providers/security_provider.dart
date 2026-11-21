import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/security_repository.dart';
import '../../domain/entities/security_entity.dart';

class SecurityState {
  final List<UserSession> sessions;
  final List<GdprRequest> gdprRequests;
  final SecurityScore securityScore;
  final TwoFactorConfig twoFactor;
  final bool isLoading;
  final String? error;

  const SecurityState({
    this.sessions = const [],
    this.gdprRequests = const [],
    this.securityScore = const SecurityScore(),
    this.twoFactor = const TwoFactorConfig(),
    this.isLoading = false,
    this.error,
  });

  SecurityState copyWith({
    List<UserSession>? sessions,
    List<GdprRequest>? gdprRequests,
    SecurityScore? securityScore,
    TwoFactorConfig? twoFactor,
    bool? isLoading,
    String? error,
  }) =>
      SecurityState(
        sessions: sessions ?? this.sessions,
        gdprRequests: gdprRequests ?? this.gdprRequests,
        securityScore: securityScore ?? this.securityScore,
        twoFactor: twoFactor ?? this.twoFactor,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

class SecurityNotifier extends StateNotifier<SecurityState> {
  final SecurityRepository _repo;

  SecurityNotifier(this._repo) : super(const SecurityState());

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);

    final results = await Future.wait([
      _repo.getSessions(),
      _repo.getGdprRequests(),
    ]);

    final sessionsResult = results[0] as dynamic;
    final gdprResult = results[1] as dynamic;

    List<UserSession> sessions = [];
    List<GdprRequest> gdprRequests = [];

    sessionsResult.when(
      success: (data) => sessions = data as List<UserSession>,
      failure: (_) {},
    );

    gdprResult.when(
      success: (data) => gdprRequests = data as List<GdprRequest>,
      failure: (_) {},
    );

    final score = SecurityScore(
      activeSessions: sessions.where((s) => s.status == SessionStatus.active).length,
    );

    state = state.copyWith(
      sessions: sessions,
      gdprRequests: gdprRequests,
      securityScore: score,
      isLoading: false,
    );
  }

  Future<void> revokeSession(String sessionId) async {
    final result = await _repo.revokeSession(sessionId);
    result.when(
      success: (_) {
        state = state.copyWith(
          sessions: state.sessions.map((s) {
            if (s.id == sessionId) {
              return UserSession(
                id: s.id,
                userId: s.userId,
                ipAddress: s.ipAddress,
                userAgent: s.userAgent,
                deviceInfo: s.deviceInfo,
                status: SessionStatus.revoked,
                createdAt: s.createdAt,
                lastActiveAt: s.lastActiveAt,
                expiresAt: s.expiresAt,
              );
            }
            return s;
          }).toList(),
        );
      },
      failure: (_) {},
    );
  }

  Future<void> revokeAllOther() async {
    final result = await _repo.revokeAllOtherSessions();
    result.when(success: (_) => load(), failure: (_) {});
  }

  Future<bool> submitGdprRequest(GdprAction action) async {
    final result = await _repo.submitGdprRequest(action);
    return result.when(
      success: (req) {
        state = state.copyWith(gdprRequests: [req, ...state.gdprRequests]);
        return true;
      },
      failure: (_) => false,
    );
  }
}

final securityProvider =
    StateNotifierProvider<SecurityNotifier, SecurityState>((ref) {
  return SecurityNotifier(ref.watch(securityRepositoryProvider));
});
