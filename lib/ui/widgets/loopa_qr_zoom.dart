import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/loopa_url_opener.dart';
import 'loopa_logo_loader.dart';

/// Caja reutilizable para cualquier código QR de Loopa con acción de ampliación inmersiva.
class LoopaZoomableQrBox extends StatelessWidget {
  final String data;
  final double size;
  final String title;
  final String? subtitle;
  final String? badge;
  final bool showNfcHint;
  final VoidCallback? onOpenExternal;

  const LoopaZoomableQrBox({
    super.key,
    required this.data,
    required this.size,
    required this.title,
    this.subtitle,
    this.badge,
    this.showNfcHint = false,
    this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => LoopaQrZoom.open(
        context,
        data: data,
        title: title,
        subtitle: subtitle,
        badge: badge,
        showNfcHint: showNfcHint,
        onOpenExternal: onOpenExternal,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(size >= 160 ? 14 : 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(size >= 160 ? 20 : 12),
              border: Border.all(color: AppColors.borderStrong, width: size >= 160 ? 1.5 : 1.1),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: QrImageView(
              data: data,
              version: QrVersions.auto,
              size: size,
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.zoom_out_map_rounded, size: 13, color: AppColors.ink),
                SizedBox(width: 5),
                Text(
                  'Toca para ampliar QR',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista inmersiva a pantalla completa para ampliar cualquier QR (Pago o Reseñas Google).
class LoopaQrZoom {
  LoopaQrZoom._();

  static Future<void> open(
    BuildContext context, {
    required String data,
    required String title,
    String? subtitle,
    String? badge,
    bool showNfcHint = false,
    VoidCallback? onOpenExternal,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: AppColors.ink.withValues(alpha: 0.72),
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => _LoopaQrZoomView(
          data: data,
          title: title,
          subtitle: subtitle,
          badge: badge,
          showNfcHint: showNfcHint,
          onOpenExternal: onOpenExternal,
        ),
        transitionsBuilder: (_, anim, _, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
          return FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: Tween(begin: 0.88, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _LoopaQrZoomView extends StatelessWidget {
  final String data;
  final String title;
  final String? subtitle;
  final String? badge;
  final bool showNfcHint;
  final VoidCallback? onOpenExternal;

  const _LoopaQrZoomView({
    required this.data,
    required this.title,
    this.subtitle,
    this.badge,
    required this.showNfcHint,
    this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final qrSize = (screen.shortestSide * 0.62).clamp(220.0, 340.0);
    final isLink = data.startsWith('http');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: GestureDetector(
                onTap: () {}, // evitar cerrar al tocar dentro de la tarjeta
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 48,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const LoopaIsologoBadge(height: 28, showWordmark: true),
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.surface,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.ink),
                              tooltip: 'Cerrar vista ampliada',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (badge != null && badge!.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                            decoration: BoxDecoration(
                              color: showNfcHint ? AppColors.warningSoft : AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: showNfcHint ? AppColors.warning : AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.ink, width: 2),
                          ),
                          child: QrImageView(
                            data: data,
                            version: QrVersions.auto,
                            size: qrSize,
                            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
                            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink),
                          ),
                        ),
                        if (showNfcHint) ...[
                          const SizedBox(height: 14),
                          const LoopaNfcWaveBadge(label: 'Escanea el QR o acerca tu celular por NFC'),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: data));
                                LoopaToast.show(context, 'Código / enlace copiado', type: LoopaToastType.success);
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copiar'),
                            ),
                            if (isLink)
                              ElevatedButton.icon(
                                onPressed: () {
                                  if (onOpenExternal != null) {
                                    onOpenExternal!();
                                  } else {
                                    openExternalUrl(data);
                                  }
                                },
                                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                label: const Text('Abrir Enlace'),
                              ),
                            ElevatedButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.surface,
                                foregroundColor: AppColors.ink,
                              ),
                              icon: const Icon(Icons.fullscreen_exit_rounded, size: 16),
                              label: const Text('Cerrar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Insignia animada con ondas NFC concéntricas para reseñas y mostrador.
class LoopaNfcWaveBadge extends StatefulWidget {
  final String label;
  const LoopaNfcWaveBadge({super.key, this.label = 'Compatible con NFC y QR'});

  @override
  State<LoopaNfcWaveBadge> createState() => _LoopaNfcWaveBadgeState();
}

class _LoopaNfcWaveBadgeState extends State<LoopaNfcWaveBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final wave = _ctrl.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: (1 - wave).clamp(0.0, 0.7),
                      child: Transform.scale(
                        scale: 0.7 + wave * 0.7,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.ink, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                    const Icon(Icons.nfc_rounded, size: 15, color: AppColors.ink),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.label,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Transición de entrada escalonada suave estilo Loopa para cards y bloques.
class LoopaStaggeredEntrance extends StatelessWidget {
  final Widget child;
  final int delayMs;

  const LoopaStaggeredEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + delayMs.clamp(0, 320)),
      curve: Curves.easeOutCubic,
      builder: (_, t, inner) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: inner,
        ),
      ),
      child: child,
    );
  }
}
