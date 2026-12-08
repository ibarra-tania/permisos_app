import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/permission_dialog.dart';

/// Datos de cada recurso sensible (sale de la matriz de permisos).
class RecursoPermiso {
  final Permission permiso;
  final String nombre;
  final IconData icono;
  final String tituloDialogo;
  final String justificacion;
  final String alternativa;

  const RecursoPermiso({
    required this.permiso,
    required this.nombre,
    required this.icono,
    required this.tituloDialogo,
    required this.justificacion,
    required this.alternativa,
  });
}

/// Catálogo de permisos peligrosos que usa la app.
class Recursos {
  static const camara = RecursoPermiso(
    permiso: Permission.camera,
    nombre: 'Cámara',
    icono: Icons.qr_code_scanner,
    tituloDialogo: 'Acceso a Cámara Requerido',
    justificacion:
        'Necesitamos la cámara solo para escanear el código QR con el folio '
        'del reporte. No tomamos ni guardamos fotos.',
    alternativa: 'Escribir el folio manualmente',
  );

  static const ubicacion = RecursoPermiso(
    permiso: Permission.locationWhenInUse,
    nombre: 'Ubicación',
    icono: Icons.location_on,
    tituloDialogo: 'Acceso a Ubicación',
    justificacion:
        'Usamos tu ubicación únicamente al crear el reporte, para registrar '
        'dónde ocurrió la incidencia. Puedes elegir ubicación aproximada.',
    alternativa: 'Seleccionar la ubicación manualmente',
  );

  static const microfono = RecursoPermiso(
    permiso: Permission.microphone,
    nombre: 'Micrófono',
    icono: Icons.mic,
    tituloDialogo: 'Acceso al Micrófono',
    justificacion:
        'El micrófono se usa para dictar las observaciones mientras mantienes '
        'activo el dictado. No grabamos ni enviamos audio.',
    alternativa: 'Escribir las observaciones con el teclado',
  );

  static const todos = [camara, ubicacion, microfono];
}

/// Implementa el ciclo de vida completo de un runtime permission:
///  1. Verificar estado  2. Evaluar rationale  3. Diálogo educativo
///  4. Prompt del sistema  5. Manejar respuesta (ejecutar o guiar a ajustes)
class PermissionService {
  /// Devuelve `true` solo si el permiso quedó concedido y la acción puede
  /// ejecutarse. Si devuelve `false`, la pantalla usa su alternativa manual.
  static Future<bool> asegurarPermiso(
    BuildContext context,
    RecursoPermiso recurso,
  ) async {
    // PASO 2 de la práctica / etapa 1: consulta asíncrona del estado actual.
    // Se vuelve a consultar siempre porque el usuario pudo revocarlo en Ajustes.
    PermissionStatus status = await recurso.permiso.status;

    if (status.isGranted || status.isLimited) return true;

    if (!context.mounted) return false;

    // Rechazo permanente o restringido: no se puede volver a mostrar el
    // prompt nativo. Se guía al usuario a Ajustes (sin bucle de solicitudes).
    if (status.isPermanentlyDenied || status.isRestricted) {
      gestionarRechazoPermiso(context, recurso);
      return false;
    }

    // Etapa 2: rationale (solo Android). true = el usuario ya lo rechazó antes.
    final rechazoPrevio = await recurso.permiso.shouldShowRequestRationale;
    if (!context.mounted) return false;

    // Etapa 3 (PASO 3): diálogo informativo.
    final continuar = await mostrarDialogoInformativo(
      context,
      icono: recurso.icono,
      titulo: recurso.tituloDialogo,
      mensaje: recurso.justificacion,
      esReintento: rechazoPrevio,
    );
    if (!continuar) {
      // "Ahora no": se respeta la decisión, no se insiste.
      if (context.mounted) _avisoAlternativa(context, recurso);
      return false;
    }

    // Etapa 4 (PASO 4): prompt nativo con .request().
    status = await recurso.permiso.request();

    // Etapa 5 (PASO 5): manejar la respuesta.
    if (status.isGranted || status.isLimited) return true;
    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      gestionarRechazoPermiso(context, recurso);
    } else {
      // Rechazo temporal: se podrá reintentar en la próxima acción del usuario.
      _avisoAlternativa(context, recurso);
    }
    return false;
  }

  /// PASO 5 - Rechazo permanente: SnackBar con acceso directo a Ajustes.
  static void gestionarRechazoPermiso(
    BuildContext context,
    RecursoPermiso recurso,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Permiso de ${recurso.nombre.toLowerCase()} bloqueado. '
            'Habilítalo en Ajustes.',
          ),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Ajustes',
            onPressed: () => openAppSettings(),
          ),
        ),
      );
  }

  static void _avisoAlternativa(BuildContext context, RecursoPermiso recurso) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Sin permiso. Alternativa: ${recurso.alternativa}.')),
      );
  }

  /// Texto legible del estado (para la pantalla "Centro de permisos").
  static String etiquetaEstado(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
        return 'Concedido';
      case PermissionStatus.limited:
        return 'Limitado';
      case PermissionStatus.denied:
        return 'No concedido';
      case PermissionStatus.permanentlyDenied:
        return 'Bloqueado';
      case PermissionStatus.restricted:
        return 'Restringido';
      case PermissionStatus.provisional:
        return 'Provisional';
    }
  }
}
