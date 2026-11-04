import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Sección de Acciones Rápidas:
/// Row con 3 botones compuestos circulares ("Historial de ventas", "Retirar dinero", "Calculadora de ahorro").
class QuickActions extends StatelessWidget {
  final VoidCallback? onHistoryTap;
  final VoidCallback? onWithdrawTap;
  final VoidCallback? onCalculatorTap;

  const QuickActions({
    super.key,
    this.onHistoryTap,
    this.onWithdrawTap,
    this.onCalculatorTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildActionItem(
          icon: Icons.history_rounded,
          label: 'Historial de\nventas',
          onTap: onHistoryTap,
        ),
        _buildActionItem(
          icon: Icons.payments_outlined,
          label: 'Retirar\ndinero',
          onTap: onWithdrawTap,
        ),
        _buildActionItem(
          icon: Icons.calculate_outlined,
          label: 'Calculadora\nde ahorro',
          onTap: onCalculatorTap,
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.primaryBlueSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.25),
                  width: 1.2,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors.primaryBlue,
                size: 26,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
