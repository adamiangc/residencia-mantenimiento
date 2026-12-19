import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_api.dart';

void main() {
  test('PuntoMuestreoApi.list parsea ApiPagedResult', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [
              {
                'uuid': 'pm-1',
                'nombre': 'Punto habitación 205',
                'fechaCreacion': '2026-12-01T00:00:00Z',
                'fechaModificacion': '2026-12-01T00:00:00Z',
              },
              {
                'uuid': 'pm-2',
                'nombre': 'Punto caldera',
                'fechaCreacion': '2026-12-01T00:00:00Z',
                'fechaModificacion': '2026-12-01T00:00:00Z',
              },
            ],
            'page': 1,
            'pageSize': 200,
            'total': 2,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await PuntoMuestreoApi(client).list();

    expect(captured.path, '/api/puntos-muestreo');
    expect(captured.queryParameters['pageSize'], '200');
    expect(r.items, hasLength(2));
    expect(r.items[0].uuid, 'pm-1');
    expect(r.items[0].nombre, 'Punto habitación 205');
    expect(r.items[1].nombre, 'Punto caldera');
    expect(r.total, 2);
  });
}