import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/maintenance/maintenance_api.dart';
import '../../data/maintenance/maintenance_models.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  static const _pageSize = 20;

  static const _filtros = <(String label, String? value)>[
    ('Finalizados', 'Finalizado'),
    ('Rechazados', 'Rechazado'),
    ('Todos', null),
  ];

  String? _estadoFiltro = 'Finalizado';
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  final _tecnicoCtrl = TextEditingController();
  String _tecnico = '';

  final List<MantenimientoDto> _items = [];
  int _page = 1;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirst());
  }

  @override
  void dispose() {
    _tecnicoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFirst() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _items.clear();
      _hasMore = true;
    });
    await _loadPage(1);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    await _loadPage(_page + 1);
    if (mounted) setState(() => _loadingMore = false);
  }

  Future<void> _loadPage(int page) async {
    try {
      final api = context.read<MaintenanceApi>();
      final res = await api.list(
        page: page,
        pageSize: _pageSize,
        estado: _estadoFiltro,
        fechaInicio:
            _fechaInicio == null ? null : _fmtDate(_fechaInicio!),
        fechaFin: _fechaFin == null ? null : _fmtDate(_fechaFin!),
        tecnico: _tecnico.isEmpty ? null : _tecnico,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(res.items);
        _page = res.page;
        _total = res.total;
        _hasMore = res.hasMore;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _setEstado(String? estado) {
    if (_estadoFiltro == estado) return;
    setState(() => _estadoFiltro = estado);
    _loadFirst();
  }

  void _setTecnico() {
    setState(() => _tecnico = _tecnicoCtrl.text.trim());
    _loadFirst();
  }

  Future<void> _pickFechaInicio() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _fechaInicio ?? now.subtract(const Duration(days: 30)),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null && mounted) {
      setState(() => _fechaInicio = d);
      _loadFirst();
    }
  }

  Future<void> _pickFechaFin() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _fechaFin ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null && mounted) {
      setState(() => _fechaFin = d);
      _loadFirst();
    }
  }

  void _clearFechas() {
    setState(() {
      _fechaInicio = null;
      _fechaFin = null;
    });
    _loadFirst();
  }

  Future<void> _openDetail(MantenimientoDto item) async {
    await context.push('/maintenance/${item.uuid}');
    if (mounted) _loadFirst();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            onPressed: _loading ? null : _loadFirst,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _FiltrosEstado(
            filtros: _filtros,
            selected: _estadoFiltro,
            onChanged: _setEstado,
          ),
          _FiltrosFechaYTecnico(
            fechaInicio: _fechaInicio,
            fechaFin: _fechaFin,
            tecnicoCtrl: _tecnicoCtrl,
            onPickFechaInicio: _pickFechaInicio,
            onPickFechaFin: _pickFechaFin,
            onClearFechas: (_fechaInicio != null || _fechaFin != null)
                ? _clearFechas
                : null,
            onTecnicoSubmit: _setTecnico,
            onTecnicoClear: () {
              _tecnicoCtrl.clear();
              _setTecnico();
            },
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return _ErrorView(error: _error!, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      return _EmptyView(onRefresh: _loadFirst);
    }
    return RefreshIndicator(
      onRefresh: _loadFirst,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        itemCount: _items.length + 1,
        separatorBuilder: (_, i) => i == _items.length - 1
            ? const SizedBox.shrink()
            : const SizedBox(height: 8),
        itemBuilder: (context, i) {
          if (i == _items.length) return _buildFooter();
          final item = _items[i];
          return _HistorialCard(
            item: item,
            onTap: () => _openDetail(item),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: _loadMore,
            icon: const Icon(Icons.expand_more),
            label: Text('Cargar más ($_total en total)'),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          'Mostrando ${_items.length} de $_total',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _FiltrosEstado extends StatelessWidget {
  final List<(String, String?)> filtros;
  final String? selected;
  final void Function(String?) onChanged;

  const _FiltrosEstado({
    required this.filtros,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: filtros.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (label, value) = filtros[i];
          return FilterChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onChanged(value),
          );
        },
      ),
    );
  }
}

class _FiltrosFechaYTecnico extends StatelessWidget {
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final TextEditingController tecnicoCtrl;
  final VoidCallback onPickFechaInicio;
  final VoidCallback onPickFechaFin;
  final VoidCallback? onClearFechas;
  final VoidCallback onTecnicoSubmit;
  final VoidCallback onTecnicoClear;

  const _FiltrosFechaYTecnico({
    required this.fechaInicio,
    required this.fechaFin,
    required this.tecnicoCtrl,
    required this.onPickFechaInicio,
    required this.onPickFechaFin,
    required this.onClearFechas,
    required this.onTecnicoSubmit,
    required this.onTecnicoClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickFechaInicio,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    fechaInicio == null
                        ? 'Desde'
                        : _fmtDate(fechaInicio!),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickFechaFin,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    fechaFin == null ? 'Hasta' : _fmtDate(fechaFin!),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              if (onClearFechas != null)
                IconButton(
                  tooltip: 'Quitar fechas',
                  onPressed: onClearFechas,
                  icon: const Icon(Icons.clear),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: tecnicoCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onTecnicoSubmit(),
            decoration: InputDecoration(
              hintText: 'Buscar por técnico…',
              prefixIcon: const Icon(Icons.person_outline),
              suffixIcon: IconButton(
                tooltip: 'Buscar',
                icon: const Icon(Icons.search),
                onPressed: onTecnicoSubmit,
              ),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.year}';
}

class _HistorialCard extends StatelessWidget {
  final MantenimientoDto item;
  final VoidCallback? onTap;
  const _HistorialCard({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final estadoColor = _estadoColor(item.estado, theme);
    final fecha = item.fechaProgramada ?? item.fecha;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (item.urgente) ...[
                    Icon(Icons.priority_high,
                        color: theme.colorScheme.error, size: 18),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      item.descripcion,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: estadoColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: estadoColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      item.estado,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: estadoColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (item.tecnico != null && item.tecnico!.isNotEmpty)
                    _MetaChip(
                        icon: Icons.person_outline, text: item.tecnico!),
                  if (fecha != null && fecha.isNotEmpty)
                    _MetaChip(icon: Icons.event_outlined, text: fecha),
                  if (item.motivoRechazo != null &&
                      item.motivoRechazo!.isNotEmpty)
                    _MetaChip(
                        icon: Icons.block, text: item.motivoRechazo!),
                ],
              ),
            ],
          ),
        ),
      ),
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
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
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
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final Future<void> Function() onRefresh;
  const _EmptyView({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          Icon(Icons.history, size: 64,
              color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin resultados',
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Prueba con otro filtro',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}