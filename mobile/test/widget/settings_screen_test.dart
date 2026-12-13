import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:residencia_mobile/data/auth/auth_api.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';
import 'package:residencia_mobile/features/settings/settings_screen.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(repository: _FakeAuthRepository());
  int logoutCount = 0;

  @override
  AuthUser? get user => const AuthUser(
        uuid: 'u-1',
        usuario: 'admin',
        nombre: 'Administrador',
        rol: 'Administrador',
        activo: true,
        debeCambiarPassword: false,
      );

  @override
  String? get token => 'tk';

  @override
  Future<void> logout() async {
    logoutCount++;
  }
}

class _FakeAuthApi implements AuthApi {
  int logoutCount = 0;
  bool shouldThrow = false;

  @override
  Future<void> logout() async {
    logoutCount++;
    if (shouldThrow) throw Exception('red caida');
  }
}

Widget _wrap(AuthService auth, AuthApi api) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: auth),
        Provider<AuthApi>.value(value: api),
      ],
      child: const SettingsScreen(),
    ),
  );
}

void main() {
  testWidgets('muestra datos del usuario', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(auth, api));
    await tester.pumpAndSettle();

    expect(find.text('Administrador'), findsWidgets);
    expect(find.text('@admin'), findsOneWidget);
    expect(find.text('Cambiar contraseña'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(find.text('Servidor'), findsOneWidget);
    expect(find.text('Versión'), findsOneWidget);
  });

  testWidgets('confirmar logout llama API + cierra sesión local',
      (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(auth, api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('¿Seguro'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 1);
    expect(auth.logoutCount, 1);
  });

  testWidgets('cancelar no cierra sesión', (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi();
    await tester.pumpWidget(_wrap(auth, api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 0);
    expect(auth.logoutCount, 0);
  });

  testWidgets('si la API falla, cierra sesión local igualmente',
      (tester) async {
    final auth = _FakeAuthService();
    final api = _FakeAuthApi()..shouldThrow = true;
    await tester.pumpWidget(_wrap(auth, api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(api.logoutCount, 1);
    expect(auth.logoutCount, 1);
  });
}