import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Pantalla de Cobro (CobroScreen): Datáfono digital de pantalla completa.
/// 
/// Escenarios:
/// 1. Teclado y digitación con cálculo de comisión en tiempo real (_mostrarQR == false).
/// 2. Estado de cobro con código QR y temporizador de 5 segundos (_mostrarQR == true).
/// 3. Estado de éxito de pago con retorno automático en 3 segundos (_pagoExitoso == true).
class CobroScreen extends StatefulWidget {
  const CobroScreen({super.key});

  @override
  State<CobroScreen> createState() => _CobroScreenState();
}

class _CobroScreenState extends State<CobroScreen> {
  // Variables de gestión de estado requeridas
  String _montoDigitado = "";
  bool _mostrarQR = false;
  bool _pagoExitoso = false;

  // Temporizadores para la simulación de escucha activa y retorno automático
  Timer? _timerSimulacionPago;
  Timer? _timerRetornoAutomatico;

  // Máximo número de dígitos para evitar desbordamiento
  static const int _maxDigitos = 8;

  @override
  void dispose() {
    _timerSimulacionPago?.cancel();
    _timerRetornoAutomatico?.cancel();
    super.dispose();
  }

  /// Convierte _montoDigitado a double de forma segura
  double get _montoNumerico {
    if (_montoDigitado.isEmpty) return 0.0;
    return CurrencyFormatter.parseAmount(_montoDigitado);
  }

  /// Calcula la comisión en tiempo real según las reglas de negocio estrictas:
  /// - Menor a 40.000 COP: 2.5% + 150 COP.
  /// - Mayor o igual a 40.000 COP (hasta 10.000.000 COP): Tarifa plana de 850 + 150 COP (1.000 COP).
  double _calcularComision(double monto) {
    if (monto <= 0) return 0.0;
    if (monto < 40000.0) {
      return (monto * 0.025) + 150.0;
    } else {
      return 850.0 + 150.0; // 1.000 COP fija
    }
  }

  /// Texto dinámico y descriptivo de la comisión
  String get _textoComision {
    final double monto = _montoNumerico;
    if (monto <= 0) {
      return "Comisión Loopa: \$0 COP";
    }
    final double comision = _calcularComision(monto);
    final String comisionFormateada = CurrencyFormatter.formatCOP(
      comision,
      includeDecimals: monto < 40000.0,
    );
    return "Comisión Loopa: $comisionFormateada COP";
  }

  /// Formatea el visor con el símbolo $ y separadores de miles
  String get _visorMontoFormateado {
    if (_montoDigitado.isEmpty) return "\$ 0";
    if (_montoDigitado.contains('.')) {
      final partes = _montoDigitado.split('.');
      final double entero = double.tryParse(partes[0]) ?? 0;
      final String enteroFormateado = CurrencyFormatter.formatCOP(entero).replaceAll('\$ ', '');
      return "\$ $enteroFormateado.${partes[1]}";
    }
    return CurrencyFormatter.formatCOP(_montoNumerico);
  }

  /// Agrega un dígito o punto al buffer
  void _presionarDigito(String caracter) {
    if (_montoDigitado.length >= _maxDigitos) return;

    HapticFeedback.lightImpact();

    setState(() {
      if (caracter == '.') {
        if (!_montoDigitado.contains('.')) {
          if (_montoDigitado.isEmpty) {
            _montoDigitado = "0.";
          } else {
            _montoDigitado += ".";
          }
        }
        return;
      }

      if (_montoDigitado.isEmpty) {
        if (caracter == "0") return; // Evita ceros a la izquierda
        _montoDigitado = caracter;
      } else {
        _montoDigitado += caracter;
      }
    });
  }

  /// Borra el último caracter
  void _borrarDigito() {
    if (_montoDigitado.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _montoDigitado = _montoDigitado.substring(0, _montoDigitado.length - 1);
    });
  }

  /// Inicia el estado de cobro con código QR y el temporizador de 5 segundos
  void _generarQR() {
    if (_montoNumerico <= 0) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _mostrarQR = true;
      _pagoExitoso = false;
    });

    // Inicia temporizador de 5 segundos para simular que el cliente pagó
    _timerSimulacionPago?.cancel();
    _timerSimulacionPago = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _pagoExitoso = true;
      });

      // Temporizador de 3 segundos para volver automáticamente al HomePage
      _timerRetornoAutomatico?.cancel();
      _timerRetornoAutomatico = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        Navigator.of(context).pop();
      });
    });
  }

  /// Cancela el cobro y vuelve al teclado
  void _cancelarCobro() {
    _timerSimulacionPago?.cancel();
    HapticFeedback.lightImpact();
    setState(() {
      _mostrarQR = false;
      _pagoExitoso = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Fondo blanco inmaculado
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _pagoExitoso
            ? const SizedBox.shrink()
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                color: AppColors.textPrimary,
                onPressed: () {
                  _timerSimulacionPago?.cancel();
                  _timerRetornoAutomatico?.cancel();
                  Navigator.of(context).pop();
                },
              ),
        centerTitle: true,
        title: Text(
          _pagoExitoso
              ? ''
              : (_mostrarQR ? 'Código de Pago' : 'Datáfono Digital'),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _construirCuerpoSegunEstado(),
        ),
      ),
    );
  }

  Widget _construirCuerpoSegunEstado() {
    // Escenario 3: Estado de Éxito
    if (_pagoExitoso) {
      return _construirEscenarioExito();
    }

    // Escenario 2: Estado de Cobro (Código QR)
    if (_mostrarQR) {
      return _construirEscenarioQR();
    }

    // Escenario 1: Estado Inicial (Teclado y Digitación)
    return _construirEscenarioTeclado();
  }

  // ===========================================================================
  // ESCENARIO 1: TECLADO Y DIGITACIÓN (_mostrarQR == false)
  // ===========================================================================
  Widget _construirEscenarioTeclado() {
    final bool montoValido = _montoNumerico > 0;

    return Padding(
      key: const ValueKey('escenario_teclado'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        children: [
          // 1. Visor Superior (Tercio superior de la pantalla)
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _visorMontoFormateado,
                      style: const TextStyle(
                        fontSize: 54, // Tamaño muy grande (50-60)
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary, // Color oscuro
                        letterSpacing: -1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Texto dinámico y pequeño en azul pastel con la comisión exacta
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      key: ValueKey(_textoComision),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueSoft,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                      ),
                      child: Text(
                        _textoComision,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue, // Azul pastel
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Teclado Numérico Integral (Botones circulares amplios)
          Expanded(
            flex: 6,
            child: Center(
              child: _construirTecladoCircular(),
            ),
          ),

          // 3. Botón "Generar QR" en la parte inferior
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: montoValido ? _generarQR : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  disabledBackgroundColor: const Color(0xFFE2E8F0), // Gris claro cuando está deshabilitado
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xFF94A3B8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                ),
                child: const Text('Generar QR'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Construye el grid amplio y despejado de botones circulares (1-9, '.', '0', backspace)
  Widget _construirTecladoCircular() {
    final List<List<dynamic>> filas = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', Icons.backspace_outlined],
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: filas.map((fila) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: fila.map((item) {
              return _construirBotonCircular(item);
            }).toList(),
          );
        }).toList(),
      ),
    );
  }

  /// Botón numérico circular amplio para minimizar errores en mostrador
  Widget _construirBotonCircular(dynamic item) {
    final bool esIcono = item is IconData;

    return Material(
      color: const Color(0xFFF8FAFC), // Gris claro suave
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        splashColor: AppColors.primaryBlue.withValues(alpha: 0.15),
        highlightColor: AppColors.primaryBlue.withValues(alpha: 0.08),
        onTap: () {
          if (esIcono) {
            _borrarDigito();
          } else {
            _presionarDigito(item as String);
          }
        },
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          ),
          child: esIcono
              ? Icon(item, size: 24, color: AppColors.textPrimary)
              : Text(
                  item as String,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }

  // ===========================================================================
  // ESCENARIO 2: ESTADO DE COBRO CON CÓDIGO QR (_mostrarQR == true)
  // ===========================================================================
  Widget _construirEscenarioQR() {
    final String montoFormateado = CurrencyFormatter.formatCOP(_montoNumerico);

    return Center(
      key: const ValueKey('escenario_qr'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(),

            // Texto en la parte superior: "Monto a cobrar: $Monto"
            Text(
              "Monto a cobrar: $montoFormateado",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pide al cliente escanear con Nequi, Daviplata o cualquier app bancaria',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),

            // Código QR estático grande con borde grueso en azul pastel
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                // Borde grueso en color azul pastel
                border: Border.all(
                  color: AppColors.primaryBlue,
                  width: 5.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withValues(alpha: 0.18),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Gráfico geométrico emulando un código QR nítido
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: CustomPaint(
                        size: const Size(204, 204),
                        painter: _QrEstaticoPainter(),
                      ),
                    ),
                    // Badge central con logo Loopa
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Text(
                        'LOOPA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Indicador sutil de escucha activa (simulación de espera)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Esperando confirmación del pago...',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),

            const Spacer(),

            // TextButton rojo: "Cancelar Cobro" (regresa al teclado)
            TextButton(
              onPressed: _cancelarCobro,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: const Text('Cancelar Cobro'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // ESCENARIO 3: ESTADO DE ÉXITO (_pagoExitoso == true)
  // ===========================================================================
  Widget _construirEscenarioExito() {
    final String montoFormateado = CurrencyFormatter.formatCOP(_montoNumerico);

    return Center(
      key: const ValueKey('escenario_exito'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ícono de check gigante en color verde
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.success, width: 3.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.success.withValues(alpha: 0.22),
                    blurRadius: 28,
                    spreadRadius: 4,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 70,
                color: AppColors.success, // Verde vibrante
              ),
            ),
            const SizedBox(height: 32),

            // Texto grande: "¡Pago Exitoso!"
            const Text(
              '¡Pago Exitoso!',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 12),

            // Texto más pequeño con el monto recibido
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Text(
                'Monto recibido: $montoFormateado',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Mensaje informativo del retorno
            const Text(
              'Regresando al inicio para el siguiente cliente...',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Painter para dibujar un código QR estático de alta nitidez
class _QrEstaticoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;

    const double cornerSize = 42.0;

    // Tres marcadores angulares característicos del QR
    _dibujarMarcador(canvas, const Offset(0, 0), cornerSize, paint);
    _dibujarMarcador(canvas, Offset(size.width - cornerSize, 0), cornerSize, paint);
    _dibujarMarcador(canvas, Offset(0, size.height - cornerSize), cornerSize, paint);

    // Malla de datos interiores
    const int grid = 15;
    final double step = size.width / grid;

    for (int i = 0; i < grid; i++) {
      for (int j = 0; j < grid; j++) {
        final bool enEsquinaSupIzq = i < 4 && j < 4;
        final bool enEsquinaSupDer = i > grid - 5 && j < 4;
        final bool enEsquinaInfIzq = i < 4 && j > grid - 5;
        final bool enCentroLogo = (i >= 5 && i <= 9) && (j >= 5 && j <= 9);

        if (!enEsquinaSupIzq && !enEsquinaSupDer && !enEsquinaInfIzq && !enCentroLogo) {
          final double x = i * step + step * 0.15;
          final double y = j * step + step * 0.15;

          if ((i * 7 + j * 13 + (i ^ j)) % 3 != 0) {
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

  void _dibujarMarcador(Canvas canvas, Offset offset, double size, Paint paint) {
    // Cuadro exterior
    final Rect exterior = Rect.fromLTWH(offset.dx, offset.dy, size, size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(exterior, const Radius.circular(8)),
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0,
    );

    // Cuadro macizo interior
    final Rect interior = Rect.fromCenter(
      center: exterior.center,
      width: size * 0.44,
      height: size * 0.44,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(interior, const Radius.circular(4)),
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
