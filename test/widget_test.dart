import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopa/features/payment/presentation/screens/cobro_screen.dart';
import 'package:loopa/main.dart';

void main() {
  testWidgets('Flujo Integrado: Desde HomePage a CobroScreen y retorno',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LoopaApp());
    await tester.pumpAndSettle();

    // 1. Verifica HomePage
    expect(find.text('Loopa'), findsOneWidget);
    expect(find.text('Ingresar Monto'), findsOneWidget);

    // 2. Presiona "Ingresar Monto" para navegar a CobroScreen
    await tester.tap(find.text('Ingresar Monto'));
    await tester.pumpAndSettle();

    expect(find.byType(CobroScreen), findsOneWidget);
    expect(find.text('Datáfono Digital'), findsOneWidget);
    expect(find.text('\$ 0'), findsOneWidget);

    // 3. Digita monto en CobroScreen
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

    // 4. Generar QR
    await tester.tap(find.text('Generar QR'));
    await tester.pumpAndSettle();

    expect(find.text('Monto a cobrar: \$ 50.000'), findsOneWidget);

    // 5. Simulación de pago (5s)
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('¡Pago Exitoso!'), findsOneWidget);
    expect(find.text('Monto recibido: \$ 50.000'), findsOneWidget);

    // 6. Retorno automático (3s) al HomePage
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(CobroScreen), findsNothing);
    expect(find.text('Loopa'), findsOneWidget);
  });
}
