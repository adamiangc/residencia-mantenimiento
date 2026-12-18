import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/maintenance/maintenance_api.dart';
import '../../data/ubicaciones/ubicacion_api.dart';
import '../../data/ubicaciones/ubicacion_models.dart';

class MaintenanceFormScreen extends StatefulWidget {
  const MaintenanceFormScreen({super.key});

  @override
  State<MaintenanceFormScreen> createState() => _MaintenanceFormScreenState();
}

class _MaintenanceFormScreenState extends State<MaintenanceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _tecnicoCtrl = TextEditingController();
  final _categoriaCtrl = TextEditingController();

  List<UbicacionDto>? _ubicaciones;
  Object? _ubiError;
  bool _loadingUbi = true;

  String? _ubicacionUuid;
  String _tipo = 'Preventivo';
  bool _urgente = false;
  DateTime? _fechaProgramada;

  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUbicaciones());
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _tecnicoCtrl.dispose();
    _categoriaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUbicaciones() async {
    setState(() {
      _loadingUbi = true;
      _ubiError = null;
    });
    try {
      final api = context.read<UbicacionApi>();
      final list = await api.list();
      if (!mounted) return;
      setState(() {
        _ubicaciones = list;
        _loadingUbi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ubiError = e;
        _loadingUbi = false;
      });
    }
  }

  Future<void> _pickFecha() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _fechaProgramada ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (d != null) setState(() => _fechaProgramada = d);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ubicUuid = _ubicacionUuid;
    if (ubicUuid == null || ubicUuid.isEmpty) {
      setState(() => _submitError = 'Selecciona una ubicación');
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final api = context.read<MaintenanceApi>();
      final tecnico = _tecnicoCtrl.text.trim();
      final categoria = _categoriaCtrl.text.trim();
      await api.create(
        ubicacionUuid: ubicUuid,
        descripcion: _descCtrl.text.trim(),
        tipo: _tipo,
        fechaProgramada: _fechaProgramada == null
            ? null
            : _fmtDate(_fechaProgramada!),
        tecnico: tecnico.isEmpty ? null : tecnico,
        urgente: _urgente,
        categoria: categoria.isEmpty ? null : categoria,
      );
      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBottomBar = !_loadingUbi && _ubiError == null;
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo mantenimiento')),
      body: _loadingUbi
          ? const Center(child: CircularProgressIndicator())
          : _ubiError != null
          ? _buildUbiError()
          : _buildForm(),
      bottomNavigationBar: showBottomBar ? _buildBottomBar() : null,
    );
  }

  Widget _buildBottomBar() {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_submitError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Crear mantenimiento'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUbiError() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(
              'No se pudieron cargar las ubicaciones',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              _ubiError.toString(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadUbicaciones,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    final theme = Theme.of(context);
    final ubicaciones = _ubicaciones ?? const <UbicacionDto>[];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _ubicacionUuid,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Ubicación *',
              prefixIcon: Icon(Icons.place_outlined),
              border: OutlineInputBorder(),
            ),
            items: ubicaciones
                .map(
                  (u) => DropdownMenuItem<String>(
                    value: u.uuid,
                    child: Text(
                      u.planta != null && u.planta!.isNotEmpty
                          ? '${u.nombre} · ${u.planta}'
                          : u.nombre,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _ubicacionUuid = v),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Selecciona una ubicación' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descCtrl,
            maxLength: 1000,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Descripción *',
              hintText: 'Describe el mantenimiento a realizar',
              prefixIcon: Icon(Icons.description_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Introduce una descripción';
              }
              if (v.length > 1000) {
                return 'Máximo 1000 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            decoration: const InputDecoration(
              labelText: 'Tipo *',
              prefixIcon: Icon(Icons.category_outlined),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Preventivo', child: Text('Preventivo')),
              DropdownMenuItem(value: 'Correctivo', child: Text('Correctivo')),
            ],
            onChanged: (v) => setState(() => _tipo = v ?? 'Preventivo'),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _pickFecha,
            borderRadius: BorderRadius.circular(4),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Fecha programada',
                prefixIcon: const Icon(Icons.event_outlined),
                border: const OutlineInputBorder(),
                suffixIcon: _fechaProgramada != null
                    ? IconButton(
                        tooltip: 'Quitar fecha',
                        icon: const Icon(Icons.clear),
                        onPressed: () =>
                            setState(() => _fechaProgramada = null),
                      )
                    : null,
              ),
              child: Text(
                _fechaProgramada == null
                    ? 'Sin fecha'
                    : _fmtDate(_fechaProgramada!),
                style: _fechaProgramada == null
                    ? theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      )
                    : theme.textTheme.bodyMedium,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _tecnicoCtrl,
            decoration: const InputDecoration(
              labelText: 'Técnico',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _categoriaCtrl,
            decoration: const InputDecoration(
              labelText: 'Categoría',
              prefixIcon: Icon(Icons.label_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            title: const Text('Urgente'),
            subtitle: const Text('Marcar como urgente'),
            value: _urgente,
            onChanged: (v) => setState(() => _urgente = v),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
