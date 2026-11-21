import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/security_entity.dart';

class SecurityRepository {
  final SupabaseClient _client;

  SecurityRepository(this._client);

  Future<Result<List<UserSession>>> getSessions() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return Result.failure(const AuthFailure('Not authenticated'));
      }

      final response = await _client
          .from('user_sessions')
          .select()
          .eq('user_id', userId)
          .order('last_active_at', ascending: false);

      final sessions = (response as List)
          .map((e) => UserSession.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(sessions);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> revokeSession(String sessionId) async {
    try {
      await _client
          .from('user_sessions')
          .update({'status': 'revoked'})
          .eq('id', sessionId);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> revokeAllOtherSessions() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return Result.failure(const AuthFailure('Not authenticated'));
      }

      await _client
          .from('user_sessions')
          .update({'status': 'revoked'})
          .eq('user_id', userId)
          .eq('status', 'active');
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<GdprRequest>>> getGdprRequests() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return Result.failure(const AuthFailure('Not authenticated'));
      }

      final response = await _client
          .from('gdpr_requests')
          .select()
          .eq('user_id', userId)
          .order('requested_at', ascending: false);

      final requests = (response as List)
          .map((e) => GdprRequest.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(requests);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<GdprRequest>> submitGdprRequest(GdprAction action) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return Result.failure(const AuthFailure('Not authenticated'));
      }

      final response = await _client
          .from('gdpr_requests')
          .insert({
            'user_id': userId,
            'action': action.name,
            'status': 'pending',
          })
          .select()
          .single();
      return Result.success(GdprRequest.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final securityRepositoryProvider = Provider<SecurityRepository>((ref) {
  return SecurityRepository(ref.watch(supabaseClientProvider));
});
