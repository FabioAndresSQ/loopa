import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/commission_calculator.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Tarjeta que muestra el desglose en tiempo real de la comisión y los beneficios de Loopa.
class CommissionSummaryCard extends StatelessWidget {
  final CommissionResult result;

  const CommissionSummaryCard({
    super.key,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFlat = result.isFlatRate;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(
          color: isFlat ? AppColors.primaryBlue.withValues(alpha: 0.3) : AppColors.borderLight,
          width: isFlat ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: AppDimensions.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header con Badge de Estado / Modalidad
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Desglose de Liquidación',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              _buildTierBadge(result.tier),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          // Total Neto a Recibir (Gran métrica principal)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Monto neto que recibes en tu cuenta',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatCOP(result.netMerchantAmount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlue,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // Filas de desglose
          _buildRow(
            label: 'Monto de la Venta',
            value: CurrencyFormatter.formatCOP(result.transactionAmount),
            isBold: true,
          ),
          const Divider(),

          if (result.tier == CommissionTier.microTransaction) ...[
            _buildRow(
              label: 'Comisión porcentual (2.5%)',
              value: CurrencyFormatter.formatCOP(result.variableFee, includeDecimals: true),
            ),
            const SizedBox(height: AppDimensions.sm),
            _buildRow(
              label: 'Costo fijo de procesamiento',
              value: CurrencyFormatter.formatCOP(result.processingFixedFee),
            ),
          ] else if (result.tier == CommissionTier.flatRate || result.tier == CommissionTier.outOfRange) ...[
            _buildRow(
              label: 'Tarifa plana base Loopa',
              value: CurrencyFormatter.formatCOP(result.baseFixedFee),
            ),
            const SizedBox(height: AppDimensions.sm),
            _buildRow(
              label: 'Costo fijo de procesamiento',
              value: CurrencyFormatter.formatCOP(result.processingFixedFee),
            ),
          ] else ...[
            _buildRow(
              label: 'Comisión total',
              value: '\$ 0',
            ),
          ],

          const Divider(),
          _buildRow(
            label: 'Total Comisión Loopa',
            value: '- ${CurrencyFormatter.formatCOP(result.totalCommission)}',
            valueColor: AppColors.error,
            isBold: true,
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            result.transactionAmount > 0
                ? 'Tasa efectiva: ${result.effectivePercentage.toStringAsFixed(2)}%'
                : '',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),

          // Banner de Ahorro para el Tendero
          if (result.estimatedSavings > 0) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.savings_outlined, color: AppColors.success, size: 20),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      'Ahorraste ${CurrencyFormatter.formatCOP(result.estimatedSavings)} vs pasarelas estándar.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow({
    required String label,
    required String value,
    Color? valueColor,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildTierBadge(CommissionTier tier) {
    String label;
    Color bg;
    Color text;

    switch (tier) {
      case CommissionTier.flatRate:
        label = 'TARIFA PLANA';
        bg = AppColors.primaryBlue;
        text = AppColors.textOnPrimary;
        break;
      case CommissionTier.microTransaction:
        label = 'MICRO-VENTA';
        bg = AppColors.primaryBlueSoft;
        text = AppColors.primaryBlue;
        break;
      case CommissionTier.outOfRange:
        label = '> 10M COP';
        bg = AppColors.warning.withValues(alpha: 0.15);
        text = AppColors.warning;
        break;
      case CommissionTier.invalid:
        label = 'PENDIENTE';
        bg = AppColors.borderLight;
        text = AppColors.textSecondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: text,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
