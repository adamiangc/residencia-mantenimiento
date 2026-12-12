import 'package:drift/drift.dart';

import '../sync/sync_state.dart';
import 'app_database.dart';

/// Implementación real de [SyncStateStorage] sobre Drift.
class DriftSyncStateStorage implements SyncStateStorage {
  final AppDatabase db;

  DriftSyncStateStorage(this.db);

  @override
  Future<SyncState> load() async {
    final row = await db.select(db.syncStateTable).getSingleOrNull();
    if (row == null) return const SyncState();
    return SyncState(
      lastProSeq: row.lastProSeq,
      lastPpclSeq: row.lastPpclSeq,
    );
  }

  @override
  Future<void> save(SyncState state) async {
    await db.into(db.syncStateTable).insertOnConflictUpdate(
          SyncStateTableCompanion.insert(
            id: const Value(1),
            lastProSeq: Value(state.lastProSeq),
            lastPpclSeq: Value(state.lastPpclSeq),
          ),
        );
  }
}