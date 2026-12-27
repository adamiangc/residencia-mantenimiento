import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/core/notifications/notification_controller.dart';
import 'package:residencia_mobile/core/notifications/notification_service.dart';
import 'package:residencia_mobile/data/auth/auth_api.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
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
import 'package:residencia_mobile/features/settings/settings_screen.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(repository: _FakeAuthRepository());
  int logoutCount = 0;

  @override
  AuthUser? get user => const AuthUser(
        uuid: 'u-1', usuario: 'admin', nombre: 'Administrador',
        rol: 'Administrador', activo: true, debeCambiarPassword: false,
      );

  @override
  String? get token => 'tk';

  @override
  Future<void> logout() async {
    logoutCount++;
  }
}

class _FakeAuthApi implements AuthApi {
  int logoutCount = 0;
  bool shouldThrow = false;

  @override
  Future<void> logout() async {
    logoutCount++;
    if (shouldThrow) throw Exception('red caida');
  }
}

class _EmptyMaintenanceRepo implements MaintenanceLocalRepository {
  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1, int pageSize = 20, String? estado,
    String? fechaInicio, String? fechaFin, String? tecnico,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyNotaRepo implements NotaLocalRepository {
  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1, int pageSize = 20, bool? completada,
    String? prioridad, String? ubicacionUuid, String? q,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _EmptyRecordatorioRepo implements RecordatorioLocalRepository {
  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1, int pageSize = 20, bool? activo,
  }) async => PagedResult(items: const [], page: 1, pageSize: pageSize, total: 0);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

SyncController _fakeSyncController(AuthService auth) {
  final mock = MockClient((_) async => http.Response(
        jsonEncode({
          'ok': true,
          'data': {
            'serverTime': '2026-12-19T12:00:00Z',
            'pro': {'serverSeq': 0, 'cambios': [], 'borrados': []},
            'ppcl': {'serverSeq': 0, 'cambios': [], 'borrados': []},
            'conflictos': [],
          }
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ));
  final api = ApiClient(baseUrl: 'http://x', inner: mock);
  final client = SyncClient(http: api);
  final service = SyncService(
    client: client,
    store: NoOpLocalSyncStore(),
    state: MemorySyncStateStorage(),
  );
  return SyncController(auth: auth, service: service);
}

NotificationController _fakeNotifController(AuthService auth) {
  return NotificationController(
    auth: auth,
    service: NoOpNotificationService(),
    maintenanceRepo: _EmptyMaintenanceRepo(),
    notaRepo: _EmptyNotaRepo(),
    recordatorioRepo: _EmptyRecordatorioRepo(),
  );
}

Widget _wrap(AuthService auth, AuthApi api, SyncController sync,
    NotificationController notif) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: auth),
        Provider<AuthApi>.value(value: api),
        ChangeNotifierProvider<SyncController>.value(value: sync),
        ChangeNotifierProvider<NotificationController>.value(value: notif),
        Provider<NotificationService>.value(value: NoOpNotificationService()),
      ],
      child: const SettingsScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('muestra datos del usuario', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    expect(find.text('Administrador'), findsWidgets);
    expect(find.text('@admin'), findsOneWidget);
    expect(find.text('Cambiar contraseña'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Versión'), 200, scrollable: scrollable);
    expect(find.text('Versión'), findsOneWidget);
  });

  testWidgets('muestra sección Sincronización', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    expect(find.text('Sincronización'), findsOneWidget);
    expect(find.text('Sincronizar ahora'), findsOneWidget);
    expect(find.text('Nunca sincronizado'), findsOneWidget);
  });

  testWidgets('muestra sección Notificaciones', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Notificaciones'), 200, scrollable: scrollable);
    expect(find.text('Notificaciones'), findsOneWidget);
    expect(find.text('Permiso de notificaciones'), findsOneWidget);
    expect(find.text('Notas de turno'), findsOneWidget);
    expect(find.text('Recordatorios'), findsOneWidget);
    expect(find.text('Tareas'), findsOneWidget);
  });

  testWidgets('confirmar logout llama API + cierra sesión local', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('¿Seguro'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 1);
    expect(auth.logoutCount, 1);
  });

  testWidgets('cancelar no cierra sesión', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 0);
    expect(auth.logoutCount, 0);
  });

  testWidgets('si la API falla, cierra sesión local igualmente', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi()..shouldThrow = true;
    await tester.pumpWidget(_wrap(
        auth, api, _fakeSyncController(auth), _fakeNotifController(auth)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 1);
    expect(auth.logoutCount, 1);
  });
}