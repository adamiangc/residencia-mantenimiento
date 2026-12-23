import 'package:go_router/go_router.dart';

import '../data/auth/auth_service.dart';
import '../features/auth/change_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/historial/historial_screen.dart';
import '../features/home/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/maintenance/maintenance_detail_screen.dart';
import '../features/maintenance/maintenance_form_screen.dart';
import '../features/maintenance/maintenance_tablet_layout.dart';
import '../features/notas/nota_form_screen.dart';
import '../features/notas/notas_tablet_layout.dart';
import '../features/ppcl/ppcl_form_screen.dart';
import '../features/ppcl/ppcl_tablet_layout.dart';
import '../features/recordatorios/recordatorios_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';

GoRouter createRouter(AuthService auth) {
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isAuthenticated;
      final needsChange = auth.debeCambiarPassword;
      final path = state.matchedLocation;
      final inLogin = path == '/login';
      final inChange = path == '/change-password';

      if (!loggedIn) {
        return inLogin ? null : '/login';
      }
      if (needsChange) {
        return inChange ? null : '/change-password';
      }
      if (inLogin) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/change-password',
        name: 'change-password',
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(state: state, child: child),
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (_, _) => const HomeScreen(),
          ),
          GoRoute(
            path: '/maintenance',
            name: 'maintenance',
            builder: (_, _) => const MaintenanceTabletLayout(),
          ),
          GoRoute(
            path: '/maintenance/new',
            name: 'maintenance-new',
            builder: (_, _) => const MaintenanceFormScreen(),
          ),
          GoRoute(
            path: '/maintenance/:uuid/edit',
            name: 'maintenance-edit',
            builder: (_, state) =>
                MaintenanceFormScreen(uuid: state.pathParameters['uuid']!),
          ),
          GoRoute(
            path: '/maintenance/:uuid',
            name: 'maintenance-detail',
            builder: (_, state) =>
                MaintenanceDetailScreen(uuid: state.pathParameters['uuid']!),
          ),
          GoRoute(
            path: '/recordatorios',
            name: 'recordatorios',
            builder: (_, _) => const RecordatoriosScreen(),
          ),
          GoRoute(
            path: '/notas',
            name: 'notas',
            builder: (_, _) => const NotasTabletLayout(),
          ),
          GoRoute(
            path: '/notas/new',
            name: 'notas-new',
            builder: (_, _) => const NotaFormScreen(),
          ),
          GoRoute(
            path: '/notas/:uuid/edit',
            name: 'notas-edit',
            builder: (_, state) =>
                NotaFormScreen(uuid: state.pathParameters['uuid']!),
          ),
          GoRoute(
            path: '/historial',
            name: 'historial',
            builder: (_, _) => const HistorialScreen(),
          ),
          GoRoute(
            path: '/ppcl',
            name: 'ppcl',
            builder: (_, _) => const PpclTabletLayout(),
          ),
          GoRoute(
            path: '/ppcl/:slug/new',
            name: 'ppcl-new',
            builder: (_, state) =>
                PpclFormScreen(slug: state.pathParameters['slug']!),
          ),
          GoRoute(
            path: '/ppcl/:slug/:uuid/edit',
            name: 'ppcl-edit',
            builder: (_, state) => PpclFormScreen(
              slug: state.pathParameters['slug']!,
              uuid: state.pathParameters['uuid']!,
            ),
          ),
          GoRoute(
            path: '/inventory',
            name: 'inventory',
            builder: (_, _) => const InventoryScreen(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (_, _) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
}