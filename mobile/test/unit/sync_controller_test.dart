// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/data/sync/sync_client.dart';
import 'package:residencia_mobile/data/sync/sync_controller.dart';
import 'package:residencia_mobile/data/sync/sync_service.dart';
import 'package:residencia_mobile/data/sync/sync_state.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({String? token})
      : _token = token,
        super(repository: _FakeAuthRepository());
  final String? _token;
  @override
  String? get token => _token;
}

SyncService _buildSyncService(http.Client inner) {
  final api = ApiClient(baseUrl: 'http://x', inner: inner);
  final client = SyncClient(http: api);
  return SyncService(
    client: client,
    store: NoOpLocalSyncStore(),
    state: MemorySyncStateStorage(),
  );
}

http.Response _okSyncResponse() => http.Response(
      jsonEncode({
        'ok': true,
        'data': {
          'serverTime': '2026-12-19T12:00:00Z',
          'pro': {'serverSeq': 5, 'cambios': [], 'borrados': []},
          'ppcl': {'serverSeq': 3, 'cambios': [], 'borrados': []},
          'conflictos': [],
        }
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('sync OK: guarda lastSyncAt y limpia lastError', () async {
    final mock = MockClient((_) async => _okSyncResponse());
    final auth = _FakeAuthService(token: 'tk');
    final svc = _buildSyncService(mock);
    final ctrl = SyncController(auth: auth, service: svc);

    expect(ctrl.lastSyncAt, isNull);
    expect(ctrl.lastError, isNull);

    final r = await ctrl.sync();

    expect(r, isNotNull);
    expect(r!.appliedServerChanges, 0);
    expect(ctrl.lastSyncAt, isNotNull);
    expect(ctrl.lastError, isNull);
    expect(ctrl.syncing, isFalse);
  });

  test('sync sin token → lastError y no llama', () async {
    final mock = MockClient((_) async => _okSyncResponse());
    final auth = _FakeAuthService();
    final svc = _buildSyncService(mock);
    final ctrl = SyncController(auth: auth, service: svc);

    final r = await ctrl.sync();
    expect(r, isNull);
    expect(ctrl.lastError, isNotNull);
    expect(ctrl.syncing, isFalse);
  });

  test('sync con error HTTP → lastError', () async {
    final mock = MockClient((_) async => http.Response(
          jsonEncode({'ok': false, 'error': 'X', 'mensaje': 'boom'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ));
    final auth = _FakeAuthService(token: 'tk');
    final svc = _buildSyncService(mock);
    final ctrl = SyncController(auth: auth, service: svc);

    final r = await ctrl.sync();
    expect(r, isNull);
    expect(ctrl.lastError, isNotNull);
  });
}