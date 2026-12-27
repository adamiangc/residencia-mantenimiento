import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:residencia_mobile/core/avisos/aviso_controller.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/data/inventory/inventory_local_repository.dart';
import 'package:residencia_mobile/data/inventory/inventory_models.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_local_repository.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_local_repository.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_models.dart';
import 'package:residencia_mobile/features/home/widgets/aviso_banner.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(repository: _FakeAuthRepository());
  @override
  String? get token => 'tk';
  @override
  bool get isAuthenticated => true;
}

class _FakeNotaRepo implements NotaLocalRepository {
  List<NotaDto> items = const [];
  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
    String? q,
  }) async => PagedResult(items: items, page: 1, pageSize: pageSize, total: items.length);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyRecordatorioRepo implements RecordatorioLocalRepository {
  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyMantRepo implements MaintenanceLocalRepository {
  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyInvRepo implements InventoryLocalRepository {
  @override
  Future<PagedResult<ProductoDto>> listProductos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

NotaDto _nota(String uuid) => NotaDto(
  uuid: uuid,
  titulo: 'Nota $uuid',
  descripcion: null,
  fecha: null,
  hora: null,
  prioridad: 'alta',
  ubicacionUuid: null,
  completada: false,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

AvisoController _buildController({List<NotaDto> notas = const []}) {
  return AvisoController(
    auth: _FakeAuthService(),
    maintenanceRepo: _EmptyMantRepo(),
    notaRepo: _FakeNotaRepo()..items = notas,
    recordatorioRepo: _EmptyRecordatorioRepo(),
    inventoryRepo: _EmptyInvRepo(),
  );
}

Widget _wrap(AvisoController ctrl) {
  return ChangeNotifierProvider<AvisoController>.value(
    value: ctrl,
    child: const MaterialApp(home: Scaffold(body: AvisoBanner())),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('sin avisos no muestra nada', (tester) async {
    final ctrl = _buildController();
    await ctrl.load();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();

    expect(find.textContaining('Avisos pendientes'), findsNothing);
    expect(find.textContaining('Avisos pausados'), findsNothing);
  });

  testWidgets('con avisos muestra el banner con contador total', (tester) async {
    final ctrl = _buildController(notas: [_nota('a'), _nota('b')]);
    await ctrl.load();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();

    expect(find.text('Avisos pendientes (2)'), findsOneWidget);
    expect(find.text('Continuar a la aplicación'), findsOneWidget);
  });

  testWidgets('botón Continuar oculta el banner', (tester) async {
    final ctrl = _buildController(notas: [_nota('a')]);
    await ctrl.load();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();
    expect(find.textContaining('Avisos pendientes'), findsOneWidget);

    await tester.tap(find.text('Continuar a la aplicación'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Avisos pendientes'), findsNothing);
  });

  testWidgets('pausar 30m oculta banner y muestra "pausados hasta"', (tester) async {
    final ctrl = _buildController(notas: [_nota('a')]);
    await ctrl.load();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pausar 30m'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Avisos pendientes'), findsNothing);
    expect(find.textContaining('Avisos pausados hasta'), findsOneWidget);
    expect(find.text('Reactivar'), findsOneWidget);
  });

  testWidgets('botón Reactivar quita la pausa y vuelve a mostrar el banner', (tester) async {
    final ctrl = _buildController(notas: [_nota('a')]);
    await ctrl.load();
    await ctrl.pause30min();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();
    expect(find.textContaining('Avisos pausados'), findsOneWidget);

    await tester.tap(find.text('Reactivar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Avisos pausados'), findsNothing);
    expect(find.textContaining('Avisos pendientes'), findsOneWidget);
  });

  testWidgets('pausa hasta mañana muestra la hora 07:00', (tester) async {
    final ctrl = _buildController(notas: [_nota('a')]);
    await ctrl.load();
    await ctrl.pauseUntilTomorrow();

    await tester.pumpWidget(_wrap(ctrl));
    await tester.pumpAndSettle();

    expect(find.textContaining('07:00'), findsOneWidget);
  });
}