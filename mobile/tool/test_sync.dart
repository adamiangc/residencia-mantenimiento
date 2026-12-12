// Verificación CLI del cliente de sync contra la API real, con Drift local.
// Uso:
//   cd mobile
//   dart run tool/test_sync.dart
//
// Requiere la API corriendo en http://localhost:9888 y un usuario admin/admin.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/local/app_database.dart';
import 'package:residencia_mobile/data/local/drift_sync_state_storage.dart';
import 'package:residencia_mobile/data/local/drift_sync_store.dart';
import 'package:residencia_mobile/data/sync/sync_client.dart';
import 'package:residencia_mobile/data/sync/sync_models.dart';
import 'package:residencia_mobile/data/sync/sync_service.dart';

Future<void> main() async {
  stdout.writeln('== Test sync cliente ↔ API (con Drift) ==');

  final http = ApiClient();
  final token = await _login(http);
  stdout.writeln('Login OK (token ${token.substring(0, 20)}...)');

  final db = AppDatabase(NativeDatabase.memory());
  final store = DriftSyncStore(db);
  final stateStorage = DriftSyncStateStorage(db);
  final client = SyncClient(http: http);
  final service = SyncService(
    client: client,
    store: store,
    state: stateStorage,
  );

  // 1) Sync inicial
  var r = await service.pullAndPush(token: token);
  stdout.writeln('1) Sync inicial  → $r');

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
  stdout.writeln('2) Alta vía sync → $r');
  _assert(r.conflicts == 0, 'Alta no debe tener conflictos');

  // 3) Comprobar en la API y en el store local
  final ubic = await _getUbicacion(http, token, uuid);
  _assert(ubic != null, 'La ubicación debe existir en la API');

  final local = await store.findByUuid('Ubicaciones', uuid);
  _assert(local != null, 'El cambio debe estar en el store local');
  _assert(local!['nombre'] == nombre, 'El payload local debe coincidir');
  stdout.writeln('3) Ubicación en API y Drift OK');

  // 4) Colisión → SERVER_WINS
  await store.enqueueChange(
    SyncChange.upsert(
      entidad: 'Ubicaciones',
      uuid: uuid,
      baseServerSeq: 1, // obsoleto
      payload: {
        'nombre': 'OTRO NOMBRE',
        'planta': '0',
        'tipo': 'X',
        'semaforo': 'Rojo',
      },
    ),
  );
  r = await service.pullAndPush(token: token);
  stdout.writeln('4) Colisión     → $r');
  _assert(r.conflicts == 1, 'Debe haber 1 conflicto SERVER_WINS');

  // 5) El servidor conserva la versión original
  final ubic2 = await _getUbicacion(http, token, uuid);
  _assert(ubic2 != null, 'La ubicación debe seguir existiendo');
  _assert(
    ubic2!['nombre'] == nombre,
    'El servidor debe conservar la versión original',
  );
  final local2 = await store.findByUuid('Ubicaciones', uuid);
  _assert(local2 != null, 'El store local debe seguir teniendo el registro');
  stdout.writeln('5) Versión original en servidor y Drift OK');

  // 6) Borrado vía sync
  await store.enqueueChange(
    SyncChange.delete(
      entidad: 'Ubicaciones',
      uuid: uuid,
      baseServerSeq: (local2!['serverSeq'] as num).toInt(),
    ),
  );
  r = await service.pullAndPush(token: token);
  stdout.writeln('6) Delete vía sync → $r');

  // 7) Ya no debe existir en API ni en Drift
  final ubic3 = await _getUbicacion(http, token, uuid);
  _assert(ubic3 == null, 'La ubicación no debe existir en la API tras delete');
  final local3 = await store.findByUuid('Ubicaciones', uuid);
  _assert(local3 == null, 'El store local no debe devolver la ubicación');
  stdout.writeln('7) Borrado en API y Drift OK');

  // 8) Sync idempotente
  r = await service.pullAndPush(token: token);
  _assert(
    r.appliedServerChanges == 0 && r.pushedChanges == 0,
    'El sync debe ser idempotente',
  );
  stdout.writeln('8) Sync idempotente OK');

  stdout.writeln('\n✅ Todos los casos pasaron');
  service.dispose();
  http.close();
  await db.close();
  exit(0);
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

void _assert(bool cond, String msg) {
  if (!cond) {
    stderr.writeln('❌ FALLO: $msg');
    exit(1);
  }
}
