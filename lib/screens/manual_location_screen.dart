import 'package:flutter/material.dart';

/// Alternativa cuando se rechaza la ubicación: el usuario elige el lugar.
/// (En un proyecto real se puede cambiar la lista por un mapa con
/// google_maps_flutter o flutter_map; para la práctica basta una lista.)
class ManualLocationScreen extends StatefulWidget {
  const ManualLocationScreen({super.key});

  @override
  State<ManualLocationScreen> createState() => _ManualLocationScreenState();
}

class _ManualLocationScreenState extends State<ManualLocationScreen> {
  static const _zonas = [
    'Edificio Docencia I',
    'Edificio Docencia II',
    'Laboratorio de Cómputo',
    'Biblioteca',
    'Cafetería',
    'Estacionamiento',
  ];

  final _otraCtrl = TextEditingController();

  @override
  void dispose() {
    _otraCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar ubicación')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text('Elige la zona donde ocurrió la incidencia:'),
          ),
          for (final z in _zonas)
            ListTile(
              leading: const Icon(Icons.apartment),
              title: Text(z),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, z),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _otraCtrl,
              decoration: InputDecoration(
                labelText: 'Otra ubicación / referencia',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check),
                  onPressed: () {
                    final t = _otraCtrl.text.trim();
                    if (t.isNotEmpty) Navigator.pop(context, t);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
