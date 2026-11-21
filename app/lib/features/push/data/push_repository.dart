import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failures.dart';
import '../../../shared/models/result.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../domain/entities/push_entity.dart';

class PushRepository {
  final SupabaseClient _client;

  PushRepository(this._client);

  Future<Result<List<PushNotification>>> getNotifications({
    required String projectId,
    int page = 0,
    int pageSize = 50,
  }) async {
    try {
      final response = await _client
          .from('push_notifications')
          .select()
          .eq('project_id', projectId)
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      final notifications = (response as List)
          .map((e) => PushNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(notifications);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<PushNotification>> sendNotification({
    required String projectId,
    required String title,
    String? body,
    required PushChannel channel,
    PushPriority priority = PushPriority.normal,
    String? targetTopic,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _client
          .from('push_notifications')
          .insert({
            'project_id': projectId,
            'title': title,
            'body': body,
            'channel': channel.name,
            'priority': priority.name,
            'target_topic': targetTopic,
            'data': data ?? {},
            'sent_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      return Result.success(PushNotification.fromJson(response));
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> registerToken({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return Result.failure(const ServerFailure('Not authenticated'));
      }
      await _client.from('device_tokens').upsert({
        'user_id': userId,
        'token': token,
        'platform': platform,
        'app_version': appVersion,
        'last_used': DateTime.now().toIso8601String(),
      }, onConflict: 'token');
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<void>> unregisterToken(String token) async {
    try {
      await _client.from('device_tokens').delete().eq('token', token);
      return Result.success(null);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }

  Future<Result<List<DeviceToken>>> getTokens(String userId) async {
    try {
      final response = await _client
          .from('device_tokens')
          .select()
          .eq('user_id', userId)
          .order('last_used', ascending: false);

      final tokens = (response as List)
          .map((e) => DeviceToken.fromJson(e as Map<String, dynamic>))
          .toList();
      return Result.success(tokens);
    } on PostgrestException catch (e) {
      return Result.failure(ServerFailure(e.message));
    } catch (e) {
      return Result.failure(ServerFailure(e.toString()));
    }
  }
}

final pushRepositoryProvider = Provider<PushRepository>((ref) {
  return PushRepository(ref.watch(supabaseClientProvider));
});
