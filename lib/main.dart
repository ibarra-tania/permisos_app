import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

/// Práctica Guiada Semana 13 - Gestión de Permisos Móviles.
///
/// App de "Reporte de incidencias" que usa los recursos de la matriz:
///  - CAMERA        -> escanear el folio en QR      (alternativa: folio manual)
///  - FINE_LOCATION -> geolocalizar el reporte      (alternativa: selección manual)
///  - RECORD_AUDIO  -> dictar observaciones          (alternativa: teclado)
///  - INTERNET      -> sincronizar (permiso normal)  (alternativa: guardado local)
///
/// IMPORTANTE (anti-patrón "avalancha al iniciar"): aquí NO se pide ningún
/// permiso. Cada permiso se solicita solo cuando el usuario toca la acción
/// que lo necesita.
void main() {
  runApp(const PermisosApp());
}

class PermisosApp extends StatelessWidget {
  const PermisosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reporte de Incidencias',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
      ),
      home: const HomeScreen(),
    );
  }
}
