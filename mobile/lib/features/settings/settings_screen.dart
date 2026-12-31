import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../data/backup/backup_service.dart';

import '../../core/config/api_config.dart';
import '../../core/notifications/notification_controller.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/auth/auth_api.dart';
import '../../data/auth/auth_repository.dart';
import '../../data/auth/auth_service.dart';
import '../../data/sync/sync_controller.dart';
import '../../shared/widgets/sync_progress_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loggingOut = false;
  bool? _permissionGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPermission());
  }

  Future<void> _exportBackup() async {
    final backup = context.read<BackupService>();
    try {
      final json = await backup.exportJson();
      final now = DateTime.now();
      final filename =
          'residencia_backup_${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}.json';

      final bytes = Uint8List.fromList(utf8.encode(json));
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar backup JSON',
        fileName: filename,
        bytes: bytes,
      );
      if (path == null || !mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Backup guardado en: $path')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al exportar: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _importBackup() async {
    final backup = context.read<BackupService>();
    final sync = context.read<SyncController>();
    final notif = context.read<NotificationController>();
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;

    final Uint8List bytes;
    if (file.bytes != null) {
      bytes = file.bytes!;
    } else if (file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo leer el archivo.')),
      );
      return;
    }

    final content = utf8.decode(bytes);
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Importar backup'),
        content: const Text(
          'Esto reemplazará TODOS los datos locales actuales '
          '(mantenimientos, notas, recordatorios, inventario...). '
          '¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final res = await backup.importJson(content);
      await sync.loadLastSyncAt();
      await notif.loadLastReprogramAt();
      await notif.reprogram();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Backup importado: ${res.syncRecords} registros, '
            '${res.outbox} pendientes de sincronizar. '
            'Cierra y abre la app para ver los cambios en todas las pantallas.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error al importar: $e'),
          backgroundColor: errorColor,
        ),
      );
    }
  }

  Future<void> _loadPermission() async {
    try {
      final svc = context.read<NotificationService>();
      final granted = await svc.isPermissionGranted();
      if (mounted) setState(() => _permissionGranted = granted);
    } catch (_) {
      if (mounted) setState(() => _permissionGranted = false);
    }
  }

  Future<void> _requestPermission() async {
    final svc = context.read<NotificationService>();
    await svc.requestPermission();
    await _loadPermission();
    if (!mounted) return;
    final ctrl = context.read<NotificationController>();
    await ctrl.reprogram();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
          '¿Seguro que quieres cerrar sesión? Tendrás que introducir '
          'tus credenciales de nuevo para acceder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _doLogout();
  }

  Future<void> _doLogout() async {
    setState(() => _loggingOut = true);
    final api = context.read<AuthApi>();
    final auth = context.read<AuthService>();
    try {
      await api.logout();
    } catch (_) {
      // best-effort
    }
    await auth.logout();
    if (mounted) setState(() => _loggingOut = false);
  }

  Future<void> _editServerUrl() async {
    final ctrl = TextEditingController(text: ApiConfig.baseUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Servidor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'URL base de la API. Ejemplo: http://192.168.1.100:9888',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL',
                hintText: 'http://localhost:9888',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, '__reset__'),
            child: const Text('Restablecer'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    if (result == '__reset__') {
      await ApiConfig.setOverride(null);
    } else if (result.isNotEmpty) {
      await ApiConfig.setOverride(result);
    } else {
      await ApiConfig.setOverride(null);
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Servidor actualizado')));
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

  String _lastSyncLabel(SyncController sync) {
    final t = sync.lastSyncAt;
    if (t == null) return 'Nunca sincronizado';
    final l = t.toLocal();
    return 'Última: '
        '${l.day.toString().padLeft(2, '0')}/'
        '${l.month.toString().padLeft(2, '0')}/'
        '${l.year} '
        '${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }

  String _lastNotifLabel(NotificationController nc) {
    final t = nc.lastReprogramAt;
    if (t == null) return 'Sin programar';
    final l = t.toLocal();
    return 'Última: '
        '${l.day.toString().padLeft(2, '0')}/'
        '${l.month.toString().padLeft(2, '0')}/'
        '${l.year} '
        '${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final sync = context.watch<SyncController>();
    final notif = context.watch<NotificationController>();
    final user = auth.user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user != null) _UserCard(user: user),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Cuenta'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_reset),
                  title: const Text('Cambiar contraseña'),
                  subtitle: const Text('Actualiza tu contraseña de acceso'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _loggingOut
                      ? null
                      : () => context.push('/change-password'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.logout,
                    color: _loggingOut ? null : theme.colorScheme.error,
                  ),
                  title: Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      color: _loggingOut ? null : theme.colorScheme.error,
                    ),
                  ),
                  subtitle: const Text('Salir de la aplicación'),
                  trailing: _loggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _loggingOut ? null : _confirmLogout,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Sincronización'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Servidor'),
                  subtitle: Text(ApiConfig.baseUrl),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: _editServerUrl,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sync),
                  title: const Text('Sincronizar ahora'),
                  subtitle: Text(_lastSyncLabel(sync)),
                  trailing: sync.syncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: sync.syncing ? null : _runSync,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Notificaciones'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    _permissionGranted == true
                        ? Icons.notifications_active
                        : Icons.notifications_off,
                    color: _permissionGranted == true
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Permiso de notificaciones'),
                  subtitle: Text(
                    _permissionGranted == null
                        ? 'Comprobando…'
                        : _permissionGranted == true
                        ? 'Concedido'
                        : 'Denegado',
                  ),
                  trailing: _permissionGranted == true
                      ? null
                      : TextButton(
                          onPressed: _requestPermission,
                          child: const Text('Solicitar'),
                        ),
                ),
                const Divider(height: 1),
                _ChannelToggle(
                  channel: NotificationChannelType.notas,
                  controller: notif,
                ),
                const Divider(height: 1),
                _ChannelToggle(
                  channel: NotificationChannelType.recordatorios,
                  controller: notif,
                ),
                const Divider(height: 1),
                _ChannelToggle(
                  channel: NotificationChannelType.tareas,
                  controller: notif,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.refresh),
                  title: const Text('Reprogramar ahora'),
                  subtitle: Text(_lastNotifLabel(notif)),
                  trailing: notif.reprogramming
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: notif.reprogramming ? null : notif.reprogram,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Backup'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.save_alt_outlined),
                  title: const Text('Exportar backup JSON'),
                  subtitle: const Text(
                    'Guarda todo el almacén local en un archivo',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportBackup,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Importar backup JSON'),
                  subtitle: const Text(
                    'Reemplaza el almacén local por un backup',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importBackup,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Aplicación'),
          const Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Versión'),
              subtitle: Text('1.0.0'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelToggle extends StatelessWidget {
  final NotificationChannelType channel;
  final NotificationController controller;
  const _ChannelToggle({required this.channel, required this.controller});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: controller.channelEnabled(channel),
      builder: (ctx, snap) {
        final enabled = snap.data ?? true;
        return SwitchListTile(
          title: Text(channel.label),
          subtitle: Text(channel.description),
          value: enabled,
          onChanged: snap.hasData
              ? (v) => controller.setChannelEnabled(channel, v)
              : null,
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  final AuthUser user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = user.usuario.isNotEmpty
        ? user.usuario[0].toUpperCase()
        : '?';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                initial,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.nombre,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${user.usuario}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _Badge(
                        label: user.rol.isEmpty ? 'Sin rol' : user.rol,
                        bg: theme.colorScheme.secondaryContainer,
                        fg: theme.colorScheme.onSecondaryContainer,
                      ),
                      if (user.activo)
                        _Badge(
                          label: 'Activo',
                          bg: theme.colorScheme.tertiaryContainer,
                          fg: theme.colorScheme.onTertiaryContainer,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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
