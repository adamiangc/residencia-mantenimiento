import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth/auth_service.dart';
//import '../../data/maintenance/maintenance_api.dart';
import '../../data/maintenance/maintenance_local_repository.dart';
import '../../data/maintenance/maintenance_models.dart';
import '../../shared/widgets/async_view.dart';

class MaintenanceDetailScreen extends StatefulWidget {
  final String uuid;
  final bool embedded;

  const MaintenanceDetailScreen({
    super.key,
    required this.uuid,
    this.embedded = false,
  });

  @override
  State<MaintenanceDetailScreen> createState() =>
      _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState extends State<MaintenanceDetailScreen> {
  MantenimientoDto? _data;
  Object? _error;
  bool _loading = true;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant MaintenanceDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uuid != widget.uuid) {
      _data = null;
      _error = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // final api = context.read<MaintenanceApi>();
      final api = context.read<MaintenanceLocalRepository>();
      final item = await api.getByUuid(widget.uuid);
      if (!mounted) return;
      setState(() {
        _data = item;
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

  Future<void> _finalizar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar mantenimiento'),
        content: const Text(
          '¿Marcar este mantenimiento como finalizado? Esta acción no se '
          'puede deshacer desde la app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _actionLoading = true);
    try {
      // final api = context.read<MaintenanceApi>();
      final api = context.read<MaintenanceLocalRepository>();
      final updated = await api.finalizar(widget.uuid);
      if (!mounted) return;
      setState(() {
        _data = updated;
        _actionLoading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Mantenimiento finalizado')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionLoading = false);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text('No se pudo finalizar: $e')));
    }
  }

  Future<void> _rechazar() async {
    final ctrl = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar mantenimiento'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Motivo del rechazo',
            hintText: 'Explica brevemente por qué se rechaza',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final t = ctrl.text.trim();
              if (t.isEmpty) return;
              Navigator.pop(ctx, t);
            },
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    if (motivo == null || motivo.isEmpty || !mounted) return;

    setState(() => _actionLoading = true);
    try {
      // final api = context.read<MaintenanceApi>();
      final api = context.read<MaintenanceLocalRepository>();
      final updated = await api.rechazar(widget.uuid, motivo);
      if (!mounted) return;
      setState(() {
        _data = updated;
        _actionLoading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text('Mantenimiento rechazado')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionLoading = false);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text('No se pudo rechazar: $e')));
    }
  }

  Future<void> _editar() async {
    await context.push('/maintenance/${widget.uuid}/edit');
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final rol = auth.user?.rol ?? '';
    final puedeActuar = rol == 'Administrador' || rol == 'Tecnico';
    final estado = _data?.estado;
    final activo = estado == 'Pendiente' || estado == 'EnCurso';
    final mostrarAcciones = puedeActuar && activo && _data != null;

    if (widget.embedded) {
      return _buildEmbedded(
        puedeActuar: puedeActuar,
        activo: activo,
        mostrarAcciones: mostrarAcciones,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          if (puedeActuar && activo && _data != null)
            IconButton(
              tooltip: 'Editar',
              onPressed: _actionLoading ? null : _editar,
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            tooltip: 'Recargar',
            onPressed: _loading || _actionLoading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<MantenimientoDto>(
        loading: _loading,
        error: _error,
        data: _data,
        onRetry: _load,
        builder: (data) => _DetailContent(item: data),
      ),
      bottomNavigationBar: mostrarAcciones ? _buildActionBar(context) : null,
    );
  }

  Widget _buildEmbedded({
    required bool puedeActuar,
    required bool activo,
    required bool mostrarAcciones,
  }) {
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
                      _data?.descripcion ?? 'Detalle',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (puedeActuar && activo && _data != null)
                    IconButton(
                      tooltip: 'Editar',
                      onPressed: _actionLoading ? null : _editar,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  IconButton(
                    tooltip: 'Recargar',
                    onPressed: _loading || _actionLoading ? null : _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: AsyncView<MantenimientoDto>(
              loading: _loading,
              error: _error,
              data: _data,
              onRetry: _load,
              builder: (data) => _DetailContent(item: data),
            ),
          ),
          if (mostrarAcciones) _buildActionBar(context),
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _actionLoading ? null : _rechazar,
                icon: const Icon(Icons.block),
                label: const Text('Rechazar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _actionLoading ? null : _finalizar,
                icon: _actionLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: const Text('Finalizar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  final MantenimientoDto item;
  const _DetailContent({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final estadoColor = _estadoColor(item.estado, theme);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.urgente) ...[
              Icon(
                Icons.priority_high,
                color: theme.colorScheme.error,
                size: 28,
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                item.descripcion,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: estadoColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: estadoColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                item.estado,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: estadoColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (item.urgente) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Urgente',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),

        _Section(title: 'Información'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _Row(
                icon: Icons.category_outlined,
                label: 'Tipo',
                value: item.tipo.isEmpty ? '—' : item.tipo,
              ),
              if (item.categoria != null && item.categoria!.isNotEmpty)
                _Row(
                  icon: Icons.label_outline,
                  label: 'Categoría',
                  value: item.categoria!,
                ),
              _Row(
                icon: Icons.person_outline,
                label: 'Técnico',
                value: (item.tecnico == null || item.tecnico!.isEmpty)
                    ? '—'
                    : item.tecnico!,
              ),
              _Row(
                icon: Icons.place_outlined,
                label: 'Ubicación',
                value: _shortUuid(item.ubicacionUuid),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        _Section(title: 'Fechas'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _Row(
                icon: Icons.event_outlined,
                label: 'Programada',
                value: _dateOrDash(item.fechaProgramada),
              ),
              _Row(
                icon: Icons.event_available_outlined,
                label: 'Fecha',
                value: _dateOrDash(item.fecha),
              ),
              _Row(
                icon: Icons.create_outlined,
                label: 'Creación',
                value: _dateOrDash(item.fechaCreacion),
              ),
              _Row(
                icon: Icons.update_outlined,
                label: 'Modificación',
                value: _dateOrDash(item.fechaModificacion),
              ),
            ],
          ),
        ),

        if (item.motivoRechazo != null && item.motivoRechazo!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Section(title: 'Rechazo'),
          Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.block, color: theme.colorScheme.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Motivo',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.motivoRechazo!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        if (item.finalizadoDesde != null &&
            item.finalizadoDesde!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Section(title: 'Finalización'),
          Card(
            margin: EdgeInsets.zero,
            child: _Row(
              icon: Icons.check_circle_outline,
              label: 'Finalizado desde',
              value: item.finalizadoDesde!,
            ),
          ),
        ],

        if (item.pausadoHasta != null && item.pausadoHasta!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Section(title: 'Pausa'),
          Card(
            margin: EdgeInsets.zero,
            child: _Row(
              icon: Icons.pause_circle_outline,
              label: 'Pausado hasta',
              value: item.pausadoHasta!,
            ),
          ),
        ],

        const SizedBox(height: 16),
        _Section(title: 'Detalles técnicos'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _Row(
                icon: Icons.fingerprint,
                label: 'UUID',
                value: item.uuid,
                mono: true,
              ),
              if (item.recordatorioUuid != null &&
                  item.recordatorioUuid!.isNotEmpty)
                _Row(
                  icon: Icons.notifications_outlined,
                  label: 'Recordatorio',
                  value: _shortUuid(item.recordatorioUuid!),
                  mono: true,
                ),
            ],
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  static Color _estadoColor(String estado, ThemeData theme) {
    switch (estado) {
      case 'Pendiente':
        return theme.colorScheme.primary;
      case 'EnCurso':
        return theme.colorScheme.tertiary;
      case 'Finalizado':
        return theme.colorScheme.secondary;
      case 'Rechazado':
        return theme.colorScheme.error;
      default:
        return theme.colorScheme.onSurfaceVariant;
    }
  }

  static String _shortUuid(String uuid) {
    if (uuid.length <= 8) return uuid;
    return '…${uuid.substring(uuid.length - 8)}';
  }

  static String _dateOrDash(String? v) {
    if (v == null || v.isEmpty) return '—';
    return v;
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool mono;
  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: mono
                      ? theme.textTheme.bodyMedium?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        )
                      : theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
