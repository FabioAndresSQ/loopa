import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/commission_calculator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../ui/widgets/custom_button.dart';

/// Modal que muestra el código QR dinámico generado para el cobro en el datáfono digital.
class QrPaymentSheet extends StatelessWidget {
  final double amount;
  final String merchantName;
  final VoidCallback onReset;

  const QrPaymentSheet({
    super.key,
    required this.amount,
    required this.merchantName,
    required this.onReset,
  });

  static Future<void> show(
    BuildContext context, {
    required double amount,
    required String merchantName,
    required VoidCallback onReset,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QrPaymentSheet(
        amount: amount,
        merchantName: merchantName,
        onReset: onReset,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CommissionResult result = CommissionCalculator.calculate(amount);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Título
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Código QR de Cobro',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      merchantName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Contenedor del Código QR Estilizado con Loopa Branding
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                border: Border.all(color: AppColors.borderLight, width: 1.5),
              ),
              child: Column(
                children: [
                  // Simulación gráfica de QR de alta fidelidad
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Patrón geométrico estilo QR
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: CustomPaint(
                            size: const Size(176, 176),
                            painter: _QrPatternPainter(),
                          ),
                        ),
                        // Logo Loopa en el centro del QR
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: const Text(
                            'LOOPA',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textOnPrimary,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Monto a Cobrar en grande
                  Text(
                    CurrencyFormatter.formatCOP(amount),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pide a tu cliente escanear desde cualquier app bancaria',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Fila de resumen de liquidación
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueSoft,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Comisión Loopa',
                        style: TextStyle(fontSize: 11, color: AppColors.primaryBlue),
                      ),
                      Text(
                        CurrencyFormatter.formatCOP(result.totalCommission),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    height: 28,
                    width: 1,
                    color: AppColors.primaryBlue.withValues(alpha: 0.2),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Recibirás en tu cuenta',
                        style: TextStyle(fontSize: 11, color: AppColors.primaryBlue),
                      ),
                      Text(
                        CurrencyFormatter.formatCOP(result.netMerchantAmount),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Botones de acción
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Nueva Venta',
                    isOutlined: true,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onReset();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'Listo',
                    onPressed: () {
                      Navigator.of(context).pop();
                      onReset();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Painter para generar visualmente un patrón tipo código QR con esquinas de alineación.
class _QrPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;

    const double cornerSize = 40.0;

    // 3 marcadores angulares típicos de un código QR
    _drawFinderPattern(canvas, const Offset(0, 0), cornerSize, paint);
    _drawFinderPattern(canvas, Offset(size.width - cornerSize, 0), cornerSize, paint);
    _drawFinderPattern(canvas, Offset(0, size.height - cornerSize), cornerSize, paint);

    // Malla de puntos decorativos
    const int grid = 14;
    final double step = size.width / grid;

    for (int i = 0; i < grid; i++) {
      for (int j = 0; j < grid; j++) {
        // Omite las esquinas de los marcadores y el centro
        final double x = i * step + step / 4;
        final double y = j * step + step / 4;
        final bool inTopLeft = i < 4 && j < 4;
        final bool inTopRight = i > grid - 5 && j < 4;
        final bool inBottomLeft = i < 4 && j > grid - 5;
        final bool inCenter = (i >= 5 && i <= 8) && (j >= 5 && j <= 8);

        if (!inTopLeft && !inTopRight && !inBottomLeft && !inCenter) {
          if ((i * 7 + j * 13) % 3 != 0) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, step * 0.7, step * 0.7),
                const Radius.circular(2),
              ),
              paint,
            );
          }
        }
      }
    }
  }

  void _drawFinderPattern(Canvas canvas, Offset offset, double size, Paint paint) {
    // Marco exterior
    final Rect outer = Rect.fromLTWH(offset.dx, offset.dy, size, size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(6)),
      paint..style = PaintingStyle.stroke..strokeWidth = 6,
    );

    // Cuadro interior
    final Rect inner = Rect.fromCenter(
      center: outer.center,
      width: size * 0.45,
      height: size * 0.45,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner, const Radius.circular(3)),
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
