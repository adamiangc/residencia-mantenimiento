import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_api.dart';

Map<String, dynamic> _rec(String uuid, {String? fecha}) => {
      'uuid': uuid,
      'datos': {
        'Fecha': fecha ?? '2026-12-20',
        'Cloro': 0.7,
        'PH': 7.2,
        'Estado': 'OK',
      },
      'fechaCreacion': '2026-12-01T00:00:00Z',
      'fechaModificacion': '2026-12-01T00:00:00Z',
    };

void main() {
  test('PpclApi.listByTabla parsea ApiPagedResult', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [_rec('a'), _rec('b')],
            'page': 1,
            'pageSize': 20,
            'total': 2,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await PpclApi(client).listByTabla('cloro-ph', mes: '2026-12');

    expect(captured.path, '/api/ppcl/cloro-ph');
    expect(captured.queryParameters['mes'], '2026-12');
    expect(captured.queryParameters['page'], '1');
    expect(r.items, hasLength(2));
    expect(r.items[0].uuid, 'a');
    expect(r.items[0].datos['Cloro'], 0.7);
    expect(r.items[0].datos['Estado'], 'OK');
    expect(r.total, 2);
    expect(r.hasMore, isFalse);
  });

  test('PpclApi.getMes parsea PpclMesAgregado', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': {
              'mes': '2026-12',
              'porTabla': {
                'PpclCloroPh': [_rec('a')],
                'PpclTurbidez': [],
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final agg = await PpclApi(client).getMes('2026-12');

    expect(captured.path, '/api/ppcl/mes/2026-12');
    expect(agg.mes, '2026-12');
    expect(agg.porTabla.keys, containsAll(['PpclCloroPh', 'PpclTurbidez']));
    expect(agg.porTabla['PpclCloroPh'], hasLength(1));
    expect(agg.porTabla['PpclTurbidez'], isEmpty);
  });

  test('PpclApi.getByUuid parsea un registro', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({'ok': true, 'data': _rec('x')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await PpclApi(client).getByUuid('cloro-ph', 'x');
    expect(captured.path, '/api/ppcl/cloro-ph/x');
    expect(r.uuid, 'x');
    expect(r.datos['Cloro'], 0.7);
  });

  test('PpclApi.create envía POST con payload', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _rec('nuevo')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await PpclApi(client).create('cloro-ph', {
      'Fecha': '2026-12-20',
      'Cloro': 0.7,
      'Ph': 7.2,
      'Mes': '2026-12',
    });

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/ppcl/cloro-ph');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['Fecha'], '2026-12-20');
    expect(body['Cloro'], 0.7);
    expect(body['Ph'], 7.2);
    expect(body['Mes'], '2026-12');
    expect(r.uuid, 'nuevo');
  });

  test('PpclApi.update envía PUT con payload', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _rec('x')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    await PpclApi(client).update('cloro-ph', 'x', {
      'Fecha': '2026-12-21',
      'Cloro': 0.9,
      'Ph': 7.4,
      'Mes': '2026-12',
    });

    expect(captured.method, 'PUT');
    expect(captured.url.path, '/api/ppcl/cloro-ph/x');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['Fecha'], '2026-12-21');
    expect(body['Cloro'], 0.9);
    expect(body['Ph'], 7.4);
  });
}