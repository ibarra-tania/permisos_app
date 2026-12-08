import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/permission_service.dart';

/// "Centro de permisos": muestra el estado real de cada permiso.
/// Se refresca al volver de Ajustes (revocación externa) gracias a
/// WidgetsBindingObserver. Útil para la evidencia de pruebas.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  final Map<Permission, PermissionStatus> _estados = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cargar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // El usuario pudo conceder o revocar algo en Ajustes.
    if (state == AppLifecycleState.resumed) _cargar();
  }

  Future<void> _cargar() async {
    for (final r in Recursos.todos) {
      _estados[r.permiso] = await r.permiso.status;
    }
    if (mounted) setState(() {});
  }

  Color _color(PermissionStatus? s, ColorScheme c) {
    if (s == null) return c.outline;
    if (s.isGranted || s.isLimited) return Colors.green.shade700;
    if (s.isPermanentlyDenied || s.isRestricted) return c.error;
    return Colors.orange.shade800;
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Centro de permisos')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Estos son los únicos permisos sensibles que usa la app. '
              'Todas las funciones tienen una alternativa manual.',
            ),
            const SizedBox(height: 16),
            for (final r in Recursos.todos)
              Card.outlined(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(r.icono),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(r.nombre,
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                          Chip(
                            label: Text(
                              _estados[r.permiso] == null
                                  ? '...'
                                  : PermissionService.etiquetaEstado(
                                      _estados[r.permiso]!),
                              style: TextStyle(
                                  color: _color(_estados[r.permiso], c)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(r.justificacion,
                          style: Theme.of(context).textTheme.bodySmall),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _boton(r),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => openAppSettings(),
              icon: const Icon(Icons.settings),
              label: const Text('Abrir ajustes de la app'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boton(RecursoPermiso r) {
    final s = _estados[r.permiso];
    if (s == null || s.isGranted || s.isLimited) return const SizedBox.shrink();
    if (s.isPermanentlyDenied || s.isRestricted) {
      return TextButton(
        onPressed: () => openAppSettings(),
        child: const Text('Ir a Ajustes'),
      );
    }
    return TextButton(
      onPressed: () async {
        await PermissionService.asegurarPermiso(context, r);
        _cargar();
      },
      child: const Text('Solicitar'),
    );
  }
}
