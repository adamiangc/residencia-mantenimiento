import 'package:material_ui/material_ui.dart';

/// Vista reutilizable para estados de carga asíncrona:
/// loading / error (con retry) / data (con empty opcional).
class AsyncView<T> extends StatelessWidget {
  final bool loading;
  final Object? error;
  final T? data;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onRetry;
  final Widget Function(T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  const AsyncView({
    super.key,
    required this.loading,
    required this.error,
    required this.data,
    required this.builder,
    this.onRefresh,
    this.onRetry,
    this.isEmpty,
    this.empty,
  });

  @override
  Widget build(BuildContext context) {
    if (loading && data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && data == null) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Text(
                'No se pudo cargar',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (onRetry != null)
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
    if (data == null) {
      return const SizedBox.shrink();
    }
    if (isEmpty?.call(data as T) == true && empty != null) {
      return RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            empty!,
          ],
        ),
      );
    }
    final content = builder(data as T);
    if (onRefresh == null) return content;
    return RefreshIndicator(onRefresh: onRefresh!, child: content);
  }
}