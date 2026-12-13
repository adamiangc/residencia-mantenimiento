import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:residencia_mobile/core/http/api_client.dart';
import 'package:residencia_mobile/core/http/api_exception.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService({String? token})
    : _fakeToken = token,
      super(repository: _FakeAuthRepository());

  String? _fakeToken;
  int logoutCount = 0;

  @override
  String? get token => _fakeToken;

  @override
  Future<void> logout() async {
    logoutCount++;
    _fakeToken = null;
  }
}

void main() {
  group('ApiClient - autorización', () {
    test(
      'inyecta Authorization desde AuthService si no hay token explícito',
      () async {
        final auth = _FakeAuthService(token: 'tk-abc');
        late http.Request captured;
        final client = ApiClient(
          auth: auth,
          baseUrl: 'http://x',
          inner: MockClient((req) async {
            captured = req;
            return http.Response(jsonEncode({'ok': true, 'data': null}), 200);
          }),
        );

        await client.get('/test');
        expect(captured.headers['Authorization'], 'Bearer tk-abc');
      },
    );

    test('token explícito gana sobre AuthService', () async {
      final auth = _FakeAuthService(token: 'from-auth');
      late http.Request captured;
      final client = ApiClient(
        auth: auth,
        baseUrl: 'http://x',
        inner: MockClient((req) async {
          captured = req;
          return http.Response(jsonEncode({'ok': true, 'data': null}), 200);
        }),
      );

      await client.get('/test', token: 'explicit');
      expect(captured.headers['Authorization'], 'Bearer explicit');
    });

    test('sin token ni auth, no añade Authorization', () async {
      late http.Request captured;
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient((req) async {
          captured = req;
          return http.Response(jsonEncode({'ok': true, 'data': null}), 200);
        }),
      );

      await client.get('/test');
      expect(captured.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('ApiClient - manejo de errores', () {
    test('401 dispara logout en AuthService', () async {
      final auth = _FakeAuthService(token: 'tk');
      final client = ApiClient(
        auth: auth,
        baseUrl: 'http://x',
        inner: MockClient((_) async => http.Response('', 401)),
      );

      await expectLater(client.get('/x'), throwsA(isA<ApiException>()));
      expect(auth.logoutCount, 1);
    });

    test('ApiResult.Fail lanza ApiException con mensaje', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': false,
              'error': 'VALIDATION_FAILED',
              'mensaje': 'Datos inválidos',
              'detalles': {
                'campo': ['requerido'],
              },
            }),
            400,
          ),
        ),
      );

      await expectLater(
        client.get('/x'),
        throwsA(
          predicate(
            (e) =>
                e is ApiException &&
                e.code == 'VALIDATION_FAILED' &&
                e.message == 'Datos inválidos' &&
                e.detalles?['campo'] != null,
          ),
        ),
      );
    });

    test('timeout produce ApiException(code:"timeout")', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('', 200);
        }),
      );

      await expectLater(
        client.get('/x', timeout: const Duration(milliseconds: 10)),
        throwsA(predicate((e) => e is ApiException && e.code == 'timeout')),
      );
    });

    test('ClientException produce ApiException(code:"network")', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient((_) async {
          throw http.ClientException('conexión rechazada');
        }),
      );

      await expectLater(
        client.get('/x'),
        throwsA(predicate((e) => e is ApiException && e.code == 'network')),
      );
    });
  });

  group('ApiClient - *Data<T> desenvuelve el sobre', () {
    test('getData devuelve data con parse', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': true,
              'data': {'foo': 'bar', 'n': 42},
            }),
            200,
          ),
        ),
      );

      final data = await client.getData<Map<String, dynamic>>(
        '/x',
        parse: (d) => (d as Map).cast<String, dynamic>(),
      );
      expect(data['foo'], 'bar');
      expect(data['n'], 42);
    });

    test('getData sin parse castea directamente a Map', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': true,
              'data': <String, dynamic>{'a': 1},
            }),
            200,
          ),
        ),
      );

      final data = await client.getData<Map<String, dynamic>>('/x');
      expect(data['a'], 1);
    });

    test('postData envía body JSON y devuelve data', () async {
      late http.Request captured;
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient((req) async {
          captured = req;
          return http.Response(
            jsonEncode({
              'ok': true,
              'data': {'id': 7},
            }),
            200,
          );
        }),
      );

      final data = await client.postData<Map<String, dynamic>>(
        '/x',
        body: {'nombre': 'test'},
        parse: (d) => (d as Map).cast<String, dynamic>(),
      );
      expect(captured.headers['Content-Type'], contains('application/json'));
      expect(captured.body, jsonEncode({'nombre': 'test'}));
      expect(data['id'], 7);
    });

    test('getData lanza ApiException si ok:false', () async {
      final client = ApiClient(
        baseUrl: 'http://x',
        inner: MockClient(
          (_) async => http.Response(
            jsonEncode({'ok': false, 'error': 'NOPE', 'mensaje': 'no'}),
            200,
          ),
        ),
      );

      await expectLater(
        client.getData<Map<String, dynamic>>('/x'),
        throwsA(predicate((e) => e is ApiException && e.code == 'NOPE')),
      );
    });
  });
}
