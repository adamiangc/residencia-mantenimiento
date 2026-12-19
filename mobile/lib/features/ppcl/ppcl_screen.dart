import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/ppcl/ppcl_api.dart';
import '../../data/ppcl/ppcl_models.dart';

class PpclScreen extends StatefulWidget {
  const PpclScreen({super.key});

  @override
  State<PpclScreen> createState() => _PpclScreenState();
}

class _PpclScreenState extends State<PpclScreen> {
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month, 1);

  String get _mesSlug =>
      '${_mes.year.toString().padLeft(4, '0')}-'
      '${_mes.month.toString().padLeft(2, '0')}';

  void _shiftMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta, 1);
    });
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _mes = DateTime(now.year, now.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: ppclTablas.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('PPCL'),
          actions: [
            IconButton(
              tooltip: 'Mes actual',
              onPressed: _goToday,
              icon: const Icon(Icons.today),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(104),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Mes anterior',
                        onPressed: () => _shiftMes(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          _monthLabel(_mes),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Mes siguiente',
                        onPressed: () => _shiftMes(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  isScrollable: true,
                  tabs: [
                    for (final t in ppclTablas) Tab(text: t.label),
                  ],
                ),
              ],
            ),
          ),
        ),
        // La clave con el mes fuerza rebuild del TabBarView al cambiar de mes,
        // de modo que todas las tablas se recargan con el nuevo mes.
        body: TabBarView(
          key: ValueKey(_mesSlug),
          children: [
            for (final t in ppclTablas)
              _PpclTabContent(
                slug: t.slug,
                mes: _mesSlug,
              ),
          ],
        ),
      ),
    );
  }

  static String _monthLabel(DateTime d) {
    const meses = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
    ];
    return '${meses[d.month - 1]} ${d.year}';
  }
}

class _PpclTabContent extends StatefulWidget {
  final String slug;
  final String mes;
  const _PpclTabContent({required this.slug, required this.mes});

  @override
  State<_PpclTabContent> createState() => _PpclTabContentState();
}

class _PpclTabContentState extends State<_PpclTabContent>
    with AutomaticKeepAliveClientMixin {
  static const _pageSize = 20;

  final List<PpclRecordDto> _items = [];
  int _page = 1;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  bool get wantKeepAlive => true;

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
    if (mounted) setState(() => _loadingMore = false);
  }

  Future<void> _loadPage(int page) async {
    try {
      final api = context.read<PpclApi>();
      final res = await api.listByTabla(
        widget.slug,
        mes: widget.mes,
        page: page,
        pageSize: _pageSize,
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
          return _PpclRecordCard(item: _items[i]);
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

class _PpclRecordCard extends StatelessWidget {
  final PpclRecordDto item;
  const _PpclRecordCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Fecha: preferimos "Fecha" del datos; si no, fechaCreacion.
    final fecha = item.datos['Fecha']?.toString() ??
        item.datos['fecha']?.toString() ??
        item.fechaCreacion;

    // Pares clave=valor no vacíos (limitados para no saturar la card).
    final pares = <String>[];
    item.datos.forEach((k, v) {
      if (v == null) return;
      final s = v.toString();
      if (s.isEmpty) return;
      pares.add('$k: $s');
    });

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_outlined,
                    color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fecha.isEmpty ? '(Sin fecha)' : fecha,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (pares.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                pares.join(' · '),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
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
          Icon(Icons.water_drop_outlined,
              size: 64, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin registros este mes',
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Cambia de mes o crea un registro',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}