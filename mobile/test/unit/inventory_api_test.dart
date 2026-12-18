import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/inventory/inventory_api.dart';

void main() {
  group('InventoryApi.listProductos', () {
    test('parsea ApiPagedResult con items', () async {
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
                  'uuid': 'p-1',
                  'codigo': 'P-001',
                  'descripcion': 'Lejía',
                  'stock': 3,
                  'minimo': 5,
                  'bajoMinimo': true,
                  'fechaCreacion': '2026-12-01T00:00:00Z',
                  'fechaModificacion': '2026-12-01T00:00:00Z',
                },
                {
                  'uuid': 'p-2',
                  'codigo': 'P-002',
                  'descripcion': 'Guantes',
                  'stock': 20,
                  'minimo': 10,
                  'bajoMinimo': false,
                  'fechaCreacion': '2026-12-01T00:00:00Z',
                  'fechaModificacion': '2026-12-01T00:00:00Z',
                },
              ],
              'page': 1,
              'pageSize': 20,
              'total': 2,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final api = InventoryApi(client);
      final r = await api.listProductos();

      expect(captured.path, '/api/productos');
      expect(r.items, hasLength(2));
      expect(r.items[0].codigo, 'P-001');
      expect(r.items[0].bajoMinimo, isTrue);
      expect(r.items[1].bajoMinimo, isFalse);
      expect(r.total, 2);
      expect(r.hasMore, isFalse);
    });

    test('envía bajoMinimo y search como query params', () async {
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

      await InventoryApi(client).listProductos(
        bajoMinimo: true,
        search: 'lejía',
      );

      expect(captured.queryParameters['bajoMinimo'], 'true');
      expect(captured.queryParameters['search'], 'lejía');
    });
  });

  group('InventoryApi.listRepuestos', () {
    test('parsea ApiPagedResult con items', () async {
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
                  'uuid': 'r-1',
                  'codigo': 'R-001',
                  'nombre': 'Filtro',
                  'stock': 2,
                  'minimo': 5,
                  'bajoMinimo': true,
                  'fechaCreacion': '2026-12-01T00:00:00Z',
                  'fechaModificacion': '2026-12-01T00:00:00Z',
                },
              ],
              'page': 1,
              'pageSize': 20,
              'total': 1,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final r = await InventoryApi(client).listRepuestos();

      expect(captured.path, '/api/repuestos');
      expect(r.items, hasLength(1));
      expect(r.items.first.nombre, 'Filtro');
      expect(r.items.first.bajoMinimo, isTrue);
    });
  });
}