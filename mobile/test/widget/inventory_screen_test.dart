import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/inventory/inventory_api.dart';
import 'package:residencia_mobile/data/inventory/inventory_models.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/features/inventory/inventory_screen.dart';

class _FakeInventoryApi implements InventoryApi {
  Future<PagedResult<ProductoDto>> Function(
      int page, bool? bajo, String? search)? onProductos;
  Future<PagedResult<RepuestoDto>> Function(
      int page, bool? bajo, String? search)? onRepuestos;

  final List<String?> productosSearches = [];
  final List<bool?> productosBajos = [];

  @override
  Future<PagedResult<ProductoDto>> listProductos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) {
    productosSearches.add(search);
    productosBajos.add(bajoMinimo);
    return onProductos!(page, bajoMinimo, search);
  }

  @override
  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) {
    return onRepuestos!(page, bajoMinimo, search);
  }
}

ProductoDto _prod(String uuid, {bool bajo = false}) => ProductoDto(
      uuid: uuid,
      codigo: 'P-$uuid',
      descripcion: 'Producto $uuid',
      stock: bajo ? 2 : 20,
      minimo: 5,
      bajoMinimo: bajo,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

RepuestoDto _rep(String uuid, {bool bajo = false}) => RepuestoDto(
      uuid: uuid,
      codigo: 'R-$uuid',
      nombre: 'Repuesto $uuid',
      stock: bajo ? 1 : 10,
      minimo: 5,
      bajoMinimo: bajo,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(InventoryApi api) {
  return Provider<InventoryApi>.value(
    value: api,
    child: const MaterialApp(home: InventoryScreen()),
  );
}

void main() {
  testWidgets('muestra tabs Productos y Repuestos', (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);
    api.onRepuestos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Repuestos'), findsOneWidget);
  });

  testWidgets('muestra productos con badge Bajo mínimo si aplica',
      (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async => PagedResult(
          items: [_prod('a', bajo: true), _prod('b', bajo: false)],
          page: 1,
          pageSize: 20,
          total: 2,
        );
    api.onRepuestos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Producto a'), findsOneWidget);
    expect(find.text('Producto b'), findsOneWidget);
    expect(find.text('Bajo mínimo'), findsOneWidget);
  });

  testWidgets('cambiar a tab Repuestos carga repuestos', (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);
    api.onRepuestos = (_, _, _) async => PagedResult(
          items: [_rep('r1', bajo: true)],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Repuestos'));
    await tester.pumpAndSettle();

    expect(find.text('Repuesto r1'), findsOneWidget);
  });

  testWidgets('filtro "Solo bajo mínimo" dispara nueva petición',
      (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);
    api.onRepuestos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();
    expect(api.productosBajos, [null]);

    await tester.tap(find.widgetWithText(FilterChip, 'Solo bajo mínimo'));
    await tester.pumpAndSettle();
    expect(api.productosBajos, [null, true]);
  });

  testWidgets('búsqueda dispara nueva petición al pulsar enter',
      (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);
    api.onRepuestos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();
    expect(api.productosSearches, [null]);

    await tester.enterText(find.byType(TextField).first, 'lejía');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(api.productosSearches, [null, 'lejía']);
  });

  testWidgets('muestra error si la API falla', (tester) async {
    final api = _FakeInventoryApi();
    api.onProductos = (_, _, _) async => throw Exception('boom');
    api.onRepuestos = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}