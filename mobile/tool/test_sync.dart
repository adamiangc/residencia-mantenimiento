// Verificación CLI del cliente de sync contra la API real.
// Uso:
//   cd mobile
//   dart run tool/test_sync.dart
//
// Requiere la API corriendo en http://localhost:9888 y un usuario admin/admin.

import 'dart:io';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/sync/sync_client.dart';
import 'package:residencia_mobile/data/sync/sync_models.dart';
import 'package:residencia_mobile/data/sync/sync_service.dart';
import 'package:residencia_mobile/data/sync/sync_state.dart';

Future<void> main() async {
  stdout.writeln('== Test sync cliente ↔ API ==');

  final http = ApiClient();
  final token = await _login(http);
  stdout.writeln('Login OK (token ${token.substring(0, 20)}...)');

  final noOp = NoOpLocalSyncStore();
  final stateStorage = MemorySyncStateStorage();
  final client = SyncClient(http: http);
  final service = SyncService(client: client, store: noOp, state: stateStorage);

  // 1) Sync inicial: no debe haber cambios pendientes
  var r = await service.pullAndPush(token: token);
  stdout.writeln('1) Sync inicial  → $r');

  // 2) Alta de una Ubicación vía sync (upsert)
  final uuid = _uuid();
  final nombre = 'Sala SYNC ${DateTime.now().millisecondsSinceEpoch}';
  noOp.enqueue(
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

  // 3) Comprobar en la API que existe
  final ubic = await _getUbicacion(http, token, uuid);
  _assert(ubic != null, 'La ubicación debe existir tras el sync');
  _assert(ubic!['nombre'] == nombre, 'El nombre debe coincidir');
  stdout.writeln('3) Ubicación verificada en la API (${ubic['nombre']})');

  // 4) Colisión con baseServerSeq obsoleto → SERVER_WINS
  noOp.enqueue(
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
  stdout.writeln('4) Colisión     → $r');
  _assert(r.conflicts == 1, 'Debe haber exactamente 1 conflicto SERVER_WINS');

  // 5) La versión del servidor debe seguir siendo la nuestra original
  final ubic2 = await _getUbicacion(http, token, uuid);
  _assert(ubic2 != null, 'La ubicación debe seguir existiendo');
  _assert(
    ubic2!['nombre'] == nombre,
    'El servidor debe conservar la versión original',
  );
  stdout.writeln('5) Versión del servidor intacta (SERVER_WINS)');

  // 6) Borrado vía sync
  noOp.enqueue(
    SyncChange.delete(
      entidad: 'Ubicaciones',
      uuid: uuid,
      baseServerSeq: (ubic2['serverSeq'] as num).toInt(),
    ),
  );
  r = await service.pullAndPush(token: token);
  stdout.writeln('6) Delete vía sync → $r');

  // 7) Ya no debe existir
  final ubic3 = await _getUbicacion(http, token, uuid);
  _assert(ubic3 == null, 'La ubicación no debe existir tras el delete');
  stdout.writeln('7) Borrado verificado');

  // 8) Segundo ciclo idempotente: no debe haber cambios
  r = await service.pullAndPush(token: token);
  _assert(
    r.appliedServerChanges == 0 && r.pushedChanges == 0,
    'El sync debe ser idempotente cuando no hay cambios',
  );
  stdout.writeln('8) Sync idempotente OK');

  stdout.writeln('\n✅ Todos los casos pasaron');
  service.dispose();
  http.close();
  exit(0);
}

// ---------------------------------------------------------------------------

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
    final data = (resp['data'] as Map).cast<String, dynamic>();
    return data;
  } catch (e) {
    // 404 esperado en el caso 7
    if (e.toString().contains('404')) return null;
    rethrow;
  }
}

String _uuid() {
  // UUID v4 minimalista (sin dependencias)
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
