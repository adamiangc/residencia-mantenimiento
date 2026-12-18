import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_api.dart';

Map<String, dynamic> _item(String uuid, {bool activo = true}) => {
      'uuid': uuid,
      'fecha': '2026-12-20',
      'ubicacionUuid': 'ub-1',
      'tipo': 'Preventivo',
      'periodicidad': 'Semanal',
      'descripcion': 'Limpiar filtro $uuid',
      'activo': activo,
      'pausadoHasta': null,
      'fechaCreacion': '2026-12-01T00:00:00Z',
      'fechaModificacion': '2026-12-01T00:00:00Z',
    };

void main() {
  test('RecordatorioApi.list parsea ApiPagedResult', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [_item('a'), _item('b', activo: false)],
            'page': 1,
            'pageSize': 20,
            'total': 2,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await RecordatorioApi(client).list(activo: true);

    expect(captured.path, '/api/recordatorios');
    expect(captured.queryParameters['activo'], 'true');
    expect(captured.queryParameters['page'], '1');
    expect(r.items, hasLength(2));
    expect(r.items[0].descripcion, 'Limpiar filtro a');
    expect(r.items[0].activo, isTrue);
    expect(r.items[1].activo, isFalse);
    expect(r.total, 2);
    expect(r.hasMore, isFalse);
  });

  test('sin filtro activo no envía el parámetro', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({'ok': true, 'data': [], 'page': 1, 'pageSize': 20, 'total': 0}),
          200,
        );
      }),
    );

    await RecordatorioApi(client).list();

    expect(captured.queryParameters.containsKey('activo'), isFalse);
  });
}