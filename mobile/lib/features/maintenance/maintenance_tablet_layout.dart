import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/master_detail_layout.dart';
import 'maintenance_detail_screen.dart';
import 'maintenance_list_screen.dart';

/// Layout de tablet para Mantenimiento: lista a la izquierda, detalle a la
/// derecha. En móvil delega en `MaintenanceListScreen` normal (con
/// navegación por push).
class MaintenanceTabletLayout extends StatefulWidget {
  const MaintenanceTabletLayout({super.key});

  @override
  State<MaintenanceTabletLayout> createState() =>
      _MaintenanceTabletLayoutState();
}

class _MaintenanceTabletLayoutState extends State<MaintenanceTabletLayout> {
  String? _selectedUuid;

  @override
  Widget build(BuildContext context) {
    return MasterDetailLayout(
      master: MaintenanceListScreen(
        onSelectItem: (uuid) => setState(() => _selectedUuid = uuid),
      ),
      detail: _selectedUuid == null
          ? null
          : MaintenanceDetailScreen(
              uuid: _selectedUuid!,
              embedded: true,
            ),
    );
  }
}