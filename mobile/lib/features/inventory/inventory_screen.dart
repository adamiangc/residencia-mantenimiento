import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/inventory/inventory_local_repository.dart';
import '../../data/inventory/inventory_models.dart';
import '../../data/maintenance/maintenance_models.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Inventario'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Productos'),
              Tab(icon: Icon(Icons.build_outlined), text: 'Repuestos'),
            ],
          ),
        ),
        body: const TabBarView(children: [_ProductosTab(), _RepuestosTab()]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tabs: cada uno delega en un _InventoryList genérico con su fetcher
// ---------------------------------------------------------------------------

class _ProductosTab extends StatelessWidget {
  const _ProductosTab();

  @override
  Widget build(BuildContext context) {
    return _InventoryList<ProductoDto>(
      fetcher: (page, bajoMinimo, search) async {
        final api = context.read<InventoryLocalRepository>();
        return api.listProductos(
          page: page,
          bajoMinimo: bajoMinimo,
          search: search,
        );
      },
      itemBuilder: (p) => _InventoryCard(
        codigo: p.codigo,
        titulo: p.descripcion,
        stock: p.stock,
        minimo: p.minimo,
        bajoMinimo: p.bajoMinimo,
        icon: Icons.inventory_2_outlined,
      ),
    );
  }
}

class _RepuestosTab extends StatelessWidget {
  const _RepuestosTab();

  @override
  Widget build(BuildContext context) {
    return _InventoryList<RepuestoDto>(
      fetcher: (page, bajoMinimo, search) async {
        final api = context.read<InventoryLocalRepository>();
        return api.listRepuestos(
          page: page,
          bajoMinimo: bajoMinimo,
          search: search,
        );
      },
      itemBuilder: (r) => _InventoryCard(
        codigo: r.codigo,
        titulo: r.nombre,
        stock: r.stock,
        minimo: r.minimo,
        bajoMinimo: r.bajoMinimo,
        icon: Icons.build_outlined,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lista genérica con búsqueda + filtro bajo mínimo + paginación
// ---------------------------------------------------------------------------

typedef _Fetcher<T> = Future<PagedResult<T>> Function(
  int page,
  bool? bajoMinimo,
  String? search,
);

class _InventoryList<T> extends StatefulWidget {
  final _Fetcher<T> fetcher;
  final Widget Function(T item) itemBuilder;

  const _InventoryList({required this.fetcher, required this.itemBuilder});

  @override
  State<_InventoryList<T>> createState() => _InventoryListState<T>();
}

class _InventoryListState<T> extends State<_InventoryList<T>> {
  final List<T> _items = [];
  int _page = 1;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  bool _soloBajoMinimo = false;
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirst());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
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
      final res = await widget.fetcher(
        page,
        _soloBajoMinimo ? true : null,
        _search.trim().isEmpty ? null : _search.trim(),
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

  void _setBajoMinimo(bool v) {
    if (_soloBajoMinimo == v) return;
    setState(() => _soloBajoMinimo = v);
    _loadFirst();
  }

  void _applySearch() {
    if (!mounted) return;
    setState(() => _search = _searchCtrl.text);
    _loadFirst();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SearchBar(
          controller: _searchCtrl,
          onSubmit: _applySearch,
          onClear: () {
            _searchCtrl.clear();
            _applySearch();
          },
        ),
        _FiltrosRow(
          soloBajoMinimo: _soloBajoMinimo,
          onChanged: _setBajoMinimo,
          total: _total,
          loaded: _items.length,
        ),
        Expanded(child: _buildBody()),
      ],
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
          if (i == _items.length) return _buildFooter();
          return widget.itemBuilder(_items[i]);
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
    return const SizedBox(height: 16);
  }
}

// ---------------------------------------------------------------------------
// Widgets de UI
// ---------------------------------------------------------------------------

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final VoidCallback onClear;
  const _SearchBar({
    required this.controller,
    required this.onSubmit,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => onSubmit(),
        decoration: InputDecoration(
          hintText: 'Buscar por código o nombre…',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Limpiar',
            icon: const Icon(Icons.clear),
            onPressed: onClear,
          ),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

class _FiltrosRow extends StatelessWidget {
  final bool soloBajoMinimo;
  final ValueChanged<bool> onChanged;
  final int total;
  final int loaded;

  const _FiltrosRow({
    required this.soloBajoMinimo,
    required this.onChanged,
    required this.total,
    required this.loaded,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        children: [
          FilterChip(
            label: const Text('Solo bajo mínimo'),
            selected: soloBajoMinimo,
            onSelected: onChanged,
            avatar: soloBajoMinimo
                ? null
                : Icon(
                    Icons.warning_amber_outlined,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
          ),
          const Spacer(),
          if (!soloBajoMinimo && total > 0)
            Text(
              '$loaded/$total',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  final String codigo;
  final String titulo;
  final int stock;
  final int minimo;
  final bool bajoMinimo;
  final IconData icon;

  const _InventoryCard({
    required this.codigo,
    required this.titulo,
    required this.stock,
    required this.minimo,
    required this.bajoMinimo,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badColor = bajoMinimo ? theme.colorScheme.error : null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: badColor ?? theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    codigo,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$stock',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: badColor,
                      ),
                    ),
                    Text(
                      ' / $minimo',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                if (bajoMinimo)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Bajo mínimo',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Text(
                    'OK',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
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
            Icons.inbox_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin resultados',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Prueba con otra búsqueda o filtro',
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
