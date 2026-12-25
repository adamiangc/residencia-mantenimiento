import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/features/maintenance/maintenance_detail_screen.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService(this._rol) : super(repository: _FakeAuthRepository());
  final String _rol;
  @override
  AuthUser? get user => AuthUser(
        uuid: 'u',
        usuario: 'admin',
        nombre: 'Admin',
        rol: _rol,
        activo: true,
        debeCambiarPassword: false,
      );
  @override
  String? get token => 'tk';
}

class _FakeMaintenanceLocalRepository implements MaintenanceLocalRepository {
  _FakeMaintenanceLocalRepository({
    required this.getResult,
    this.finalizarResult,
    this.rechazarResult,
  });

  final Future<MantenimientoDto> Function(String uuid) getResult;
  Future<MantenimientoDto> Function(String uuid)? finalizarResult;
  Future<MantenimientoDto> Function(String uuid, String motivo)? rechazarResult;

  int finalizarCalls = 0;
  int rechazarCalls = 0;

  @override
  Future<MantenimientoDto> getByUuid(String uuid) => getResult(uuid);

  @override
  Future<MantenimientoDto> finalizar(
    String uuid, {
    String finalizadoDesde = 'Movil',
  }) async {
    finalizarCalls++;
    return finalizarResult!(uuid);
  }

  @override
  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) async {
    rechazarCalls++;
    return rechazarResult!(uuid, motivoRechazo);
  }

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
  Future<void> delete(String uuid) async => throw UnimplementedError();
}

MantenimientoDto _dto({
  String estado = 'Pendiente',
  String? motivoRechazo,
  String? finalizadoDesde,
}) =>
    MantenimientoDto(
      uuid: 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      ubicacionUuid: 'uuuuuuuu-1111-2222-3333-444444444444',
      descripcion: 'Cambiar filtro del depósito',
      fecha: '2026-12-10',
      fechaProgramada: '2026-12-15',
      tecnico: 'Juan',
      urgente: true,
      estado: estado,
      tipo: 'Preventivo',
      categoria: 'Fontanería',
      recordatorioUuid: null,
      finalizadoDesde: finalizadoDesde,
      motivoRechazo: motivoRechazo,
      pausadoHasta: null,
      fechaCreacion: '2026-12-01T10:00:00Z',
      fechaModificacion: '2026-12-02T12:00:00Z',
    );

Widget _wrap({required MaintenanceLocalRepository api, required String rol}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthService>.value(value: _FakeAuthService(rol)),
      Provider<MaintenanceLocalRepository>.value(value: api),
    ],
    child: const MaterialApp(
      home: MaintenanceDetailScreen(
        uuid: 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
      ),
    ),
  );
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  final scrollable = find.byType(Scrollable).first;
  await tester.scrollUntilVisible(finder, 300, scrollable: scrollable);
}

void main() {
  testWidgets('muestra los campos del mantenimiento', (tester) async {
    final api = _FakeMaintenanceLocalRepository(getResult: (_) async => _dto());
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    expect(find.text('Cambiar filtro del depósito'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Urgente'), findsOneWidget);
    expect(find.text('Preventivo'), findsOneWidget);
    expect(find.text('Fontanería'), findsOneWidget);
    expect(find.text('Juan'), findsOneWidget);
    expect(find.text('2026-12-15'), findsOneWidget);

    await _scrollTo(tester, find.textContaining('aaaaaaaa'));
    expect(find.textContaining('aaaaaaaa'), findsOneWidget);
  });

  testWidgets('Administrador ve botones Finalizar y Rechazar (Pendiente)',
      (tester) async {
    final api = _FakeMaintenanceLocalRepository(getResult: (_) async => _dto());
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Finalizar'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Rechazar'), findsOneWidget);
  });

  testWidgets('Tecnico también ve botones', (tester) async {
    final api = _FakeMaintenanceLocalRepository(getResult: (_) async => _dto());
    await tester.pumpWidget(_wrap(api: api, rol: 'Tecnico'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Finalizar'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Rechazar'), findsOneWidget);
  });

  testWidgets('otro rol (p.ej. Usuario) no ve botones de acción',
      (tester) async {
    final api = _FakeMaintenanceLocalRepository(getResult: (_) async => _dto());
    await tester.pumpWidget(_wrap(api: api, rol: 'Usuario'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Finalizar'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Rechazar'), findsNothing);
  });

  testWidgets('no muestra botones si el mantenimiento está Finalizado',
      (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      getResult: (_) async =>
          _dto(estado: 'Finalizado', finalizadoDesde: 'Movil'),
    );
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Finalizar'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Rechazar'), findsNothing);

    await _scrollTo(tester, find.text('Movil'));
    expect(find.text('Movil'), findsOneWidget);
  });

  testWidgets('finalizar: confirmar → llama repo → actualiza estado',
      (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      getResult: (_) async => _dto(),
      finalizarResult: (_) async =>
          _dto(estado: 'Finalizado', finalizadoDesde: 'Movil'),
    );
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Finalizar'));
    await tester.pumpAndSettle();

    expect(find.text('Finalizar mantenimiento'), findsOneWidget);

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Finalizar'),
    ));
    await tester.pumpAndSettle();

    expect(api.finalizarCalls, 1);
    expect(find.text('Finalizado'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Finalizar'), findsNothing);
  });

  testWidgets('rechazar: motivo vacío no envía la petición', (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      getResult: (_) async => _dto(),
      rechazarResult: (_, _) async => _dto(estado: 'Rechazado'),
    );
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Rechazar'));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Rechazar'),
    ));
    await tester.pumpAndSettle();

    expect(api.rechazarCalls, 0);
    expect(find.text('Rechazar mantenimiento'), findsOneWidget);
  });

  testWidgets('rechazar: con motivo → llama repo → actualiza estado',
      (tester) async {
    final api = _FakeMaintenanceLocalRepository(
      getResult: (_) async => _dto(),
      rechazarResult: (_, motivo) async =>
          _dto(estado: 'Rechazado', motivoRechazo: motivo),
    );
    await tester.pumpWidget(_wrap(api: api, rol: 'Administrador'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Rechazar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Falta material');
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Rechazar'),
    ));
    await tester.pumpAndSettle();

    expect(api.rechazarCalls, 1);
    expect(find.text('Rechazado'), findsOneWidget);

    await _scrollTo(tester, find.text('Falta material'));
    expect(find.text('Falta material'), findsOneWidget);
  });
}