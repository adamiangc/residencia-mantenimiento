import 'package:material_ui/material_ui.dart';

import '../../data/ppcl/ppcl_models.dart';
import '../../shared/widgets/master_detail_layout.dart';
import 'ppcl_form_screen.dart';
import 'ppcl_screen.dart';

class PpclTabletLayout extends StatefulWidget {
  const PpclTabletLayout({super.key});

  @override
  State<PpclTabletLayout> createState() => _PpclTabletLayoutState();
}

class _PpclTabletLayoutState extends State<PpclTabletLayout> {
  String _activeSlug = 'puntos-terminales';
  String? _selectedSlug;
  String? _selectedUuid;
  bool _creatingNew = false;
  int _listRefreshKey = 0;

  void _onSelectRecord(String slug, PpclRecordDto item) {
    setState(() {
      _selectedSlug = slug;
      _selectedUuid = item.uuid;
      _creatingNew = false;
    });
  }

  void _onCreatePressed(String slug) {
    setState(() {
      _selectedSlug = slug;
      _selectedUuid = null;
      _creatingNew = true;
    });
  }

  void _onSlugChanged(String slug) {
    if (_activeSlug != slug) {
      setState(() {
        _activeSlug = slug;
        // Si había un form abierto de otra tabla → cerrarlo.
        if (_selectedSlug != null && _selectedSlug != slug) {
          _selectedSlug = null;
          _selectedUuid = null;
          _creatingNew = false;
        }
      });
    }
  }

  void _closeDetail() {
    setState(() {
      _selectedSlug = null;
      _selectedUuid = null;
      _creatingNew = false;
    });
  }

  void _onSaved() {
    setState(() {
      _selectedSlug = null;
      _selectedUuid = null;
      _creatingNew = false;
      _listRefreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget? detail;
    if (_creatingNew && _selectedSlug != null) {
      detail = PpclFormScreen(
        key: ValueKey('new-$_selectedSlug-$_listRefreshKey'),
        slug: _selectedSlug!,
        embedded: true,
        onSaved: _onSaved,
        onCancel: _closeDetail,
      );
    } else if (_selectedUuid != null && _selectedSlug != null) {
      detail = PpclFormScreen(
        key: ValueKey('edit-$_selectedUuid-$_listRefreshKey'),
        slug: _selectedSlug!,
        uuid: _selectedUuid,
        embedded: true,
        onSaved: _onSaved,
        onCancel: _closeDetail,
      );
    }

    return MasterDetailLayout(
      master: PpclScreen(
        embedded: true,
        onSelectRecord: _onSelectRecord,
        onCreatePressed: _onCreatePressed,
        onSlugChanged: _onSlugChanged,
        refreshTrigger: _listRefreshKey,
      ),
      detail: detail,
    );
  }
}