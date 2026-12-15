import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Fondo ambiental animado sutil minimalista blanco para Loopa.
class LoopaAmbientBackground extends StatefulWidget {
  final Widget child;
  const LoopaAmbientBackground({super.key, required this.child});

  @override
  State<LoopaAmbientBackground> createState() => _LoopaAmbientBackgroundState();
}

class _LoopaAmbientBackgroundState extends State<LoopaAmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) => CustomPaint(
              painter: _AmbientWavesPainter(_ctrl.value),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientWavesPainter extends CustomPainter {
  final double t;
  _AmbientWavesPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.scaffoldBackground,
    );

    final angle = t * 2 * math.pi;
    final p1 = Offset(
      size.width * (0.26 + 0.14 * math.sin(angle)),
      size.height * (0.20 + 0.10 * math.cos(angle)),
    );
    final p2 = Offset(
      size.width * (0.78 + 0.12 * math.cos(angle * 0.8)),
      size.height * (0.74 + 0.10 * math.sin(angle * 0.8)),
    );
    final p3 = Offset(
      size.width * (0.55 + 0.08 * math.sin(angle * 0.5)),
      size.height * (0.42 + 0.08 * math.cos(angle * 0.5)),
    );

    final blob1 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFE2E8F0).withValues(alpha: 0.52),
          const Color(0xFFFAFAFA).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: p1, radius: size.longestSide * 0.46));
    canvas.drawCircle(p1, size.longestSide * 0.46, blob1);

    final blob2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFCBD5E1).withValues(alpha: 0.34),
          const Color(0xFFFAFAFA).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: p2, radius: size.longestSide * 0.42));
    canvas.drawCircle(p2, size.longestSide * 0.42, blob2);

    final blob3 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD1FAE5).withValues(alpha: 0.22),
          const Color(0xFFFAFAFA).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: p3, radius: size.longestSide * 0.32));
    canvas.drawCircle(p3, size.longestSide * 0.32, blob3);
  }

  @override
  bool shouldRepaint(_AmbientWavesPainter old) => old.t != t;
}

/// Isologo completo estático de Loopa para encabezados, navbar y perfil.
class LoopaIsologoBadge extends StatelessWidget {
  final double height;
  final bool showWordmark;
  final bool showTagline;

  const LoopaIsologoBadge({
    super.key,
    this.height = 36,
    this.showWordmark = true,
    this.showTagline = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = showWordmark ? height * 2.55 : height;
    return CustomPaint(
      size: Size(width, height),
      painter: _LoopaIsologoPainter(
        progress: 0.65,
        successMode: false,
        playOnce: false,
        staticMode: true,
        showWordmark: showWordmark,
        showTagline: showTagline,
      ),
    );
  }
}

/// Isologo completo animado de Loopa con ciclo DRAW -> FILL -> HOLD -> RESET.
class LoopaLogoLoader extends StatefulWidget {
  final double width;
  final double height;
  final bool showControls;
  final bool successMode;
  final bool playOnce;
  final bool showTagline;

  const LoopaLogoLoader({
    super.key,
    this.width = 190,
    this.height = 78,
    this.showControls = false,
    this.successMode = false,
    this.playOnce = false,
    this.showTagline = true,
  });

  @override
  State<LoopaLogoLoader> createState() => _LoopaLogoLoaderState();
}

class _LoopaLogoLoaderState extends State<LoopaLogoLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.playOnce ? 1900 : 4200),
    );
    if (widget.playOnce) {
      _ctrl.forward();
    } else {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _LoopaIsologoPainter(
              progress: _ctrl.value,
              successMode: widget.successMode,
              playOnce: widget.playOnce,
              staticMode: false,
              showWordmark: true,
              showTagline: widget.showTagline,
            ),
          ),
        ),
        if (widget.showControls) ...[
          const SizedBox(width: 8),
          LoopaTooltip(
            message: _paused ? 'Reanudar animación' : 'Pausar animación',
            child: InkWell(
              onTap: () {
                setState(() {
                  _paused = !_paused;
                  if (_paused) {
                    _ctrl.stop();
                  } else {
                    _ctrl.repeat();
                  }
                });
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  _paused ? 'Play' : 'Pausar',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          LoopaTooltip(
            message: 'Reiniciar animación',
            child: InkWell(
              onTap: () {
                setState(() => _paused = false);
                _ctrl.reset();
                _ctrl.repeat();
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Icon(Icons.refresh_rounded, size: 14, color: AppColors.inkMuted),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LoopaIsologoPainter extends CustomPainter {
  final double progress;
  final bool successMode;
  final bool playOnce;
  final bool staticMode;
  final bool showWordmark;
  final bool showTagline;

  _LoopaIsologoPainter({
    required this.progress,
    required this.successMode,
    required this.playOnce,
    required this.staticMode,
    required this.showWordmark,
    required this.showTagline,
  });

  double _ease(double v) {
    final c = v.clamp(0.0, 1.0);
    return 0.5 - 0.5 * math.cos(math.pi * c);
  }

  void _drawPartial(Canvas canvas, Path path, Paint paint, double p) {
    if (p <= 0) return;
    if (p >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * p);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final baseW = showWordmark ? 250.0 : 96.0;
    const baseH = 96.0;
    final primary = successMode ? AppColors.success : AppColors.ink;

    double fillOp = 1.0;
    double groupOp = 1.0;
    double drawT = 1.0;

    if (!staticMode) {
      final cycleMs = playOnce ? 1900.0 : 4200.0;
      final ms = progress * cycleMs;
      if (playOnce) {
        drawT = (ms / 950.0).clamp(0.0, 1.0);
        fillOp = ms >= 720 ? _ease((ms - 720) / 520) : 0.0;
      } else {
        drawT = (ms / 1850.0).clamp(0.0, 1.0);
        if (ms < 1650) {
          fillOp = 0.0;
        } else if (ms < 2350) {
          fillOp = _ease((ms - 1650) / 700);
        } else if (ms < 3650) {
          fillOp = 1.0;
        } else {
          fillOp = 1.0 - _ease((ms - 3650) / 480);
          groupOp = 1.0 - _ease((ms - 3650) / 550);
        }
      }
    }

    canvas.save();
    canvas.scale(size.width / baseW, size.height / baseH);

    // 1) Anillo de expansión en modo éxito
    if (successMode && !staticMode && fillOp > 0) {
      final pulseOp = (1.0 - fillOp) * 0.35;
      if (pulseOp > 0.01) {
        final ringR = 34.0 + fillOp * 16.0;
        canvas.drawCircle(
          const Offset(48, 48),
          ringR,
          Paint()
            ..color = AppColors.success.withValues(alpha: pulseOp)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    // 2) Isotipo: squircle minimalista con cinta infinita Loopa + emblema $L
    final boxRect = const Rect.fromLTWH(10, 10, 76, 76);
    final boxPath = Path()..addRRect(RRect.fromRectAndRadius(boxRect, const Radius.circular(22)));

    if (fillOp > 0) {
      final bgPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: successMode
              ? [const Color(0xFF059669), const Color(0xFF047857)]
              : [const Color(0xFF192837), const Color(0xFF0F172A)],
        ).createShader(boxRect);
      bgPaint.color = bgPaint.color.withValues(alpha: fillOp * groupOp);
      canvas.saveLayer(boxRect, Paint()..color = Color.fromRGBO(255, 255, 255, fillOp * groupOp));
      canvas.drawPath(boxPath, bgPaint);
      canvas.restore();
    }

    final strokePaint = Paint()
      ..color = primary.withValues(alpha: groupOp)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    _drawPartial(canvas, boxPath, strokePaint, staticMode ? 1.0 : _ease(drawT * 1.45));

    // Cinta curva interior (lazo continuo de Loopa)
    final ribbonColor = (fillOp > 0.45 ? Colors.white.withValues(alpha: 0.20) : primary.withValues(alpha: 0.20))
        .withValues(alpha: 0.22 * groupOp);
    final ribbonPath = Path()
      ..moveTo(22, 62)
      ..cubicTo(22, 30, 74, 66, 74, 34);
    _drawPartial(
      canvas,
      ribbonPath,
      Paint()
        ..color = ribbonColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round,
      staticMode ? 1.0 : _ease((drawT - 0.12) * 1.5),
    );

    final innerColor = (fillOp > 0.45 ? Colors.white : primary).withValues(alpha: groupOp);
    final innerPaint = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Signo $ estilizado
    final dollarPath = Path()
      ..moveTo(35, 29)
      ..lineTo(35, 67)
      ..moveTo(42, 36)
      ..cubicTo(42, 31.5, 28, 31.5, 28, 36.5)
      ..cubicTo(28, 42, 42, 42, 42, 48.5)
      ..cubicTo(42, 54, 28, 54, 28, 49);
    _drawPartial(canvas, dollarPath, innerPaint, staticMode ? 1.0 : _ease((drawT - 0.14) * 1.6));

    if (successMode) {
      // Check de confirmación elegante junto al $
      final checkPath = Path()
        ..moveTo(49, 49)
        ..lineTo(57, 58)
        ..lineTo(72, 39);
      _drawPartial(
        canvas,
        checkPath,
        innerPaint..strokeWidth = 3.8,
        staticMode ? 1.0 : _ease((drawT - 0.26) * 1.7),
      );
    } else {
      // L estilizada de Loopa con remate curvo
      final lPath = Path()
        ..moveTo(52, 30)
        ..lineTo(52, 57)
        ..quadraticBezierTo(52, 63, 58, 63)
        ..lineTo(70, 63);
      _drawPartial(
        canvas,
        lPath,
        innerPaint..strokeWidth = 3.4,
        staticMode ? 1.0 : _ease((drawT - 0.24) * 1.65),
      );
    }

    // 3) Wordmark "loopa" + micro-etiqueta "CO · FINTECH"
    if (showWordmark) {
      final wordPaint = Paint()
        ..color = primary.withValues(alpha: groupOp)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final letters = <Path>[
        // l
        Path()
          ..moveTo(104, 29)
          ..lineTo(104, 59)
          ..quadraticBezierTo(104, 63, 108, 63),
        // o
        Path()..addOval(Rect.fromCircle(center: const Offset(125, 51), radius: 11.5)),
        // o
        Path()..addOval(Rect.fromCircle(center: const Offset(154, 51), radius: 11.5)),
        // p
        Path()
          ..moveTo(173, 40)
          ..lineTo(173, 74)
          ..addOval(Rect.fromCircle(center: const Offset(184.5, 51), radius: 11.5)),
        // a
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(214, 51), radius: 11.5))
          ..moveTo(225.5, 40)
          ..lineTo(225.5, 62.5),
      ];

      for (int i = 0; i < letters.length; i++) {
        final p = staticMode ? 1.0 : _ease((drawT - (0.18 + i * 0.09)) * 1.85);
        _drawPartial(canvas, letters[i], wordPaint, p);
      }

      if (showTagline) {
        final tagOp = (staticMode ? 1.0 : _ease((fillOp * 0.6) + (drawT > 0.75 ? 0.45 : 0.0))) * groupOp;
        if (tagOp > 0.05) {
          final tp = TextPainter(
            text: TextSpan(
              text: successMode ? 'PAGO CONFIRMADO' : 'POS · BRE-B · DIAN',
              style: TextStyle(
                fontSize: 9.2,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.9,
                color: (successMode ? AppColors.success : AppColors.inkMuted).withValues(alpha: tagOp),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, const Offset(104, 71));
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoopaIsologoPainter old) =>
      old.progress != progress || old.successMode != successMode || old.staticMode != staticMode;
}

/// Overlay de carga con Isologo Loopa animado (post-login, sincronización, transacciones).
class LoopaLoadingOverlay extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<String> steps;

  const LoopaLoadingOverlay({
    super.key,
    required this.title,
    this.subtitle = 'Sincronizando con GatewayLoopa y SuiteCRM...',
    this.steps = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.scaffoldBackground.withValues(alpha: 0.90),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.92, end: 1.0),
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderLight),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.08),
                blurRadius: 42,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoopaLogoLoader(width: 220, height: 92),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.3),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted, height: 1.4),
              ),
              if (steps.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: steps
                      .map((st) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 10,
                                  height: 10,
                                  child: CircularProgressIndicator(strokeWidth: 1.6, color: AppColors.ink),
                                ),
                                const SizedBox(width: 6),
                                Text(st, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkMuted)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ],
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: const LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: AppColors.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tooltip estilizado minimalista coherente con Loopa.
class LoopaTooltip extends StatelessWidget {
  final String message;
  final Widget child;

  const LoopaTooltip({super.key, required this.message, required this.child});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      waitDuration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(9),
        boxShadow: [
          BoxShadow(color: AppColors.ink.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      textStyle: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
      child: child,
    );
  }
}

enum LoopaToastType { success, info, warning, error }

/// Tooltips de confirmación flotantes animados con el estilo minimalista de Loopa.
class LoopaToast {
  LoopaToast._();

  static OverlayEntry? _active;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    LoopaToastType type = LoopaToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _timer?.cancel();
    _active?.remove();
    _active = null;

    final resolvedType = _inferType(message, type);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) {
        final isDesktop = MediaQuery.sizeOf(ctx).width >= 900;
        return Positioned(
          top: isDesktop ? 22 : null,
          bottom: isDesktop ? null : 82,
          left: 16,
          right: 16,
          child: IgnorePointer(
            child: Center(
              child: _LoopaToastPill(message: message, type: resolvedType),
            ),
          ),
        );
      },
    );

    _active = entry;
    overlay.insert(entry);
    _timer = Timer(duration, () {
      entry.remove();
      if (_active == entry) _active = null;
    });
  }

  static LoopaToastType _inferType(String msg, LoopaToastType requested) {
    if (requested != LoopaToastType.info) return requested;
    final lower = msg.toLowerCase();
    if (lower.contains('error') || lower.contains('no se pudo') || lower.contains('agotado') || lower.contains('inválid')) {
      return LoopaToastType.error;
    }
    if (lower.contains('confirmad') ||
        lower.contains('felicitaciones') ||
        lower.contains('exitosa') ||
        lower.contains('emitida') ||
        lower.contains('guardado') ||
        lower.contains('actualizad') ||
        lower.contains('creado') ||
        lower.contains('copiado') ||
        lower.contains('sincronizados')) {
      return LoopaToastType.success;
    }
    return LoopaToastType.info;
  }
}

class _LoopaToastPill extends StatelessWidget {
  final String message;
  final LoopaToastType type;

  const _LoopaToastPill({required this.message, required this.type});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color badgeBg, Color iconColor, Color border) = switch (type) {
      LoopaToastType.success => (Icons.check_circle_rounded, AppColors.successSoft, AppColors.success, const Color(0xFFA7F3D0)),
      LoopaToastType.warning => (Icons.schedule_rounded, AppColors.warningSoft, AppColors.warning, const Color(0xFFFDE68A)),
      LoopaToastType.error => (Icons.error_outline_rounded, AppColors.errorSoft, AppColors.error, const Color(0xFFFECDD3)),
      LoopaToastType.info => (Icons.info_outline_rounded, AppColors.surface, AppColors.ink, AppColors.borderStrong),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: badgeBg, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Painter de confeti festivo multi-forma para celebración de pagos y eventos exitosos.
class LoopaConfettiOverlay extends StatefulWidget {
  final Color accentColor;
  const LoopaConfettiOverlay({super.key, this.accentColor = AppColors.success});

  @override
  State<LoopaConfettiOverlay> createState() => _LoopaConfettiOverlayState();
}

class _LoopaConfettiOverlayState extends State<LoopaConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_Particle> _parts;

  @override
  void initState() {
    super.initState();
    final r = math.Random();
    final cols = [AppColors.ink, widget.accentColor, AppColors.warning, const Color(0xFF3B82F6), AppColors.inkMuted];
    _parts = List.generate(
      54,
      (i) {
        final angle = (r.nextDouble() * math.pi * 1.4) - math.pi * 1.2;
        final speed = 130.0 + r.nextDouble() * 190.0;
        return _Particle(
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 40,
          size: r.nextDouble() * 5.5 + 3.5,
          rotSpeed: (r.nextDouble() - 0.5) * 10,
          isCircle: i % 3 == 0,
          color: cols[r.nextInt(cols.length)],
        );
      },
    );
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CustomPaint(
          painter: _ConfettiPainter(_ctrl.value, _parts),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _Particle {
  final double vx;
  final double vy;
  final double size;
  final double rotSpeed;
  final bool isCircle;
  final Color color;
  _Particle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotSpeed,
    required this.isCircle,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_Particle> parts;
  _ConfettiPainter(this.t, this.parts);

  @override
  void paint(Canvas canvas, Size size) {
    final op = (1.0 - math.pow(t, 1.4)).clamp(0.0, 1.0);
    if (op <= 0) return;
    final origin = Offset(size.width / 2, 74);
    for (final p in parts) {
      final dx = origin.dx + p.vx * t;
      final dy = origin.dy + p.vy * t + 320 * t * t;
      final paint = Paint()..color = p.color.withValues(alpha: op);
      if (p.isCircle) {
        canvas.drawCircle(Offset(dx, dy), p.size * 0.55, paint);
      } else {
        canvas.save();
        canvas.translate(dx, dy);
        canvas.rotate(p.rotSpeed * t);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size * 1.4, height: p.size * 0.8),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
