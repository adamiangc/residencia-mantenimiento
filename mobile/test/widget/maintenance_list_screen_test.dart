import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/features/maintenance/maintenance_list_screen.dart';

class _FakeMaintenanceLocalRepository implements MaintenanceLocalRepository {
  _FakeMaintenanceLocalRepository(this._handler);
  final Future<PagedResult<MantenimientoDto>> Function(int page, String? estado)
      _handler;

  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) =>
      _handler(page, estado);

  @override
  Future<MantenimientoDto> getByUuid(String uuid) async =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> create({
    required String ubicacionUuid,
    required String descripcion,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
  }) async =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> update(
    String uuid, {
    required String ubicacionUuid,
    required String descripcion,
    required String estado,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
    String? pausadoHasta,
  }) async =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> finalizar(
    String uuid, {
    String finalizadoDesde = 'Movil',
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) async {
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String uuid) async {
    throw UnimplementedError();
  }
}

MantenimientoDto _dto(String uuid, {String estado = 'Pendiente'}) =>
    MantenimientoDto(
      uuid: uuid,
      ubicacionUuid: 'u',
      descripcion: 'Tarea $uuid',
      fecha: null,
      fechaProgramada: '2026-12-15',
      tecnico: 'Tec 1',
      urgente: false,
      estado: estado,
      tipo: 'Preventivo',
      categoria: null,
      recordatorioUuid: null,
      finalizadoDesde: null,
      motivoRechazo: null,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(MaintenanceLocalRepository api) {
  return Provider<MaintenanceLocalRepository>.value(
    value: api,
    child: const MaterialApp(home: MaintenanceListScreen()),
  );
}

void main() {
  testWidgets('muestra items cuando el repo responde', (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      (page, estado) async => PagedResult(
        items: [
          _dto('a'),
          _dto('b', estado: 'EnCurso'),
        ],
        page: 1,
        pageSize: 20,
        total: 2,
      ),
    );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Tarea a'), findsOneWidget);
    expect(find.text('Tarea b'), findsOneWidget);
    expect(find.text('Pendiente'), findsNWidgets(2));
    expect(find.text('En curso'), findsOneWidget);
    expect(find.text('EnCurso'), findsOneWidget);
    expect(find.text('Mostrando 2 de 2'), findsOneWidget);
  });

  testWidgets('muestra estado vacío si no hay datos', (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      (page, estado) async => const PagedResult<MantenimientoDto>(
        items: [],
        page: 1,
        pageSize: 20,
        total: 0,
      ),
    );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Sin mantenimientos'), findsOneWidget);
  });

  testWidgets('muestra error si el repo falla', (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      (page, estado) async => throw Exception('boom'),
    );

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('filtro dispara nueva petición con estado', (tester) async {
    final calls = <String?>[];
    final api = _FakeMaintenanceLocalRepository((page, estado) async {
      calls.add(estado);
      return PagedResult<MantenimientoDto>(
        items: [_dto('x', estado: estado ?? 'Pendiente')],
        page: 1,
        pageSize: 20,
        total: 1,
      );
    });

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();
    expect(calls, [null]);

    await tester.tap(find.widgetWithText(FilterChip, 'Pendiente'));
    await tester.pumpAndSettle();
    expect(calls, [null, 'Pendiente']);
    expect(find.text('Tarea x'), findsOneWidget);
  });

  testWidgets('botón Cargar más añade la página siguiente', (tester) async {
    final api = _FakeMaintenanceLocalRepository((page, estado) async {
      if (page == 1) {
        return PagedResult<MantenimientoDto>(
          items: [_dto('p1')],
          page: 1,
          pageSize: 1,
          total: 2,
        );
      }
      return PagedResult<MantenimientoDto>(
        items: [_dto('p2')],
        page: 2,
        pageSize: 1,
        total: 2,
      );
    });

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Tarea p1'), findsOneWidget);
    expect(find.textContaining('Cargar más'), findsOneWidget);

    await tester.tap(find.textContaining('Cargar más'));
    await tester.pumpAndSettle();

    expect(find.text('Tarea p1'), findsOneWidget);
    expect(find.text('Tarea p2'), findsOneWidget);
    expect(find.text('Mostrando 2 de 2'), findsOneWidget);
  });
}