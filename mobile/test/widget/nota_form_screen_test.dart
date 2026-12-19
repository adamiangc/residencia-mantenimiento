import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_api.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_api.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_models.dart';
import 'package:residencia_mobile/features/notas/nota_form_screen.dart';

class _FakeUbicacionApi implements UbicacionApi {
  _FakeUbicacionApi(this._items);
  final List<UbicacionDto> _items;

  @override
  Future<List<UbicacionDto>> list({int pageSize = 200}) async => _items;
}

class _FakeNotaApi implements NotaApi {
  int createCalls = 0;
  Map<String, dynamic>? lastCreate;
  Future<NotaDto> Function(String uuid)? onGet;

  @override
  Future<NotaDto> create({
    required String titulo,
    String? descripcion,
    String? fecha,
    String? hora,
    required String prioridad,
    String? ubicacionUuid,
  }) async {
    createCalls++;
    lastCreate = {
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha': fecha,
      'hora': hora,
      'prioridad': prioridad,
      'ubicacionUuid': ubicacionUuid,
    };
    return _dto();
  }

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
  }) => throw UnimplementedError();

  @override
  Future<NotaDto> completar(String uuid, bool completada) =>
      throw UnimplementedError();

  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
  }) async => const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

  @override
  Future<NotaDto> getByUuid(String uuid) async {
    if (onGet != null) return onGet!(uuid);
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

NotaDto _dto() => const NotaDto(
  uuid: 'nueva-1',
  titulo: 'Nueva nota',
  descripcion: null,
  fecha: null,
  hora: null,
  prioridad: 'media',
  ubicacionUuid: null,
  completada: false,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

NotaDto _dtoEdit() => const NotaDto(
  uuid: 'n-1',
  titulo: 'Nota existente',
  descripcion: 'Descripción existente',
  fecha: '2026-12-20',
  hora: '08:30',
  prioridad: 'alta',
  ubicacionUuid: 'ub-1',
  completada: false,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

Widget _wrap({required NotaApi notaApi, required UbicacionApi ubicApi}) {
  return MultiProvider(
    providers: [
      Provider<NotaApi>.value(value: notaApi),
      Provider<UbicacionApi>.value(value: ubicApi),
    ],
    child: const MaterialApp(home: NotaFormScreen()),
  );
}

Widget _wrapForm({
  required NotaApi notaApi,
  required UbicacionApi ubicApi,
  String? uuid,
}) {
  return MultiProvider(
    providers: [
      Provider<NotaApi>.value(value: notaApi),
      Provider<UbicacionApi>.value(value: ubicApi),
    ],
    child: MaterialApp(home: NotaFormScreen(uuid: uuid)),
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
    final notaApi = _FakeNotaApi();

    await tester.pumpWidget(_wrap(notaApi: notaApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    expect(find.text('Nueva nota'), findsOneWidget);
    expect(find.text('Título *'), findsOneWidget);
    expect(find.text('Descripción'), findsOneWidget);
    expect(find.text('Prioridad *'), findsOneWidget);
    expect(find.text('Fecha'), findsOneWidget);
    expect(find.text('Hora'), findsOneWidget);
    expect(find.text('Ubicación'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Crear nota'), findsOneWidget);

    // "Completada" y "Pausar" solo en edición
    expect(find.text('Completada'), findsNothing);
  });

  testWidgets('validación vacía: no llama a la API', (tester) async {
    final ubicApi = _FakeUbicacionApi([_ubi('ub-1', 'Sala A')]);
    final notaApi = _FakeNotaApi();

    await tester.pumpWidget(_wrap(notaApi: notaApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Crear nota'));
    await tester.pumpAndSettle();

    expect(notaApi.createCalls, 0);
    expect(find.text('Introduce un título'), findsOneWidget);
  });

  testWidgets('modo edición: precarga los campos', (tester) async {
    final ubicApi = _FakeUbicacionApi([
      _ubi('ub-1', 'Sala A', planta: 'Baja'),
      _ubi('ub-2', 'Caldera'),
    ]);
    final notaApi = _FakeNotaApi();
    notaApi.onGet = (_) async => _dtoEdit();

    await tester.pumpWidget(
      _wrapForm(notaApi: notaApi, ubicApi: ubicApi, uuid: 'n-1'),
    );
    await tester.pumpAndSettle();

    // Visibles sin scroll
    expect(find.text('Editar nota'), findsOneWidget);
    expect(find.text('Nota existente'), findsOneWidget);
    expect(find.text('Descripción existente'), findsOneWidget);
    expect(find.text('Alta'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Guardar cambios'),
      findsOneWidget,
    );

    // "Sala A · Baja" está en el dropdown de Ubicación (más abajo) → scroll
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Sala A · Baja'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Sala A · Baja'), findsOneWidget);

    // "Completada" está al final del ListView (SwitchListTile) → scroll
    await tester.scrollUntilVisible(
      find.text('Completada'),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Completada'), findsOneWidget);
  });
  testWidgets('submit create envía payload correcto', (tester) async {
    final ubicApi = _FakeUbicacionApi([_ubi('ub-1', 'Sala A')]);
    final notaApi = _FakeNotaApi();

    await tester.pumpWidget(_wrap(notaApi: notaApi, ubicApi: ubicApi));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título *'),
      'Nota test',
    );
    await tester.tap(find.text('Crear nota'));
    await tester.pumpAndSettle();

    expect(notaApi.createCalls, 1);
    expect(notaApi.lastCreate!['titulo'], 'Nota test');
    expect(notaApi.lastCreate!['prioridad'], 'media');
  });
}
