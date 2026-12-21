import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:residencia_mobile/app/app.dart';
import 'package:residencia_mobile/core/notifications/notification_service.dart';
import 'package:residencia_mobile/data/auth/auth_repository.dart';
import 'package:residencia_mobile/data/auth/auth_service.dart';

class _FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('muestra LoginScreen cuando no hay sesión', (tester) async {
    final auth = AuthService(repository: _FakeAuthRepository());
    await auth.restoreSession();

    await tester.pumpWidget(ResidenciaApp(
      authService: auth,
      notificationService: NoOpNotificationService(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Usuario'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });
}