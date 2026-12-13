import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthService();
  await auth.restoreSession();
  runApp(ResidenciaApp(authService: auth));
}