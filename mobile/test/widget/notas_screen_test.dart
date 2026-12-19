import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_api.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/features/notas/notas_screen.dart';

class _FakeNotaApi implements NotaApi {
  Future<PagedResult<NotaDto>> Function(
      int page, bool? completada, String? prioridad)? handler;
  Future<NotaDto> Function(String uuid, bool completada)? onCompletar;

  final List<bool?> completadaCalls = [];
  final List<String?> prioridadCalls = [];
  int completarCalls = 0;

  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
  }) {
    completadaCalls.add(completada);
    prioridadCalls.add(prioridad);
    return handler!(page, completada, prioridad);
  }

  @override
  Future<NotaDto> getByUuid(String uuid) => throw UnimplementedError();

  @override
  Future<NotaDto> create({
    required String titulo,
    String? descripcion,
    String? fecha,
    String? hora,
    required String prioridad,
    String? ubicacionUuid,
  }) =>
      throw UnimplementedError();

  @override
  Future<NotaDto> update(
    String uuid, {
    required String titulo,
    String? descripcion,
    String? fecha,
    String? hora,
    required String prioridad,
    String? ubicacionUuid,
    required bool completada,
    String? pausadoHasta,
  }) =>
      throw UnimplementedError();

  @override
  Future<NotaDto> completar(String uuid, bool completada) async {
    completarCalls++;
    if (onCompletar != null) return onCompletar!(uuid, completada);
    return _dto(uuid, completada: completada);
  }
}

NotaDto _dto(String uuid,
        {bool completada = false, String prioridad = 'media'}) =>
    NotaDto(
      uuid: uuid,
      titulo: 'Nota $uuid',
      descripcion: 'Descripción $uuid',
      fecha: '2026-12-20',
      hora: '08:30',
      prioridad: prioridad,
      ubicacionUuid: 'ub-1',
      completada: completada,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(NotaApi api) {
  return Provider<NotaApi>.value(
    value: api,
    child: const MaterialApp(home: NotasScreen()),
  );
}

void main() {
  testWidgets('muestra items al cargar', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async => PagedResult(
          items: [_dto('a'), _dto('b', completada: true)],
          page: 1,
          pageSize: 20,
          total: 2,
        );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Nota a'), findsOneWidget);
    expect(find.text('Nota b'), findsOneWidget);
    expect(find.text('Mostrando 2 de 2'), findsOneWidget);
  });

  testWidgets('arranca sin filtros', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(api.completadaCalls, [null]);
    expect(api.prioridadCalls, [null]);
  });

  testWidgets('filtro Pendientes dispara nueva petición con completada=false',
      (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Pendientes'));
    await tester.pumpAndSettle();

    expect(api.completadaCalls, [null, false]);
  });

  testWidgets('filtro prioridad Alta dispara nueva petición', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Alta'));
    await tester.pumpAndSettle();

    expect(api.prioridadCalls, [null, 'alta']);
  });

  testWidgets('muestra badge de prioridad en la nota', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async => PagedResult(
          items: [_dto('a', prioridad: 'alta')],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('ALTA'), findsOneWidget);
  });

  testWidgets('muestra FAB para nueva nota', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('checkbox de completar llama a la API y actualiza la card',
      (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async => PagedResult(
          items: [_dto('a', completada: false)],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);

    await tester.tap(find.byIcon(Icons.radio_button_unchecked));
    await tester.pumpAndSettle();

    expect(api.completarCalls, 1);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('estado vacío si no hay datos', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Sin notas'), findsOneWidget);
  });

  testWidgets('estado de error si la API falla', (tester) async {
    final api = _FakeNotaApi();
    api.handler = (_, _, _) async => throw Exception('boom');

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}