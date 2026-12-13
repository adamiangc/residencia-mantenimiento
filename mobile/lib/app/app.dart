import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/auth/auth_service.dart';
import 'router.dart';

class ResidenciaApp extends StatefulWidget {
  const ResidenciaApp({super.key, required this.authService});

  final AuthService authService;

  @override
  State<ResidenciaApp> createState() => _ResidenciaAppState();
}

class _ResidenciaAppState extends State<ResidenciaApp> {
  late final GoRouter _router = createRouter(widget.authService);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthService>.value(
      value: widget.authService,
      child: MaterialApp.router(
        title: 'Residencia VDN',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: _router,
      ),
    );
  }
}