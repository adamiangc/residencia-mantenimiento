import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Inicio',
      icon: Icons.home_outlined,
      message:
          'Panel principal con avisos, tareas pendientes y resumen del día.\n\n'
          'Se implementará en la sub-parte 7.4.',
    );
  }
}
