import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Teclado numérico amplio estilo datáfono / POS para digitación rápida y precisa.
class NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback? onClearPressed;

  const NumericKeypad({
    super.key,
    required this.onDigitPressed,
    required this.onDeletePressed,
    this.onClearPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(['1', '2', '3']),
          const SizedBox(height: 10),
          _buildRow(['4', '5', '6']),
          const SizedBox(height: 10),
          _buildRow(['7', '8', '9']),
          const SizedBox(height: 10),
          _buildBottomRow(),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      children: digits.map((digit) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: _KeypadButton(
              label: digit,
              onTap: () {
                HapticFeedback.lightImpact();
                onDigitPressed(digit);
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBottomRow() {
    return Row(
      children: [
        // Botón "00" para digitación ágil de miles en pesos colombianos
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: _KeypadButton(
              label: '00',
              isSpecial: true,
              onTap: () {
                HapticFeedback.lightImpact();
                onDigitPressed('00');
              },
            ),
          ),
        ),
        // Dígito 0
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: _KeypadButton(
              label: '0',
              onTap: () {
                HapticFeedback.lightImpact();
                onDigitPressed('0');
              },
            ),
          ),
        ),
        // Botón Borrar (con soporte para borrado total con long press)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: _KeypadButton(
              icon: Icons.backspace_outlined,
              isSpecial: true,
              onTap: () {
                HapticFeedback.lightImpact();
                onDeletePressed();
              },
              onLongPress: onClearPressed != null
                  ? () {
                      HapticFeedback.mediumImpact();
                      onClearPressed!();
                    }
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSpecial;

  const _KeypadButton({
    this.label,
    this.icon,
    required this.onTap,
    this.onLongPress,
    this.isSpecial = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSpecial ? AppColors.surface : AppColors.background,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        splashColor: AppColors.primaryBlue.withValues(alpha: 0.15),
        highlightColor: AppColors.primaryBlue.withValues(alpha: 0.08),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: AppColors.borderLight, width: 1.0),
          ),
          alignment: Alignment.center,
          child: icon != null
              ? Icon(
                  icon,
                  size: 24,
                  color: AppColors.textPrimary,
                )
              : Text(
                  label!,
                  style: TextStyle(
                    fontSize: isSpecial ? 20 : 24,
                    fontWeight: FontWeight.w700,
                    color: isSpecial ? AppColors.textSecondary : AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
        ),
      ),
    );
  }
}
