import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import 'compact_keypad.dart';

/// Tarjeta Principal: "Cobro Rápido"
/// Incluye visor de monto con Expanded, teclado numérico compacto integrado,
/// banner de comisiones y botón de acción para generar el QR de cobro.
class QuickChargeCard extends StatelessWidget {
  final String formattedAmount;
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback onGenerateQr;
  final bool isButtonEnabled;

  const QuickChargeCard({
    super.key,
    required this.formattedAmount,
    required this.onDigitPressed,
    required this.onDeletePressed,
    required this.onGenerateQr,
    this.isButtonEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título interno
          const Text(
            'Cobro Rápido',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 16),

          // Layout interno dividido: Visor de Monto (Izquierda) + Teclado (Derecha)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Lado Izquierdo: Visor de Monto (Expanded)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formattedAmount,
                          style: const TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            letterSpacing: -1.2,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '\$ Digita el valor a cobrar',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Lado Derecho: Teclado numérico compacto integrado
              CompactKeypad(
                onDigitPressed: onDigitPressed,
                onDeletePressed: onDeletePressed,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Banner de Comisiones
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              // Fondo pastel muy suave (amarillo pastel cálido o gris muy claro)
              color: const Color(0xFFFEF9C3),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: const Color(0xFFFDE047).withValues(alpha: 0.6), width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.monetization_on_outlined,
                  size: 18,
                  color: Color(0xFF854D0E), // Tono ámbar/dorado de contraste
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Menos de 40k: 2.5% + \$150 | Más de 40k: \$850 + \$150',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF854D0E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Botón de Acción ancho en azul pastel
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: isButtonEnabled ? onGenerateQr : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.4),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: const Text('Generar QR de cobro'),
            ),
          ),
        ],
      ),
    );
  }
}
