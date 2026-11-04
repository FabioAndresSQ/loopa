import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Teclado numérico compacto integrado para la tarjeta de Cobro Rápido.
/// Distribución en rejilla 3x4: [1-9], ['.', '0', '⌫'].
class CompactKeypad extends StatelessWidget {
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onDeletePressed;

  const CompactKeypad({
    super.key,
    required this.onDigitPressed,
    required this.onDeletePressed,
  });

  @override
  Widget build(BuildContext context) {
    // Definición de las 4 filas del teclado compacto
    final List<List<dynamic>> rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', Icons.backspace_outlined],
    ];

    return SizedBox(
      width: 154,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: rows.map((row) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: row.map((item) {
                return _buildKeyItem(item);
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKeyItem(dynamic item) {
    final bool isIcon = item is IconData;

    return Material(
      color: const Color(0xFFF1F5F9), // Gris claro suave para los botones
      borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          if (isIcon) {
            onDeletePressed();
          } else {
            onDigitPressed(item as String);
          }
        },
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        child: Container(
          width: 46,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
          ),
          child: isIcon
              ? Icon(item, size: 18, color: AppColors.textPrimary)
              : Text(
                  item as String,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
