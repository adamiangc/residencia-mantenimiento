// ignore_for_file: prefer_initializing_formals
import 'package:flutter_test/flutter_test.dart';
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

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({bool authenticated = true})
      : _authenticated = authenticated,
        super(repository: _FakeAuthRepository());
  final bool _authenticated;
  @override
  String? get token => _authenticated ? 'tk' : null;
  @override
  bool get isAuthenticated => _authenticated;
}

class _FakeRecordatorioRepo implements RecordatorioLocalRepository {
  List<RecordatorioDto> items = const [];
  @override
  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async => PagedResult(items: items, page: 1, pageSize: pageSize, total: items.length);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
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

class _FakeMaintenanceRepo implements MaintenanceLocalRepository {
  List<MantenimientoDto> items = const [];
  @override
  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async => PagedResult(items: items, page: 1, pageSize: pageSize, total: items.length);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeInventoryRepo implements InventoryLocalRepository {
  List<ProductoDto> productos = const [];
  List<RepuestoDto> repuestos = const [];
  @override
  Future<PagedResult<ProductoDto>> listProductos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async => PagedResult(items: productos, page: 1, pageSize: pageSize, total: productos.length);
  @override
  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async => PagedResult(items: repuestos, page: 1, pageSize: pageSize, total: repuestos.length);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

RecordatorioDto _rec(String uuid, {String? fecha}) => RecordatorioDto(
  uuid: uuid,
  fecha: fecha,
  ubicacionUuid: 'ub-1',
  tipo: null,
  periodicidad: null,
  descripcion: 'Rec $uuid',
  activo: true,
  pausadoHasta: null,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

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

MantenimientoDto _mant(String uuid, {String? fechaProgramada, bool urgente = true}) =>
    MantenimientoDto(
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

ProductoDto _prod(String uuid, {bool bajo = true}) => ProductoDto(
  uuid: uuid,
  codigo: 'P-$uuid',
  descripcion: 'Prod $uuid',
  stock: bajo ? 1 : 20,
  minimo: 5,
  bajoMinimo: bajo,
  fechaCreacion: '2026-12-01T00:00:00Z',
  fechaModificacion: '2026-12-01T00:00:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AvisoController build({
    _FakeAuthService? auth,
    _FakeRecordatorioRepo? recs,
    _FakeNotaRepo? notas,
    _FakeMaintenanceRepo? mant,
    _FakeInventoryRepo? inv,
    void Function()? onPauseChanged,
  }) {
    return AvisoController(
      auth: auth ?? _FakeAuthService(),
      maintenanceRepo: mant ?? _FakeMaintenanceRepo(),
      notaRepo: notas ?? _FakeNotaRepo(),
      recordatorioRepo: recs ?? _FakeRecordatorioRepo(),
      inventoryRepo: inv ?? _FakeInventoryRepo(),
      onPauseChanged: onPauseChanged,
    );
  }

  final future = DateTime.now().add(const Duration(days: 3));
  final fechaFutura = future.toIso8601String().substring(0, 10);

  test('sin auth → resumen vacío y avisos vacíos', () async {
    final ctrl = build(auth: _FakeAuthService(authenticated: false));
    await ctrl.load();
    expect(ctrl.avisos, isEmpty);
    expect(ctrl.resumen.isEmpty, isTrue);
  });

  test('load cuenta los 4 tipos', () async {
    final recs = _FakeRecordatorioRepo()..items = [_rec('r-1', fecha: fechaFutura)];
    final notas = _FakeNotaRepo()..items = [_nota('n-1'), _nota('n-2')];
    final mant = _FakeMaintenanceRepo()
      ..items = [_mant('m-1', fechaProgramada: fechaFutura, urgente: true)];
    final inv = _FakeInventoryRepo()..productos = [_prod('p-1')];
    final ctrl = build(recs: recs, notas: notas, mant: mant, inv: inv);

    await ctrl.load();

    expect(ctrl.resumen.tareas, 1);
    expect(ctrl.resumen.notas, 2);
    expect(ctrl.resumen.recordatorios, 1);
    expect(ctrl.resumen.stockCritico, 1);
    expect(ctrl.resumen.total, 5);
    expect(ctrl.showBanner, isTrue);
  });

  test('mantenimiento NO urgente no cuenta', () async {
    final mant = _FakeMaintenanceRepo()
      ..items = [_mant('m-1', fechaProgramada: fechaFutura, urgente: false)];
    final ctrl = build(mant: mant);
    await ctrl.load();
    expect(ctrl.resumen.tareas, 0);
  });

  test('recordatorio fuera del horizonte (más de 7 días) no cuenta', () async {
    final lejano = DateTime.now().add(const Duration(days: 15));
    final recs = _FakeRecordatorioRepo()
      ..items = [_rec('r-1', fecha: lejano.toIso8601String().substring(0, 10))];
    final ctrl = build(recs: recs);
    await ctrl.load();
    expect(ctrl.resumen.recordatorios, 0);
  });

  test('pauseUntilTomorrow marca isPaused y guarda en prefs', () async {
    final ctrl = build();
    expect(ctrl.isPaused, isFalse);

    await ctrl.pauseUntilTomorrow();
    expect(ctrl.isPaused, isTrue);

    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(AvisoController.kPrefPausedUntil);
    expect(stored, isNotNull);

    final parsed = DateTime.parse(stored!);
    expect(parsed.hour, 7);
    expect(parsed.minute, 0);
  });

  test('resumeNow limpia pausa', () async {
    final ctrl = build();
    await ctrl.pause30min();
    expect(ctrl.isPaused, isTrue);
    await ctrl.resumeNow();
    expect(ctrl.isPaused, isFalse);
  });

  test('markSeen oculta el banner hasta reset', () async {
    final notas = _FakeNotaRepo()..items = [_nota('n-1')];
    final ctrl = build(notas: notas);
    await ctrl.load();
    expect(ctrl.showBanner, isTrue);
    ctrl.markSeen();
    expect(ctrl.showBanner, isFalse);
    expect(ctrl.bannerDismissed, isTrue);
  });

  test('isPaused oculta el banner', () async {
    final notas = _FakeNotaRepo()..items = [_nota('n-1')];
    final ctrl = build(notas: notas);
    await ctrl.load();
    expect(ctrl.showBanner, isTrue);
    await ctrl.pause30min();
    expect(ctrl.showBanner, isFalse);
    expect(ctrl.isPaused, isTrue);
  });

  test('onPauseChanged se llama al pausar y al resumir', () async {
    var calls = 0;
    final ctrl = build(onPauseChanged: () => calls++);
    await ctrl.pause30min();
    expect(calls, 1);
    await ctrl.resumeNow();
    expect(calls, 2);
  });

  test('load sin avisos → showBanner false', () async {
    final ctrl = build();
    await ctrl.load();
    expect(ctrl.showBanner, isFalse);
    expect(ctrl.resumen.isEmpty, isTrue);
  });
}