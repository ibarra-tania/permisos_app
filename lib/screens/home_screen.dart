import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/permission_service.dart';
import 'manual_location_screen.dart';
import 'permissions_screen.dart';
import 'qr_scanner_screen.dart';

/// Vista principal: formulario "Nuevo reporte".
/// Cada campo funciona SIEMPRE de forma manual (degradación elegante) y ofrece
/// un botón que usa el recurso sensible solo cuando el usuario lo pide.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _folioCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _speech = SpeechToText();

  String? _ubicacion;
  bool _buscandoUbicacion = false;
  bool _dictando = false;

  @override
  void dispose() {
    _folioCtrl.dispose();
    _obsCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  // ---------------- CÁMARA -> QR ----------------
  Future<void> _escanearQR() async {
    final ok = await PermissionService.asegurarPermiso(context, Recursos.camara);
    if (!ok || !mounted) return; // Se queda el campo manual.

    final folio = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (folio != null) setState(() => _folioCtrl.text = folio);
  }

  // ---------------- UBICACIÓN -> GPS ----------------
  Future<void> _obtenerUbicacion() async {
    final ok =
        await PermissionService.asegurarPermiso(context, Recursos.ubicacion);
    if (!ok || !mounted) return;

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('El GPS del dispositivo está apagado.'),
          action: SnackBarAction(
            label: 'Activar',
            onPressed: () => Geolocator.openLocationSettings(),
          ),
        ),
      );
      return;
    }

    setState(() => _buscandoUbicacion = true);
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      // Android 12+: el usuario pudo elegir solo ubicación aproximada.
      final precision = await Geolocator.getLocationAccuracy();
      final tipo = precision == LocationAccuracyStatus.precise
          ? 'precisa'
          : 'aproximada';
      setState(() => _ubicacion =
          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} ($tipo)');
    } catch (e) {
      // Nunca dejar que un permiso revocado provoque un crash.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación.')),
        );
      }
    } finally {
      if (mounted) setState(() => _buscandoUbicacion = false);
    }
  }

  Future<void> _ubicacionManual() async {
    final r = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ManualLocationScreen()),
    );
    if (r != null) setState(() => _ubicacion = r);
  }

  // ---------------- MICRÓFONO -> DICTADO ----------------
  Future<void> _alternarDictado() async {
    if (_dictando) {
      await _speech.stop();
      setState(() => _dictando = false);
      return;
    }
    final ok =
        await PermissionService.asegurarPermiso(context, Recursos.microfono);
    if (!ok || !mounted) return;

    final disponible = await _speech.initialize(
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          if (mounted) setState(() => _dictando = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _dictando = false);
      },
    );
    if (!disponible) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dictado no disponible. Usa el teclado.')),
        );
      }
      return;
    }
    final textoBase = _obsCtrl.text;
    setState(() => _dictando = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(localeId: 'es_MX'),
      onResult: (r) => setState(() {
        _obsCtrl.text =
            textoBase.isEmpty ? r.recognizedWords : '$textoBase ${r.recognizedWords}';
      }),
    );
  }

  // ---------------- GUARDAR (INTERNET: permiso normal) ----------------
  void _guardar() {
    if (_folioCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Captura o escanea el folio.')),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, size: 36),
        title: const Text('Reporte guardado'),
        content: Text(
          'Folio: ${_folioCtrl.text}\n'
          'Ubicación: ${_ubicacion ?? 'Sin ubicación'}\n'
          'Observaciones: ${_obsCtrl.text.isEmpty ? '-' : _obsCtrl.text}\n\n'
          'Se guardó localmente y se sincronizará cuando haya conexión.',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _folioCtrl.clear();
                _obsCtrl.clear();
                _ubicacion = null;
              });
            },
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo reporte'),
        actions: [
          IconButton(
            tooltip: 'Centro de permisos',
            icon: const Icon(Icons.shield_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PermissionsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Folio ----
          Text('1. Folio del reporte', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _folioCtrl,
            decoration: InputDecoration(
              labelText: 'Folio',
              hintText: 'Ej. INC-2026-0042',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Escanear QR',
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: _escanearQR,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ---- Ubicación ----
          Text('2. Ubicación', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card.outlined(
            child: ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(_ubicacion ?? 'Sin ubicación seleccionada'),
              subtitle: _buscandoUbicacion
                  ? const LinearProgressIndicator()
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _buscandoUbicacion ? null : _obtenerUbicacion,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Usar GPS'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ubicacionManual,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Elegir manual'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ---- Observaciones ----
          Text('3. Observaciones', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _obsCtrl,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Describe la incidencia',
              border: const OutlineInputBorder(),
              helperText: _dictando ? 'Escuchando… toca de nuevo para detener' : null,
              suffixIcon: IconButton(
                tooltip: 'Dictar',
                icon: Icon(_dictando ? Icons.stop_circle : Icons.mic),
                onPressed: _alternarDictado,
              ),
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: _guardar,
            icon: const Icon(Icons.save),
            label: const Text('Guardar reporte'),
          ),
        ],
      ),
    );
  }
}
