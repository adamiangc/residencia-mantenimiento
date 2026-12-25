import 'app_database.dart';
import 'drift_sync_state_storage.dart';
import 'drift_sync_store.dart';

/// Contenedor del stack local (Drift + stores). Un solo `AppDatabase` por
/// proceso; se crea en `app.dart` y se pasa por Provider a los repositorios
/// y al `SyncService`.
class LocalSyncHolder {
  final AppDatabase db;
  final DriftSyncStore store;
  final DriftSyncStateStorage state;

  LocalSyncHolder._(this.db, this.store, this.state);

  factory LocalSyncHolder.production() {
    final db = AppDatabase.production();
    return LocalSyncHolder._(db, DriftSyncStore(db), DriftSyncStateStorage(db));
  }

  factory LocalSyncHolder.memory() {
    final db = AppDatabase.memory();
    return LocalSyncHolder._(db, DriftSyncStore(db), DriftSyncStateStorage(db));
  }

  Future<void> dispose() => db.close();
}