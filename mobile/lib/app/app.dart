import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/http/api_client.dart';
import '../core/theme/app_theme.dart';
import '../data/auth/auth_api.dart';
import '../data/auth/auth_service.dart';
import '../data/dashboard/dashboard_api.dart';
import '../data/inventory/inventory_api.dart';
import '../data/maintenance/maintenance_api.dart';
import '../data/notas/nota_api.dart';
import '../data/ppcl/ppcl_api.dart';
import '../data/puntos_muestreo/punto_muestreo_api.dart';
import '../data/recordatorios/recordatorio_api.dart';
import '../data/sync/sync_client.dart';
import '../data/sync/sync_controller.dart';
import '../data/sync/sync_service.dart';
import '../data/sync/sync_state.dart';
import '../data/ubicaciones/ubicacion_api.dart';
import 'router.dart';

class ResidenciaApp extends StatefulWidget {
  const ResidenciaApp({super.key, required this.authService});

  final AuthService authService;

  @override
  State<ResidenciaApp> createState() => _ResidenciaAppState();
}

class _ResidenciaAppState extends State<ResidenciaApp> {
  late final GoRouter _router = createRouter(widget.authService);
  late final ApiClient _api = ApiClient(auth: widget.authService);
  late final SyncService _syncService = SyncService(
    client: SyncClient(http: _api),
    store: NoOpLocalSyncStore(),
    state: MemorySyncStateStorage(),
  );
  late final SyncController _syncController = SyncController(
    auth: widget.authService,
    service: _syncService,
  );

  @override
  void initState() {
    super.initState();
    _syncController.loadLastSyncAt();
  }

  @override
  void dispose() {
    _syncController.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: widget.authService),
        Provider<ApiClient>.value(value: _api),
        Provider<AuthApi>(create: (_) => AuthApi(_api)),
        Provider<DashboardApi>(create: (_) => DashboardApi(_api)),
        Provider<MaintenanceApi>(create: (_) => MaintenanceApi(_api)),
        Provider<UbicacionApi>(create: (_) => UbicacionApi(_api)),
        Provider<InventoryApi>(create: (_) => InventoryApi(_api)),
        Provider<RecordatorioApi>(create: (_) => RecordatorioApi(_api)),
        Provider<NotaApi>(create: (_) => NotaApi(_api)),
        Provider<PpclApi>(create: (_) => PpclApi(_api)),
        Provider<PuntoMuestreoApi>(create: (_) => PuntoMuestreoApi(_api)),
        ChangeNotifierProvider<SyncController>.value(
            value: _syncController),
      ],
      child: MaterialApp.router(
        title: 'Residencia VDN',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}