import 'dart:convert';

import 'package:drift/drift.dart';

import '../sync/sync_models.dart';
import '../sync/sync_service.dart';
import 'app_database.dart';

/// Implementación real de [LocalSyncStore] sobre Drift.
class DriftSyncStore implements LocalSyncStore {
  final AppDatabase db;

  DriftSyncStore(this.db);

  // --- Lectura para sync ---

  @override
  Future<List<SyncChange>> pendingChanges() async {
    final rows = await db.select(db.outbox).get();
    return rows.map((r) {
      Map<String, dynamic>? payload;
      if (r.payload != null) {
        payload = jsonDecode(r.payload!) as Map<String, dynamic>;
      }
      return SyncChange(
        entidad: r.entidad,
        uuid: r.uuid,
        accion: r.accion,
        payload: payload,
        updatedAt: r.updatedAt,
        baseServerSeq: r.baseServerSeq,
      );
    }).toList();
  }

  // --- Escritura desde sync ---

  @override
  Future<void> applyServerChange(Map<String, dynamic> cambio) async {
    final entidad = cambio['entidad'] as String;
    final uuid = cambio['uuid'] as String;
    final serverSeq = (cambio['serverSeq'] as num?)?.toInt() ?? 0;

    await db
        .into(db.syncRecords)
        .insertOnConflictUpdate(
          SyncRecordsCompanion.insert(
            entidad: entidad,
            uuid: uuid,
            payload: jsonEncode(cambio),
            serverSeq: Value(serverSeq),
            isDeleted: const Value(false),
          ),
        );
  }

  @override
  Future<void> applyServerTombstone(SyncBorrado borrado) async {
    final existing =
        await (db.select(db.syncRecords)..where(
              (t) =>
                  t.entidad.equals(borrado.entidad) &
                  t.uuid.equals(borrado.uuid),
            ))
            .getSingleOrNull();

    if (existing == null) {
      // Borrado de un registro que no teníamos: lo guardamos como tombstone.
      await db
          .into(db.syncRecords)
          .insert(
            SyncRecordsCompanion.insert(
              entidad: borrado.entidad,
              uuid: borrado.uuid,
              payload: '{}',
              serverSeq: Value(borrado.serverSeq),
              isDeleted: const Value(true),
            ),
          );
    } else {
      await (db.update(db.syncRecords)..where(
            (t) =>
                t.entidad.equals(borrado.entidad) & t.uuid.equals(borrado.uuid),
          ))
          .write(
            SyncRecordsCompanion(
              isDeleted: const Value(true),
              serverSeq: Value(borrado.serverSeq),
            ),
          );
    }
  }

  @override
  Future<void> ackChange(SyncChange change, {required bool conflicto}) async {
    await (db.delete(db.outbox)..where(
          (t) => t.entidad.equals(change.entidad) & t.uuid.equals(change.uuid),
        ))
        .go();
  }

  // --- Helpers para la UI (7.4+) ---

  Future<List<Map<String, dynamic>>> queryByEntidad(String entidad) async {
    final rows =
        await (db.select(db.syncRecords)..where(
              (t) => t.entidad.equals(entidad) & t.isDeleted.equals(false),
            ))
            .get();
    return rows
        .map((r) => jsonDecode(r.payload) as Map<String, dynamic>)
        .toList();
  }

  Future<Map<String, dynamic>?> findByUuid(String entidad, String uuid) async {
    final row =
        await (db.select(db.syncRecords)..where(
              (t) =>
                  t.entidad.equals(entidad) &
                  t.uuid.equals(uuid) &
                  t.isDeleted.equals(false),
            ))
            .getSingleOrNull();
    return row == null ? null : jsonDecode(row.payload) as Map<String, dynamic>;
  }

  // --- Escritura desde la UI (7.4+) ---

  /// Encola un cambio local para enviar en el próximo sync.
  Future<void> enqueueChange(SyncChange change) async {
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entidad: change.entidad,
            uuid: change.uuid,
            accion: change.accion,
            payload: Value(
              change.payload == null ? null : jsonEncode(change.payload),
            ),
            updatedAt: change.updatedAt,
            baseServerSeq: Value(change.baseServerSeq),
          ),
        );
  }

  /// Aplica un cambio local: inserta/actualiza en [SyncRecords] y encola un
  /// `upsert` en [Outbox]. `baseServerSeq` = serverSeq que el cliente vio
  /// para el registro (`null` = creación nueva).
  Future<void> applyLocalChange({
    required String entidad,
    required String uuid,
    required Map<String, dynamic> payload,
    required int? baseServerSeq,
  }) async {
    await db
        .into(db.syncRecords)
        .insertOnConflictUpdate(
          SyncRecordsCompanion.insert(
            entidad: entidad,
            uuid: uuid,
            payload: jsonEncode(payload),
            serverSeq: Value(baseServerSeq ?? 0),
            isDeleted: const Value(false),
          ),
        );
    await _enqueueUpsert(
      entidad: entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseServerSeq,
    );
  }

  /// Marca un registro local como borrado y encola un `delete`.
  Future<void> applyLocalDelete({
    required String entidad,
    required String uuid,
    required int? baseServerSeq,
  }) async {
    await (db.update(db.syncRecords)
          ..where((t) => t.entidad.equals(entidad) & t.uuid.equals(uuid)))
        .write(const SyncRecordsCompanion(isDeleted: Value(true)));
    await _enqueueDelete(
      entidad: entidad,
      uuid: uuid,
      baseServerSeq: baseServerSeq,
    );
  }

  /// Devuelve el `serverSeq` del registro en `SyncRecords`, o `null` si no
  /// existe. Se usa como `baseServerSeq` para detectar conflictos LWW.
  Future<int?> findServerSeq(String entidad, String uuid) async {
    final row =
        await (db.select(db.syncRecords)
              ..where((t) => t.entidad.equals(entidad) & t.uuid.equals(uuid)))
            .getSingleOrNull();
    return row?.serverSeq;
  }

  Future<void> _enqueueUpsert({
    required String entidad,
    required String uuid,
    required Map<String, dynamic> payload,
    required int? baseServerSeq,
  }) async {
    // Dedup: si había un cambio pendiente del mismo registro, lo reemplazamos.
    await (db.delete(
      db.outbox,
    )..where((t) => t.entidad.equals(entidad) & t.uuid.equals(uuid))).go();
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entidad: entidad,
            uuid: uuid,
            accion: 'upsert',
            payload: Value(jsonEncode(payload)),
            updatedAt: DateTime.now().toUtc().toIso8601String(),
            baseServerSeq: Value(baseServerSeq),
          ),
        );
  }

  Future<void> _enqueueDelete({
    required String entidad,
    required String uuid,
    required int? baseServerSeq,
  }) async {
    await (db.delete(
      db.outbox,
    )..where((t) => t.entidad.equals(entidad) & t.uuid.equals(uuid))).go();
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entidad: entidad,
            uuid: uuid,
            accion: 'delete',
            payload: const Value(null),
            updatedAt: DateTime.now().toUtc().toIso8601String(),
            baseServerSeq: Value(baseServerSeq),
          ),
        );
  }
}
