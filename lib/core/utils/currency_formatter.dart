/// Utilidad para formatear valores monetarios en Pesos Colombianos (COP).
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Formatea un monto numérico a formato moneda COP con separadores de miles.
  /// Ejemplo: 45000 -> "$ 45.000"
  /// Si [includeDecimals] es true, incluye decimales (útil para porcentajes exactos).
  static String formatCOP(num amount, {bool includeDecimals = false}) {
    if (amount.isNaN || amount.isInfinite) return '\$ 0';
    
    final bool isNegative = amount < 0;
    final num absolute = amount.abs();

    if (includeDecimals) {
      final String fixed = absolute.toStringAsFixed(2);
      final List<String> parts = fixed.split('.');
      final String integerPart = _addThousandsSeparator(parts[0]);
      final String decimalPart = parts[1];
      final String sign = isNegative ? '-' : '';
      return '$sign\$ $integerPart,$decimalPart';
    } else {
      final int intValue = absolute.round();
      final String integerPart = _addThousandsSeparator(intValue.toString());
      final String sign = isNegative ? '-' : '';
      return '$sign\$ $integerPart';
    }
  }

  /// Separa miles con punto (.) según el estándar en Colombia.
  static String _addThousandsSeparator(String digits) {
    final StringBuffer buffer = StringBuffer();
    final int length = digits.length;

    for (int i = 0; i < length; i++) {
      if (i > 0 && (length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return buffer.toString();
  }

  /// Limpia y convierte un string de entrada numérica en double.
  static double parseAmount(String input) {
    if (input.trim().isEmpty) return 0.0;
    // Remueve símbolos de moneda, puntos y espacios
    final cleanInput = input
        .replaceAll('\$', '')
        .replaceAll('COP', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(cleanInput) ?? 0.0;
  }
}
