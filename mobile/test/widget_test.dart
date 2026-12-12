import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:residencia_mobile/app/app.dart';

void main() {
  testWidgets('la app arranca en Inicio y muestra la barra de navegación', (
    tester,
  ) async {
    await tester.pumpWidget(const ResidenciaApp());
    await tester.pumpAndSettle();

    // Pantalla inicial
    expect(find.text('Inicio'), findsWidgets);
    expect(find.byIcon(Icons.home_outlined), findsWidgets);

    // Barra de navegación con las 5 pestañas
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byIcon(Icons.build_outlined), findsOneWidget);
    expect(find.byIcon(Icons.water_drop_outlined), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('pulsar una pestaña cambia de pantalla', (tester) async {
    await tester.pumpWidget(const ResidenciaApp());
    await tester.pumpAndSettle();

    // Ir a PPCL
    await tester.tap(find.byIcon(Icons.water_drop_outlined));
    await tester.pumpAndSettle();

    expect(find.text('PPCL'), findsWidgets);
    expect(find.byIcon(Icons.water_drop_outlined), findsWidgets);
  });
}
