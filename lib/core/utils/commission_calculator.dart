/// Tipo de tarifa aplicada a la transacción.
enum CommissionTier {
  /// Transacciones menores a 40.000 COP (2.5% + 150 COP).
  microTransaction,

  /// Transacciones entre 40.000 COP y 10.000.000 COP (Tarifa plana 850 + 150 COP).
  flatRate,

  /// Transacciones superiores a 10.000.000 COP (requiere gestión especial/empresarial).
  outOfRange,

  /// Monto no válido (cero o negativo).
  invalid,
}

/// Modelo inmutable con el desglose detallado de la comisión calculada.
class CommissionResult {
  /// Monto bruto original de la transacción en COP.
  final double transactionAmount;

  /// Nivel o regla aplicada.
  final CommissionTier tier;

  /// Tarifa porcentual aplicada (0.025 para < 40k, 0.0 para tarifa plana).
  final double percentageRate;

  /// Monto resultante del porcentaje en COP (monto * 2.5%).
  final double variableFee;

  /// Tarifa base fija en COP (850 COP en tarifa plana, 0 en microtransacción).
  final double baseFixedFee;

  /// Tarifa fija adicional de procesamiento en COP (150 COP en ambos rangos).
  final double processingFixedFee;

  /// Total de cargos fijos (baseFixedFee + processingFixedFee).
  final double totalFixedFee;

  /// Comisión total cobrada al comercio (variableFee + totalFixedFee).
  final double totalCommission;

  /// Monto neto que recibe el dueño de la tienda (transactionAmount - totalCommission).
  final double netMerchantAmount;

  /// Tasa efectiva porcentual que representó la comisión respecto a la venta total.
  final double effectivePercentage;

  /// Ahorro estimado en COP comparado con una pasarela estándar (2.9% + 900 COP).
  final double estimatedSavings;

  const CommissionResult({
    required this.transactionAmount,
    required this.tier,
    required this.percentageRate,
    required this.variableFee,
    required this.baseFixedFee,
    required this.processingFixedFee,
    required this.totalFixedFee,
    required this.totalCommission,
    required this.netMerchantAmount,
    required this.effectivePercentage,
    required this.estimatedSavings,
  });

  /// Crea un resultado vacío o en cero para montos no válidos.
  factory CommissionResult.zero([double amount = 0.0]) {
    return CommissionResult(
      transactionAmount: amount,
      tier: CommissionTier.invalid,
      percentageRate: 0.0,
      variableFee: 0.0,
      baseFixedFee: 0.0,
      processingFixedFee: 0.0,
      totalFixedFee: 0.0,
      totalCommission: 0.0,
      netMerchantAmount: amount > 0 ? amount : 0.0,
      effectivePercentage: 0.0,
      estimatedSavings: 0.0,
    );
  }

  bool get isFlatRate => tier == CommissionTier.flatRate;
  bool get isValid => tier != CommissionTier.invalid;
}

/// Servicio utilitario de cálculo de comisiones para la app Loopa.
/// 
/// Reglas de Negocio Estrictas:
/// - Transacciones < 40.000 COP: 2.5% + 150 COP.
/// - Transacciones >= 40.000 COP y <= 10.000.000 COP: Tarifa plana de 850 + 150 COP (= 1.000 COP).
class CommissionCalculator {
  CommissionCalculator._();

  /// Umbral mínimo para aplicar la tarifa plana (40.000 COP).
  static const double flatRateThreshold = 40000.0;

  /// Límite máximo estándar para la tarifa plana (10.000.000 COP).
  static const double maxStandardAmount = 10000000.0;

  /// Porcentaje cobrado en microtransacciones (2.5%).
  static const double microPercentageRate = 0.025;

  /// Componente fijo de procesamiento presente en ambas modalidades (150 COP).
  static const double processingFixedFee = 150.0;

  /// Tarifa fija base para el rango estándar (850 COP).
  static const double flatBaseFee = 850.0;

  /// Calcula la comisión en tiempo real para un monto de venta dado en COP.
  /// 
  /// Retorna un [CommissionResult] completo con el desglose de valores y ahorro.
  static CommissionResult calculate(double amount) {
    if (amount <= 0) {
      return CommissionResult.zero(amount);
    }

    if (amount > maxStandardAmount) {
      // Fuera de rango estándar (> 10.000.000 COP)
      // Se mantiene la tarifa plana estándar como base de protección o cálculo
      const double baseFixed = flatBaseFee;
      const double processingFixed = processingFixedFee;
      const double totalFixed = baseFixed + processingFixed; // 1000 COP
      const double variable = 0.0;
      final double totalComm = variable + totalFixed;
      final double net = amount - totalComm;
      final double effective = (totalComm / amount) * 100;
      final double benchmarkCost = (amount * 0.029) + 900.0;
      final double savings = benchmarkCost - totalComm;

      return CommissionResult(
        transactionAmount: amount,
        tier: CommissionTier.outOfRange,
        percentageRate: 0.0,
        variableFee: variable,
        baseFixedFee: baseFixed,
        processingFixedFee: processingFixed,
        totalFixedFee: totalFixed,
        totalCommission: totalComm,
        netMerchantAmount: net,
        effectivePercentage: effective,
        estimatedSavings: savings > 0 ? savings : 0.0,
      );
    }

    if (amount < flatRateThreshold) {
      // Regla 1: < 40.000 COP -> 2.5% + 150 COP
      final double variable = amount * microPercentageRate;
      const double baseFixed = 0.0;
      const double processingFixed = processingFixedFee;
      final double totalFixed = baseFixed + processingFixed;
      final double totalComm = variable + totalFixed;
      final double net = amount - totalComm;
      final double effective = (totalComm / amount) * 100;

      // Comparación con pasarela tradicional promedio (2.9% + 900 COP)
      final double benchmarkCost = (amount * 0.029) + 900.0;
      final double savings = benchmarkCost - totalComm;

      return CommissionResult(
        transactionAmount: amount,
        tier: CommissionTier.microTransaction,
        percentageRate: microPercentageRate,
        variableFee: variable,
        baseFixedFee: baseFixed,
        processingFixedFee: processingFixed,
        totalFixedFee: totalFixed,
        totalCommission: totalComm,
        netMerchantAmount: net > 0 ? net : 0.0,
        effectivePercentage: effective,
        estimatedSavings: savings > 0 ? savings : 0.0,
      );
    } else {
      // Regla 2: >= 40.000 COP y <= 10.000.000 COP -> Tarifa plana de 850 + 150 COP (= 1.000 COP)
      const double variable = 0.0;
      const double baseFixed = flatBaseFee; // 850 COP
      const double processingFixed = processingFixedFee; // 150 COP
      const double totalFixed = baseFixed + processingFixed; // 1.000 COP
      const double totalComm = totalFixed;
      final double net = amount - totalComm;
      final double effective = (totalComm / amount) * 100;

      // Comparativa de ahorro masivo frente a pasarelas tradicionales
      final double benchmarkCost = (amount * 0.029) + 900.0;
      final double savings = benchmarkCost - totalComm;

      return CommissionResult(
        transactionAmount: amount,
        tier: CommissionTier.flatRate,
        percentageRate: 0.0,
        variableFee: variable,
        baseFixedFee: baseFixed,
        processingFixedFee: processingFixed,
        totalFixedFee: totalFixed,
        totalCommission: totalComm,
        netMerchantAmount: net,
        effectivePercentage: effective,
        estimatedSavings: savings > 0 ? savings : 0.0,
      );
    }
  }

  /// Retorna un resumen legible en español de la fórmula aplicada.
  static String getRuleDescription(double amount) {
    if (amount <= 0) return 'Ingrese un monto válido';
    if (amount < flatRateThreshold) {
      return 'Micro-venta (< \$40.000): 2.5% + \$150 COP';
    }
    if (amount <= maxStandardAmount) {
      return 'Tarifa Plana Loopa: \$850 + \$150 COP (\$1.000 COP)';
    }
    return 'Venta Especial (> \$10.000.000 COP): Tarifa plana Loopa protegida';
  }
}
