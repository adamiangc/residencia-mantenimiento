import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Contenedor con barra de navegación inferior. El `child` es la pantalla
/// activa; `state.uri` determina qué pestaña marcar como activa.
class AppShell extends StatelessWidget {
  final Widget child;
  final GoRouterState state;

  const AppShell({super.key, required this.child, required this.state});

  static const _tabs = <_NavTab>[
    _NavTab(
      path: '/home',
      label: 'Inicio',
      icon: Icons.home_outlined,
      selected: Icons.home,
    ),
    _NavTab(
      path: '/maintenance',
      label: 'Manten.',
      icon: Icons.build_outlined,
      selected: Icons.build,
    ),
    _NavTab(
      path: '/ppcl',
      label: 'PPCL',
      icon: Icons.water_drop_outlined,
      selected: Icons.water_drop,
    ),
    _NavTab(
      path: '/inventory',
      label: 'Invent.',
      icon: Icons.inventory_2_outlined,
      selected: Icons.inventory_2,
    ),
    _NavTab(
      path: '/settings',
      label: 'Ajustes',
      icon: Icons.settings_outlined,
      selected: Icons.settings,
    ),
  ];

  int get _currentIndex {
    final p = state.uri.path;
    final idx = _tabs.indexWhere(
      (t) => p == t.path || p.startsWith('${t.path}/'),
    );
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selected),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

class _NavTab {
  final String path;
  final String label;
  final IconData icon;
  final IconData selected;
  const _NavTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.selected,
  });
}
