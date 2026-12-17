import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../core/utils/loopa_nfc_service.dart';
import '../../../../core/utils/loopa_url_opener.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../../ui/widgets/loopa_qr_zoom.dart';

/// Vista dedicada de QR + NFC de Reseñas Google vinculada al campo enlace_resena
/// del módulo Parametrización (LP_Parametrizacion).
class LoopaReviewsQrView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(String msg, {LoopaToastType type}) onToast;

  const LoopaReviewsQrView({
    super.key,
    required this.store,
    required this.isDesktop,
    required this.onToast,
  });

  @override
  State<LoopaReviewsQrView> createState() => _LoopaReviewsQrViewState();
}

class _LoopaReviewsQrViewState extends State<LoopaReviewsQrView> {
  late final TextEditingController _urlCtrl = TextEditingController(
    text: widget.store.enlaceResena,
  );
  final TextEditingController _placeIdCtrl = TextEditingController();
  bool _saving = false;
  bool _writingNfc = false;
  bool _showPlaceHelper = false;
  bool _kioskMode = false;
  bool _savedAnim = false;

  @override
  void didUpdateWidget(covariant LoopaReviewsQrView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final storeUrl = widget.store.enlaceResena;
    if (_urlCtrl.text.trim().isEmpty && storeUrl.isNotEmpty) {
      _urlCtrl.text = storeUrl;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _placeIdCtrl.dispose();
    super.dispose();
  }

  String get _effectiveUrl => _urlCtrl.text.trim().isNotEmpty
      ? _urlCtrl.text.trim()
      : widget.store.enlaceResena;

  bool get _hasValidUrl {
    final uri = Uri.tryParse(_effectiveUrl);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  String? _buildReviewsReadUrl() {
    final raw = _effectiveUrl;
    if (!_hasValidUrl) return null;
    final uri = Uri.parse(raw);
    final placeId = uri.queryParameters['placeid'] ??
        uri.queryParameters['query_place_id'] ??
        _placeIdCtrl.text.trim();
    if (placeId.isNotEmpty) {
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(widget.store.commerceName)}&query_place_id=${Uri.encodeQueryComponent(placeId)}';
    }
    return raw;
  }

  void _openGoogleUrl(String url, String fallbackLabel) {
    final opened = openExternalUrl(url);
    if (opened) {
      widget.onToast('$fallbackLabel en Google', type: LoopaToastType.success);
    } else {
      Clipboard.setData(ClipboardData(text: url));
      widget.onToast('Enlace copiado al portapapeles para abrirlo en tu navegador');
    }
  }

  Future<void> _activateNfcWrite() async {
    if (!_hasValidUrl) {
      widget.onToast('Configura enlace_resena antes de grabar NFC', type: LoopaToastType.warning);
      return;
    }
    setState(() => _writingNfc = true);
    if (isWebNfcSupported) {
      widget.onToast('Acerca la tarjeta o atril NFC a la parte trasera del teléfono...');
    }
    final res = await writeUrlToNfcTag(_effectiveUrl);
    if (!mounted) return;
    setState(() => _writingNfc = false);
    if (res.success) {
      widget.onToast(res.message, type: LoopaToastType.success);
    } else {
      Clipboard.setData(ClipboardData(text: _effectiveUrl));
      widget.onToast(res.message, type: res.supported ? LoopaToastType.warning : LoopaToastType.info);
    }
  }

  void _openZoomQr() {
    if (!_hasValidUrl) return;
    LoopaQrZoom.open(
      context,
      data: _effectiveUrl,
      title: widget.store.commerceName,
      subtitle: 'Escanea el QR o acerca tu celular por NFC para dejarnos tu reseña en Google',
      badge: '★★★★★ GOOGLE REVIEWS · QR + NFC',
      showNfcHint: true,
      onOpenExternal: () => _openGoogleUrl(_effectiveUrl, 'Abriendo formulario de reseña'),
    );
  }

  Future<void> _saveEnlace() async {
    final candidate = _urlCtrl.text.trim();
    if (candidate.isNotEmpty) {
      final uri = Uri.tryParse(candidate);
      if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http') || uri.host.isEmpty) {
        widget.onToast(
          'Ingresa una URL válida que empiece por https://',
          type: LoopaToastType.error,
        );
        return;
      }
    }

    setState(() {
      _saving = true;
      _savedAnim = false;
    });
    try {
      await widget.store.saveEnlaceResena(candidate.isEmpty ? null : candidate);
      if (!mounted) return;
      setState(() => _savedAnim = true);
      widget.onToast(
        candidate.isEmpty
            ? 'Campo enlace_resena limpiado'
            : '¡QR + NFC de reseñas Google guardado y listo!',
        type: LoopaToastType.success,
      );
    } catch (e) {
      if (mounted) widget.onToast(e.toString(), type: LoopaToastType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final com = s.comercioResumen;
    final city = (com['ciudad'] ?? 'Colombia').toString();
    final readUrl = _buildReviewsReadUrl();

    if (_kioskMode) {
      return LoopaStaggeredEntrance(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.borderStrong),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.08),
                    blurRadius: 42,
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
                      const LoopaIsologoBadge(height: 32, showWordmark: true),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _kioskMode = false),
                        icon: const Icon(Icons.close_fullscreen_rounded, size: 15),
                        label: const Text('Salir Mostrador'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _starsPill(),
                  const SizedBox(height: 12),
                  Text(
                    s.commerceName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Escanea el código QR o acerca tu celular por NFC',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 20),
                  if (_hasValidUrl)
                    LoopaZoomableQrBox(
                      data: _effectiveUrl,
                      size: 226,
                      title: s.commerceName,
                      subtitle: 'Califícanos o visualiza nuestras reseñas en Google',
                      badge: '★★★★★ GOOGLE REVIEWS · QR + NFC',
                      showNfcHint: true,
                      onOpenExternal: () => _openGoogleUrl(_effectiveUrl, 'Abriendo formulario de reseña'),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Configura enlace_resena primero para proyectar este QR.'),
                    ),
                  const SizedBox(height: 14),
                  const LoopaNfcWaveBadge(label: 'NFC Activo · Acerca tu teléfono para abrir Google'),
                  const SizedBox(height: 16),
                  if (_hasValidUrl)
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _openGoogleUrl(_effectiveUrl, 'Abriendo formulario de reseña'),
                          icon: const Icon(Icons.rate_review_outlined, size: 17),
                          label: const Text('Dejar Reseña'),
                        ),
                        if (readUrl != null)
                          OutlinedButton.icon(
                            onPressed: () => _openGoogleUrl(readUrl, 'Abriendo reseñas publicadas'),
                            icon: const Icon(Icons.visibility_outlined, size: 17),
                            label: const Text('Ver Reseñas'),
                          ),
                        OutlinedButton.icon(
                          onPressed: _writingNfc ? null : _activateNfcWrite,
                          icon: const Icon(Icons.nfc_rounded, size: 17),
                          label: Text(_writingNfc ? 'Acerque tag NFC...' : 'Grabar Tag NFC'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final qrCard = LoopaStaggeredEntrance(
      delayMs: 60,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(color: AppColors.ink.withValues(alpha: 0.04), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            if (_savedAnim) const Positioned.fill(child: LoopaConfettiOverlay()),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _starsPill(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: _hasValidUrl ? AppColors.successSoft : AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _hasValidUrl ? 'QR + NFC ACTIVO' : 'SIN ENLACE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _hasValidUrl ? AppColors.success : AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Center(
                  child: Column(
                    children: [
                      const LoopaIsologoBadge(height: 28, showWordmark: true),
                      const SizedBox(height: 10),
                      Text(
                        s.commerceName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                      ),
                      Text(
                        '${city.isNotEmpty ? city : 'Colombia'} · Escanea el QR o usa NFC',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _hasValidUrl
                      ? LoopaZoomableQrBox(
                          data: _effectiveUrl,
                          size: 196,
                          title: s.commerceName,
                          subtitle: 'Escanea el QR o acerca tu celular por NFC',
                          badge: '★★★★★ GOOGLE REVIEWS · QR + NFC',
                          showNfcHint: true,
                          onOpenExternal: () => _openGoogleUrl(_effectiveUrl, 'Abriendo formulario de reseña'),
                        )
                      : Container(
                          width: 220,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.qr_code_2_rounded, size: 64, color: AppColors.inkSoft),
                              SizedBox(height: 8),
                              Text(
                                'Aún no has configurado enlace_resena en Parametrización.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: LoopaNfcWaveBadge(
                    label: isWebNfcSupported
                        ? 'Web NFC listo · Toca "Grabar NFC" para programar tarjeta'
                        : 'Compatible con Tag NFC NDEF + Escaneo QR',
                  ),
                ),
                const SizedBox(height: 14),
                if (_hasValidUrl) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.link_rounded, size: 16, color: AppColors.inkMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _effectiveUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _effectiveUrl));
                            widget.onToast('Enlace de reseñas copiado', type: LoopaToastType.success);
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          tooltip: 'Copiar enlace',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _openGoogleUrl(_effectiveUrl, 'Abriendo formulario de reseña'),
                        icon: const Icon(Icons.rate_review_outlined, size: 17),
                        label: const Text('Dejar Reseña'),
                      ),
                      if (readUrl != null)
                        OutlinedButton.icon(
                          onPressed: () => _openGoogleUrl(readUrl, 'Abriendo reseñas publicadas'),
                          icon: const Icon(Icons.reviews_outlined, size: 17),
                          label: const Text('Ver Reseñas'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _openZoomQr,
                        icon: const Icon(Icons.zoom_out_map_rounded, size: 16),
                        label: const Text('Ampliar QR'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _writingNfc ? null : _activateNfcWrite,
                        icon: const Icon(Icons.nfc_rounded, size: 16),
                        label: Text(_writingNfc ? 'Acerque tag...' : 'Grabar Tag NFC'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _kioskMode = true),
                        icon: const Icon(Icons.open_in_full_rounded, size: 16),
                        label: const Text('Modo Mostrador'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );

    final configCard = LoopaStaggeredEntrance(
      delayMs: 140,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'PARAMETRIZACIÓN · CAMPO ENLACE_RESENA',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 4),
            const Text(
              'Conecta tu perfil de Reseñas Google',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Este enlace alimenta automáticamente el código QR ampliable, etiquetas NFC para mostrador, el comprobante post-pago y la vitrina pública.',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _urlCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              onChanged: (_) => setState(() => _savedAnim = false),
              decoration: InputDecoration(
                labelText: 'enlace_resena (URL Google Reviews)',
                hintText: 'https://g.page/r/.../review o https://search.google.com/local/writereview?placeid=...',
                prefixIcon: const Icon(Icons.star_border_rounded, size: 19),
                suffixIcon: _urlCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _urlCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 17),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => setState(() => _showPlaceHelper = !_showPlaceHelper),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Generar enlace desde Google Place ID',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Icon(_showPlaceHelper ? Icons.expand_less : Icons.auto_fix_high_outlined, size: 17),
                  ],
                ),
              ),
            ),
            if (_showPlaceHelper) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _placeIdCtrl,
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      decoration: const InputDecoration(
                        labelText: 'Google Place ID',
                        hintText: 'Ej. ChIJd8BlQ2BZwokRAFUEcm_qrcA',
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        final pid = _placeIdCtrl.text.trim();
                        if (pid.isEmpty) {
                          widget.onToast('Ingresa un Place ID primero');
                          return;
                        }
                        setState(() {
                          _urlCtrl.text =
                              'https://search.google.com/local/writereview?placeid=${Uri.encodeQueryComponent(pid)}';
                          _savedAnim = false;
                        });
                        widget.onToast('Enlace generado. Pulsa Guardar enlace_resena.');
                      },
                      icon: const Icon(Icons.qr_code_rounded, size: 16),
                      label: const Text('Generar URL de Reseñas Google'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _saving ? null : _saveEnlace,
              icon: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(_saving ? 'Guardando enlace_resena...' : 'Guardar enlace_resena'),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('QR + NFC de Reseñas · ¿Cómo funciona?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text('• QR Ampliable: Exhibe el código en caja o amplíalo a pantalla completa para escaneo a distancia.', style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                  SizedBox(height: 3),
                  Text('• NFC Tap: Graba una tarjeta o sticker NFC NDEF con "Grabar Tag NFC" para que tus clientes solo acerquen el celular.', style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                  SizedBox(height: 3),
                  Text('• Post-Pago: Al aprobarse cualquier venta, aparece el mini QR ampliable para invitar al cliente.', style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoopaStaggeredEntrance(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('REPUTACIÓN Y EXPERIENCIA DEL CLIENTE', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                    Text('QR + NFC Reseñas Google · ${s.commerceName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                  ],
                ),
                if (_hasValidUrl)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openZoomQr,
                        icon: const Icon(Icons.zoom_out_map_rounded, size: 17),
                        label: const Text('Ampliar QR'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => setState(() => _kioskMode = true),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
                        label: const Text('Exhibir Mostrador'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (widget.isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 11, child: qrCard),
              const SizedBox(width: 16),
              Expanded(flex: 11, child: configCard),
            ],
          )
        else ...[
          qrCard,
          const SizedBox(height: 14),
          configCard,
        ],
      ],
    );
  }

  Widget _starsPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
          Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
          Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
          Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
          Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
          SizedBox(width: 6),
          Text('RESEÑAS GOOGLE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.warning)),
        ],
      ),
    );
  }
}
