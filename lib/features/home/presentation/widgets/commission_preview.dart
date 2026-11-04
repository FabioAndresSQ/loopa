import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/commission_calculator.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Indicador dinámico de transparencia de comisiones Loopa.
/// Se ubica directamente debajo del visor de monto para mostrar en tiempo real
/// la regla aplicada, la comisión y el ahorro obtenido.
class CommissionPreview extends StatelessWidget {
  final double amount;

  const CommissionPreview({
    super.key,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    if (amount <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textSecondary),
            SizedBox(width: 6),
            Text(
              'Digita un valor para ver tu comisión y ahorro en tiempo real',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final CommissionResult result = CommissionCalculator.calculate(amount);
    final bool isFlat = result.isFlatRate;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Fila explicativa dinámica
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isFlat ? AppColors.primaryBlueSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            border: Border.all(
              color: isFlat ? AppColors.primaryBlue.withValues(alpha: 0.3) : AppColors.borderLight,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isFlat ? Icons.check_circle_outline_rounded : Icons.calculate_outlined,
                size: 15,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary),
                    children: [
                      TextSpan(
                        text: isFlat
                            ? 'Tarifa Plana (\$850 + \$150): '
                            : 'Micro-tarifa (2.5% + \$150): ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: CurrencyFormatter.formatCOP(result.totalCommission),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const TextSpan(text: ' • Recibes: '),
                      TextSpan(
                        text: CurrencyFormatter.formatCOP(result.netMerchantAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),

        // Badge de ahorro significativo si aplica
        if (result.estimatedSavings > 0) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.savings_outlined, size: 13, color: AppColors.success),
              const SizedBox(width: 4),
              Text(
                'Ahorras ${CurrencyFormatter.formatCOP(result.estimatedSavings)} frente a pasarelas tradicionales',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
