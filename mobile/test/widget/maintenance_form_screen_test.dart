import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_local_repository.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_models.dart';
import 'package:residencia_mobile/features/maintenance/maintenance_form_screen.dart';

class _FakeUbicacionRepo implements UbicacionLocalRepository {
  _FakeUbicacionRepo(this._items, {this.throwError = false});
  final List<UbicacionDto> _items;
  final bool throwError;

  @override
  Future<List<UbicacionDto>> list() async {
    if (throwError) throw Exception('fallo simulado');
    return _items;
  }

  @override
  Future<UbicacionDto?> getByUuid(String uuid) async =>
      _items.where((u) => u.uuid == uuid).firstOrNull;
}

class _FakeMaintenanceLocalRepository implements MaintenanceLocalRepository {
  int createCalls = 0;
  Map<String, dynamic>? lastPayload;

  Future<MantenimientoDto> Function(Map<String, dynamic>)? onCreate;
  Future<MantenimientoDto> Function(String uuid)? onGet;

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
  }) async {
    createCalls++;
    lastPayload = {
      'ubicacionUuid': ubicacionUuid,
      'descripcion': descripcion,
      'tipo': tipo,
      'fecha': fecha,
      'fechaProgramada': fechaProgramada,
      'tecnico': tecnico,
      'urgente': urgente,
      'categoria': categoria,
    };
    if (onCreate != null) return onCreate!(lastPayload!);
    return _dto();
  }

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
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async =>
      const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

  @override
  Future<MantenimientoDto> getByUuid(String uuid) async {
    if (onGet != null) return onGet!(uuid);
    throw UnimplementedError();
  }

  @override
  Future<MantenimientoDto> finalizar(
    String uuid, {
    String finalizadoDesde = 'Movil',
  }) async =>
      throw UnimplementedError();

  @override
  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) async =>
      throw UnimplementedError();

  @override
  Future<void> delete(String uuid) async => throw UnimplementedError();
}

UbicacionDto _ubi(String uuid, String nombre, {String? planta}) => UbicacionDto(
      uuid: uuid,
      nombre: nombre,
      planta: planta,
      tipo: null,
      semaforo: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

MantenimientoDto _dto() => MantenimientoDto(
      uuid: 'nuevo-1',
      ubicacionUuid: 'ub-1',
      descripcion: 'Revisar filtro',
      fecha: null,
      fechaProgramada: null,
      tecnico: null,
      urgente: false,
      estado: 'Pendiente',
      tipo: 'Preventivo',
      categoria: null,
      recordatorioUuid: null,
      finalizadoDesde: null,
      motivoRechazo: null,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

MantenimientoDto _dtoEdit() => MantenimientoDto(
      uuid: 'mant-1',
      ubicacionUuid: 'ub-1',
      descripcion: 'Descripción existente',
      fecha: null,
      fechaProgramada: '2026-12-20',
      tecnico: 'Juan',
      urgente: false,
      estado: 'Pendiente',
      tipo: 'Correctivo',
      categoria: 'Fontanería',
      recordatorioUuid: null,
      finalizadoDesde: null,
      motivoRechazo: null,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap({
  required MaintenanceLocalRepository maintApi,
  required UbicacionLocalRepository ubicRepo,
}) {
  return MultiProvider(
    providers: [
      Provider<MaintenanceLocalRepository>.value(value: maintApi),
      Provider<UbicacionLocalRepository>.value(value: ubicRepo),
    ],
    child: const MaterialApp(home: MaintenanceFormScreen()),
  );
}

Widget _wrapForm({
  required MaintenanceLocalRepository maintApi,
  required UbicacionLocalRepository ubicRepo,
  String? uuid,
}) {
  return MultiProvider(
    providers: [
      Provider<MaintenanceLocalRepository>.value(value: maintApi),
      Provider<UbicacionLocalRepository>.value(value: ubicRepo),
    ],
    child: MaterialApp(home: MaintenanceFormScreen(uuid: uuid)),
  );
}

void main() {
  testWidgets('carga ubicaciones y muestra los campos del formulario',
      (tester) async {
    final ubicRepo = _FakeUbicacionRepo([
      _ubi('ub-1', 'Sala A', planta: 'Baja'),
      _ubi('ub-2', 'Caldera'),
    ]);
    final maintApi = _FakeMaintenanceLocalRepository();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicRepo: ubicRepo));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo mantenimiento'), findsOneWidget);
    expect(find.text('Ubicación *'), findsOneWidget);
    expect(find.text('Descripción *'), findsOneWidget);
    expect(find.text('Tipo *'), findsOneWidget);
    expect(find.text('Fecha programada'), findsOneWidget);
    expect(find.text('Técnico'), findsOneWidget);
    expect(find.text('Categoría'), findsOneWidget);
    expect(
        find.widgetWithText(FilledButton, 'Crear mantenimiento'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Urgente'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Urgente'), findsOneWidget);
  });

  testWidgets('validación vacía: no llama al repo y muestra errores',
      (tester) async {
    final ubicRepo = _FakeUbicacionRepo([_ubi('ub-1', 'Sala A')]);
    final maintApi = _FakeMaintenanceLocalRepository();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicRepo: ubicRepo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Crear mantenimiento'));
    await tester.pumpAndSettle();

    expect(maintApi.createCalls, 0);
    expect(find.text('Selecciona una ubicación'), findsOneWidget);
    expect(find.text('Introduce una descripción'), findsOneWidget);
  });

  testWidgets('error de carga de ubicaciones muestra Reintentar',
      (tester) async {
    final ubicRepo = _FakeUbicacionRepo([], throwError: true);
    final maintApi = _FakeMaintenanceLocalRepository();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicRepo: ubicRepo));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar las ubicaciones'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('modo edición: precarga los campos con los datos existentes',
      (tester) async {
    final ubicRepo = _FakeUbicacionRepo([
      _ubi('ub-1', 'Sala A', planta: 'Baja'),
      _ubi('ub-2', 'Caldera'),
    ]);
    final maintApi = _FakeMaintenanceLocalRepository();
    maintApi.onGet = (uuid) async => _dtoEdit();

    await tester.pumpWidget(
      _wrapForm(maintApi: maintApi, ubicRepo: ubicRepo, uuid: 'mant-1'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Editar mantenimiento'), findsOneWidget);
    expect(find.text('Sala A · Baja'), findsOneWidget);
    expect(find.text('Descripción existente'), findsOneWidget);
    expect(find.text('Correctivo'), findsOneWidget);
    expect(find.text('Juan'), findsOneWidget);
    expect(find.text('Fontanería'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Guardar cambios'), findsOneWidget);
  });
}