import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/commission_calculator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../ui/widgets/custom_button.dart';
import '../../../../ui/widgets/custom_text_field.dart';
import '../widgets/commission_summary_card.dart';

/// Pantalla principal interactiva del calculador de comisiones de Loopa.
class CommissionCalculatorScreen extends StatefulWidget {
  const CommissionCalculatorScreen({super.key});

  @override
  State<CommissionCalculatorScreen> createState() => _CommissionCalculatorScreenState();
}

class _CommissionCalculatorScreenState extends State<CommissionCalculatorScreen> {
  final TextEditingController _amountController = TextEditingController(text: '50000');
  late CommissionResult _currentResult;

  // Montos rápidos típicos de comercios recurrentes en Colombia
  final List<double> _quickAmounts = [
    25000,   // Microventa (< 40k)
    40000,   // Umbral exacto
    75000,   // Venta promedio
    150000,  // Compra canasta recurrente
    500000,  // Venta mayorista
  ];

  @override
  void initState() {
    super.initState();
    _recalculate(50000);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _recalculate(double amount) {
    setState(() {
      _currentResult = CommissionCalculator.calculate(amount);
    });
  }

  void _onAmountChanged(String text) {
    final double amount = CurrencyFormatter.parseAmount(text);
    _recalculate(amount);
  }

  void _selectQuickAmount(double amount) {
    _amountController.text = amount.toInt().toString();
    _recalculate(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'LOOPA',
                style: TextStyle(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            const Text('Calculadora de Venta'),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado de valor para el tendero
              const Text(
                'Comisiones Transparentes',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              const Text(
                'Calcula en tiempo real cuánto recibes por cada venta y cuánto ahorras frente a comisiones tradicionales.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Campo de entrada de venta
              CustomTextField(
                controller: _amountController,
                label: 'Monto de la Venta (COP)',
                hint: '0',
                prefixText: '\$',
                onChanged: _onAmountChanged,
                helperText: CommissionCalculator.getRuleDescription(_currentResult.transactionAmount),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear, size: 20, color: AppColors.textSecondary),
                  onPressed: () {
                    _amountController.clear();
                    _recalculate(0);
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Chips de valores predeterminados
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickAmounts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final double amount = _quickAmounts[index];
                    final bool isSelected = _currentResult.transactionAmount == amount;
                    return ChoiceChip(
                      label: Text(
                        CurrencyFormatter.formatCOP(amount),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? AppColors.textOnPrimary : AppColors.textPrimary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: AppColors.surface,
                      showCheckmark: false,
                      side: BorderSide(
                        color: isSelected ? AppColors.primaryBlue : AppColors.borderLight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                      ),
                      onSelected: (_) => _selectQuickAmount(amount),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Tarjeta de Resumen en Tiempo Real
              CommissionSummaryCard(result: _currentResult),
              const SizedBox(height: AppDimensions.lg),

              // Tarjeta explicativa de las reglas matemáticas de Loopa
              _buildRulesInfoCard(),
              const SizedBox(height: AppDimensions.xl),

              // Botón de Acción Principal en Azul Pastel de Alto Contraste
              CustomButton(
                text: 'Procesar Cobro con Loopa',
                icon: Icons.payments_outlined,
                onPressed: _currentResult.isValid && _currentResult.transactionAmount > 0
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.primaryBlue,
                            content: Text(
                              'Cobro generado por ${CurrencyFormatter.formatCOP(_currentResult.transactionAmount)}. Recibirás ${CurrencyFormatter.formatCOP(_currentResult.netMerchantAmount)} neto.',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            ),
                          ),
                        );
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRulesInfoCard() {
    return Container(
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.rule_outlined, size: 20, color: AppColors.primaryBlue),
              SizedBox(width: AppDimensions.sm),
              Text(
                'Reglas de Negocio Loopa',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          _buildRuleItem(
            range: 'Menos de \$40.000 COP',
            formula: '2.5% + \$150 COP',
            description: 'Diseñado para compras pequeñas y recurrentes.',
          ),
          const SizedBox(height: AppDimensions.sm),
          _buildRuleItem(
            range: '\$40.000 COP hasta \$10.000.000 COP',
            formula: '\$850 + \$150 COP (\$1.000 COP tarifa plana)',
            description: 'Ahorro masivo sin comisiones porcentuales abusivas.',
          ),
        ],
      ),
    );
  }

  Widget _buildRuleItem({
    required String range,
    required String formula,
    required String description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(Icons.check_circle, size: 14, color: AppColors.primaryBlue),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  children: [
                    TextSpan(
                      text: '$range: ',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(
                      text: formula,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 22, top: 2),
          child: Text(
            description,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
