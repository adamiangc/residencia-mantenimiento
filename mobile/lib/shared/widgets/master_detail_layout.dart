import 'package:material_ui/material_ui.dart';

import '../utils/breakpoints.dart';

/// Layout "maestro-detalle":
/// - Móvil: solo `master` (1 columna, navegación normal).
/// - Tablet: `master` a la izquierda + `detail` (o `placeholder`) a la
///   derecha.
///
/// `master` recibe `isTabletLayout` como parámetro (bool) para que la
/// pantalla del listado sepa si debe navegar (móvil) o llamar a un callback
/// (tablet).
class MasterDetailLayout extends StatelessWidget {
  final Widget master;
  final Widget? detail;
  final Widget? placeholder;

  const MasterDetailLayout({
    super.key,
    required this.master,
    this.detail,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final tablet = isTabletConstraints(constraints);
        if (!tablet) return master;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Columna izquierda (lista): 5/12 del ancho
            Expanded(
              flex: 5,
              child: master,
            ),
            const VerticalDivider(width: 1),
            // Columna derecha (detalle): 7/12
            Expanded(
              flex: 7,
              child: detail ?? placeholder ?? const _DefaultPlaceholder(),
            ),
          ],
        );
      },
    );
  }
}

class _DefaultPlaceholder extends StatelessWidget {
  const _DefaultPlaceholder();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.touch_app_outlined,
                size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              'Selecciona un elemento para ver el detalle',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}