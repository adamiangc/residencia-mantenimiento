// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'sync_client.dart';
import 'sync_models.dart';
import 'sync_state.dart';

/// Contrato de almacenamiento local que el `SyncService` necesita.
/// En la PARTE 7 lo implementa un DAO de Drift.
abstract class LocalSyncStore {
  /// Cambios locales pendientes de enviar al servidor.
  Future<List<SyncChange>> pendingChanges();

  /// Aplica un cambio del servidor en local. El servidor puede enviar
  /// registros de cualquier entidad; el store debe enrutarlos por tabla.
  Future<void> applyServerChange(Map<String, dynamic> cambio);

  /// Aplica un tombstone del servidor en local.
  Future<void> applyServerTombstone(SyncBorrado borrado);

  /// Marca un cambio local como enviado y resuelto.
  /// Si `conflicto` es true, el servidor ganó y el local se descarta.
  Future<void> ackChange(SyncChange change, {required bool conflicto});
}

/// Implementación no-op para tests y para el script de verificación.
class NoOpLocalSyncStore implements LocalSyncStore {
  final List<SyncChange> _pending = [];

  void enqueue(SyncChange c) => _pending.add(c);

  @override
  Future<List<SyncChange>> pendingChanges() async =>
      List.unmodifiable(_pending);

  @override
  Future<void> applyServerChange(Map<String, dynamic> cambio) async {}

  @override
  Future<void> applyServerTombstone(SyncBorrado borrado) async {}

  @override
  Future<void> ackChange(SyncChange change, {required bool conflicto}) async {
    _pending.removeWhere(
      (c) => c.entidad == change.entidad && c.uuid == change.uuid,
    );
  }
}

/// Orquesta el ciclo pull + push contra `POST /api/sync`.
class SyncService {
  final SyncClient _client;
  final LocalSyncStore _store;
  final SyncStateStorage _state;

  bool _running = false;

  SyncService({
    required SyncClient client,
    required LocalSyncStore store,
    required SyncStateStorage state,
  }) : _client = client,
       _store = store,
       _state = state;

  bool get isRunning => _running;

  /// Ejecuta un ciclo de sincronización completo.
  /// Lanza ApiException si el servidor responde con error.
  Future<SyncResult> pullAndPush({required String token}) async {
    if (_running) {
      throw StateError('Ya hay una sincronización en curso');
    }
    _running = true;
    try {
      final currentState = await _state.load();
      final pending = await _store.pendingChanges();

      final request = SyncRequest(
        lastProSeq: currentState.lastProSeq,
        lastPpclSeq: currentState.lastPpclSeq,
        cambios: pending,
      );

      final response = await _client.post(token: token, request: request);

      // Aplicar cambios del servidor
      for (final c in response.pro.cambios) {
        await _store.applyServerChange(c);
      }
      for (final c in response.ppcl.cambios) {
        await _store.applyServerChange(c);
      }
      for (final t in response.pro.borrados) {
        await _store.applyServerTombstone(t);
      }
      for (final t in response.ppcl.borrados) {
        await _store.applyServerTombstone(t);
      }

      // Marcar los cambios subidos como ack'd
      final conflictKeys = response.conflictos
          .map((c) => '${c.entidad}|${c.uuid}')
          .toSet();
      for (final c in pending) {
        final key = '${c.entidad}|${c.uuid}';
        await _store.ackChange(c, conflicto: conflictKeys.contains(key));
      }

      // Persistir nuevas marcas de agua
      await _state.save(
        SyncState(
          lastProSeq: response.pro.serverSeq,
          lastPpclSeq: response.ppcl.serverSeq,
        ),
      );

      return SyncResult(
        appliedServerChanges:
            response.pro.cambios.length + response.ppcl.cambios.length,
        appliedTombstones:
            response.pro.borrados.length + response.ppcl.borrados.length,
        pushedChanges: pending.length,
        conflicts: response.conflictos.length,
        serverTime: DateTime.parse(response.serverTime),
      );
    } finally {
      _running = false;
    }
  }

  void dispose() => _client.close();
}
