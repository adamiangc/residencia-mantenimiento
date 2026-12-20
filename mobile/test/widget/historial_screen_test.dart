import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_api.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/features/historial/historial_screen.dart';

class _FakeMaintenanceApi implements MaintenanceApi {
  _FakeMaintenanceApi(this._handler);
  final Future<PagedResult<MantenimientoDto>> Function(
      int page, String? estado, String? fechaInicio, String? fechaFin, String? tecnico)
      _handler;

  final List<String?> estadoCalls = [];
  final List<String?> fechaInicioCalls = [];
  final List<String?> fechaFinCalls = [];
  final List<String?> tecnicoCalls = [];

  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) {
    estadoCalls.add(estado);
    fechaInicioCalls.add(fechaInicio);
    fechaFinCalls.add(fechaFin);
    tecnicoCalls.add(tecnico);
    return _handler(page, estado, fechaInicio, fechaFin, tecnico);
  }

  @override
  Future<MantenimientoDto> getByUuid(String uuid) => throw UnimplementedError();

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
  }) =>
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
  }) =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> finalizar(String uuid,
          {String finalizadoDesde = 'Movil'}) =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) =>
      throw UnimplementedError();
}

MantenimientoDto _dto(String uuid,
        {String estado = 'Finalizado', String? tecnico, String? motivo}) =>
    MantenimientoDto(
      uuid: uuid,
      ubicacionUuid: 'u',
      descripcion: 'Tarea $uuid',
      fecha: null,
      fechaProgramada: '2026-12-15',
      tecnico: tecnico,
      urgente: false,
      estado: estado,
      tipo: 'Preventivo',
      categoria: null,
      recordatorioUuid: null,
      finalizadoDesde: null,
      motivoRechazo: motivo,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(MaintenanceApi api) {
  return Provider<MaintenanceApi>.value(
    value: api,
    child: const MaterialApp(home: HistorialScreen()),
  );
}

void main() {
  testWidgets('arranca con filtro Finalizados', (tester) async {
    final api = _FakeMaintenanceApi((_, _, _, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0));

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(api.estadoCalls.first, 'Finalizado');
  });

  testWidgets('muestra items y permite cambiar a Rechazados', (tester) async {
    final api = _FakeMaintenanceApi((_, estado, _, _, _) async => PagedResult(
          items: [
            _dto('a', estado: estado ?? 'Finalizado'),
          ],
          page: 1,
          pageSize: 20,
          total: 1,
        ));

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Tarea a'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Rechazados'));
    await tester.pumpAndSettle();
    expect(api.estadoCalls.last, 'Rechazado');
  });

  testWidgets('búsqueda por técnico envía el parámetro', (tester) async {
    final api = _FakeMaintenanceApi((_, _, _, _, tecnico) async => PagedResult(
          items: tecnico == 'Juan' ? [_dto('j', tecnico: 'Juan')] : const [],
          page: 1,
          pageSize: 20,
          total: tecnico == 'Juan' ? 1 : 0,
        ));

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();
    expect(api.tecnicoCalls.first, isNull);

    await tester.enterText(find.byType(TextField).first, 'Juan');
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    expect(api.tecnicoCalls.last, 'Juan');
    expect(find.text('Tarea j'), findsOneWidget);
  });

  testWidgets('estado vacío si no hay datos', (tester) async {
    final api = _FakeMaintenanceApi((_, _, _, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0));

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Sin resultados'), findsOneWidget);
  });

  testWidgets('estado de error si la API falla', (tester) async {
    final api = _FakeMaintenanceApi((_, _, _, _, _) async =>
        throw Exception('boom'));

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}