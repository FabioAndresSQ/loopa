import 'package:flutter_test/flutter_test.dart';
import 'package:loopa/core/utils/commission_calculator.dart';

void main() {
  group('CommissionCalculator Tests - Reglas de Negocio Loopa', () {
    test('Para transacciones menores a 40.000 COP cobra 2.5% + 150 COP', () {
      // 10.000 COP: 2.5% = 250 COP, fijo = 150 COP => Total = 400 COP
      final result10k = CommissionCalculator.calculate(10000);
      expect(result10k.tier, CommissionTier.microTransaction);
      expect(result10k.variableFee, 250.0);
      expect(result10k.processingFixedFee, 150.0);
      expect(result10k.totalFixedFee, 150.0);
      expect(result10k.totalCommission, 400.0);
      expect(result10k.netMerchantAmount, 9600.0);
      expect(result10k.isFlatRate, isFalse);

      // 20.000 COP: 2.5% = 500 COP, fijo = 150 COP => Total = 650 COP
      final result20k = CommissionCalculator.calculate(20000);
      expect(result20k.totalCommission, 650.0);
      expect(result20k.netMerchantAmount, 19350.0);

      // 39.999 COP: justo en el límite inferior
      final resultLimit = CommissionCalculator.calculate(39999);
      expect(resultLimit.tier, CommissionTier.microTransaction);
      expect(resultLimit.totalCommission, closeTo(39999 * 0.025 + 150, 0.001));
    });

    test('Para transacciones mayores o iguales a 40.000 COP cobra tarifa plana 850 + 150 COP', () {
      // 40.000 COP: Umbral exacto
      final result40k = CommissionCalculator.calculate(40000);
      expect(result40k.tier, CommissionTier.flatRate);
      expect(result40k.isFlatRate, isTrue);
      expect(result40k.baseFixedFee, 850.0);
      expect(result40k.processingFixedFee, 150.0);
      expect(result40k.totalFixedFee, 1000.0);
      expect(result40k.variableFee, 0.0);
      expect(result40k.totalCommission, 1000.0);
      expect(result40k.netMerchantAmount, 39000.0);

      // 100.000 COP
      final result100k = CommissionCalculator.calculate(100000);
      expect(result100k.tier, CommissionTier.flatRate);
      expect(result100k.totalCommission, 1000.0);
      expect(result100k.netMerchantAmount, 99000.0);

      // 1.000.000 COP
      final result1M = CommissionCalculator.calculate(1000000);
      expect(result1M.totalCommission, 1000.0);
      expect(result1M.netMerchantAmount, 999000.0);

      // 10.000.000 COP: Límite superior
      final result10M = CommissionCalculator.calculate(10000000);
      expect(result10M.tier, CommissionTier.flatRate);
      expect(result10M.totalCommission, 1000.0);
      expect(result10M.netMerchantAmount, 9999000.0);
    });

    test('Manejo de valores límite y casos especiales', () {
      // 0 COP
      final resultZero = CommissionCalculator.calculate(0);
      expect(resultZero.tier, CommissionTier.invalid);
      expect(resultZero.totalCommission, 0.0);

      // Negativo
      final resultNegative = CommissionCalculator.calculate(-500);
      expect(resultNegative.tier, CommissionTier.invalid);
      expect(resultNegative.totalCommission, 0.0);

      // > 10.000.000 COP
      final resultOver = CommissionCalculator.calculate(12000000);
      expect(resultOver.tier, CommissionTier.outOfRange);
      expect(resultOver.totalCommission, 1000.0);
    });
  });
}
