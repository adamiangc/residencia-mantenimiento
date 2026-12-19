// ignore_for_file: prefer_initializing_formals
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_service.dart';
import 'sync_models.dart';
import 'sync_service.dart';

class SyncController extends ChangeNotifier {
  final AuthService _auth;
  final SyncService _service;

  static const _prefKey = 'last_sync_at';

  bool _syncing = false;
  DateTime? _lastSyncAt;
  String? _lastError;
  SyncResult? _lastResult;

  SyncController({required AuthService auth, required SyncService service})
      : _auth = auth,
        _service = service;

  bool get syncing => _syncing;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;
  SyncResult? get lastResult => _lastResult;

  Future<void> loadLastSyncAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final iso = prefs.getString(_prefKey);
      if (iso != null && iso.isNotEmpty) {
        _lastSyncAt = DateTime.tryParse(iso);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<SyncResult?> sync() async {
    if (_syncing) return null;
    final token = _auth.token;
    if (token == null || token.isEmpty) {
      _lastError = 'No hay sesión activa';
      notifyListeners();
      return null;
    }
    _syncing = true;
    _lastError = null;
    notifyListeners();
    try {
      final result = await _service.pullAndPush(token: token);
      _lastResult = result;
      _lastSyncAt = result.serverTime;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            _prefKey, _lastSyncAt!.toIso8601String());
      } catch (_) {}
      return result;
    } catch (e) {
      _lastError = e.toString();
      return null;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }
}