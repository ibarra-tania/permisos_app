import 'package:flutter_test/flutter_test.dart';

import 'package:permisos_app/main.dart';

void main() {
  testWidgets('Muestra el formulario "Nuevo reporte" sin pedir permisos',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PermisosApp());

    expect(find.text('Nuevo reporte'), findsOneWidget);
    expect(find.text('1. Folio del reporte'), findsOneWidget);
    expect(find.text('Guardar reporte'), findsOneWidget);
  });
}
