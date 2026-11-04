import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopa/features/payment/presentation/screens/cobro_screen.dart';

void main() {
  Widget crearPantallaDePrueba() {
    return const MaterialApp(
      home: CobroScreen(),
    );
  }

  group('CobroScreen - Datáfono Digital Tests', () {
    testWidgets('Escenario 1: Estado Inicial, visor en $ 0 y botón deshabilitado',
        (WidgetTester tester) async {
      await tester.pumpWidget(crearPantallaDePrueba());
      await tester.pumpAndSettle();

      // Visor en $ 0
      expect(find.text('\$ 0'), findsOneWidget);
      expect(find.text('Comisión Loopa: \$0 COP'), findsOneWidget);

      // Botón "Generar QR" está en pantalla
      final botonFinder = find.widgetWithText(ElevatedButton, 'Generar QR');
      expect(botonFinder, findsOneWidget);

      final ElevatedButton boton = tester.widget(botonFinder);
      expect(boton.onPressed, isNull); // Deshabilitado
    });

    testWidgets('Escenario 1: Digitación y cálculo de comisión en tiempo real (< 40k y >= 40k)',
        (WidgetTester tester) async {
      await tester.pumpWidget(crearPantallaDePrueba());
      await tester.pumpAndSettle();

      // Digita 2, 0, 0, 0, 0 -> $ 20.000 COP (< 40k)
      // Comisión esperada: 20.000 * 0.025 + 150 = 650 COP
      await tester.tap(find.widgetWithText(InkWell, '2'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();

      expect(find.text('\$ 20.000'), findsOneWidget);
      expect(find.text('Comisión Loopa: \$ 650 COP'), findsOneWidget);

      // Botón ahora habilitado
      final ElevatedButton botonHabilitado = tester.widget(find.widgetWithText(ElevatedButton, 'Generar QR'));
      expect(botonHabilitado.onPressed, isNotNull);

      // Borra y escribe 50.000 COP (>= 40k)
      // Comisión esperada: tarifa plana 850 + 150 = 1.000 COP
      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
      }

      await tester.tap(find.widgetWithText(InkWell, '5'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();

      expect(find.text('\$ 50.000'), findsOneWidget);
      expect(find.text('Comisión Loopa: \$ 1.000 COP'), findsOneWidget);
    });

    testWidgets('Escenario 2: Estado de Cobro (QR) y Cancelación',
        (WidgetTester tester) async {
      await tester.pumpWidget(crearPantallaDePrueba());
      await tester.pumpAndSettle();

      // Digita 30.000
      await tester.tap(find.widgetWithText(InkWell, '3'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();

      // Presiona Generar QR
      await tester.tap(find.text('Generar QR'));
      await tester.pumpAndSettle();

      // Verifica Escenario 2
      expect(find.text('Monto a cobrar: \$ 30.000'), findsOneWidget);
      expect(find.text('LOOPA'), findsOneWidget);
      expect(find.text('Cancelar Cobro'), findsOneWidget);

      // Presiona Cancelar Cobro -> Vuelve al teclado
      await tester.tap(find.text('Cancelar Cobro'));
      await tester.pumpAndSettle();

      expect(find.text('\$ 30.000'), findsOneWidget);
      expect(find.text('Generar QR'), findsOneWidget);
    });

    testWidgets('Escenario 3: Simulación de Pago (5s) y Retorno Automático (3s)',
        (WidgetTester tester) async {
      await tester.pumpWidget(crearPantallaDePrueba());
      await tester.pumpAndSettle();

      // Digita 45.000
      await tester.tap(find.widgetWithText(InkWell, '4'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '5'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, '0'));
      await tester.pump();

      // Generar QR
      await tester.tap(find.text('Generar QR'));
      await tester.pumpAndSettle();

      // Simula el paso de 5 segundos
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Verifica Escenario 3: Éxito
      expect(find.text('¡Pago Exitoso!'), findsOneWidget);
      expect(find.text('Monto recibido: \$ 45.000'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Simula el paso de 3 segundos para el cierre automático
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });
  });
}
