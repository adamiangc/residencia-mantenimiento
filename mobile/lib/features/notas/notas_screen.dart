import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/notas/nota_local_repository.dart';
import '../../data/notas/nota_models.dart';

class NotasScreen extends StatefulWidget {
  final void Function(String uuid)? onSelectItem;
  final VoidCallback? onCreatePressed;
  final int refreshTrigger;

  const NotasScreen({
    super.key,
    this.onSelectItem,
    this.onCreatePressed,
    this.refreshTrigger = 0,
  });

  @override
  State<NotasScreen> createState() => _NotasScreenState();
}

class _NotasScreenState extends State<NotasScreen> {
  static const _pageSize = 20;

  static const _filtrosCompletada = <(String label, bool? value)>[
    ('Todas', null),
    ('Pendientes', false),
    ('Completadas', true),
  ];

  static const _filtrosPrioridad = <(String label, String? value)>[
    ('Todas', null),
    ('Alta', 'alta'),
    ('Media', 'media'),
    ('Baja', 'baja'),
  ];

  bool? _completadaFiltro;
  String? _prioridadFiltro;
  final List<NotaDto> _items = [];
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
  void didUpdateWidget(covariant NotasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      _loadFirst();
    }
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
      final repo = context.read<NotaLocalRepository>();
      final res = await repo.list(
        page: page,
        pageSize: _pageSize,
        completada: _completadaFiltro,
        prioridad: _prioridadFiltro,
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

  void _setCompletada(bool? v) {
    if (_completadaFiltro == v) return;
    setState(() => _completadaFiltro = v);
    _loadFirst();
  }

  void _setPrioridad(String? v) {
    if (_prioridadFiltro == v) return;
    setState(() => _prioridadFiltro = v);
    _loadFirst();
  }

  Future<void> _openCreate() async {
    if (widget.onCreatePressed != null) {
      widget.onCreatePressed!();
      return;
    }
    await context.push('/notas/new');
    if (mounted) _loadFirst();
  }

  Future<void> _openEdit(NotaDto item) async {
    if (widget.onSelectItem != null) {
      widget.onSelectItem!(item.uuid);
      return;
    }
    await context.push('/notas/${item.uuid}/edit');
    if (mounted) _loadFirst();
  }

  Future<void> _toggleCompletada(NotaDto item) async {
    try {
      final repo = context.read<NotaLocalRepository>();
      final updated = await repo.completar(item.uuid, !item.completada);
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((n) => n.uuid == item.uuid);
        if (idx != -1) {
          _items[idx] = updated;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No se pudo actualizar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notas de turno'),
        actions: [
          IconButton(
            tooltip: 'Recargar',
            onPressed: _loading ? null : _loadFirst,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nueva nota',
        onPressed: _openCreate,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _FiltroBar<bool?>(
            filtros: _filtrosCompletada,
            selected: _completadaFiltro,
            onChanged: _setCompletada,
          ),
          _FiltroBar<String?>(
            filtros: _filtrosPrioridad,
            selected: _prioridadFiltro,
            onChanged: _setPrioridad,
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
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: _items.length + 1,
        separatorBuilder: (_, i) => i == _items.length - 1
            ? const SizedBox.shrink()
            : const SizedBox(height: 8),
        itemBuilder: (context, i) {
          if (i == _items.length) {
            return _buildFooter();
          }
          final item = _items[i];
          return _NotaCard(
            item: item,
            onTap: () => _openEdit(item),
            onToggleCompletada: () => _toggleCompletada(item),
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
}

class _FiltroBar<T> extends StatelessWidget {
  final List<(String, T)> filtros;
  final T selected;
  final void Function(T) onChanged;

  const _FiltroBar({
    required this.filtros,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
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

class _NotaCard extends StatelessWidget {
  final NotaDto item;
  final VoidCallback? onTap;
  final VoidCallback? onToggleCompletada;

  const _NotaCard({required this.item, this.onTap, this.onToggleCompletada});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prioColor = _prioColor(item.prioridad, theme);
    final fechaHora = [
      if (item.fecha != null && item.fecha!.isNotEmpty) item.fecha!,
      if (item.hora != null && item.hora!.isNotEmpty) item.hora!,
    ].join(' · ');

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkResponse(
                    onTap: onToggleCompletada,
                    radius: 24,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        item.completada
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: item.completada
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.titulo,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: item.completada
                            ? TextDecoration.lineThrough
                            : null,
                        color: item.completada
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: prioColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: prioColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      item.prioridad.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: prioColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (item.descripcion != null &&
                  item.descripcion!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 32),
                  child: Text(
                    item.descripcion!,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (fechaHora.isNotEmpty || item.pausadoHasta != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 32),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      if (fechaHora.isNotEmpty)
                        _MetaChip(icon: Icons.event_outlined, text: fechaHora),
                      if (item.pausadoHasta != null &&
                          item.pausadoHasta!.isNotEmpty)
                        _MetaChip(
                          icon: Icons.pause_circle_outline,
                          text: 'Pausado hasta ${item.pausadoHasta!}',
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Color _prioColor(String prioridad, ThemeData theme) {
    switch (prioridad) {
      case 'alta':
        return theme.colorScheme.error;
      case 'media':
        return theme.colorScheme.tertiary;
      case 'baja':
        return theme.colorScheme.primary;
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
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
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
      child: SingleChildScrollView(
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
          Icon(
            Icons.sticky_note_2_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin notas',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Prueba con otro filtro',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
