import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_local_repository.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_local_repository.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_models.dart';
import 'package:residencia_mobile/features/notas/notas_tablet_layout.dart';

class _FakeNotaRepo implements NotaLocalRepository {
  List<NotaDto> items = const [];
  Future<NotaDto> Function(String uuid)? onGet;

  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
    String? q,
  }) async =>
      PagedResult(
          items: items, page: 1, pageSize: pageSize, total: items.length);

  @override
  Future<NotaDto> getByUuid(String uuid) async {
    if (onGet != null) return onGet!(uuid);
    throw UnimplementedError();
  }

  @override
  Future<NotaDto> create({
    required String titulo,
    String? descripcion,
    String prioridad = 'media',
    String? ubicacionUuid,
    String? fecha,
    String? hora,
  }) async =>
      _dto('new', titulo: titulo);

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
  Future<NotaDto> completar(String uuid, bool completada) =>
      throw UnimplementedError();

  @override
  Future<NotaDto> pausarNotificaciones(String uuid, String? hasta) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String uuid) => throw UnimplementedError();
}

class _FakeUbicacionRepo implements UbicacionLocalRepository {
  @override
  Future<List<UbicacionDto>> list() async => const [];

  @override
  Future<UbicacionDto?> getByUuid(String uuid) async => null;
}

NotaDto _dto(String uuid, {String titulo = 'Nota prueba'}) => NotaDto(
      uuid: uuid,
      titulo: titulo,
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

Widget _wrap(NotaLocalRepository notaRepo) {
  return MultiProvider(
    providers: [
      Provider<NotaLocalRepository>.value(value: notaRepo),
      Provider<UbicacionLocalRepository>.value(value: _FakeUbicacionRepo()),
    ],
    child: const MaterialApp(home: NotasTabletLayout()),
  );
}

void main() {
  testWidgets('tablet: placeholder inicial + lista cargada', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeNotaRepo()..items = [_dto('a', titulo: 'Nota a')];

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Nota a'), findsOneWidget);
    expect(find.textContaining('Selecciona un elemento'), findsOneWidget);
  });

  testWidgets('tablet: tap en nota → form de edición en la derecha',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeNotaRepo()
      ..items = [_dto('a', titulo: 'Nota a')]
      ..onGet = (uuid) async => _dto(uuid, titulo: 'Nota a');

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nota a'));
    await tester.pumpAndSettle();

    expect(find.text('Editar nota'), findsOneWidget);
    expect(find.textContaining('Selecciona un elemento'), findsNothing);
  });

  testWidgets('tablet: FAB → form de crear en la derecha', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeNotaRepo()..items = [_dto('a', titulo: 'Nota a')];

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Nueva nota'), findsOneWidget);
  });

  testWidgets('móvil: solo lista, sin panel de detalle', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeNotaRepo()..items = [_dto('a', titulo: 'Nota a')];

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Nota a'), findsOneWidget);
    expect(find.textContaining('Selecciona un elemento'), findsNothing);
  });
}