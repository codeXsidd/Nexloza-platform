import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/connectivity_provider.dart';
import 'local_database_service.dart';

class OfflineCacheState {
  final bool isOnline;
  final Map<String, int> stats;
  final Map<String, DateTime> syncTimes;
  final bool isInitialized;

  const OfflineCacheState({
    this.isOnline = true,
    this.stats = const {},
    this.syncTimes = const {},
    this.isInitialized = false,
  });

  OfflineCacheState copyWith({
    bool? isOnline,
    Map<String, int>? stats,
    Map<String, DateTime>? syncTimes,
    bool? isInitialized,
  }) => OfflineCacheState(
    isOnline: isOnline ?? this.isOnline,
    stats: stats ?? this.stats,
    syncTimes: syncTimes ?? this.syncTimes,
    isInitialized: isInitialized ?? this.isInitialized,
  );

  int get totalCached => stats.values.fold(0, (a, b) => a + b);
  int get pendingCommands => stats['pending_commands'] ?? 0;

  String? staleness(String table) {
    final syncTime = syncTimes[table];
    if (syncTime == null) return 'never synced';
    final diff = DateTime.now().difference(syncTime);
    if (diff.inMinutes < 5) return null;
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class OfflineCacheNotifier extends StateNotifier<OfflineCacheState> {
  final LocalDatabaseService _db;
  OfflineCacheNotifier(this._db) : super(const OfflineCacheState());

  Future<void> initialize() async {
    final stats = await _db.cacheStats();
    final syncTimes = await _db.allSyncTimes();
    state = state.copyWith(
      stats: stats,
      syncTimes: syncTimes,
      isInitialized: true,
    );
  }

  void setOnline(bool online) {
    state = state.copyWith(isOnline: online);
  }

  Future<void> refreshStats() async {
    final stats = await _db.cacheStats();
    final syncTimes = await _db.allSyncTimes();
    state = state.copyWith(stats: stats, syncTimes: syncTimes);
  }

  Future<void> clearAll() async {
    await _db.clearAllCaches();
    await refreshStats();
  }
}

final offlineCacheProvider =
    StateNotifierProvider<OfflineCacheNotifier, OfflineCacheState>((ref) {
      final db = ref.watch(localDatabaseProvider);
      final notifier = OfflineCacheNotifier(db);

      final isOnline = ref.watch(isOnlineProvider);
      notifier.setOnline(isOnline);

      return notifier;
    });
