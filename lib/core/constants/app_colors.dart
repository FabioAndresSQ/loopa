import 'package:flutter/material.dart';

/// Paleta de colores institucional para Loopa.
/// 
/// Regla de diseño: Fondo casi blanco (tono crema/gris levísimo) y azul pastel
/// con contraste óptimo (WCAG AA/AAA) para botones y elementos clave.
class AppColors {
  AppColors._();

  // Color Principal (Azul Pastel con alto contraste)
  static const Color primaryBlue = Color(0xFF2E6DA4);
  static const Color primaryBlueHover = Color(0xFF255B8B);
  static const Color primaryBlueLight = Color(0xFF4A89C2);
  static const Color primaryBlueSoft = Color(0xFFEBF4FC); // Azul muy clarito (casi blanco)
  static const Color primaryBlueSubtle = Color(0xFFF0F7FF);

  // Fondos
  static const Color background = Color(0xFFFFFFFF); // Blanco puro para tarjetas
  static const Color scaffoldBackground = Color(0xFFF8F9FA); // Tono crema/gris levísimo
  static const Color surface = Color(0xFFF1F5F9); // Gris claro para controles secundarios
  static const Color surfaceCard = Color(0xFFFFFFFF);

  // Textos
  static const Color textPrimary = Color(0xFF1E293B);   // Slate 800 para legibilidad máxima
  static const Color textSecondary = Color(0xFF64748B); // Gris para etiquetas secundarias
  static const Color textOnPrimary = Color(0xFFFFFFFF); // Blanco para contraste sobre el azul principal

  // Bordes y separadores
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderFocus = Color(0xFF2E6DA4);

  // Estados
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEF2F2);
}
