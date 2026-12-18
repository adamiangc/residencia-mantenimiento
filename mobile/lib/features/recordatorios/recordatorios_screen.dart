import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/maintenance/maintenance_models.dart';
import '../../data/recordatorios/recordatorio_api.dart';
import '../../data/recordatorios/recordatorio_models.dart';

class RecordatoriosScreen extends StatefulWidget {
  const RecordatoriosScreen({super.key});

  @override
  State<RecordatoriosScreen> createState() => _RecordatoriosScreenState();
}

class _RecordatoriosScreenState extends State<RecordatoriosScreen> {
  static const _pageSize = 20;

  static const _filtros = <(String label, bool? value)>[
    ('Activos', true),
    ('Todos', null),
    ('Inactivos', false),
  ];

  bool? _activoFiltro = true;
  final List<RecordatorioDto> _items = [];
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
    if (mounted) {
      setState(() => _loadingMore = false);
    }
  }

  Future<void> _loadPage(int page) async {
    try {
      final api = context.read<RecordatorioApi>();
      final res = await api.list(
        page: page,
        pageSize: _pageSize,
        activo: _activoFiltro,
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

  void _setFiltro(bool? activo) {
    if (_activoFiltro == activo) return;
    setState(() => _activoFiltro = activo);
    _loadFirst();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recordatorios'),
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
          _FiltrosBar(
            filtros: _filtros,
            selected: _activoFiltro,
            onChanged: _setFiltro,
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
          if (i == _items.length) {
            return _buildFooter();
          }
          return _RecordatorioCard(item: _items[i]);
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
}

class _FiltrosBar extends StatelessWidget {
  final List<(String, bool?)> filtros;
  final bool? selected;
  final void Function(bool?) onChanged;

  const _FiltrosBar({
    required this.filtros,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

class _RecordatorioCard extends StatelessWidget {
  final RecordatorioDto item;
  const _RecordatorioCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vencido = _isVencido(item.fecha);
    final fechaColor = vencido
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  item.activo
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: item.activo
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (item.descripcion == null || item.descripcion!.isEmpty)
                        ? '(Sin descripción)'
                        : item.descripcion!,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!item.activo)
                  _Badge(
                    label: 'Inactivo',
                    bg: theme.colorScheme.surfaceContainerHighest,
                    fg: theme.colorScheme.onSurfaceVariant,
                  )
                else if (vencido)
                  _Badge(
                    label: 'Vencido',
                    bg: theme.colorScheme.errorContainer,
                    fg: theme.colorScheme.onErrorContainer,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (item.fecha != null && item.fecha!.isNotEmpty)
                  _MetaChip(
                    icon: Icons.event_outlined,
                    text: item.fecha!,
                    color: fechaColor,
                  ),
                if (item.periodicidad != null && item.periodicidad!.isNotEmpty)
                  _MetaChip(
                    icon: Icons.repeat,
                    text: item.periodicidad!,
                  ),
                if (item.tipo != null && item.tipo!.isNotEmpty)
                  _MetaChip(
                    icon: Icons.category_outlined,
                    text: item.tipo!,
                  ),
                if (item.pausadoHasta != null &&
                    item.pausadoHasta!.isNotEmpty)
                  _MetaChip(
                    icon: Icons.pause_circle_outline,
                    text: 'Pausado hasta ${item.pausadoHasta!}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _isVencido(String? fecha) {
    if (fecha == null || fecha.isEmpty) return false;
    try {
      final d = DateTime.parse(fecha);
      return d.isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;
  const _MetaChip({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(text, style: theme.textTheme.bodySmall?.copyWith(color: c)),
      ],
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
          const SizedBox(height: 120),
          Icon(Icons.inbox_outlined,
              size: 64, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin recordatorios',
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