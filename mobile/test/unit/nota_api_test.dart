import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/notas/nota_api.dart';

Map<String, dynamic> _item(String uuid, {bool completada = false}) => {
  'uuid': uuid,
  'titulo': 'Nota $uuid',
  'descripcion': 'Descripción $uuid',
  'fecha': '2026-12-20',
  'hora': '08:30',
  'prioridad': 'media',
  'ubicacionUuid': 'ub-1',
  'completada': completada,
  'pausadoHasta': null,
  'fechaCreacion': '2026-12-01T00:00:00Z',
  'fechaModificacion': '2026-12-01T00:00:00Z',
};

void main() {
  test('NotaApi.list parsea ApiPagedResult', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [_item('a'), _item('b', completada: true)],
            'page': 1,
            'pageSize': 20,
            'total': 2,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final r = await NotaApi(client).list(completada: false, prioridad: 'alta');

    expect(captured.path, '/api/notas');
    expect(captured.queryParameters['completada'], 'false');
    expect(captured.queryParameters['prioridad'], 'alta');
    expect(r.items, hasLength(2));
    expect(r.items[0].titulo, 'Nota a');
    expect(r.items[0].completada, isFalse);
    expect(r.items[1].completada, isTrue);
    expect(r.total, 2);
    expect(r.hasMore, isFalse);
  });

  test('sin filtros no envía parámetros opcionales', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [],
            'page': 1,
            'pageSize': 20,
            'total': 0,
          }),
          200,
        );
      }),
    );

    await NotaApi(client).list();

    expect(captured.queryParameters.containsKey('completada'), isFalse);
    expect(captured.queryParameters.containsKey('prioridad'), isFalse);
  });

  test('NotaApi.getByUuid parsea un NotaDto', () async {
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient(
        (_) async => http.Response(
          jsonEncode({'ok': true, 'data': _item('x', completada: true)}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    final n = await NotaApi(client).getByUuid('x');
    expect(n.uuid, 'x');
    expect(n.completada, isTrue);
    expect(n.prioridad, 'media');
  });
  test('NotaApi.create envía POST con payload', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('nueva')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = NotaApi(client);
    final n = await api.create(
      titulo: 'Nueva nota',
      descripcion: 'Desc',
      fecha: '2026-12-20',
      hora: '08:30',
      prioridad: 'alta',
      ubicacionUuid: 'ub-1',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/notas');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['titulo'], 'Nueva nota');
    expect(body['descripcion'], 'Desc');
    expect(body['fecha'], '2026-12-20');
    expect(body['hora'], '08:30');
    expect(body['prioridad'], 'alta');
    expect(body['ubicacionUuid'], 'ub-1');
    expect(n.uuid, 'nueva');
  });

  test('NotaApi.update envía PUT con payload completo', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('x', completada: true)}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = NotaApi(client);
    await api.update(
      'x',
      titulo: 'Editada',
      descripcion: 'Nueva desc',
      fecha: '2026-12-21',
      hora: '09:00',
      prioridad: 'baja',
      ubicacionUuid: null,
      completada: true,
      pausadoHasta: '2026-12-25',
    );

    expect(captured.method, 'PUT');
    expect(captured.url.path, '/api/notas/x');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['titulo'], 'Editada');
    expect(body['prioridad'], 'baja');
    expect(body['completada'], true);
    expect(body['pausadoHasta'], '2026-12-25');
  });

  test('NotaApi.completar envía POST con completada', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('x', completada: true)}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = NotaApi(client);
    final n = await api.completar('x', true);

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/notas/x/completar');
    expect(jsonDecode(captured.body)['completada'], true);
    expect(n.completada, isTrue);
  });
}
