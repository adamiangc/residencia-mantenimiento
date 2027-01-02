import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_local_repository.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_models.dart';
import 'package:residencia_mobile/features/ppcl/ppcl_screen.dart';

class _FakePpclRepo implements PpclLocalRepository {
  Future<PagedResult<PpclRecordDto>> Function(
          String slug, String? mes, int page)?
      handler;

  Future<PpclMesAgregado> Function(String mes)? onGetMes;

  final List<String> slugCalls = [];
  final List<String?> mesCalls = [];

  @override
  Future<PagedResult<PpclRecordDto>> listByTabla(
    String slug, {
    String? mes,
    int page = 1,
    int pageSize = 20,
  }) {
    slugCalls.add(slug);
    mesCalls.add(mes);
    return handler!(slug, mes, page);
  }

  @override
  Future<PpclMesAgregado> getMes(String mes) async {
    if (onGetMes != null) return onGetMes!(mes);
    throw UnimplementedError();
  }

  @override
  Future<PpclRecordDto> getByUuid(String slug, String uuid) =>
      throw UnimplementedError();

  @override
  Future<PpclRecordDto> create(String slug, Map<String, dynamic> data) =>
      throw UnimplementedError();

  @override
  Future<PpclRecordDto> update(
          String slug, String uuid, Map<String, dynamic> data) =>
      throw UnimplementedError();
}

PpclRecordDto _rec(String uuid, {String? fecha}) => PpclRecordDto(
      uuid: uuid,
      datos: {
        'Fecha': fecha ?? '2026-12-20',
        'Cloro': 0.7,
        'PH': 7.2,
        'Estado': 'OK',
      },
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(PpclLocalRepository repo) {
  return Provider<PpclLocalRepository>.value(
    value: repo,
    child: const MaterialApp(home: PpclScreen()),
  );
}

String _currentMes() {
  final now = DateTime.now();
  return '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}';
}

void main() {
  testWidgets('muestra las 9 tabs, selector de mes y FAB', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    for (final t in ppclTablas) {
      expect(find.text(t.label), findsWidgets);
    }
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.today), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('carga la primera tabla con el mes actual', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(repo.slugCalls, contains('puntos-terminales'));
    expect(repo.mesCalls, contains(_currentMes()));
  });

  testWidgets('muestra registros del tab activo', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async => PagedResult(
          items: [_rec('a', fecha: '2026-12-20')],
          page: 1,
          pageSize: 20,
          total: 1,
        );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('2026-12-20'), findsWidgets);
    expect(find.textContaining('Cloro: 0.7'), findsWidgets);
    expect(find.text('Mostrando 1 de 1'), findsOneWidget);
  });

  testWidgets('cambiar de mes recarga con el nuevo mes', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();
    final mesInicial = repo.mesCalls.first;

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(repo.mesCalls.length, greaterThan(1));
    expect(repo.mesCalls.last, isNot(mesInicial));
  });

  testWidgets('estado vacío si no hay registros', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Sin registros este mes'), findsOneWidget);
  });

  testWidgets('estado de error si el repo falla', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async => throw Exception('boom');

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('exportar mes muestra dialog con formato @@', (tester) async {
    final repo = _FakePpclRepo();
    repo.handler = (_, _, _) async =>
        const PagedResult(items: [], page: 1, pageSize: 20, total: 0);
    repo.onGetMes =
        (mes) async => PpclMesAgregado(mes: mes, porTabla: const {});

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.file_download_outlined));
    await tester.pumpAndSettle();

    expect(find.textContaining('Exportar PPCL'), findsOneWidget);
    final st = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(st.data, contains('@@JSON_START@@'));
    expect(st.data, contains('@@SCHEMA_VERSION:1.0@@'));
    expect(st.data, contains('@@SHA256:'));
    expect(st.data, contains('@@JSON_END@@'));
  });
}