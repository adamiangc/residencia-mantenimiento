import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_local_repository.dart';
import 'package:residencia_mobile/data/ppcl/ppcl_models.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_local_repository.dart';
import 'package:residencia_mobile/data/puntos_muestreo/punto_muestreo_models.dart';
import 'package:residencia_mobile/features/ppcl/ppcl_form_screen.dart';

class _FakePpclRepo implements PpclLocalRepository {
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
      String slug, Map<String, dynamic> data) async {
    createCalls++;
    lastSlug = slug;
    lastPayload = Map.from(data);
    return _dtoNew();
  }

  @override
  Future<PpclRecordDto> update(
      String slug, String uuid, Map<String, dynamic> data) async {
    updateCalls++;
    lastSlug = slug;
    lastUuid = uuid;
    lastPayload = Map.from(data);
    return _dtoNew();
  }

  @override
  Future<PagedResult<PpclRecordDto>> listByTabla(
          String slug, {String? mes, int page = 1, int pageSize = 20}) async =>
      const PagedResult(items: [], page: 1, pageSize: 20, total: 0);

  @override
  Future<PpclMesAgregado> getMes(String mes) => throw UnimplementedError();
}

class _FakePuntoMuestreoRepo implements PuntoMuestreoLocalRepository {
  @override
  Future<List<PuntoMuestreoDto>> list() async => const [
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
      ];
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

Widget _wrap(PpclLocalRepository repo, {String slug = 'cloro-ph', String? uuid}) {
  return MultiProvider(
    providers: [
      Provider<PpclLocalRepository>.value(value: repo),
      Provider<PuntoMuestreoLocalRepository>.value(
          value: _FakePuntoMuestreoRepo()),
    ],
    child: MaterialApp(
      home: PpclFormScreen(slug: slug, uuid: uuid),
    ),
  );
}

void main() {
  testWidgets('modo crear: muestra los campos de la tabla', (tester) async {
    final repo = _FakePpclRepo();
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo registro'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Fecha *'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Cloro (mg/L)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'pH'), findsOneWidget);
    expect(find.text('Punto de muestreo *'), findsOneWidget);
  });

  testWidgets('modo crear: submit llama create con payload y Mes',
      (tester) async {
    final repo = _FakePpclRepo();
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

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

    expect(repo.createCalls, 1);
    expect(repo.lastSlug, 'cloro-ph');
    expect(repo.lastPayload!['PuntoMuestreoUuid'], 'pm-1');
    expect(repo.lastPayload!['Fecha'], '2026-12-20');
    expect(repo.lastPayload!['Cloro'], 0.7);
    expect(repo.lastPayload!['Ph'], 7.2);
    expect(repo.lastPayload!['Mes'], '2026-12');
  });

  testWidgets('modo edición: precarga los campos', (tester) async {
    final repo = _FakePpclRepo();
    repo.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(repo, uuid: 'x'));
    await tester.pumpAndSettle();

    expect(find.text('Editar registro'), findsOneWidget);
    final fechaField = tester
        .widget<TextFormField>(find.widgetWithText(TextFormField, 'Fecha *'));
    expect(fechaField.controller?.text, '2026-12-20');
    final cloroField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'));
    expect(cloroField.controller?.text, '0.7');
    expect(find.text('Punto habitación 205'), findsOneWidget);
  });

  testWidgets('modo edición: submit llama update con payload', (tester) async {
    final repo = _FakePpclRepo();
    repo.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(repo, uuid: 'x'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.9');

    await tester.tap(find.widgetWithText(FilledButton, 'Guardar cambios'));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 1);
    expect(repo.lastSlug, 'cloro-ph');
    expect(repo.lastUuid, 'x');
    expect(repo.lastPayload!['Cloro'], 0.9);
    expect(repo.lastPayload!['Fecha'], '2026-12-20');
    expect(repo.lastPayload!['Estado'], 'OK');
    expect(repo.lastPayload!['PuntoMuestreoUuid'], 'pm-1');
    expect(repo.lastPayload!['Mes'], '2026-12');
  });

  testWidgets('modo edición: autoguardado tras 8s si hay cambios',
      (tester) async {
    final repo = _FakePpclRepo();
    repo.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(repo, uuid: 'x'));
    await tester.pumpAndSettle();
    expect(repo.updateCalls, 0);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Cloro (mg/L)'), '0.9');
    await tester.pump();

    await tester.pump(const Duration(seconds: 5));
    expect(repo.updateCalls, 0);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(repo.updateCalls, 1);
    expect(repo.lastPayload!['Cloro'], 0.9);
  });

  testWidgets('modo edición: sin cambios no autoguarda', (tester) async {
    final repo = _FakePpclRepo();
    repo.onGet = (_, _) async => _existing();

    await tester.pumpWidget(_wrap(repo, uuid: 'x'));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(repo.updateCalls, 0);
  });
}