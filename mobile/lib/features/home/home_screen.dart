import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/avisos/aviso_controller.dart';
import '../../data/auth/auth_service.dart';
import '../../data/dashboard/dashboard_local_repository.dart';
import '../../data/dashboard/dashboard_models.dart';
import '../../data/sync/sync_controller.dart';
import '../../shared/widgets/async_view.dart';
import '../../shared/widgets/sync_progress_dialog.dart';
import 'widgets/aviso_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardData? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    debugPrint('[HOME] _load INICIO');
    setState(() {
      _loading = true;
      _error = null;
    });
    if (mounted) {
      debugPrint('[HOME] lanzando AvisoController.load');
      context.read<AvisoController>().load().catchError((e) {
        debugPrint('[HOME] AvisoController ERROR: $e');
      });
    }
    try {
      final repo = context.read<DashboardLocalRepository>();
      debugPrint('[HOME] llamando DashboardLocalRepository.fetch');
      final data = await repo.fetch();
      debugPrint(
        '[HOME] fetch OK: mants=${data.mantenimientos.total} recs=${data.recordatorios.activos}',
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      debugPrint('[HOME] _load FIN');
    } catch (e, st) {
      debugPrint('[HOME] fetch ERROR: $e\n$st');
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _runSync() async {
    final ctrl = context.read<SyncController>();
    if (ctrl.syncing) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const SyncProgressDialog(),
    );
    final result = await ctrl.sync();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    final messenger = ScaffoldMessenger.of(context);
    if (result != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Sincronizado · ${result.appliedServerChanges} cambios servidor · '
            '${result.pushedChanges} enviados · ${result.conflicts} conflictos',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text('No se pudo sincronizar: ${ctrl.lastError ?? "error"}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final sync = context.watch<SyncController>();
    final nombre = auth.user?.nombre ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inicio'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar',
            onPressed: sync.syncing ? null : _runSync,
            icon: sync.syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
          ),
          IconButton(
            tooltip: 'Recargar',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          const AvisoBanner(),
          Expanded(
            child: AsyncView<DashboardData>(
              loading: _loading,
              error: _error,
              data: _data,
              onRefresh: _load,
              onRetry: _load,
              builder: (data) => _DashboardContent(nombre: nombre, data: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final String nombre;
  final DashboardData data;
  const _DashboardContent({required this.nombre, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = data.mantenimientos;
    final inv = data.inventario;
    final rec = data.recordatorios;
    final ppcl = data.ppcl;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _fechaBonita(DateTime.now()),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),

        _SectionHeader(title: 'Mantenimientos'),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.pending_actions,
                label: 'Pendientes',
                value: m.pendientes,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                icon: Icons.play_circle_outline,
                label: 'En curso',
                value: m.enCurso,
                color: theme.colorScheme.tertiary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                icon: Icons.check_circle_outline,
                label: 'Finalizados',
                value: m.finalizados,
                color: theme.colorScheme.secondary,
              ),
            ),
          ],
        ),
        if (m.urgentes > 0 || m.vencidos > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              if (m.urgentes > 0)
                Expanded(
                  child: _AlertChip(
                    icon: Icons.priority_high,
                    text: '${m.urgentes} urgente${m.urgentes == 1 ? '' : 's'}',
                    color: theme.colorScheme.error,
                  ),
                ),
              if (m.urgentes > 0 && m.vencidos > 0) const SizedBox(width: 8),
              if (m.vencidos > 0)
                Expanded(
                  child: _AlertChip(
                    icon: Icons.schedule,
                    text: '${m.vencidos} vencido${m.vencidos == 1 ? '' : 's'}',
                    color: theme.colorScheme.error,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (m.proximos.isEmpty)
          _EmptyTile(text: 'Sin mantenimientos próximos')
        else
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < m.proximos.length; i++) ...[
                  _MantenimientoTile(item: m.proximos[i]),
                  if (i < m.proximos.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),

        const SizedBox(height: 20),
        _SectionHeader(title: 'Inventario'),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.inventory_2_outlined,
                label: 'Productos bajo mín.',
                value: inv.productosBajoMinimo,
                color: inv.productosBajoMinimo > 0
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                icon: Icons.build_outlined,
                label: 'Repuestos bajo mín.',
                value: inv.repuestosBajoMinimo,
                color: inv.repuestosBajoMinimo > 0
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        if (inv.alertas.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < inv.alertas.length; i++) ...[
                  ListTile(
                    leading: Icon(
                      inv.alertas[i].tipo == 'Repuesto'
                          ? Icons.build_circle_outlined
                          : Icons.inventory_2_outlined,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(inv.alertas[i].descripcion),
                    subtitle: Text(
                      '${inv.alertas[i].codigo} · ${inv.alertas[i].tipo}',
                    ),
                    trailing: Text(
                      '${inv.alertas[i].stock}/${inv.alertas[i].minimo}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (i < inv.alertas.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),
        // --- Sección Recordatorios: clickable → /recordatorios ---
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.push('/recordatorios'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recordatorios',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.notifications_active_outlined,
                        label: 'Activos',
                        value: rec.activos,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.event_outlined,
                        label: 'Próximos 7 días',
                        value: rec.proximos7Dias,
                        color: rec.proximos7Dias > 0
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),
        _QuickAccessTile(
          icon: Icons.sticky_note_2_outlined,
          title: 'Notas de turno',
          subtitle: 'Ver, crear y completar notas',
          onTap: () => context.push('/notas'),
        ),

        const SizedBox(height: 20),
        _QuickAccessTile(
          icon: Icons.history,
          title: 'Historial',
          subtitle: 'Mantenimientos finalizados y rechazados',
          onTap: () => context.push('/historial'),
        ),

        const SizedBox(height: 20),
        _SectionHeader(title: 'PPCL · ${ppcl.mes}'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.water_drop_outlined),
                title: const Text('Registros del mes'),
                trailing: Text(
                  '${ppcl.totalRegistros}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (ppcl.porTabla.isNotEmpty) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final e in ppcl.porTabla.entries)
                        _Badge(
                          label: '${_shortTabla(e.key)}: ${e.value}',
                          bg: e.value > 0
                              ? theme.colorScheme.secondaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          fg: e.value > 0
                              ? theme.colorScheme.onSecondaryContainer
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),
        Center(
          child: Text(
            'Actualizado: ${_horaBonita(data.generadoUtc)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  static String _fechaBonita(DateTime d) {
    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${d.day} ${meses[d.month - 1]} ${d.year}';
  }

  static String _horaBonita(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      return '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  static String _shortTabla(String key) {
    if (key.startsWith('Ppcl') && key.length > 4) {
      return key.substring(4);
    }
    return key;
  }
}

class _MantenimientoTile extends StatelessWidget {
  final MantenimientoResumen item;
  const _MantenimientoTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        item.urgente ? Icons.priority_high : Icons.build_outlined,
        color: item.urgente ? theme.colorScheme.error : null,
      ),
      title: Text(
        item.descripcion,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          if (item.ubicacionNombre != null) item.ubicacionNombre!,
          if (item.fechaProgramada != null) item.fechaProgramada!,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _Badge(
        label: item.estado,
        bg: item.urgente
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.primaryContainer,
        fg: item.urgente
            ? theme.colorScheme.onErrorContainer
            : theme.colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _AlertChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Badge({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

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

class _QuickAccessTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickAccessTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _EmptyTile extends StatelessWidget {
  final String text;
  const _EmptyTile({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.inbox_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
