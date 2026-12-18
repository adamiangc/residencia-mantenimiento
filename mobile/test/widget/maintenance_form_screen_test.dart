import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_api.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_api.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_models.dart';
import 'package:residencia_mobile/features/maintenance/maintenance_form_screen.dart';

class _FakeUbicacionApi implements UbicacionApi {
  _FakeUbicacionApi(this._items, {this.throwError = false});
  final List<UbicacionDto> _items;
  final bool throwError;

  @override
  Future<List<UbicacionDto>> list({int pageSize = 200}) async {
    if (throwError) throw Exception('fallo simulado');
    return _items;
  }
}

class _FakeMaintenanceApi implements MaintenanceApi {
  int createCalls = 0;
  Map<String, dynamic>? lastPayload;

  Future<MantenimientoDto> Function(Map<String, dynamic>)? onCreate;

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
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
  }) async => const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

  @override
  Future<MantenimientoDto> getByUuid(String uuid) async =>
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

Widget _wrap({
  required MaintenanceApi maintApi,
  required UbicacionApi ubicApi,
}) {
  return MultiProvider(
    providers: [
      Provider<MaintenanceApi>.value(value: maintApi),
      Provider<UbicacionApi>.value(value: ubicApi),
    ],
    child: const MaterialApp(home: MaintenanceFormScreen()),
  );
}

void main() {
  testWidgets('carga ubicaciones y muestra los campos del formulario', (
    tester,
  ) async {
    final ubicApi = _FakeUbicacionApi([
      _ubi('ub-1', 'Sala A', planta: 'Baja'),
      _ubi('ub-2', 'Caldera'),
    ]);
    final maintApi = _FakeMaintenanceApi();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    // Campos visibles sin scroll
    expect(find.text('Nuevo mantenimiento'), findsOneWidget);
    expect(find.text('Ubicación *'), findsOneWidget);
    expect(find.text('Descripción *'), findsOneWidget);
    expect(find.text('Tipo *'), findsOneWidget);
    expect(find.text('Fecha programada'), findsOneWidget);
    expect(find.text('Técnico'), findsOneWidget);
    expect(find.text('Categoría'), findsOneWidget);
    // Botón en bottomNavigationBar: siempre visible
    expect(
      find.widgetWithText(FilledButton, 'Crear mantenimiento'),
      findsOneWidget,
    );

    // "Urgente" está al final del ListView → scroll
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Urgente'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Urgente'), findsOneWidget);
  });
  testWidgets('validación vacía: no llama a la API y muestra errores', (
    tester,
  ) async {
    final ubicApi = _FakeUbicacionApi([_ubi('ub-1', 'Sala A')]);
    final maintApi = _FakeMaintenanceApi();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Crear mantenimiento'));
    await tester.pumpAndSettle();

    expect(maintApi.createCalls, 0);
    expect(find.text('Selecciona una ubicación'), findsOneWidget);
    expect(find.text('Introduce una descripción'), findsOneWidget);
  });

  testWidgets('error de carga de ubicaciones muestra Reintentar', (
    tester,
  ) async {
    final ubicApi = _FakeUbicacionApi([], throwError: true);
    final maintApi = _FakeMaintenanceApi();

    await tester.pumpWidget(_wrap(maintApi: maintApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar las ubicaciones'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
