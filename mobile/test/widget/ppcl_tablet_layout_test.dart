import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_api.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_models.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_api.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_models.dart';
import 'package:residencia_mobile/features/ppcl/ppcl_tablet_layout.dart';

class _FakePpclApi implements PpclApi {
  List<PpclRecordDto> items = const [];
  Future<PpclRecordDto> Function(String slug, String uuid)? onGet;

  @override
  Future<PagedResult<PpclRecordDto>> listByTabla(
    String slug, {
    String? mes,
    int page = 1,
    int pageSize = 20,
  }) async =>
      PagedResult(
          items: items, page: 1, pageSize: pageSize, total: items.length);

  @override
  Future<PpclRecordDto> getByUuid(String slug, String uuid) async {
    if (onGet != null) return onGet!(slug, uuid);
    throw UnimplementedError();
  }

  @override
  Future<PpclRecordDto> create(
          String slug, Map<String, dynamic> payload) async =>
      _rec('nuevo');

  @override
  Future<PpclRecordDto> update(
          String slug, String uuid, Map<String, dynamic> payload) async =>
      _rec(uuid);

  @override
  Future<PpclMesAgregado> getMes(String mes) =>
      throw UnimplementedError();
}

class _FakePuntoMuestreoApi implements PuntoMuestreoApi {
  @override
  Future<PagedResult<PuntoMuestreoDto>> list({
    int page = 1,
    int pageSize = 200,
    String? search,
  }) async =>
      const PagedResult(
          items: [
            PuntoMuestreoDto(
              uuid: 'pm-1',
              nombre: 'Punto habitación 205',
              fechaCreacion: '2026-12-01T00:00:00Z',
              fechaModificacion: '2026-12-01T00:00:00Z',
            ),
          ],
          page: 1,
          pageSize: 200,
          total: 1);
}

PpclRecordDto _rec(String uuid, {String fecha = '2026-12-20'}) =>
    PpclRecordDto(
      uuid: uuid,
      datos: {
        'Fecha': fecha,
        'PuntoMuestreoUuid': 'pm-1',
        'Cloro': 0.7,
        'Ph': 7.2,
        'Estado': 'OK',
        'Mes': '2026-12',
      },
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(PpclApi api) {
  return MultiProvider(
    providers: [
      Provider<PpclApi>.value(value: api),
      Provider<PuntoMuestreoApi>.value(value: _FakePuntoMuestreoApi()),
    ],
    child: const MaterialApp(home: PpclTabletLayout()),
  );
}

void main() {
  testWidgets('tablet: placeholder inicial + lista + mes + tabs',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakePpclApi()..items = [_rec('a', fecha: '2026-12-20')];

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.textContaining('2026-12-20'), findsWidgets);
    expect(find.textContaining('Selecciona un elemento'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.today), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('tablet: tap en registro → form embebido en la derecha',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakePpclApi()
      ..items = [_rec('a')]
      ..onGet = (_, _) async => _rec('a');

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('2026-12-20').first);
    await tester.pumpAndSettle();

    expect(find.text('Editar registro'), findsOneWidget);
    expect(find.textContaining('Selecciona un elemento'), findsNothing);
  });

  testWidgets('tablet: FAB → form de crear en la derecha', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakePpclApi()..items = [_rec('a')];

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo registro'), findsOneWidget);
  });

  testWidgets('móvil: solo lista, sin panel de detalle', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = _FakePpclApi()..items = [_rec('a')];

    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.textContaining('2026-12-20'), findsWidgets);
    expect(find.textContaining('Selecciona un elemento'), findsNothing);
  });
}