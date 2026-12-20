import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_api.dart';

Map<String, dynamic> _item(String uuid, {String estado = 'Pendiente'}) => {
  'uuid': uuid,
  'ubicacionUuid': 'u-$uuid',
  'descripcion': 'Tarea $uuid',
  'fecha': null,
  'fechaProgramada': '2026-12-15',
  'tecnico': 'Tec 1',
  'urgente': false,
  'estado': estado,
  'tipo': 'Preventivo',
  'categoria': null,
  'recordatorioUuid': null,
  'finalizadoDesde': null,
  'motivoRechazo': null,
  'pausadoHasta': null,
  'fechaCreacion': '2026-12-01T00:00:00Z',
  'fechaModificacion': '2026-12-01T00:00:00Z',
};

void main() {
  test('MaintenanceApi.list parsea ApiPagedResult', () async {
    late Uri captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'data': [_item('a'), _item('b', estado: 'EnCurso')],
            'page': 1,
            'pageSize': 20,
            'total': 42,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = MaintenanceApi(client);
    final r = await api.list(page: 1, pageSize: 20, estado: 'Pendiente');

    expect(captured.path, '/api/mantenimientos');
    expect(captured.queryParameters['page'], '1');
    expect(captured.queryParameters['pageSize'], '20');
    expect(captured.queryParameters['estado'], 'Pendiente');
    expect(r.items, hasLength(2));
    expect(r.items[0].descripcion, 'Tarea a');
    expect(r.items[1].estado, 'EnCurso');
    expect(r.page, 1);
    expect(r.pageSize, 20);
    expect(r.total, 42);
    expect(r.hasMore, isTrue);
  });

  test('MaintenanceApi.list sin filtro no envía estado', () async {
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
    await MaintenanceApi(client).list();
    expect(captured.queryParameters.containsKey('estado'), isFalse);
  });

  test('hasMore es false cuando page*pageSize >= total', () async {
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'ok': true,
            'data': [_item('a')],
            'page': 2,
            'pageSize': 20,
            'total': 25,
          }),
          200,
        ),
      ),
    );
    final r = await MaintenanceApi(client).list(page: 2);
    expect(r.hasMore, isFalse);
  });
  test('finalizar envía POST con finalizadoDesde y parsea respuesta', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('a', estado: 'Finalizado')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = MaintenanceApi(client);
    final r = await api.finalizar('a');

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/mantenimientos/a/finalizar');
    expect(jsonDecode(captured.body)['finalizadoDesde'], 'Movil');
    expect(r.estado, 'Finalizado');
  });

  test('rechazar envía POST con motivoRechazo', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('a', estado: 'Rechazado')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = MaintenanceApi(client);
    final r = await api.rechazar('a', 'Falta material');

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/mantenimientos/a/rechazar');
    expect(jsonDecode(captured.body)['motivoRechazo'], 'Falta material');
    expect(r.estado, 'Rechazado');
  });

  test('create envía POST con payload y parsea respuesta', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('nuevo')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = MaintenanceApi(client);
    final r = await api.create(
      ubicacionUuid: 'ub-1',
      descripcion: 'Revisar filtro',
      tipo: 'Preventivo',
      fechaProgramada: '2026-12-20',
      tecnico: 'Juan',
      urgente: true,
      categoria: 'Fontanería',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/mantenimientos');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['ubicacionUuid'], 'ub-1');
    expect(body['descripcion'], 'Revisar filtro');
    expect(body['tipo'], 'Preventivo');
    expect(body['fechaProgramada'], '2026-12-20');
    expect(body['tecnico'], 'Juan');
    expect(body['urgente'], true);
    expect(body['categoria'], 'Fontanería');
    expect(r.uuid, 'nuevo');
  });
  test('update envía PUT con payload completo', () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({'ok': true, 'data': _item('a')}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final api = MaintenanceApi(client);
    await api.update(
      'a',
      ubicacionUuid: 'ub-1',
      descripcion: 'Revisar',
      estado: 'Pendiente',
      tipo: 'Preventivo',
      fechaProgramada: '2026-12-20',
      tecnico: 'Juan',
      urgente: true,
      categoria: 'Fontanería',
    );

    expect(captured.method, 'PUT');
    expect(captured.url.path, '/api/mantenimientos/a');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['ubicacionUuid'], 'ub-1');
    expect(body['descripcion'], 'Revisar');
    expect(body['estado'], 'Pendiente');
    expect(body['tipo'], 'Preventivo');
    expect(body['fechaProgramada'], '2026-12-20');
    expect(body['tecnico'], 'Juan');
    expect(body['urgente'], true);
    expect(body['categoria'], 'Fontanería');
  });
  test('list envía tecnico como query param', () async {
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

    await MaintenanceApi(client).list(tecnico: 'Juan');

    expect(captured.queryParameters['tecnico'], 'Juan');
  });
}
