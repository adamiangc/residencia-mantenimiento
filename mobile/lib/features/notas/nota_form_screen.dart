import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/notas/nota_local_repository.dart';
import '../../data/notas/nota_models.dart';
import '../../data/ubicaciones/ubicacion_local_repository.dart';
import '../../data/ubicaciones/ubicacion_models.dart';

class NotaFormScreen extends StatefulWidget {
  final String? uuid;
  final bool embedded;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;

  const NotaFormScreen({
    super.key,
    this.uuid,
    this.embedded = false,
    this.onSaved,
    this.onCancel,
  });

  @override
  State<NotaFormScreen> createState() => _NotaFormScreenState();
}

class _NotaFormScreenState extends State<NotaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  List<UbicacionDto>? _ubicaciones;
  Object? _ubiError;
  bool _loadingUbi = true;

  Object? _loadError;
  bool _loadingExisting = false;

  String _prioridad = 'media';
  String? _ubicacionUuid;
  DateTime? _fecha;
  TimeOfDay? _hora;
  DateTime? _pausadoHasta;
  bool _completada = false;

  bool _submitting = false;
  String? _submitError;

  bool get _isEdit => widget.uuid != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loadingUbi = true;
      _ubiError = null;
      _loadingExisting = _isEdit;
      _loadError = null;
    });
    try {
      final ubiRepo = context.read<UbicacionLocalRepository>();
      final list = await ubiRepo.list();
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

    if (_isEdit) {
      try {
        final repo = context.read<NotaLocalRepository>();
        final n = await repo.getByUuid(widget.uuid!);
        if (!mounted) return;
        _applyExisting(n);
        setState(() {
          _loadingExisting = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _loadError = e;
          _loadingExisting = false;
        });
      }
    }
  }

  void _applyExisting(NotaDto n) {
    _tituloCtrl.text = n.titulo;
    _descCtrl.text = n.descripcion ?? '';
    _prioridad = n.prioridad;
    _ubicacionUuid = n.ubicacionUuid;
    _fecha = _parseDate(n.fecha);
    _hora = _parseTime(n.hora);
    _pausadoHasta = _parseDate(n.pausadoHasta);
    _completada = n.completada;
  }

  static DateTime? _parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  static TimeOfDay? _parseTime(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final parts = s.split(':');
      if (parts.length < 2) return null;
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickFecha() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _fecha ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (d != null) {
      setState(() => _fecha = d);
    }
  }

  Future<void> _pickHora() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _hora ?? TimeOfDay.now(),
    );
    if (t != null) {
      setState(() => _hora = t);
    }
  }

  Future<void> _pickPausado() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _pausadoHasta ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (d != null) {
      setState(() => _pausadoHasta = d);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final repo = context.read<NotaLocalRepository>();
      final titulo = _tituloCtrl.text.trim();
      final desc = _descCtrl.text.trim();
      final fechaStr = _fecha == null ? null : _fmtDate(_fecha!);
      final horaStr = _hora == null ? null : _fmtTime(_hora!);
      final pausadoStr = _pausadoHasta == null
          ? null
          : _fmtDate(_pausadoHasta!);

      if (_isEdit) {
        await repo.update(
          widget.uuid!,
          titulo: titulo,
          descripcion: desc.isEmpty ? null : desc,
          fecha: fechaStr,
          hora: horaStr,
          prioridad: _prioridad,
          ubicacionUuid: _ubicacionUuid,
          completada: _completada,
          pausadoHasta: pausadoStr,
        );
      } else {
        await repo.create(
          titulo: titulo,
          descripcion: desc.isEmpty ? null : desc,
          fecha: fechaStr,
          hora: horaStr,
          prioridad: _prioridad,
          ubicacionUuid: _ubicacionUuid,
        );
      }
      if (!mounted) return;
      if (widget.embedded) {
        widget.onSaved?.call();
      } else {
        context.pop(true);
      }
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
    final title = _isEdit ? 'Editar nota' : 'Nueva nota';
    final showBottomBar =
        !_loadingUbi &&
        _ubiError == null &&
        !_loadingExisting &&
        _loadError == null;

    if (widget.embedded) {
      final theme = Theme.of(context);
      return Material(
        color: theme.colorScheme.surface,
        child: Column(
          children: [
            Material(
              color: theme.colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: widget.onCancel,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(child: _buildBody()),
            if (showBottomBar) _buildBottomBar(),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _buildBody(),
      bottomNavigationBar: showBottomBar ? _buildBottomBar() : null,
    );
  }

  Widget _buildBody() {
    if (_loadingUbi || _loadingExisting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_ubiError != null) {
      return _buildError(
        'No se pudieron cargar las ubicaciones',
        _ubiError!,
        _loadAll,
      );
    }
    if (_loadError != null) {
      return _buildError('No se pudo cargar la nota', _loadError!, _loadAll);
    }
    return _buildForm();
  }

  Widget _buildError(String title, Object error, VoidCallback onRetry) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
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
              label: Text(_isEdit ? 'Guardar cambios' : 'Crear nota'),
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
          TextFormField(
            controller: _tituloCtrl,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Título *',
              prefixIcon: Icon(Icons.title),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Introduce un título';
              }
              if (v.length > 200) {
                return 'Máximo 200 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _descCtrl,
            maxLength: 2000,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Descripción',
              hintText: 'Detalles opcionales',
              prefixIcon: Icon(Icons.description_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _prioridad,
            decoration: const InputDecoration(
              labelText: 'Prioridad *',
              prefixIcon: Icon(Icons.flag_outlined),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'baja', child: Text('Baja')),
              DropdownMenuItem(value: 'media', child: Text('Media')),
              DropdownMenuItem(value: 'alta', child: Text('Alta')),
            ],
            onChanged: (v) => setState(() => _prioridad = v ?? 'media'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickFecha,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Fecha',
                      prefixIcon: const Icon(Icons.event_outlined),
                      border: const OutlineInputBorder(),
                      suffixIcon: _fecha != null
                          ? IconButton(
                              tooltip: 'Quitar',
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _fecha = null),
                            )
                          : null,
                    ),
                    child: Text(
                      _fecha == null ? 'Sin fecha' : _fmtDate(_fecha!),
                      style: _fecha == null
                          ? theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: _pickHora,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Hora',
                      prefixIcon: const Icon(Icons.access_time),
                      border: const OutlineInputBorder(),
                      suffixIcon: _hora != null
                          ? IconButton(
                              tooltip: 'Quitar',
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _hora = null),
                            )
                          : null,
                    ),
                    child: Text(
                      _hora == null ? 'Sin hora' : _fmtTime(_hora!),
                      style: _hora == null
                          ? theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            initialValue: _ubicacionUuid,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Ubicación',
              prefixIcon: Icon(Icons.place_outlined),
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('(Sin ubicación)'),
              ),
              ...ubicaciones.map(
                (u) => DropdownMenuItem<String?>(
                  value: u.uuid,
                  child: Text(
                    u.planta != null && u.planta!.isNotEmpty
                        ? '${u.nombre} · ${u.planta}'
                        : u.nombre,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _ubicacionUuid = v),
          ),
          if (_isEdit) ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickPausado,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Pausar notificaciones hasta',
                  prefixIcon: const Icon(Icons.pause_circle_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: _pausadoHasta != null
                      ? IconButton(
                          tooltip: 'Quitar',
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(() => _pausadoHasta = null),
                        )
                      : null,
                ),
                child: Text(
                  _pausadoHasta == null
                      ? 'Sin pausa'
                      : _fmtDate(_pausadoHasta!),
                  style: _pausadoHasta == null
                      ? theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        )
                      : theme.textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              title: const Text('Completada'),
              subtitle: const Text('Marcar como completada'),
              value: _completada,
              onChanged: (v) => setState(() => _completada = v),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ],
      ),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}
