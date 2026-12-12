import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class PpclScreen extends StatelessWidget {
  const PpclScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'PPCL',
      icon: Icons.water_drop_outlined,
      message:
          'Plan de Prevención y Control de Legionela según RD 487/2022. '
          'Selector de mes y los 9 formularios.\n\n'
          'Se implementará en la sub-parte 7.5.',
    );
  }
}
