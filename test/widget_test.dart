import 'package:flutter_test/flutter_test.dart';
import 'package:loopa/main.dart';

void main() {
  testWidgets('Loopa app launches and displays calculator elements', (WidgetTester tester) async {
    await tester.pumpWidget(const LoopaApp());
    await tester.pumpAndSettle();

    // Verifica elementos clave de UI
    expect(find.text('LOOPA'), findsOneWidget);
    expect(find.text('Comisiones Transparentes'), findsOneWidget);
    expect(find.text('Desglose de Liquidación'), findsOneWidget);
    expect(find.text('Procesar Cobro con Loopa'), findsOneWidget);
  });
}
