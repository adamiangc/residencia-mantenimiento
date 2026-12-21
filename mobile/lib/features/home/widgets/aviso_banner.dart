import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/avisos/aviso_controller.dart';

class AvisoBanner extends StatelessWidget {
  const AvisoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AvisoController>();
    if (ctrl.isPaused) {
      return _PausedBanner(pausedUntil: ctrl.pausedUntil!);
    }
    if (!ctrl.showBanner) return const SizedBox.shrink();
    return _ActiveBanner(ctrl: ctrl);
  }
}

class _ActiveBanner extends StatelessWidget {
  final AvisoController ctrl;
  const _ActiveBanner({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = ctrl.resumen;
    final fg = theme.colorScheme.onTertiaryContainer;

    return Material(
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active_outlined,
                    color: fg, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Avisos pendientes (${r.total})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                    child: _Count(
                        icon: Icons.build_outlined,
                        label: 'Tareas',
                        value: r.tareas)),
                Expanded(
                    child: _Count(
                        icon: Icons.sticky_note_2_outlined,
                        label: 'Notas',
                        value: r.notas)),
                Expanded(
                    child: _Count(
                        icon: Icons.notifications_outlined,
                        label: 'Record.',
                        value: r.recordatorios)),
                Expanded(
                    child: _Count(
                        icon: Icons.inventory_2_outlined,
                        label: 'Stock',
                        value: r.stockCritico)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _ActionChip(label: 'Pausar 30m', onTap: ctrl.pause30min),
                _ActionChip(label: '2h', onTap: ctrl.pause2h),
                _ActionChip(
                    label: 'Hasta mañana', onTap: ctrl.pauseUntilTomorrow),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: ctrl.markSeen,
                icon: const Icon(Icons.arrow_forward, size: 18),
                label: const Text('Continuar a la aplicación'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  const _Count(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = theme.colorScheme.onTertiaryContainer;
    return Column(
      children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(height: 2),
        Text(
          '$value',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: fg),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final Future<void> Function() onTap;
  const _ActionChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.colorScheme.onTertiaryContainer,
        side: BorderSide(
            color: theme.colorScheme.onTertiaryContainer
                .withValues(alpha: 0.4)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _PausedBanner extends StatelessWidget {
  final DateTime pausedUntil;
  const _PausedBanner({required this.pausedUntil});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = pausedUntil.toLocal();
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.notifications_off_outlined,
                size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Avisos pausados hasta '
                '${l.day.toString().padLeft(2, '0')}/'
                '${l.month.toString().padLeft(2, '0')} '
                '${l.hour.toString().padLeft(2, '0')}:'
                '${l.minute.toString().padLeft(2, '0')}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: () => context.read<AvisoController>().resumeNow(),
              child: const Text('Reactivar'),
            ),
          ],
        ),
      ),
    );
  }
}