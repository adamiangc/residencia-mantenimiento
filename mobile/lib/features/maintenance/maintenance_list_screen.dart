import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class MaintenanceListScreen extends StatelessWidget {
  const MaintenanceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Mantenimientos',
      icon: Icons.build_outlined,
      message:
          'Lista de mantenimientos correctivos y preventivos, con filtros '
          'por estado y fecha, detalle y cambio de estado.\n\n'
          'Se implementará en la sub-parte 7.4.',
    );
  }
}
