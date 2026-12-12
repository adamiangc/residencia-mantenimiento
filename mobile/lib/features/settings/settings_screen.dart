import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Ajustes',
      icon: Icons.settings_outlined,
      message:
          'Servidor, cuenta, sincronización manual, modo oscuro, '
          'backups y cierre de sesión.\n\n'
          'Se implementará en la sub-parte 7.7.',
    );
  }
}
