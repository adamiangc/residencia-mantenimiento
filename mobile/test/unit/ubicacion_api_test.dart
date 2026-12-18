import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_api.dart';

void main() {
  test('UbicacionApi.list parsea el ApiPagedResult', () async {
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
                'uuid': 'ub-1',
                'nombre': 'Sala A',
                'planta': 'Baja',
                'tipo': 'Habitación',
                'semaforo': null,
                'fechaCreacion': '2026-12-01T00:00:00Z',
                'fechaModificacion': '2026-12-01T00:00:00Z',
              },
              {
                'uuid': 'ub-2',
                'nombre': 'Caldera',
                'planta': null,
                'tipo': null,
                'semaforo': null,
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

    final api = UbicacionApi(client);
    final list = await api.list();

    expect(captured.path, '/api/ubicaciones');
    expect(captured.queryParameters['page'], '1');
    expect(captured.queryParameters['pageSize'], '200');
    expect(list, hasLength(2));
    expect(list[0].nombre, 'Sala A');
    expect(list[0].planta, 'Baja');
    expect(list[1].nombre, 'Caldera');
    expect(list[1].planta, isNull);
  });
}