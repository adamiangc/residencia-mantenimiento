import 'package:flutter/foundation.dart';

import '../../core/http/api_exception.dart';
import 'auth_repository.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthService extends ChangeNotifier {
  AuthService({AuthRepository? repository})
    : _repo = repository ?? AuthRepository();

  final AuthRepository _repo;

  AuthStatus _status = AuthStatus.loading;
  String? _token;
  AuthUser? _user;
  String? _lastError;

  AuthStatus get status => _status;
  String? get token => _token;
  AuthUser? get user => _user;
  String? get lastError => _lastError;

  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isUnauthenticated => _status == AuthStatus.unauthenticated;
  bool get isLoading => _status == AuthStatus.loading;
  bool get debeCambiarPassword => _user?.debeCambiarPassword ?? false;

  Future<void> restoreSession() async {
    _status = AuthStatus.loading;
    notifyListeners();
    try {
      final session = await _repo.restoreSession();
      if (session == null) {
        _status = AuthStatus.unauthenticated;
      } else {
        _token = session.token;
        _user = session.user;
        _status = AuthStatus.authenticated;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String usuario, String password) async {
    _lastError = null;
    try {
      final session = await _repo.login(usuario, password);
      _token = session.token;
      _user = session.user;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _lastError = e.message;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = _token;
    if (token == null) {
      _lastError = 'No autenticado';
      notifyListeners();
      return false;
    }
    _lastError = null;
    try {
      await _repo.changePassword(
        token: token,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _user = _user?.copyWith(debeCambiarPassword: false);
      if (_user != null) {
        await _repo.saveUser(_user!);
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _lastError =
            'Contraseña actual incorrecta o sesión caducada. '
            'Cierra sesión y vuelve a entrar.';
      } else {
        _lastError = e.message;
      }
      notifyListeners();
      return false;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    _token = null;
    _user = null;
    _lastError = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
