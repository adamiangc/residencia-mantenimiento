import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/config/api_config.dart';
import 'data/auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadFromPrefs();
  final auth = AuthService();
  await auth.restoreSession();
  runApp(ResidenciaApp(authService: auth));
}