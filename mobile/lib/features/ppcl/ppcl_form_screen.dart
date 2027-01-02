import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/ppcl/ppcl_local_repository.dart';
import '../../data/ppcl/ppcl_models.dart';
import '../../data/ppcl/ppcl_semaforo.dart';
import '../../data/puntos_muestreo/punto_muestreo_local_repository.dart';
import '../../data/puntos_muestreo/punto_muestreo_models.dart';

class PpclFormScreen extends StatefulWidget {
  final String slug;
  final String? uuid;
  final bool embedded;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;

  const PpclFormScreen({
    super.key,
    required this.slug,
    this.uuid,
    this.embedded = false,
    this.onSaved,
    this.onCancel,
  });

  @override
  State<PpclFormScreen> createState() => _PpclFormScreenState();
}

class _PpclFormScreenState extends State<PpclFormScreen> {
  static const _autoSaveDelay = Duration(seconds: 8);

  final _formKey = GlobalKey<FormState>();
  late final List<PpclFieldSpec> _fields;
  final Map<String, TextEditingController> _controllers = {};

  PpclRecordDto? _existing;
  Object? _error;
  bool _loading = false;
  bool _submitting = false;
  bool _saving = false;
  bool _dirty = false;
  DateTime? _lastSavedAt;
  Timer? _autoSaveTimer;
  String? _submitError;

  List<PuntoMuestreoDto>? _puntosMuestreo;
  Object? _puntosError;

  bool get _isEdit => widget.uuid != null;

  bool get _needsPuntosMuestreo =>
      _fields.any((f) => f.optionsKey == 'puntos-muestreo');

  @override
  void initState() {
    super.initState();
    _fields = ppclFieldsBySlug[widget.slug] ?? const [];
    for (final f in _fields) {
      _controllers[f.key] = TextEditingController();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAll() async {
    if (_needsPuntosMuestreo) {
      try {
        final api = context.read<PuntoMuestreoLocalRepository>();
        final items = await api.list();
        if (!mounted) return;
        setState(() {
          _puntosMuestreo = items;
          _puntosError = null;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _puntosError = e;
        });
      }
    }

    if (!_isEdit) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<PpclLocalRepository>();
      final r = await api.getByUuid(widget.slug, widget.uuid!);
      if (!mounted) return;
      for (final f in _fields) {
        final v = r.datos[f.key];
        if (v != null) {
          _controllers[f.key]!.text = v.toString();
        }
      }
      setState(() {
        _existing = r;
        _loading = false;
        _dirty = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onFieldChanged() {
    setState(() {});
    if (!_isEdit) return;
    _dirty = true;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(_autoSaveDelay, () {
      if (mounted && _dirty && !_submitting && _canAutoSave()) {
        _autoSave();
      }
    });
  }

  bool _canAutoSave() {
    for (final f in _fields) {
      final v = _controllers[f.key]!.text.trim();
      if (f.required && v.isEmpty) return false;
      if (v.isNotEmpty &&
          f.type == PpclFieldType.number &&
          num.tryParse(v) == null) {
        return false;
      }
      if (v.isNotEmpty &&
          f.type == PpclFieldType.date &&
          (v.length != 10 || DateTime.tryParse(v) == null)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _autoSave() async {
    if (_submitting || _saving) return;
    setState(() => _saving = true);
    try {
      final api = context.read<PpclLocalRepository>();
      await api.update(widget.slug, widget.uuid!, _buildPayload());
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _saving = false;
        _lastSavedAt = DateTime.now();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  Future<void> _pickDate(PpclFieldSpec f) async {
    final ctrl = _controllers[f.key]!;
    final current = DateTime.tryParse(ctrl.text);
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (d != null && mounted) {
      final s =
          '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      ctrl.text = s;
      _onFieldChanged();
    }
  }

  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{};
    if (_existing != null) {
      payload.addAll(_existing!.datos);
    }
    for (final f in _fields) {
      final v = _controllers[f.key]!.text.trim();
      if (v.isEmpty) {
        payload.remove(f.key);
      } else if (f.type == PpclFieldType.number) {
        payload[f.key] = num.tryParse(v) ?? v;
      } else {
        payload[f.key] = v;
      }
    }
    final fecha = payload['Fecha']?.toString();
    if (fecha != null && fecha.length >= 7) {
      payload['Mes'] = fecha.substring(0, 7);
    }
    return payload;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final api = context.read<PpclLocalRepository>();
      final payload = _buildPayload();
      if (_isEdit) {
        await api.update(widget.slug, widget.uuid!, payload);
      } else {
        await api.create(widget.slug, payload);
      }
      if (!mounted) return;
      if (widget.embedded && widget.onSaved != null) {
        widget.onSaved!();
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

  Widget _saveIndicator() {
    if (_saving) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 6),
            Text('Guardando…', style: TextStyle(fontSize: 12)),
          ],
        ),
      );
    }
    if (_dirty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Text(
          'Sin guardar',
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
        ),
      );
    }
    if (_lastSavedAt != null) {
      final h = _lastSavedAt!.hour.toString().padLeft(2, '0');
      final m = _lastSavedAt!.minute.toString().padLeft(2, '0');
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Text('Guardado $h:$m', style: const TextStyle(fontSize: 12)),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Editar registro' : 'Nuevo registro';

    if (widget.embedded) {
      final theme = Theme.of(context);
      return Material(
        color: theme.colorScheme.surface,
        child: Column(
          children: [
            Material(
              color: theme.colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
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
                    if (_isEdit) _saveIndicator(),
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
            if (!(_loading || _error != null)) _buildBottomBar(),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_isEdit)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _saveIndicator(),
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: (_loading || _error != null)
          ? null
          : _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _buildError(_error!);
    }
    return _buildForm();
  }

  Widget _buildError(Object error) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text('No se pudo cargar', style: theme.textTheme.titleMedium),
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
              onPressed: _loadAll,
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
      top: false,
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
              label: Text(_isEdit ? 'Guardar cambios' : 'Crear registro'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    if (_fields.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Esta tabla no tiene campos definidos.'),
        ),
      );
    }
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          for (final f in _fields) ...[
            _buildField(f),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  SemaforoEstado? _semaforo(PpclFieldSpec f) {
    final v = _controllers[f.key]!.text.trim();
    if (v.isEmpty) return null;
    final numVal = num.tryParse(v);
    if (numVal == null) return null;
    return evaluarSemaforo(widget.slug, f.key, numVal);
  }

  Widget _buildField(PpclFieldSpec f) {
    final label = f.required ? '${f.label} *' : f.label;
    final ctrl = _controllers[f.key]!;

    if (f.type == PpclFieldType.dropdown) {
      return _buildDropdownField(f, label, ctrl);
    }

    final s = _semaforo(f);
    final helperText = switch (s) {
      null => null,
      SemaforoEstado.ok => 'OK',
      SemaforoEstado.fueraDeRango => 'Fuera de rango',
    };
    final helperColor = switch (s) {
      null => null,
      SemaforoEstado.ok => Colors.green.shade700,
      SemaforoEstado.fueraDeRango => Colors.red.shade700,
    };

    if (f.type == PpclFieldType.date) {
      return TextFormField(
        controller: ctrl,
        onChanged: (_) => _onFieldChanged(),
        decoration: InputDecoration(
          labelText: label,
          hintText: 'yyyy-MM-dd',
          prefixIcon: const Icon(Icons.event_outlined),
          border: const OutlineInputBorder(),
          helperText: helperText,
          helperStyle: helperColor == null
              ? null
              : TextStyle(color: helperColor),
          suffixIcon: IconButton(
            tooltip: 'Elegir fecha',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => _pickDate(f),
          ),
        ),
        validator: (v) {
          final s = v?.trim() ?? '';
          if (s.isEmpty) {
            return f.required ? '${f.label} es obligatorio' : null;
          }
          if (s.length != 10 || DateTime.tryParse(s) == null) {
            return 'Formato: yyyy-MM-dd';
          }
          return null;
        },
      );
    }

    final hint = switch (f.type) {
      PpclFieldType.number => 'Número',
      PpclFieldType.text => null,
      PpclFieldType.date => null,
      PpclFieldType.dropdown => null,
    };
    return TextFormField(
      controller: ctrl,
      onChanged: (_) => _onFieldChanged(),
      keyboardType: f.type == PpclFieldType.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        helperText: helperText,
        helperStyle: helperColor == null ? null : TextStyle(color: helperColor),
      ),
      validator: (v) {
        final s = v?.trim() ?? '';
        if (s.isEmpty) {
          return f.required ? '${f.label} es obligatorio' : null;
        }
        if (f.type == PpclFieldType.number) {
          if (num.tryParse(s) == null) return 'Número inválido';
        }
        return null;
      },
    );
  }

  Widget _buildDropdownField(
    PpclFieldSpec f,
    String label,
    TextEditingController ctrl,
  ) {
    final puntos = _puntosMuestreo;
    if (f.optionsKey == 'puntos-muestreo' && puntos == null) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          errorText: _puntosError == null
              ? null
              : 'No se pudieron cargar los puntos de muestreo',
        ),
        child: _puntosError == null
            ? const SizedBox(
                height: 20,
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            : Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _puntosMuestreo = null;
                      _puntosError = null;
                    });
                    _loadAll();
                  },
                  child: const Text('Reintentar'),
                ),
              ),
      );
    }

    final items = (puntos ?? const <PuntoMuestreoDto>[])
        .map(
          (p) => DropdownMenuItem<String>(
            value: p.uuid,
            child: Text(p.nombre, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList();

    final currentVal = ctrl.text.trim();
    if (currentVal.isNotEmpty && !items.any((i) => i.value == currentVal)) {
      items.insert(
        0,
        DropdownMenuItem<String>(
          value: currentVal,
          child: Text(
            '(desconocido) $currentVal',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: currentVal.isEmpty ? null : currentVal,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.place_outlined),
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: (v) {
        ctrl.text = v ?? '';
        _onFieldChanged();
      },
      validator: (v) {
        if (f.required && (v == null || v.isEmpty)) {
          return '${f.label} es obligatorio';
        }
        return null;
      },
    );
  }
}
