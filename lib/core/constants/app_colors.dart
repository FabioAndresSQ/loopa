import 'package:flutter/material.dart';

/// Paleta minimalista blanca de Loopa (alineada con /public/demo).
class AppColors {
  AppColors._();

  // Tinta principal y acentos sobrios
  static const Color ink = Color(0xFF192837);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color inkSoft = Color(0xFF94A3B8);

  // Alias de compatibilidad hacia widgets existentes
  static const Color primaryBlue = ink;
  static const Color primaryBlueHover = Color(0xFF0F1A24);
  static const Color primaryBlueLight = Color(0xFF334155);
  static const Color primaryBlueSoft = Color(0xFFF5F5F4);
  static const Color primaryBlueSubtle = Color(0xFFFAFAFA);

  // Fondos minimalistas
  static const Color background = Color(0xFFFFFFFF);
  static const Color scaffoldBackground = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFF5F5F4);
  static const Color surfaceCard = Color(0xFFFFFFFF);

  // Textos
  static const Color textPrimary = ink;
  static const Color textSecondary = inkMuted;
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Bordes y separadores
  static const Color borderLight = Color(0x17192837); // rgba(25,40,55,0.09)
  static const Color borderStrong = Color(0x29192837); // rgba(25,40,55,0.16)
  static const Color borderFocus = ink;

  // Estados semánticos
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFE11D48);
  static const Color errorSoft = Color(0xFFFFF1F2);
}
