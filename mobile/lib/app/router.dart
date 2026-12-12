import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/maintenance/maintenance_list_screen.dart';
import '../features/ppcl/ppcl_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(state: state, child: child),
      routes: [
        GoRoute(
          path: '/home',
          name: 'home',
          builder: (_, _) => const HomeScreen(),
        ),
        GoRoute(
          path: '/maintenance',
          name: 'maintenance',
          builder: (_, _) => const MaintenanceListScreen(),
        ),
        GoRoute(
          path: '/ppcl',
          name: 'ppcl',
          builder: (_, _) => const PpclScreen(),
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
