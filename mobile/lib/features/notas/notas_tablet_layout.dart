import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/master_detail_layout.dart';
import 'nota_form_screen.dart';
import 'notas_screen.dart';

class NotasTabletLayout extends StatefulWidget {
  const NotasTabletLayout({super.key});

  @override
  State<NotasTabletLayout> createState() => _NotasTabletLayoutState();
}

class _NotasTabletLayoutState extends State<NotasTabletLayout> {
  String? _selectedUuid;
  bool _creatingNew = false;
  int _listRefreshKey = 0;

  void _select(String uuid) {
    setState(() {
      _selectedUuid = uuid;
      _creatingNew = false;
    });
  }

  void _createNew() {
    setState(() {
      _selectedUuid = null;
      _creatingNew = true;
    });
  }

  void _closeDetail() {
    setState(() {
      _selectedUuid = null;
      _creatingNew = false;
    });
  }

  void _onSaved() {
    setState(() {
      _selectedUuid = null;
      _creatingNew = false;
      _listRefreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget? detail;
    if (_creatingNew) {
      detail = NotaFormScreen(
        key: const ValueKey('new-nota'),
        embedded: true,
        onSaved: _onSaved,
        onCancel: _closeDetail,
      );
    } else if (_selectedUuid != null) {
      detail = NotaFormScreen(
        key: ValueKey('edit-${_selectedUuid!}'),
        uuid: _selectedUuid,
        embedded: true,
        onSaved: _onSaved,
        onCancel: _closeDetail,
      );
    }

    return MasterDetailLayout(
      master: NotasScreen(
        onSelectItem: _select,
        onCreatePressed: _createNew,
        refreshTrigger: _listRefreshKey,
      ),
      detail: detail,
    );
  }
}