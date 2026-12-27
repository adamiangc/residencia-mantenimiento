// ignore_for_file: prefer_initializing_formals
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/auth/auth_service.dart';
import '../../data/inventory/inventory_local_repository.dart';
import '../../data/maintenance/maintenance_local_repository.dart';
import '../../data/notas/nota_local_repository.dart';
import '../../data/recordatorios/recordatorio_local_repository.dart';
import 'aviso_models.dart';

class AvisoController extends ChangeNotifier {
  final AuthService _auth;
  final MaintenanceLocalRepository _maintenanceRepo;
  final NotaLocalRepository _notaRepo;
  final RecordatorioLocalRepository _recordatorioRepo;
  final InventoryLocalRepository _inventoryRepo;
  final VoidCallback? onPauseChanged;

  /// Clave de pref compartida con `NotificationController` para que
  /// respete la pausa global.
  static const kPrefPausedUntil = 'notif_global_paused_until';
  static const _horizonteDias = 7;

  List<AvisoItem> _avisos = [];
  AvisoResumen _resumen = const AvisoResumen();
  DateTime? _pausedUntil;
  bool _loading = false;
  bool _bannerDismissed = false;
  String? _error;

  AvisoController({
    required AuthService auth,
    required MaintenanceLocalRepository maintenanceRepo,
    required NotaLocalRepository notaRepo,
    required RecordatorioLocalRepository recordatorioRepo,
    required InventoryLocalRepository inventoryRepo,
    this.onPauseChanged,
  }) : _auth = auth,
       _maintenanceRepo = maintenanceRepo,
       _notaRepo = notaRepo,
       _recordatorioRepo = recordatorioRepo,
       _inventoryRepo = inventoryRepo;

  List<AvisoItem> get avisos => List.unmodifiable(_avisos);
  AvisoResumen get resumen => _resumen;
  bool get loading => _loading;
  String? get error => _error;
  DateTime? get pausedUntil => _pausedUntil;
  bool get bannerDismissed => _bannerDismissed;

  bool get isPaused {
    final p = _pausedUntil;
    return p != null && p.isAfter(DateTime.now());
  }

  bool get showBanner => _avisos.isNotEmpty && !isPaused && !_bannerDismissed;

  Future<void> load() async {
    await _refreshPausedUntil();
    if (!_auth.isAuthenticated) {
      _avisos = [];
      _resumen = const AvisoResumen();
      _loading = false;
      notifyListeners();
      return;
    }
    _loading = true;
    _error = null;
    notifyListeners();

    final now = DateTime.now();
    final horizonte = now.add(const Duration(days: _horizonteDias));
    final avisos = <AvisoItem>[];
    var tareas = 0;
    var notas = 0;
    var recordatorios = 0;
    var stockCritico = 0;

    // Recordatorios activos con fecha <= horizonte
    try {
      final res = await _recordatorioRepo.list(activo: true, pageSize: 200);
      for (final r in res.items) {
        final f = _parseDate(r.fecha);
        if (f == null || f.isAfter(horizonte)) continue;
        recordatorios++;
        avisos.add(
          AvisoItem(
            tipo: AvisoTipo.recordatorios,
            uuid: r.uuid,
            titulo: r.descripcion ?? 'Recordatorio',
            subtitulo: r.periodicidad ?? r.tipo,
            fecha: f,
            urgente: f.isBefore(now),
          ),
        );
      }
    } catch (_) {}

    // Notas prioridad alta no completadas
    try {
      final res = await _notaRepo.list(
        completada: false,
        prioridad: 'alta',
        pageSize: 200,
      );
      for (final n in res.items) {
        notas++;
        avisos.add(
          AvisoItem(
            tipo: AvisoTipo.notas,
            uuid: n.uuid,
            titulo: n.titulo,
            subtitulo: n.descripcion,
            fecha: _parseDate(n.fecha),
            urgente: true,
          ),
        );
      }
    } catch (_) {}

    // Mantenimientos urgentes pendientes
    try {
      final res = await _maintenanceRepo.list(
        estado: 'Pendiente',
        pageSize: 200,
      );
      for (final m in res.items) {
        if (!m.urgente) continue;
        final f = _parseDate(m.fechaProgramada);
        if (f != null && f.isAfter(horizonte)) continue;
        tareas++;
        avisos.add(
          AvisoItem(
            tipo: AvisoTipo.tareas,
            uuid: m.uuid,
            titulo: m.descripcion,
            subtitulo: m.tecnico,
            fecha: f,
            urgente: true,
          ),
        );
      }
    } catch (_) {}

    // Stock crítico: productos y repuestos bajo mínimo
    try {
      final prods = await _inventoryRepo.listProductos(
        bajoMinimo: true,
        pageSize: 200,
      );
      for (final p in prods.items) {
        if (!p.bajoMinimo) continue;
        stockCritico++;
        avisos.add(
          AvisoItem(
            tipo: AvisoTipo.stock,
            uuid: p.uuid,
            titulo: p.descripcion,
            subtitulo: '${p.codigo} · ${p.stock}/${p.minimo}',
            urgente: true,
          ),
        );
      }
      final reps = await _inventoryRepo.listRepuestos(
        bajoMinimo: true,
        pageSize: 200,
      );
      for (final r in reps.items) {
        if (!r.bajoMinimo) continue;
        stockCritico++;
        avisos.add(
          AvisoItem(
            tipo: AvisoTipo.stock,
            uuid: r.uuid,
            titulo: r.nombre,
            subtitulo: '${r.codigo} · ${r.stock}/${r.minimo}',
            urgente: true,
          ),
        );
      }
    } catch (_) {}

    avisos.sort((a, b) {
      if (a.urgente != b.urgente) return a.urgente ? -1 : 1;
      final fa = a.fecha;
      final fb = b.fecha;
      if (fa != null && fb != null) return fa.compareTo(fb);
      if (fa != null) return -1;
      if (fb != null) return 1;
      return a.tipo.index.compareTo(b.tipo.index);
    });

    _avisos = avisos;
    _resumen = AvisoResumen(
      tareas: tareas,
      notas: notas,
      recordatorios: recordatorios,
      stockCritico: stockCritico,
    );
    _loading = false;
    notifyListeners();
  }

  Future<void> _refreshPausedUntil() async {
    final prefs = await SharedPreferences.getInstance();
    final iso = prefs.getString(kPrefPausedUntil);
    _pausedUntil = iso == null ? null : DateTime.tryParse(iso);
  }

  Future<void> pauseFor(Duration d) => pauseUntil(DateTime.now().add(d));

  Future<void> pauseUntil(DateTime until) async {
    _pausedUntil = until;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefPausedUntil, until.toIso8601String());
    notifyListeners();
    onPauseChanged?.call();
  }

  Future<void> pause30min() => pauseFor(const Duration(minutes: 30));
  Future<void> pause2h() => pauseFor(const Duration(hours: 2));

  Future<void> pauseUntilTomorrow() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 7, 0);
    return pauseUntil(tomorrow);
  }

  Future<void> resumeNow() async {
    _pausedUntil = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kPrefPausedUntil);
    notifyListeners();
    onPauseChanged?.call();
  }

  void markSeen() {
    _bannerDismissed = true;
    notifyListeners();
  }

  static DateTime? _parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }
}