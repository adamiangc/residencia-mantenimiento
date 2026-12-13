import 'dart:ffi';
import 'dart:io' as io;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/local/app_database.dart';
import 'package:residencia_mobile/data/local/drift_sync_state_storage.dart';
import 'package:residencia_mobile/data/local/drift_sync_store.dart';
import 'package:residencia_mobile/data/sync/sync_client.dart';
import 'package:residencia_mobile/data/sync/sync_models.dart';
import 'package:residencia_mobile/data/sync/sync_service.dart';

// (quitar el import de sqlite3/open.dart)

void main() {
  setUpAll(() {
    // No hacer override. En Windows, sqlite3 3.x busca la DLL en:
    // - Directorio del ejecutable de test
    // - PATH
    // - System32 (winsqlite3.dll, pero drift no la usa)
    //
    // Solución: copiar sqlite3.dll al directorio donde corre el test.
    // flutter test genera el ejecutable en .dart_tool\...; copiamos la DLL ahí.
  });

  test('flujo completo de sync contra la API', () async {
    final http = ApiClient();
    final token = await _login(http);
    expect(token.length, greaterThan(20));

    final db = AppDatabase(NativeDatabase.memory());
    final store = DriftSyncStore(db);
    final stateStorage = DriftSyncStateStorage(db);
    final client = SyncClient(http: http);
    final service = SyncService(
      client: client,
      store: store,
      state: stateStorage,
    );

    try {
      // 1) Sync inicial
      var r = await service.pullAndPush(token: token);
      expect(r.conflicts, 0);

      // 2) Alta vía sync
      final uuid = _uuid();
      final nombre = 'Sala SYNC ${DateTime.now().millisecondsSinceEpoch}';
      await store.enqueueChange(
        SyncChange.upsert(
          entidad: 'Ubicaciones',
          uuid: uuid,
          baseServerSeq: null,
          payload: {
            'nombre': nombre,
            'planta': '0',
            'tipo': 'Sala técnica',
            'semaforo': 'Verde',
          },
        ),
      );
      r = await service.pullAndPush(token: token);
      expect(r.conflicts, 0);

      // 3) API + Drift local
      final ubic = await _getUbicacion(http, token, uuid);
      expect(ubic, isNotNull);
      final local = await store.findByUuid('Ubicaciones', uuid);
      expect(local, isNotNull);
      expect(local!['nombre'], nombre);

      // 4) Colisión → SERVER_WINS
      await store.enqueueChange(
        SyncChange.upsert(
          entidad: 'Ubicaciones',
          uuid: uuid,
          baseServerSeq: 1,
          payload: {
            'nombre': 'OTRO NOMBRE',
            'planta': '0',
            'tipo': 'X',
            'semaforo': 'Rojo',
          },
        ),
      );
      r = await service.pullAndPush(token: token);
      expect(r.conflicts, 1);

      // 5) Servidor conserva versión original
      final ubic2 = await _getUbicacion(http, token, uuid);
      expect(ubic2!['nombre'], nombre);
      final local2 = await store.findByUuid('Ubicaciones', uuid);
      expect(local2, isNotNull);

      // 6) Delete vía sync
      await store.enqueueChange(
        SyncChange.delete(
          entidad: 'Ubicaciones',
          uuid: uuid,
          baseServerSeq: (local2!['serverSeq'] as num).toInt(),
        ),
      );
      r = await service.pullAndPush(token: token);

      // 7) Ya no existe
      final ubic3 = await _getUbicacion(http, token, uuid);
      expect(ubic3, isNull);
      final local3 = await store.findByUuid('Ubicaciones', uuid);
      expect(local3, isNull);

      // 8) Idempotente
      r = await service.pullAndPush(token: token);
      expect(r.appliedServerChanges, 0);
      expect(r.pushedChanges, 0);
    } finally {
      service.dispose();
      http.close();
      await db.close();
    }
  });
}

Future<String> _login(ApiClient http) async {
  final resp = await http.post(
    '/api/auth/login',
    body: {'username': 'admin', 'password': 'admin'},
  );
  final data = (resp['data'] as Map).cast<String, dynamic>();
  return data['token'] as String;
}

Future<Map<String, dynamic>?> _getUbicacion(
  ApiClient http,
  String token,
  String uuid,
) async {
  try {
    final resp = await http.get('/api/ubicaciones/$uuid', token: token);
    return (resp['data'] as Map).cast<String, dynamic>();
  } catch (e) {
    if (e.toString().contains('404')) return null;
    rethrow;
  }
}

String _uuid() {
  final bytes = List<int>.generate(16, (_) => 0);
  final rand = DateTime.now().microsecondsSinceEpoch;
  for (var i = 0; i < 16; i++) {
    bytes[i] = (rand >> (i * 4)) & 0xFF;
  }
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
