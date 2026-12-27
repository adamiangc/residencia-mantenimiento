import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_local_repository.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_models.dart';
import 'package:residencia_mobile/features/recordatorios/recordatorios_screen.dart';

class _FakeRecordatorioRepo implements RecordatorioLocalRepository {
  Future<PagedResult<RecordatorioDto>> Function(int page, bool? activo)?
      handler;

  final List<bool?> activoCalls = [];

  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) {
    activoCalls.add(activo);
    return handler!(page, activo);
  }
}

RecordatorioDto _dto(String uuid,
        {bool activo = true, String? fecha, String? descripcion}) =>
    RecordatorioDto(
      uuid: uuid,
      fecha: fecha ?? '2026-12-20',
      ubicacionUuid: 'ub-1',
      tipo: 'Preventivo',
      periodicidad: 'Semanal',
      descripcion: descripcion ?? 'Recordatorio $uuid',
      activo: activo,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(RecordatorioLocalRepository repo) {
  return Provider<RecordatorioLocalRepository>.value(
    value: repo,
    child: const MaterialApp(home: RecordatoriosScreen()),
  );
}

void main() {
  testWidgets('muestra items al cargar', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async => PagedResult(
          items: [_dto('a'), _dto('b')],
          page: 1,
          pageSize: 20,
          total: 2,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Recordatorio a'), findsOneWidget);
    expect(find.text('Recordatorio b'), findsOneWidget);
    expect(find.text('Mostrando 2 de 2'), findsOneWidget);
  });

  testWidgets('arranca con filtro Activos seleccionado', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(repo.activoCalls, [true]);
  });

  testWidgets('cambiar a Todos dispara nueva petición sin activo', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Todos'));
    await tester.pumpAndSettle();

    expect(repo.activoCalls, [true, null]);
  });

  testWidgets('muestra badge Vencido si la fecha ya pasó', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async => PagedResult(
          items: [_dto('vencido', fecha: '2020-01-01')],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Vencido'), findsOneWidget);
  });

  testWidgets('muestra badge Inactivo cuando activo=false', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async => PagedResult(
          items: [_dto('inactivo', activo: false)],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Inactivo'), findsOneWidget);
  });

  testWidgets('estado vacío si no hay datos', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Sin recordatorios'), findsOneWidget);
  });

  testWidgets('estado de error si el repo falla', (tester) async {
    final repo = _FakeRecordatorioRepo();
    repo.handler = (_, _) async => throw Exception('boom');

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}