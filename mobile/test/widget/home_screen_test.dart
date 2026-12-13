import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/data/dashboard/dashboard_api.dart';
import 'package:residencia_mobile/data/dashboard/dashboard_models.dart';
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
}

class _FakeDashboardApi implements DashboardApi {
  _FakeDashboardApi(this._data, {this.throwError = false});
  final DashboardData? _data;
  final bool throwError;

  @override
  Future<DashboardData> fetch() async {
    if (throwError) throw Exception('fallo simulado');
    return _data!;
  }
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

Widget _wrap(DashboardApi api, AuthService auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthService>.value(value: auth),
      Provider<DashboardApi>.value(value: api),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  testWidgets('muestra el dashboard cuando la API responde', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeDashboardApi(_sampleData());
    await tester.pumpWidget(_wrap(api, auth));
    await tester.pumpAndSettle();

    // Cabecera y sección de mantenimientos (visibles sin scroll)
    expect(find.text('Hola, Admin'), findsOneWidget);
    expect(find.text('Mantenimientos'), findsOneWidget);
    expect(find.text('Cambiar filtro'), findsOneWidget);

    // Scroll progresivo hasta la sección PPCL (ListView lazy)
    final scrollable = find.byType(Scrollable).first;

    await tester.scrollUntilVisible(
      find.text('PPCL · 2026-12'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('PPCL · 2026-12'), findsOneWidget);

    // Scroll hasta arriba para verificar inventario ya renderizado
    await tester.scrollUntilVisible(
      find.text('Inventario'),
      -300,
      scrollable: scrollable,
    );
    expect(find.text('Inventario'), findsOneWidget);
    expect(find.text('Filtro TEST'), findsOneWidget);
  });

  testWidgets('muestra estado de error si falla la API', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeDashboardApi(null, throwError: true);
    await tester.pumpWidget(_wrap(api, auth));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}