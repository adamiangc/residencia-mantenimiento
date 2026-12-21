import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/config/api_config.dart';
import 'core/notifications/notification_service.dart';
import 'data/auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadFromPrefs();
  final notifService = createNotificationService();
  try {
    await notifService.init();
  } catch (_) {
    // Si init falla (raro), seguimos con la app; el service queda sin init.
  }
  final auth = AuthService();
  await auth.restoreSession();
  runApp(ResidenciaApp(
    authService: auth,
    notificationService: notifService,
  ));
}