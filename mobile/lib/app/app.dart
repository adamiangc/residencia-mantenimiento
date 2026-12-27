import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/avisos/aviso_controller.dart';
import '../core/http/api_client.dart';
import '../core/notifications/notification_controller.dart';
import '../core/notifications/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../data/auth/auth_api.dart';
import '../data/auth/auth_service.dart';
import '../data/dashboard/dashboard_api.dart';
import '../data/inventory/inventory_api.dart';
import '../data/inventory/inventory_local_repository.dart';
import '../data/local/local_sync_holder.dart';
import '../data/maintenance/maintenance_api.dart';
import '../data/maintenance/maintenance_local_repository.dart';
import '../data/notas/nota_api.dart';
import '../data/notas/nota_local_repository.dart';
import '../data/ppcl/ppcl_api.dart';
import '../data/puntos_muestreo/punto_muestreo_api.dart';
import '../data/recordatorios/recordatorio_api.dart';
import '../data/recordatorios/recordatorio_local_repository.dart';
import '../data/sync/sync_client.dart';
import '../data/sync/sync_controller.dart';
import '../data/sync/sync_service.dart';
import '../data/ubicaciones/ubicacion_api.dart';
import '../data/ubicaciones/ubicacion_local_repository.dart';
import 'router.dart';

class ResidenciaApp extends StatefulWidget {
  const ResidenciaApp({
    super.key,
    required this.authService,
    required this.notificationService,
  });

  final AuthService authService;
  final NotificationService notificationService;

  @override
  State<ResidenciaApp> createState() => _ResidenciaAppState();
}

class _ResidenciaAppState extends State<ResidenciaApp> {
  late final GoRouter _router = createRouter(widget.authService);
  late final ApiClient _api = ApiClient(auth: widget.authService);

  late final LocalSyncHolder _localSync = LocalSyncHolder.production();
  late final MaintenanceLocalRepository _maintenanceLocalRepo =
      MaintenanceLocalRepository(_localSync.store);
  late final NotaLocalRepository _notaLocalRepo =
      NotaLocalRepository(_localSync.store);
  late final UbicacionLocalRepository _ubicacionLocalRepo =
      UbicacionLocalRepository(_localSync.store);
  late final RecordatorioLocalRepository _recordatorioLocalRepo =
      RecordatorioLocalRepository(_localSync.store);
  late final InventoryLocalRepository _inventoryLocalRepo =
      InventoryLocalRepository(_localSync.store);

  // APIs online (aún usadas por NotificationController y AvisoController;
  // se migrarán en 7.18f).
  late final MaintenanceApi _maintenanceApi = MaintenanceApi(_api);
  late final NotaApi _notaApi = NotaApi(_api);
  late final RecordatorioApi _recordatorioApi = RecordatorioApi(_api);
  late final InventoryApi _inventoryApi = InventoryApi(_api);

  late final SyncService _syncService = SyncService(
    client: SyncClient(http: _api),
    store: _localSync.store,
    state: _localSync.state,
  );
  late final SyncController _syncController = SyncController(
    auth: widget.authService,
    service: _syncService,
  );

  late final NotificationController _notifController = NotificationController(
    auth: widget.authService,
    service: widget.notificationService,
    maintenanceApi: _maintenanceApi,
    notaApi: _notaApi,
    recordatorioApi: _recordatorioApi,
  );

  late final AvisoController _avisoController = AvisoController(
    auth: widget.authService,
    maintenanceApi: _maintenanceApi,
    notaApi: _notaApi,
    recordatorioApi: _recordatorioApi,
    inventoryApi: _inventoryApi,
    onPauseChanged: () => _notifController.reprogram(),
  );

  @override
  void initState() {
    super.initState();
    _syncController.loadLastSyncAt();
    _notifController.loadLastReprogramAt();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifController.maybeReprogramOnStart();
    });
  }

  @override
  void dispose() {
    _avisoController.dispose();
    _notifController.dispose();
    _syncController.dispose();
    _localSync.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: widget.authService),
        Provider<ApiClient>.value(value: _api),
        Provider<NotificationService>.value(value: widget.notificationService),
        Provider<AuthApi>(create: (_) => AuthApi(_api)),
        Provider<DashboardApi>(create: (_) => DashboardApi(_api)),
        Provider<MaintenanceLocalRepository>.value(value: _maintenanceLocalRepo),
        Provider<MaintenanceApi>.value(value: _maintenanceApi),
        Provider<NotaLocalRepository>.value(value: _notaLocalRepo),
        Provider<UbicacionLocalRepository>.value(value: _ubicacionLocalRepo),
        Provider<RecordatorioLocalRepository>.value(
            value: _recordatorioLocalRepo),
        Provider<InventoryLocalRepository>.value(value: _inventoryLocalRepo),
        Provider<UbicacionApi>(create: (_) => UbicacionApi(_api)),
        Provider<InventoryApi>.value(value: _inventoryApi),
        Provider<RecordatorioApi>.value(value: _recordatorioApi),
        Provider<NotaApi>.value(value: _notaApi),
        Provider<PpclApi>(create: (_) => PpclApi(_api)),
        Provider<PuntoMuestreoApi>(create: (_) => PuntoMuestreoApi(_api)),
        ChangeNotifierProvider<SyncController>.value(value: _syncController),
        ChangeNotifierProvider<NotificationController>.value(
            value: _notifController),
        ChangeNotifierProvider<AvisoController>.value(
            value: _avisoController),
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