import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/commission_calculator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../ui/widgets/custom_button.dart';

/// Estado del flujo de cobro del datáfono.
enum PaymentFlowState {
  /// Esperando a que el cliente escanee y transfiera (5 segundos).
  listening,

  /// Pago confirmado exitosamente (dura 3 segundos antes del retorno automático).
  success,
}

/// Pantalla / Vista de Cobro con QR dinámico y simulación de escucha activa.
class ChargeQrScreen extends StatefulWidget {
  final double amount;
  final String merchantName;

  const ChargeQrScreen({
    super.key,
    required this.amount,
    this.merchantName = 'Tienda Don Pedro',
  });

  @override
  State<ChargeQrScreen> createState() => _ChargeQrScreenState();
}

class _ChargeQrScreenState extends State<ChargeQrScreen>
    with SingleTickerProviderStateMixin {
  PaymentFlowState _flowState = PaymentFlowState.listening;
  Timer? _listeningTimer;
  Timer? _autoReturnTimer;
  int _secondsRemainingToPay = 5;
  int _secondsRemainingToReturn = 3;
  Timer? _countdownTicker;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final CommissionResult _commissionResult;

  @override
  void initState() {
    super.initState();
    _commissionResult = CommissionCalculator.calculate(widget.amount);

    // Animación suave de pulsación para el estado de escucha activa
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startActiveListening();
  }

  @override
  void dispose() {
    _listeningTimer?.cancel();
    _autoReturnTimer?.cancel();
    _countdownTicker?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  /// Inicia el estado de "escucha activa" con simulación de pago a los 5 segundos.
  void _startActiveListening() {
    // Ticker visual de cuenta regresiva
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_flowState == PaymentFlowState.listening) {
        if (_secondsRemainingToPay > 1) {
          setState(() {
            _secondsRemainingToPay--;
          });
        }
      } else if (_flowState == PaymentFlowState.success) {
        if (_secondsRemainingToReturn > 1) {
          setState(() {
            _secondsRemainingToReturn--;
          });
        }
      }
    });

    // Simulación del pago del cliente a los 5 segundos exactos
    _listeningTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      _onPaymentReceived();
    });
  }

  /// Cuando se recibe el pago: hace desaparecer el QR y activa la pantalla de éxito
  void _onPaymentReceived() {
    HapticFeedback.heavyImpact();
    setState(() {
      _flowState = PaymentFlowState.success;
    });

    // Temporizador de 3 segundos para regresar automáticamente al teclado numérico
    _autoReturnTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      _returnToKeypad(paid: true);
    });
  }

  /// Cancela el cobro en curso y regresa de inmediato al teclado numérico.
  void _cancelPayment() {
    _listeningTimer?.cancel();
    _autoReturnTimer?.cancel();
    _countdownTicker?.cancel();
    HapticFeedback.lightImpact();
    _returnToKeypad(paid: false);
  }

  /// Cierra la vista devolviendo si el pago fue completado o cancelado.
  void _returnToKeypad({required bool paid}) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(paid ? _commissionResult : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _flowState != PaymentFlowState.success,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _listeningTimer?.cancel();
          _autoReturnTimer?.cancel();
          _countdownTicker?.cancel();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: _flowState == PaymentFlowState.listening
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: _cancelPayment,
                )
              : const SizedBox.shrink(),
          centerTitle: true,
          title: Text(
            _flowState == PaymentFlowState.listening ? 'Cobro en Curso' : 'Comprobante',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: animation, child: child),
              );
            },
            child: _flowState == PaymentFlowState.listening
                ? _buildListeningView()
                : _buildSuccessView(),
          ),
        ),
      ),
    );
  }

  /// Vista 1: Escucha activa con el QR enmarcado en azul pastel y el monto arriba
  Widget _buildListeningView() {
    return Padding(
      key: const ValueKey('listening_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),

                  // Estado de escucha activa
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueSoft,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                      border: Border.all(
                        color: AppColors.primaryBlue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Escucha activa • Esperando pago (${_secondsRemainingToPay}s)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 1. Monto específico de la venta en la parte superior del QR
                  const Text(
                    'TOTAL A PAGAR',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.formatCOP(widget.amount),
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Comisión Loopa: ${CurrencyFormatter.formatCOP(_commissionResult.totalCommission)} • Recibes: ${CurrencyFormatter.formatCOP(_commissionResult.netMerchantAmount)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Código QR generado en grande, enmarcado en color azul pastel
                  _buildFramedQrCode(),
                  const SizedBox(height: 20),

                  // Indicación amigable para el cliente
                  const Text(
                    'Muestra este código al cliente para pagar desde Bancolombia, Nequi, Daviplata o cualquier app bancaria',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Botón de "Cancelar cobro" para regresar al teclado numérico
          Padding(
            padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
            child: CustomButton(
              text: 'Cancelar cobro',
              isOutlined: true,
              icon: Icons.close_rounded,
              onPressed: _cancelPayment,
            ),
          ),
        ],
      ),
    );
  }

  /// Código QR en grande con marco destacado en azul pastel
  Widget _buildFramedQrCode() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(28),
        // Enmarcado prominente en color azul pastel institucional
        border: Border.all(
          color: AppColors.primaryBlue,
          width: 4.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.15),
            blurRadius: 24,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        width: 230,
        height: 230,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Patrón geométrico tipo QR
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: CustomPaint(
                size: const Size(210, 210),
                painter: _HighResQrPainter(),
              ),
            ),
            // Logo central de Loopa
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'LOOPA',
                style: TextStyle(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vista 2: Mensaje grande de "¡Pago Exitoso!" (El QR desaparece)
  Widget _buildSuccessView() {
    return Padding(
      key: const ValueKey('success_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          // Ícono circular animado de éxito
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.success, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.success.withValues(alpha: 0.2),
                  blurRadius: 24,
                  spreadRadius: 4,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 58,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 28),

          // Mensaje grande de "¡Pago Exitoso!"
          const Text(
            '¡Pago Exitoso!',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'La transacción ha sido confirmada por la red bancaria.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),

          // Tarjeta con detalles de la venta acreditada
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: [
                _buildReceiptRow(
                  label: 'Venta Total',
                  value: CurrencyFormatter.formatCOP(widget.amount),
                  isBold: true,
                ),
                const Divider(),
                _buildReceiptRow(
                  label: 'Comisión Loopa',
                  value: '- ${CurrencyFormatter.formatCOP(_commissionResult.totalCommission)}',
                  valueColor: AppColors.error,
                ),
                const SizedBox(height: 8),
                _buildReceiptRow(
                  label: 'Monto neto acreditado',
                  value: CurrencyFormatter.formatCOP(_commissionResult.netMerchantAmount),
                  valueColor: AppColors.primaryBlue,
                  isBold: true,
                ),
                if (_commissionResult.estimatedSavings > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.savings_outlined, size: 14, color: AppColors.success),
                        const SizedBox(width: 6),
                        Text(
                          'Ahorraste ${CurrencyFormatter.formatCOP(_commissionResult.estimatedSavings)} con Loopa',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const Spacer(),

          // Indicador de regreso automático al teclado en 3 segundos
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Regresando al datáfono en ${_secondsRemainingToReturn}s...',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Botón opcional para volver de inmediato sin esperar los 3s
          CustomButton(
            text: 'Volver ahora',
            icon: Icons.arrow_back_rounded,
            onPressed: () => _returnToKeypad(paid: true),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildReceiptRow({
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
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Painter para el patrón del código QR con esquinas de detección y alta definición.
class _HighResQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;

    const double cornerSize = 44.0;

    // Marcadores angulares de detección QR
    _drawFinderPattern(canvas, const Offset(0, 0), cornerSize, paint);
    _drawFinderPattern(canvas, Offset(size.width - cornerSize, 0), cornerSize, paint);
    _drawFinderPattern(canvas, Offset(0, size.height - cornerSize), cornerSize, paint);

    // Malla de datos
    const int grid = 16;
    final double step = size.width / grid;

    for (int i = 0; i < grid; i++) {
      for (int j = 0; j < grid; j++) {
        // Zonas reservadas: esquinas y centro donde va el logo
        final bool inTopLeft = i < 4 && j < 4;
        final bool inTopRight = i > grid - 5 && j < 4;
        final bool inBottomLeft = i < 4 && j > grid - 5;
        final bool inCenter = (i >= 5 && i <= 10) && (j >= 6 && j <= 9);

        if (!inTopLeft && !inTopRight && !inBottomLeft && !inCenter) {
          final double x = i * step + step * 0.15;
          final double y = j * step + step * 0.15;

          // Patrón pseudo-aleatorio determinista para emular datos reales
          if ((i * 11 + j * 17 + (i ^ j)) % 3 != 0) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, step * 0.7, step * 0.7),
                const Radius.circular(2.5),
              ),
              paint,
            );
          }
        }
      }
    }
  }

  void _drawFinderPattern(Canvas canvas, Offset offset, double size, Paint paint) {
    // Marco exterior con esquinas redondeadas
    final Rect outer = Rect.fromLTWH(offset.dx, offset.dy, size, size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(8)),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5,
    );

    // Cuadro macizo interior
    final Rect inner = Rect.fromCenter(
      center: outer.center,
      width: size * 0.44,
      height: size * 0.44,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner, const Radius.circular(4)),
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
