import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_local_repository.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/features/notas/notas_screen.dart';

class _FakeNotaRepo implements NotaLocalRepository {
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
    String? q,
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
    String prioridad = 'media',
    String? ubicacionUuid,
    String? fecha,
    String? hora,
  }) =>
      throw UnimplementedError();

  @override
  Future<NotaDto> update(
    String uuid, {
    required String titulo,
    String? descripcion,
    required String prioridad,
    String? ubicacionUuid,
    String? fecha,
    String? hora,
    String? pausadoHasta,
    bool? completada,
  }) =>
      throw UnimplementedError();

  @override
  Future<NotaDto> completar(String uuid, bool completada) async {
    completarCalls++;
    if (onCompletar != null) return onCompletar!(uuid, completada);
    return _dto(uuid, completada: completada);
  }

  @override
  Future<NotaDto> pausarNotificaciones(String uuid, String? hasta) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String uuid) => throw UnimplementedError();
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

Widget _wrap(NotaLocalRepository repo) {
  return Provider<NotaLocalRepository>.value(
    value: repo,
    child: const MaterialApp(home: NotasScreen()),
  );
}

void main() {
  testWidgets('muestra items al cargar', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async => PagedResult(
          items: [_dto('a'), _dto('b', completada: true)],
          page: 1,
          pageSize: 20,
          total: 2,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Nota a'), findsOneWidget);
    expect(find.text('Nota b'), findsOneWidget);
    expect(find.text('Mostrando 2 de 2'), findsOneWidget);
  });

  testWidgets('arranca sin filtros', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(repo.completadaCalls, [null]);
    expect(repo.prioridadCalls, [null]);
  });

  testWidgets('filtro Pendientes dispara nueva petición con completada=false',
      (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Pendientes'));
    await tester.pumpAndSettle();

    expect(repo.completadaCalls, [null, false]);
  });

  testWidgets('filtro prioridad Alta dispara nueva petición', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Alta'));
    await tester.pumpAndSettle();

    expect(repo.prioridadCalls, [null, 'alta']);
  });

  testWidgets('muestra badge de prioridad en la nota', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async => PagedResult(
          items: [_dto('a', prioridad: 'alta')],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('ALTA'), findsOneWidget);
  });

  testWidgets('muestra FAB para nueva nota', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('checkbox de completar llama al repo y actualiza la card',
      (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async => PagedResult(
          items: [_dto('a', completada: false)],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);

    await tester.tap(find.byIcon(Icons.radio_button_unchecked));
    await tester.pumpAndSettle();

    expect(repo.completarCalls, 1);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('estado vacío si no hay datos', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Sin notas'), findsOneWidget);
  });

  testWidgets('estado de error si el repo falla', (tester) async {
    final repo = _FakeNotaRepo();
    repo.handler = (_, _, _) async => throw Exception('boom');

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}