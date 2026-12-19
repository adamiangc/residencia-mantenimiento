import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_api.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_models.dart';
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
  return Provider<PpclApi>.value(
    value: api,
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
    expect(find.widgetWithText(TextFormField, 'Punto de muestreo (UUID) *'),
        findsOneWidget);
  });

  testWidgets('modo crear: submit llama create con payload y Mes',
      (tester) async {
    final api = _FakePpclApi();
    await tester.pumpWidget(_wrap(api));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Punto de muestreo (UUID) *'),
        'pm-1');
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
    final pmField = tester.widget<TextFormField>(find.widgetWithText(
        TextFormField, 'Punto de muestreo (UUID) *'));
    expect(pmField.controller?.text, 'pm-1');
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

    // Cambiamos Cloro → marca dirty y programa timer
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.9');
    await tester.pump();

    // Antes de 8s no debe haber autoguardado
    await tester.pump(const Duration(seconds: 5));
    expect(api.updateCalls, 0);

    // Pasados 8s se dispara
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

    // No tocamos nada → esperamos 10s
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(api.updateCalls, 0);
  });
}