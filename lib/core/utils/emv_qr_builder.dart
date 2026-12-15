import 'dart:convert';

/// Generador de payloads EMVCo (CRC-16/CCITT) para Nequi y Daviplata Offline inmutables
/// y constructor de enlaces de pago PSE para Openpay.
class EmvQrBuilder {
  EmvQrBuilder._();

  static const String fixedWalletNumber = '3503752816';
  static const String fixedNequiNumber = fixedWalletNumber;
  static const String fixedDaviplataNumber = fixedWalletNumber;

  static String _tlv(String tag, String value) {
    final len = value.length.toString().padLeft(2, '0');
    return '$tag$len$value';
  }

  /// Genera un código QR EMVCo offline para Nequi con destino fijo 3503752816
  /// y monto bloqueado (tag 01 = '12'). El usuario no puede alterar los datos.
  static String buildNequiOfflinePayload({
    required double amountCop,
    required String reference,
    String merchantName = 'LOOPA COMERCIO',
  }) =>
      _buildLockedWalletPayload(
        appDomain: 'CO.NEQUI.OFFLINE',
        walletNumber: fixedNequiNumber,
        amountCop: amountCop,
        reference: reference,
        merchantName: merchantName,
      );

  /// Genera un código QR EMVCo offline para Daviplata con destino fijo 3503752816
  /// y monto bloqueado (tag 01 = '12'). El usuario no puede alterar los datos.
  static String buildDaviplataOfflinePayload({
    required double amountCop,
    required String reference,
    String merchantName = 'LOOPA COMERCIO',
  }) =>
      _buildLockedWalletPayload(
        appDomain: 'CO.DAVIPLATA.OFFLINE',
        walletNumber: fixedDaviplataNumber,
        amountCop: amountCop,
        reference: reference,
        merchantName: merchantName,
      );

  static String _buildLockedWalletPayload({
    required String appDomain,
    required String walletNumber,
    required double amountCop,
    required String reference,
    required String merchantName,
  }) {
    final cleanName = merchantName
        .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '')
        .trim()
        .toUpperCase();
    final safeName = cleanName.isEmpty ? 'LOOPA COMERCIO' : cleanName;
    final cappedName = safeName.length > 25 ? safeName.substring(0, 25) : safeName;
    final safeRef = reference.length > 25 ? reference.substring(0, 25) : reference;

    final merchantAccountInfo = _tlv('00', appDomain) + _tlv('01', walletNumber);
    final amountStr = amountCop.toStringAsFixed(2);

    final body = StringBuffer()
      ..write(_tlv('00', '01'))
      ..write(_tlv('01', '12')) // 12 = dinámico/bloqueado (monto y destino fijos)
      ..write(_tlv('26', merchantAccountInfo))
      ..write(_tlv('52', '5999'))
      ..write(_tlv('53', '170')) // COP
      ..write(_tlv('54', amountStr))
      ..write(_tlv('58', 'CO'))
      ..write(_tlv('59', cappedName))
      ..write(_tlv('60', 'BOGOTA'))
      ..write(_tlv('62', _tlv('05', safeRef)))
      ..write('6304');

    final payloadWithoutCrc = body.toString();
    final crc = _crc16Ccitt(utf8.encode(payloadWithoutCrc));
    return '$payloadWithoutCrc$crc';
  }

  /// Construye el enlace de pago PSE de Openpay con los datos de parametrización
  /// y la orden creada en GatewayLoopa.
  static String buildOpenpayPseUrl({
    required String ambiente,
    required String merchantId,
    required String publicKey,
    required String saleId,
    required String saleCode,
    required double amountCop,
    String? customerName,
    String? customerEmail,
  }) {
    final isProd = ambiente.toLowerCase() == 'production';
    final host = isProd ? 'https://api.openpay.co' : 'https://sandbox-api.openpay.co';
    final safeMerchant = merchantId.isNotEmpty ? merchantId : 'sandbox_merchant';

    final params = <String, String>{
      'method': 'pse',
      'order_id': saleCode,
      'sale_id': saleId,
      'amount': amountCop.toStringAsFixed(2),
      'currency': 'COP',
      if (publicKey.isNotEmpty) 'public_key': publicKey,
      if (customerName != null && customerName.isNotEmpty) 'customer_name': customerName,
      if (customerEmail != null && customerEmail.isNotEmpty) 'customer_email': customerEmail,
    };

    return Uri.parse('$host/v1/$safeMerchant/charges/pse')
        .replace(queryParameters: params)
        .toString();
  }

  static String _crc16Ccitt(List<int> bytes) {
    int crc = 0xFFFF;
    for (final b in bytes) {
      crc ^= (b << 8);
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }
}
