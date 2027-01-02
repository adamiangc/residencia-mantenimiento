import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../data/ppcl/ppcl_local_repository.dart';
import '../../data/ppcl/ppcl_models.dart';
import 'ppcl_chuleta_pdf.dart';

class PpclScreen extends StatefulWidget {
  final bool embedded;
  final void Function(String slug, PpclRecordDto item)? onSelectRecord;
  final void Function(String slug)? onCreatePressed;
  final void Function(String slug)? onSlugChanged;
  final int refreshTrigger;

  const PpclScreen({
    super.key,
    this.embedded = false,
    this.onSelectRecord,
    this.onCreatePressed,
    this.onSlugChanged,
    this.refreshTrigger = 0,
  });

  @override
  State<PpclScreen> createState() => _PpclScreenState();
}

class _PpclScreenState extends State<PpclScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: ppclTablas.length,
    vsync: this,
  );
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month, 1);
  int _reloadKey = 0;
  bool _exporting = false;
  bool _printing = false;

  String get _mesSlug =>
      '${_mes.year.toString().padLeft(4, '0')}-'
      '${_mes.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onSlugChanged?.call(ppclTablas[_tabController.index].slug);
    });
  }

  @override
  void didUpdateWidget(covariant PpclScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTrigger != widget.refreshTrigger) {
      setState(() => _reloadKey++);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      if (mounted) setState(() {});
      widget.onSlugChanged?.call(ppclTablas[_tabController.index].slug);
    }
  }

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

  Future<void> _openCreate() async {
    final slug = ppclTablas[_tabController.index].slug;
    if (widget.onCreatePressed != null) {
      widget.onCreatePressed!(slug);
      return;
    }
    final r = await context.push<bool>('/ppcl/$slug/new');
    if (r == true && mounted) {
      setState(() => _reloadKey++);
    }
  }

  Future<void> _openEdit(String slug, PpclRecordDto item) async {
    if (widget.onSelectRecord != null) {
      widget.onSelectRecord!(slug, item);
      return;
    }
    final r = await context.push<bool>('/ppcl/$slug/${item.uuid}/edit');
    if (r == true && mounted) {
      setState(() => _reloadKey++);
    }
  }

  Future<void> _exportMonth() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final repo = context.read<PpclLocalRepository>();
      final agg = await repo.getMes(_mesSlug);

      final registros = <Map<String, dynamic>>[];
      agg.porTabla.forEach((tabla, list) {
        for (final r in list) {
          registros.add({
            'tabla': tabla,
            'uuid': r.uuid,
            'datos': r.datos,
            'fechaCreacion': r.fechaCreacion,
            'fechaModificacion': r.fechaModificacion,
          });
        }
      });
      final payload = {
        'registros': registros,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };
      final jsonBody = jsonEncode(payload);
      final hash = sha256.convert(utf8.encode(jsonBody)).toString();
      final txt =
          '''@@JSON_START@@
@@SCHEMA_VERSION:1.0@@
@@SHA256:$hash@@
$jsonBody
@@JSON_END@@''';

      if (!mounted) return;
      setState(() => _exporting = false);
      _showExportDialog(txt, _mesSlug);
    } catch (e) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text('No se pudo exportar: $e')));
    }
  }

  void _showExportDialog(String txt, String mes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Exportar PPCL $mes'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              txt,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: txt));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                const SnackBar(content: Text('Copiado al portapapeles')),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copiar'),
          ),
        ],
      ),
    );
  }

  Future<void> _openChuleta() async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      final repo = context.read<PpclLocalRepository>();
      final agg = await repo.getMes(_mesSlug);

      final data = <(String, List<PpclRecordDto>)>[];
      for (final t in ppclTablas) {
        final list = agg.porTabla[t.entidad] ?? const <PpclRecordDto>[];
        data.add((t.label, list));
      }

      final bytes = await PpclChuletaPdf.build(mes: _mesSlug, data: data);
      if (!mounted) return;
      setState(() => _printing = false);

      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'chuleta_ppcl_$_mesSlug',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _printing = false);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text('No se pudo generar el PDF: $e')));
    }
  }

  List<Widget> _appBarActions() => [
    IconButton(
      tooltip: 'Mes actual',
      onPressed: _goToday,
      icon: const Icon(Icons.today),
    ),
    IconButton(
      tooltip: 'Chuleta PDF',
      onPressed: _printing ? null : _openChuleta,
      icon: _printing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf_outlined),
    ),
    IconButton(
      tooltip: 'Exportar mes (TXT)',
      onPressed: _exporting ? null : _exportMonth,
      icon: _exporting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.file_download_outlined),
    ),
  ];

  Widget _buildMesRow({required bool withActions}) {
    final theme = Theme.of(context);
    return Row(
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
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          onPressed: () => _shiftMes(1),
          icon: const Icon(Icons.chevron_right),
        ),
        if (withActions) ..._appBarActions(),
      ],
    );
  }

  Widget _buildTabs() => TabBar(
    controller: _tabController,
    isScrollable: true,
    tabs: [for (final t in ppclTablas) Tab(text: t.label)],
  );

  Widget _buildTabBarView() => TabBarView(
    controller: _tabController,
    children: [
      for (final t in ppclTablas)
        _PpclTabContent(
          key: ValueKey('${t.slug}-$_mesSlug-$_reloadKey'),
          slug: t.slug,
          mes: _mesSlug,
          onTapRecord: (item) => _openEdit(t.slug, item),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      final slug = ppclTablas[_tabController.index].slug;
      return Material(
        child: Stack(
          children: [
            Column(
              children: [
                _buildMesRow(withActions: true),
                _buildTabs(),
                Expanded(
                  child: _PpclTabContent(
                    key: ValueKey(
                      '$slug-$_mesSlug-$_reloadKey-${widget.refreshTrigger}',
                    ),
                    slug: slug,
                    mes: _mesSlug,
                    onTapRecord: (item) => _openEdit(slug, item),
                  ),
                ),
              ],
            ),
            if (widget.onCreatePressed != null)
              Positioned(
                right: 16,
                bottom: 16,
                child: FloatingActionButton(
                  tooltip: 'Nuevo registro',
                  heroTag: 'ppcl-master-fab',
                  onPressed: _openCreate,
                  child: const Icon(Icons.add),
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('PPCL'),
        actions: _appBarActions(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(104),
          child: Column(
            children: [_buildMesRow(withActions: false), _buildTabs()],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nuevo registro',
        onPressed: _openCreate,
        child: const Icon(Icons.add),
      ),
      body: _buildTabBarView(),
    );
  }

  static String _monthLabel(DateTime d) {
    const meses = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    return '${meses[d.month - 1]} ${d.year}';
  }
}

class _PpclTabContent extends StatefulWidget {
  final String slug;
  final String mes;
  final void Function(PpclRecordDto)? onTapRecord;
  const _PpclTabContent({
    super.key,
    required this.slug,
    required this.mes,
    this.onTapRecord,
  });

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
      final repo = context.read<PpclLocalRepository>();
      final res = await repo.listByTabla(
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
          final item = _items[i];
          return _PpclRecordCard(
            item: item,
            onTap: widget.onTapRecord == null
                ? null
                : () => widget.onTapRecord!(item),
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

class _PpclRecordCard extends StatelessWidget {
  final PpclRecordDto item;
  final VoidCallback? onTap;
  const _PpclRecordCard({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final fecha =
        item.datos['Fecha']?.toString() ??
        item.datos['fecha']?.toString() ??
        item.fechaCreacion;

    final pares = <String>[];
    item.datos.forEach((k, v) {
      if (v == null) return;
      final s = v.toString();
      if (s.isEmpty) return;
      pares.add('$k: $s');
    });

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
                  Icon(
                    Icons.water_drop_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      fecha.isEmpty ? '(Sin fecha)' : fecha,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (pares.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  pares.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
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
          const SizedBox(height: 100),
          Icon(
            Icons.water_drop_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Sin registros este mes',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Cambia de mes o crea un registro',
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
