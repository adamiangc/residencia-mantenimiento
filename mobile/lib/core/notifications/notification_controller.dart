// ignore_for_file: prefer_initializing_formals
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/auth/auth_service.dart';
import '../../data/maintenance/maintenance_local_repository.dart';
import '../../data/notas/nota_local_repository.dart';
import '../../data/recordatorios/recordatorio_local_repository.dart';
import '../avisos/aviso_controller.dart';
import 'notification_service.dart';

class NotificationController extends ChangeNotifier {
  final AuthService _auth;
  final NotificationService _service;
  final MaintenanceLocalRepository _maintenanceRepo;
  final NotaLocalRepository _notaRepo;
  final RecordatorioLocalRepository _recordatorioRepo;

  static const _kPrefChannelPrefix = 'notif_channel_';
  static const _kPrefLastReprogram = 'notif_last_reprogram_at';
  static const _minReprogramInterval = Duration(minutes: 30);

  static const int _idNotaBase = 100000;
  static const int _idRecordatorioBase = 200000;
  static const int _idTareaBase = 300000;
  static const int _idRange = 100000;

  bool _reprogramming = false;
  DateTime? _lastReprogramAt;
  int _activeCount = 0;
  String? _lastError;
  bool _wasAuthenticated = false;

  NotificationController({
    required AuthService auth,
    required NotificationService service,
    required MaintenanceLocalRepository maintenanceRepo,
    required NotaLocalRepository notaRepo,
    required RecordatorioLocalRepository recordatorioRepo,
  })  : _auth = auth,
        _service = service,
        _maintenanceRepo = maintenanceRepo,
        _notaRepo = notaRepo,
        _recordatorioRepo = recordatorioRepo {
    _wasAuthenticated = auth.isAuthenticated;
    _auth.addListener(_onAuthChanged);
  }

  bool get reprogramming => _reprogramming;
  DateTime? get lastReprogramAt => _lastReprogramAt;
  int get activeCount => _activeCount;
  String? get lastError => _lastError;

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final now = _auth.isAuthenticated;
    if (now && !_wasAuthenticated) {
      _wasAuthenticated = true;
      maybeReprogramOnStart();
    } else if (!now && _wasAuthenticated) {
      _wasAuthenticated = false;
      cancelAll();
    }
  }

  Future<bool> channelEnabled(NotificationChannelType ch) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_kPrefChannelPrefix${ch.id}') ?? true;
  }

  Future<void> setChannelEnabled(
      NotificationChannelType ch, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_kPrefChannelPrefix${ch.id}', enabled);
    notifyListeners();
    await reprogram();
  }

  Future<void> loadLastReprogramAt() async {
    final prefs = await SharedPreferences.getInstance();
    final iso = prefs.getString(_kPrefLastReprogram);
    _lastReprogramAt = iso == null ? null : DateTime.tryParse(iso);
    notifyListeners();
  }

  Future<void> maybeReprogramOnStart() async {
    await loadLastReprogramAt();
    if (!_auth.isAuthenticated) return;
    final now = DateTime.now();
    if (_lastReprogramAt != null &&
        now.difference(_lastReprogramAt!) < _minReprogramInterval) {
      return;
    }
    await reprogram();
  }

  Future<void> cancelAll() async {
    await _service.cancelAll();
    _activeCount = 0;
    notifyListeners();
  }

  Future<void> reprogram() async {
    if (_reprogramming) return;
    if (!_auth.isAuthenticated) return;
    if (_auth.token == null) return;
    _reprogramming = true;
    _lastError = null;
    notifyListeners();
    try {
      await _service.cancelAll();

      // 7.11: pausa global desde AvisoController → no programar nada
      final prefs = await SharedPreferences.getInstance();
      final pausedIso = prefs.getString(AvisoController.kPrefPausedUntil);
      if (pausedIso != null) {
        final paused = DateTime.tryParse(pausedIso);
        if (paused != null && paused.isAfter(DateTime.now())) {
          _activeCount = 0;
          _lastReprogramAt = DateTime.now();
          await prefs.setString(
              _kPrefLastReprogram, _lastReprogramAt!.toIso8601String());
          _reprogramming = false;
          notifyListeners();
          return;
        }
      }

      final now = DateTime.now();
      var count = 0;

      if (await channelEnabled(NotificationChannelType.recordatorios)) {
        count += await _scheduleRecordatorios(now);
      }
      if (await channelEnabled(NotificationChannelType.notas)) {
        count += await _scheduleNotas(now);
      }
      if (await channelEnabled(NotificationChannelType.tareas)) {
        count += await _scheduleTareas(now);
      }

      _activeCount = count;
      _lastReprogramAt = now;
      await prefs.setString(
          _kPrefLastReprogram, now.toIso8601String());
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _reprogramming = false;
      notifyListeners();
    }
  }

  Future<int> _scheduleRecordatorios(DateTime now) async {
    final res = await _recordatorioRepo.list(activo: true, pageSize: 200);
    var count = 0;
    for (final r in res.items) {
      final date = _parseDate(r.fecha);
      if (date == null) continue;
      final when = DateTime(date.year, date.month, date.day, 9, 0)
          .subtract(const Duration(days: 1));
      final effectiveWhen = _applyPause(when, _parseDate(r.pausadoHasta));
      if (!effectiveWhen.isAfter(now)) continue;
      await _service.schedule(
        id: _idRecordatorioBase + _hashUuid(r.uuid, _idRange),
        title: 'Recordatorio',
        body: r.descripcion ?? 'Recordatorio próximo',
        when: effectiveWhen,
        channel: NotificationChannelType.recordatorios,
        payload: r.uuid,
      );
      count++;
    }
    return count;
  }

  Future<int> _scheduleNotas(DateTime now) async {
    final res = await _notaRepo.list(
        completada: false, prioridad: 'alta', pageSize: 200);
    var count = 0;
    for (final n in res.items) {
      final date = _parseDate(n.fecha);
      if (date == null) continue;
      final time = _parseTime(n.hora);
      final when = time == null
          ? DateTime(date.year, date.month, date.day, 9, 0)
          : DateTime(date.year, date.month, date.day, time.$1, time.$2);
      final effectiveWhen = _applyPause(when, _parseDate(n.pausadoHasta));
      if (!effectiveWhen.isAfter(now)) continue;
      await _service.schedule(
        id: _idNotaBase + _hashUuid(n.uuid, _idRange),
        title: 'Nota de turno',
        body: n.titulo,
        when: effectiveWhen,
        channel: NotificationChannelType.notas,
        payload: n.uuid,
      );
      count++;
    }
    return count;
  }

  Future<int> _scheduleTareas(DateTime now) async {
    final res = await _maintenanceRepo.list(estado: 'Pendiente', pageSize: 200);
    var count = 0;
    for (final m in res.items) {
      if (!m.urgente) continue;
      final date = _parseDate(m.fechaProgramada);
      if (date == null) continue;
      final when = DateTime(date.year, date.month, date.day, 9, 0)
          .subtract(const Duration(days: 1));
      final effectiveWhen = _applyPause(when, _parseDate(m.pausadoHasta));
      if (!effectiveWhen.isAfter(now)) continue;
      await _service.schedule(
        id: _idTareaBase + _hashUuid(m.uuid, _idRange),
        title: 'Tarea urgente',
        body: m.descripcion,
        when: effectiveWhen,
        channel: NotificationChannelType.tareas,
        payload: m.uuid,
      );
      count++;
    }
    return count;
  }

  DateTime _applyPause(DateTime when, DateTime? pausedUntil) {
    if (pausedUntil == null) return when;
    if (pausedUntil.isBefore(when)) return when;
    return pausedUntil.add(const Duration(minutes: 1));
  }

  static int _hashUuid(String uuid, int range) =>
      (uuid.hashCode & 0x7fffffff) % range;

  static DateTime? _parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  static (int, int)? _parseTime(String? s) {
    if (s == null || s.isEmpty) return null;
    final parts = s.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (h, m);
  }
}