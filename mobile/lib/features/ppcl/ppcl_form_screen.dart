import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/ppcl/ppcl_api.dart';
import '../../data/ppcl/ppcl_models.dart';

class PpclFormScreen extends StatefulWidget {
  final String slug;
  final String? uuid; // null = crear
  const PpclFormScreen({super.key, required this.slug, this.uuid});

  @override
  State<PpclFormScreen> createState() => _PpclFormScreenState();
}

class _PpclFormScreenState extends State<PpclFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final List<PpclFieldSpec> _fields;
  final Map<String, TextEditingController> _controllers = {};

  PpclRecordDto? _existing;
  Object? _error;
  bool _loading = false;
  bool _submitting = false;
  String? _submitError;

  bool get _isEdit => widget.uuid != null;

  @override
  void initState() {
    super.initState();
    _fields = ppclFieldsBySlug[widget.slug] ?? const [];
    for (final f in _fields) {
      _controllers[f.key] = TextEditingController();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!_isEdit) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<PpclApi>();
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
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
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
      final s = '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      setState(() => ctrl.text = s);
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
      final api = context.read<PpclApi>();
      final payload = _buildPayload();
      if (_isEdit) {
        await api.update(widget.slug, widget.uuid!, payload);
      } else {
        await api.create(widget.slug, payload);
      }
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
    final title = _isEdit ? 'Editar registro' : 'Nuevo registro';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _buildBody(),
      bottomNavigationBar:
          (_loading || _error != null) ? null : _buildBottomBar(),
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
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _load,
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
                    Icon(Icons.error_outline,
                        color: theme.colorScheme.onErrorContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: TextStyle(
                            color: theme.colorScheme.onErrorContainer),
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

  Widget _buildField(PpclFieldSpec f) {
    final label = f.required ? '${f.label} *' : f.label;
    final ctrl = _controllers[f.key]!;

    if (f.type == PpclFieldType.date) {
      return TextFormField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'yyyy-MM-dd',
          prefixIcon: const Icon(Icons.event_outlined),
          border: const OutlineInputBorder(),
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
      PpclFieldType.date => null, // no llega aquí
    };
    return TextFormField(
      controller: ctrl,
      keyboardType: f.type == PpclFieldType.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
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
}