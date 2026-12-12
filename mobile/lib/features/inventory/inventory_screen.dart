import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'Inventario',
      icon: Icons.inventory_2_outlined,
      message:
          'Repuestos, productos y contactos técnicos. Alertas de stock '
          'bajo mínimo.\n\n'
          'Se implementará en la sub-parte 7.6.',
    );
  }
}
