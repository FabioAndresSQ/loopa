import 'package:flutter/material.dart';

/// Paleta de colores institucional para Loopa.
/// 
/// Regla de diseño: Fondo blanco y un azul pastel (no muy claro) con 
/// excelente contraste (WCAG AA/AAA) para botones y elementos clave.
class AppColors {
  AppColors._();

  // Color Principal (Azul Pastel con contraste óptimo)
  static const Color primaryBlue = Color(0xFF2E6DA4); // Azul pastel con presencia y alto contraste (>5.5:1)
  static const Color primaryBlueHover = Color(0xFF255B8B);
  static const Color primaryBlueLight = Color(0xFF4A89C2);
  static const Color primaryBlueSoft = Color(0xFFE9F2F9); // Tono pastel tenue para fondos de tarjetas/chips

  // Fondos
  static const Color background = Color(0xFFFFFFFF); // Blanco puro
  static const Color surface = Color(0xFFF8FAFC);    // Blanco sutil para tarjetas secundarias
  static const Color surfaceCard = Color(0xFFFFFFFF);

  // Textos
  static const Color textPrimary = Color(0xFF1E293B);   // Slate 800 para legibilidad máxima
  static const Color textSecondary = Color(0xFF64748B); // Slate 500 para etiquetas secundarias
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
