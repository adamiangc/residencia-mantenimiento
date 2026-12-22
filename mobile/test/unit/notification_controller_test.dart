// ignore_for_file: prefer_initializing_formals
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:residencia_mobile/core/notifications/notification_controller.dart';
import 'package:residencia_mobile/core/notifications/notification_service.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_api.dart';
import 'package:residencia_mobile/data/maintenance/maintenance_models.dart';
import 'package:residencia_mobile/data/notas/nota_api.dart';
import 'package:residencia_mobile/data/notas/nota_models.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_api.dart';
import 'package:residencia_mobile/data/recordatorios/recordatorio_models.dart';

class _FakeNotificationService implements NotificationService {
  final List<_Scheduled> scheduled = [];
  int cancelAllCalls = 0;

  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<bool> isPermissionGranted() async => true;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationChannelType channel,
    String? payload,
  }) async {
    scheduled.add(_Scheduled(id, title, body, when, channel, payload));
  }

  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {
    scheduled.clear();
    cancelAllCalls++;
  }
}

class _Scheduled {
  final int id;
  final String title;
  final String body;
  final DateTime when;
  final NotificationChannelType channel;
  final String? payload;
  const _Scheduled(
    this.id,
    this.title,
    this.body,
    this.when,
    this.channel,
    this.payload,
  );
}

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({String? token})
    : _token = token,
      super(repository: _FakeAuthRepository());
  String? _token;

  @override
  String? get token => _token;

  @override
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  void setToken(String? t) {
    _token = t;
    notifyListeners();
  }
}

class _FakeMaintenanceApi implements MaintenanceApi {
  List<MantenimientoDto> items = const [];
  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async => PagedResult(
    items: items,
    page: 1,
    pageSize: pageSize,
    total: items.length,
  );
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeNotaApi implements NotaApi {
  List<NotaDto> items = const [];
  @override
  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
  }) async => PagedResult(
    items: items,
    page: 1,
    pageSize: pageSize,
    total: items.length,
  );
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeRecordatorioApi implements RecordatorioApi {
  List<RecordatorioDto> items = const [];
  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async => PagedResult(
    items: items,
    page: 1,
    pageSize: pageSize,
    total: items.length,
  );
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

NotaDto _nota(String uuid, {String? fecha, String? hora}) => NotaDto(
  uuid: uuid,
  titulo: 'Nota $uuid',
  descripcion: null,
  fecha: fecha,
  hora: hora,
  prioridad: 'alta',
  ubicacionUuid: null,
  completada: false,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

RecordatorioDto _rec(String uuid, {String? fecha, String? pausadoHasta}) =>
    RecordatorioDto(
      uuid: uuid,
      fecha: fecha,
      ubicacionUuid: 'ub-1',
      tipo: null,
      periodicidad: null,
      descripcion: 'Rec $uuid',
      activo: true,
      pausadoHasta: pausadoHasta,
      fechaCreacion: '2026-12-01T00:00:00Z',
      fechaModificacion: '2026-12-01T00:00:00Z',
    );

MantenimientoDto _mant(
  String uuid, {
  String? fechaProgramada,
  bool urgente = true,
}) => MantenimientoDto(
  uuid: uuid,
  ubicacionUuid: 'ub-1',
  descripcion: 'Mant $uuid',
  fecha: null,
  fechaProgramada: fechaProgramada,
  tecnico: null,
  urgente: urgente,
  estado: 'Pendiente',
  tipo: 'Preventivo',
  categoria: null,
  recordatorioUuid: null,
  finalizadoDesde: null,
  motivoRechazo: null,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  NotificationController buildController({
    required _FakeNotificationService service,
    _FakeAuthService? auth,
    _FakeMaintenanceApi? mant,
    _FakeNotaApi? notas,
    _FakeRecordatorioApi? recs,
  }) {
    final a = auth ?? _FakeAuthService(token: 'tk');
    return NotificationController(
      auth: a,
      service: service,
      maintenanceApi: mant ?? _FakeMaintenanceApi(),
      notaApi: notas ?? _FakeNotaApi(),
      recordatorioApi: recs ?? _FakeRecordatorioApi(),
    );
  }

  final future = DateTime.now().add(const Duration(days: 5));
  final fechaFutura = future.toIso8601String().substring(0, 10);

  test(
    'recordatorio activo con fecha futura se programa 1 día antes 09:00',
    () async {
      final svc = _FakeNotificationService();
      final recs = _FakeRecordatorioApi()
        ..items = [_rec('r-1', fecha: fechaFutura)];
      final ctrl = buildController(service: svc, recs: recs);

      await ctrl.reprogram();

      expect(svc.scheduled, hasLength(1));
      final s = svc.scheduled.first;
      expect(s.channel, NotificationChannelType.recordatorios);
      expect(s.body, 'Rec r-1');
      final expectedWhen = DateTime(
        future.year,
        future.month,
        future.day,
        9,
        0,
      ).subtract(const Duration(days: 1));
      expect(s.when, expectedWhen);
    },
  );

  test('nota prioridad alta con hora → se programa a esa hora', () async {
    final svc = _FakeNotificationService();
    final notas = _FakeNotaApi()
      ..items = [_nota('n-1', fecha: fechaFutura, hora: '14:30')];
    final ctrl = buildController(service: svc, notas: notas);

    await ctrl.reprogram();

    final s = svc.scheduled.first;
    expect(s.channel, NotificationChannelType.notas);
    final expectedWhen = DateTime(
      future.year,
      future.month,
      future.day,
      14,
      30,
    );
    expect(s.when, expectedWhen);
  });

  test('nota prioridad alta sin hora → 09:00 del día', () async {
    final svc = _FakeNotificationService();
    final notas = _FakeNotaApi()..items = [_nota('n-1', fecha: fechaFutura)];
    final ctrl = buildController(service: svc, notas: notas);

    await ctrl.reprogram();

    final s = svc.scheduled.first;
    final expectedWhen = DateTime(future.year, future.month, future.day, 9, 0);
    expect(s.when, expectedWhen);
  });

  test('mantenimiento urgente pendiente → 1 día antes 09:00', () async {
    final svc = _FakeNotificationService();
    final mant = _FakeMaintenanceApi()
      ..items = [_mant('m-1', fechaProgramada: fechaFutura, urgente: true)];
    final ctrl = buildController(service: svc, mant: mant);

    await ctrl.reprogram();

    final s = svc.scheduled.first;
    expect(s.channel, NotificationChannelType.tareas);
    expect(s.body, 'Mant m-1');
  });

  test('mantenimiento NO urgente → no se programa', () async {
    final svc = _FakeNotificationService();
    final mant = _FakeMaintenanceApi()
      ..items = [_mant('m-1', fechaProgramada: fechaFutura, urgente: false)];
    final ctrl = buildController(service: svc, mant: mant);

    await ctrl.reprogram();

    expect(svc.scheduled, isEmpty);
  });

  test(
    'canal desactivado → no se programan notificaciones de ese canal',
    () async {
      SharedPreferences.setMockInitialValues({'notif_channel_notas': false});
      final svc = _FakeNotificationService();
      final notas = _FakeNotaApi()
        ..items = [_nota('n-1', fecha: fechaFutura, hora: '10:00')];
      final recs = _FakeRecordatorioApi()
        ..items = [_rec('r-1', fecha: fechaFutura)];
      final ctrl = buildController(service: svc, notas: notas, recs: recs);

      await ctrl.reprogram();

      expect(
        svc.scheduled.where((s) => s.channel == NotificationChannelType.notas),
        isEmpty,
      );
      expect(
        svc.scheduled.where(
          (s) => s.channel == NotificationChannelType.recordatorios,
        ),
        hasLength(1),
      );
    },
  );

  test('pausa posterior a when → reprograma when a pausa+1min', () async {
    final svc = _FakeNotificationService();
    // when para el recordatorio es future-1d 09:00.
    // Pausa hasta future+1d → pausa > when → must reprogramar.
    final paused = future.add(const Duration(days: 1)).toIso8601String();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura, pausadoHasta: paused)];
    final ctrl = buildController(service: svc, recs: recs);

    await ctrl.reprogram();

    final s = svc.scheduled.first;
    final pausedDt = DateTime.parse(paused).add(const Duration(minutes: 1));
    expect(s.when, pausedDt);
  });

  test('pausa anterior a when → se ignora, when normal', () async {
    final svc = _FakeNotificationService();
    // Pausa expira 2 días antes de future → pausa < when (future-1d 09:00).
    final paused = future.subtract(const Duration(days: 2)).toIso8601String();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura, pausadoHasta: paused)];
    final ctrl = buildController(service: svc, recs: recs);

    await ctrl.reprogram();

    final s = svc.scheduled.first;
    final expectedWhen = DateTime(
      future.year,
      future.month,
      future.day,
      9,
      0,
    ).subtract(const Duration(days: 1));
    expect(s.when, expectedWhen);
  });

  test('sin auth → reprogram no hace nada', () async {
    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final auth = _FakeAuthService(); // sin token
    final ctrl = buildController(service: svc, auth: auth, recs: recs);

    await ctrl.reprogram();

    expect(svc.scheduled, isEmpty);
  });

  test('cancelAll limpia las notificaciones programadas', () async {
    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final ctrl = buildController(service: svc, recs: recs);

    await ctrl.reprogram();
    expect(svc.scheduled, isNotEmpty);

    await ctrl.cancelAll();
    expect(svc.scheduled, isEmpty);
    expect(svc.cancelAllCalls, greaterThanOrEqualTo(2));
  });
  test('pausa global activa → reprogram no programa nada', () async {
    // Simula que AvisoController ha guardado una pausa futura
    final pausedUntil = DateTime.now().add(const Duration(hours: 2));
    SharedPreferences.setMockInitialValues({
      'notif_global_paused_until': pausedUntil.toIso8601String(),
    });

    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final notas = _FakeNotaApi()
      ..items = [_nota('n-1', fecha: fechaFutura, hora: '10:00')];
    final ctrl = buildController(service: svc, recs: recs, notas: notas);

    await ctrl.reprogram();

    // cancelAll se llama para limpiar, pero no se programa nada nuevo
    expect(svc.scheduled, isEmpty);
    expect(ctrl.activeCount, 0);
  });

  test('pausa global expirada → reprogram programa normal', () async {
    // Pausa en el pasado → debe ignorarse
    final pastPaused = DateTime.now().subtract(const Duration(hours: 1));
    SharedPreferences.setMockInitialValues({
      'notif_global_paused_until': pastPaused.toIso8601String(),
    });

    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final ctrl = buildController(service: svc, recs: recs);

    await ctrl.reprogram();

    expect(svc.scheduled, hasLength(1));
    expect(ctrl.activeCount, 1);
  });
  test('pausa global activa → reprogram no programa nada', () async {
    final pausedUntil = DateTime.now().add(const Duration(hours: 2));
    SharedPreferences.setMockInitialValues({
      'notif_global_paused_until': pausedUntil.toIso8601String(),
    });

    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final notas = _FakeNotaApi()
      ..items = [_nota('n-1', fecha: fechaFutura, hora: '10:00')];
    final ctrl = buildController(service: svc, recs: recs, notas: notas);

    await ctrl.reprogram();

    expect(svc.scheduled, isEmpty);
    expect(ctrl.activeCount, 0);
  });

  test('pausa global expirada → reprogram programa normal', () async {
    final pastPaused = DateTime.now().subtract(const Duration(hours: 1));
    SharedPreferences.setMockInitialValues({
      'notif_global_paused_until': pastPaused.toIso8601String(),
    });

    final svc = _FakeNotificationService();
    final recs = _FakeRecordatorioApi()
      ..items = [_rec('r-1', fecha: fechaFutura)];
    final ctrl = buildController(service: svc, recs: recs);

    await ctrl.reprogram();

    expect(svc.scheduled, hasLength(1));
    expect(ctrl.activeCount, 1);
  });
}
