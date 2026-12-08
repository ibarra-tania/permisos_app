import 'package:flutter/material.dart';

/// PASO 3 - Diálogo informativo (pre-permiso).
///
/// Se muestra ANTES del prompt nativo del sistema para explicar el beneficio.
///  - Beneficio claro: título y texto con el propósito específico.
///  - Sin coerción: botón "Ahora no" siempre visible.
///  - Prevención de bloqueo: si el usuario no está convencido, no se lanza el
///    prompt nativo y así se evita gastar el intento (rechazo definitivo del SO).
///
/// Devuelve `true` si el usuario pulsa "Continuar".
Future<bool> mostrarDialogoInformativo(
  BuildContext context, {
  required IconData icono,
  required String titulo,
  required String mensaje,
  bool esReintento = false,
}) async {
  final resultado = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: Icon(icono, size: 36),
      title: Text(titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mensaje),
          if (esReintento) ...[
            const SizedBox(height: 12),
            Text(
              'Antes rechazaste este permiso. Puedes seguir usando la '
              'alternativa manual si lo prefieres.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  return resultado ?? false;
}
