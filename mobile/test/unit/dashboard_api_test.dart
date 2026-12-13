import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/dashboard/dashboard_api.dart';

const _payload = {
  'ok': true,
  'data': {
    'generadoUtc': '2026-12-13T19:19:29Z',
    'mantenimientos': {
      'total': 2,
      'pendientes': 1,
      'enCurso': 0,
      'finalizados': 1,
      'urgentes': 1,
      'vencidos': 0,
      'proximos7Dias': 1,
      'proximos': [
        {
          'uuid': 'm-1',
          'descripcion': 'Cambiar filtro',
          'ubicacionNombre': 'Sala A',
          'fechaProgramada': '2026-12-15',
          'estado': 'Pendiente',
          'urgente': true,
          'tipo': 'Preventivo',
        }
      ],
    },
    'inventario': {
      'productosBajoMinimo': 0,
      'repuestosBajoMinimo': 1,
      'alertas': [
        {
          'tipo': 'Repuesto',
          'codigo': 'R-001',
          'descripcion': 'Filtro TEST',
          'stock': 5,
          'minimo': 10,
        }
      ],
    },
    'recordatorios': {
      'activos': 1,
      'proximos7Dias': 0,
      'proximos': [],
    },
    'ppcl': {
      'mes': '2026-12',
      'totalRegistros': 3,
      'porTabla': {'PpclCloroPh': 2, 'PpclTurbidez': 1},
    },
  },
};

void main() {
  test('DashboardApi.fetch parsea el JSON del backend', () async {
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((req) async {
        expect(req.url.path, '/api/dashboard');
        return http.Response(jsonEncode(_payload), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

    final api = DashboardApi(client);
    final d = await api.fetch();

    expect(d.generadoUtc, '2026-12-13T19:19:29Z');
    expect(d.mantenimientos.total, 2);
    expect(d.mantenimientos.pendientes, 1);
    expect(d.mantenimientos.proximos, hasLength(1));
    expect(d.mantenimientos.proximos.first.urgente, isTrue);
    expect(d.mantenimientos.proximos.first.ubicacionNombre, 'Sala A');
    expect(d.inventario.repuestosBajoMinimo, 1);
    expect(d.inventario.alertas, hasLength(1));
    expect(d.inventario.alertas.first.stock, 5);
    expect(d.recordatorios.activos, 1);
    expect(d.ppcl.mes, '2026-12');
    expect(d.ppcl.totalRegistros, 3);
    expect(d.ppcl.porTabla['PpclCloroPh'], 2);
  });

  test('DashboardApi.fetch propaga ApiException si ok:false', () async {
    final client = ApiClient(
      baseUrl: 'http://x',
      inner: MockClient((_) async => http.Response(
            jsonEncode({'ok': false, 'error': 'X', 'mensaje': 'boom'}),
            200,
          )),
    );
    final api = DashboardApi(client);
    await expectLater(api.fetch(), throwsA(isA<Exception>()));
  });
}