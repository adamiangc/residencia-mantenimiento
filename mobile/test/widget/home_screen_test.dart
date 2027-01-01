// ignore_for_file: prefer_initializing_formals
import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:residencia_mobile/core/avisos/aviso_controller.dart';
import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';

import 'package:residencia_mobile/data/dashboard/dashboard_models.dart';
import 'package:residencia_mobile/data/dashboard/dashboard_local_repository.dart';
import 'package:residencia_mobile/data/inventory/inventory_local_repository.dart';
import 'package:residencia_mobile/data/inventory/inventory_models.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_local_repository.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_local_repository.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_local_repository.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_models.dart';
import 'package:residencia_mobile/data/sync/sync_client.dart';
import 'package:residencia_mobile/data/sync/sync_controller.dart';
import 'package:residencia_mobile/data/sync/sync_service.dart';
import 'package:residencia_mobile/data/sync/sync_state.dart';
import 'package:residencia_mobile/data/ubicaciones/ubicacion_local_repository.dart';
import 'package:residencia_mobile/features/home/home_screen.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(repository: _FakeAuthRepository());
  @override
  AuthUser? get user => const AuthUser(
    uuid: 'u',
    usuario: 'admin',
    nombre: 'Admin',
    rol: 'Administrador',
    activo: true,
    debeCambiarPassword: false,
  );
  @override
  String? get token => 'tk';
  @override
  bool get isAuthenticated => true;
}

class _FakeDashboardLocalRepository implements DashboardLocalRepository {
  _FakeDashboardLocalRepository(this._data, {this.throwError = false});
  final DashboardData? _data;
  final bool throwError;

  @override
  Future<DashboardData> fetch() async {
    if (throwError) throw Exception('fallo simulado');
    return _data!;
  }

  // Dummies para satisfacer la interfaz. Los tests solo llaman a fetch().
  @override
  MaintenanceLocalRepository get mantenimientos => throw UnimplementedError();
  @override
  RecordatorioLocalRepository get recordatorios => throw UnimplementedError();
  @override
  InventoryLocalRepository get inventario => throw UnimplementedError();
  @override
  UbicacionLocalRepository get ubicaciones => throw UnimplementedError();
}

class _EmptyRecordatorioRepo implements RecordatorioLocalRepository {
  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async =>
      PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyNotaRepo implements NotaLocalRepository {
  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
    String? q,
  }) async =>
      PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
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
  }) async =>
      PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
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
  }) async =>
      PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async =>
      PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

SyncController _fakeSyncController(AuthService auth) {
  final mock = MockClient(
    (_) async => http.Response(
      jsonEncode({
        'ok': true,
        'data': {
          'serverTime': '2026-12-19T12:00:00Z',
          'pro': {'serverSeq': 0, 'cambios': [], 'borrados': []},
          'ppcl': {'serverSeq': 0, 'cambios': [], 'borrados': []},
          'conflictos': [],
        },
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  );
  final api = ApiClient(baseUrl: 'http://x', inner: mock);
  final client = SyncClient(http: api);
  final service = SyncService(
    client: client,
    store: NoOpLocalSyncStore(),
    state: MemorySyncStateStorage(),
  );
  return SyncController(auth: auth, service: service);
}

AvisoController _fakeAvisoController(AuthService auth) {
  return AvisoController(
    auth: auth,
    maintenanceRepo: _EmptyMantRepo(),
    notaRepo: _EmptyNotaRepo(),
    recordatorioRepo: _EmptyRecordatorioRepo(),
    inventoryRepo: _EmptyInvRepo(),
  );
}

DashboardData _sampleData() => const DashboardData(
  generadoUtc: '2026-12-13T19:19:29Z',
  mantenimientos: DashboardMantenimientos(
    total: 2,
    pendientes: 1,
    enCurso: 0,
    finalizados: 1,
    urgentes: 1,
    vencidos: 0,
    proximos7Dias: 1,
    proximos: [
      MantenimientoResumen(
        uuid: 'm-1',
        descripcion: 'Cambiar filtro',
        ubicacionNombre: 'Sala A',
        fechaProgramada: '2026-12-15',
        estado: 'Pendiente',
        urgente: true,
        tipo: 'Preventivo',
      ),
    ],
  ),
  inventario: DashboardInventario(
    productosBajoMinimo: 0,
    repuestosBajoMinimo: 1,
    alertas: [
      InventarioAlerta(
        tipo: 'Repuesto',
        codigo: 'R-001',
        descripcion: 'Filtro TEST',
        stock: 5,
        minimo: 10,
      ),
    ],
  ),
  recordatorios: DashboardRecordatorios(
    activos: 1,
    proximos7Dias: 0,
    proximos: [],
  ),
  ppcl: DashboardPpcl(
    mes: '2026-12',
    totalRegistros: 3,
    porTabla: {'PpclCloroPh': 2},
  ),
);

Widget _wrap(
  DashboardLocalRepository api,
  AuthService auth,
  AvisoController avisos,
) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthService>.value(value: auth),
      Provider<DashboardLocalRepository>.value(value: api),
      ChangeNotifierProvider<SyncController>.value(
        value: _fakeSyncController(auth),
      ),
      ChangeNotifierProvider<AvisoController>.value(value: avisos),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('muestra el dashboard cuando la API responde', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeDashboardLocalRepository(_sampleData());
    await tester.pumpWidget(_wrap(api, auth, _fakeAvisoController(auth)));
    await tester.pumpAndSettle();

    expect(find.text('Hola, Admin'), findsOneWidget);
    expect(find.text('Mantenimientos'), findsOneWidget);
    expect(find.text('Cambiar filtro'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('PPCL · 2026-12'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('PPCL · 2026-12'), findsOneWidget);
  });

  testWidgets('muestra estado de error si falla la API', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeDashboardLocalRepository(null, throwError: true);
    await tester.pumpWidget(_wrap(api, auth, _fakeAvisoController(auth)));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('AppBar muestra icono Sincronizar', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeDashboardLocalRepository(_sampleData());
    await tester.pumpWidget(_wrap(api, auth, _fakeAvisoController(auth)));
    await tester.pumpAndSettle();

    // Buscar solo en la AppBar: si algún día el body tiene otro
    // Icon(Icons.sync) (error view, sync dialog), el test no falla.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.sync),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.refresh),
      ),
      findsOneWidget,
    );
  });
}
