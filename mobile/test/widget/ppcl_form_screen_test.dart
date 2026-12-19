import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_api.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_models.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_api.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_models.dart';
import 'package:residencia_mobile/features/ppcl/ppcl_form_screen.dart';

class _FakePpclApi implements PpclApi {
  int createCalls = 0;
  int updateCalls = 0;
  Map<String, dynamic>? lastPayload;
  String? lastSlug;
  String? lastUuid;
  Future<PpclRecordDto> Function(String slug, String uuid)? onGet;

  @override
  Future<PpclRecordDto> getByUuid(String slug, String uuid) async {
    if (onGet != null) return onGet!(slug, uuid);
    throw UnimplementedError();
  }

  @override
  Future<PpclRecordDto> create(
      String slug, Map<String, dynamic> payload) async {
    createCalls++;
    lastSlug = slug;
    lastPayload = Map.from(payload);
    return _dtoNew();
  }

  @override
  Future<PpclRecordDto> update(
      String slug, String uuid, Map<String, dynamic> payload) async {
    updateCalls++;
    lastSlug = slug;
    lastUuid = uuid;
    lastPayload = Map.from(payload);
    return _dtoNew();
  }

  @override
  Future<PagedResult<PpclRecordDto>> listByTabla(
          String slug, {String? mes, int page = 1, int pageSize = 20}) async =>
      const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

  @override
  Future<PpclMesAgregado> getMes(String mes) => throw UnimplementedError();
}

class _FakePuntoMuestreoApi implements PuntoMuestreoApi {
  @override
  Future<PagedResult<PuntoMuestreoDto>> list({
    int page = 1,
    int pageSize = 200,
    String? search,
  }) async =>
      PagedResult(
        items: const [
          PuntoMuestreoDto(
            uuid: 'pm-1',
            nombre: 'Punto habitación 205',
            fechaCreacion: '2026-12-01T00:00:00Z',
            fechaModificacion: '2026-12-01T00:00:00Z',
          ),
          PuntoMuestreoDto(
            uuid: 'pm-2',
            nombre: 'Punto caldera',
            fechaCreacion: '2026-12-01T00:00:00Z',
            fechaModificacion: '2026-12-01T00:00:00Z',
          ),
        ],
        page: 1,
        pageSize: 200,
        total: 2,
      );
}

PpclRecordDto _dtoNew() => PpclRecordDto(
      uuid: 'nuevo-1',
      datos: const {},
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

PpclRecordDto _existing() => PpclRecordDto(
      uuid: 'x',
      datos: const {
        'PuntoMuestreoUuid': 'pm-1',
        'Fecha': '2026-12-20',
        'Cloro': 0.7,
        'Ph': 7.2,
        'Estado': 'OK',
        'Mes': '2026-12',
      },
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

Widget _wrap(PpclApi api, {String slug = 'cloro-ph', String? uuid}) {
  return MultiProvider(
    providers: [
      Provider<PpclApi>.value(value: api),
      Provider<PuntoMuestreoApi>.value(value: _FakePuntoMuestreoApi()),
    ],
    child: MaterialApp(
      home: PpclFormScreen(slug: slug, uuid: uuid),
    ),
  );
}

void main() {
  testWidgets('modo crear: muestra los campos de la tabla', (tester) async {
    final api = _FakePpclApi();
    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo registro'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Fecha *'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Cloro (mg/L)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'pH'), findsOneWidget);
    // El dropdown de Punto de muestreo ahora es un DropdownButtonFormField.
    expect(find.text('Punto de muestreo *'), findsOneWidget);
  });

  testWidgets('modo crear: submit llama create con payload y Mes',
      (tester) async {
    final api = _FakePpclApi();
    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    // Abre el dropdown y elige "Punto habitación 205"
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Punto habitación 205').last);
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Fecha *'), '2026-12-20');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.7');
    await tester.enterText(find.widgetWithText(TextFormField, 'pH'), '7.2');

    await tester.tap(find.widgetWithText(FilledButton, 'Crear registro'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.lastSlug, 'cloro-ph');
    expect(api.lastPayload!['PuntoMuestreoUuid'], 'pm-1');
    expect(api.lastPayload!['Fecha'], '2026-12-20');
    expect(api.lastPayload!['Cloro'], 0.7);
    expect(api.lastPayload!['Ph'], 7.2);
    expect(api.lastPayload!['Mes'], '2026-12');
  });

  testWidgets('modo edición: precarga los campos', (tester) async {
    final api = _FakePpclApi();
    api.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(api, uuid: 'x'));
    await tester.pumpAndSettle();

    expect(find.text('Editar registro'), findsOneWidget);
    final fechaField = tester
        .widget<TextFormField>(find.widgetWithText(TextFormField, 'Fecha *'));
    expect(fechaField.controller?.text, '2026-12-20');
    final cloroField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'));
    expect(cloroField.controller?.text, '0.7');
    // El dropdown debe mostrar el nombre del punto precargado.
    expect(find.text('Punto habitación 205'), findsOneWidget);
  });

  testWidgets('modo edición: submit llama update con payload', (tester) async {
    final api = _FakePpclApi();
    api.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(api, uuid: 'x'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.9');

    await tester.tap(find.widgetWithText(FilledButton, 'Guardar cambios'));
    await tester.pumpAndSettle();

    expect(api.updateCalls, 1);
    expect(api.lastSlug, 'cloro-ph');
    expect(api.lastUuid, 'x');
    expect(api.lastPayload!['Cloro'], 0.9);
    expect(api.lastPayload!['Fecha'], '2026-12-20');
    expect(api.lastPayload!['Estado'], 'OK');
    expect(api.lastPayload!['PuntoMuestreoUuid'], 'pm-1');
    expect(api.lastPayload!['Mes'], '2026-12');
  });

  testWidgets('modo edición: autoguardado tras 8s si hay cambios',
      (tester) async {
    final api = _FakePpclApi();
    api.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(api, uuid: 'x'));
    await tester.pumpAndSettle();
    expect(api.updateCalls, 0);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.9');
    await tester.pump();

    await tester.pump(const Duration(seconds: 5));
    expect(api.updateCalls, 0);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(api.updateCalls, 1);
    expect(api.lastPayload!['Cloro'], 0.9);
  });

  testWidgets('modo edición: sin cambios no autoguarda', (tester) async {
    final api = _FakePpclApi();
    api.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(api, uuid: 'x'));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(api.updateCalls, 0);
  });
}