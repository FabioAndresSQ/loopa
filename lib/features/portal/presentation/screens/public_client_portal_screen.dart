import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/loopa_gateway_client.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../core/utils/loopa_url_opener.dart';
import '../../../../ui/widgets/loopa_city_picker.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../../ui/widgets/loopa_qr_zoom.dart';

/// Portal Público sin Login (ruta /cliente):
/// 1) Consulta por cédula de perfil, puntos y compras verificadas across Loopa.
/// 2) Wizard 3D paso a paso para actualizar datos completos de facturación y contacto.
/// 3) Catálogo interactivo de negocios Loopa con sus productos y precios.
class PublicClientPortalScreen extends StatefulWidget {
  const PublicClientPortalScreen({super.key});

  @override
  State<PublicClientPortalScreen> createState() => _PublicClientPortalScreenState();
}

class _PublicClientPortalScreenState extends State<PublicClientPortalScreen>
    with SingleTickerProviderStateMixin {
  static const String _gatewayUrl = String.fromEnvironment(
    'LOOPA_GATEWAY_URL',
    defaultValue: 'https://gate.ingedevsolutions.com',
  );

  final LoopaGatewayClient _api = LoopaGatewayClient.instance;
  final LoopaStore _fmt = LoopaStore.instance;

  int _tab = 0; // 0 = Mi Consulta (Cédula), 1 = Actualizar Datos (Wizard 3D), 2 = Comercios y Productos
  int _wizardStep = 0; // 0, 1, 2
  bool _wizardForward = true;

  bool _searchingClient = false;
  bool _savingClient = false;
  bool _savedSuccess = false;
  bool _loadingComercios = false;

  final _docSearchCtrl = TextEditingController();
  Map<String, dynamic>? _portalData;
  List<Map<String, dynamic>> _comercios = [];
  Map<String, dynamic>? _selectedComercio;
  String _comercioSearch = '';

  // Campos del Wizard paso a paso
  String _tipoId = 'CC';
  final _dvCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  String _regimen = 'no_responsable_iva';
  bool _fidelizado = true;

  late final AnimationController _ambient3dCtrl;

  @override
  void initState() {
    super.initState();
    _api.baseUrl = _gatewayUrl;
    _ambient3dCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    _loadComercios();
  }

  @override
  void dispose() {
    _ambient3dCtrl.dispose();
    _docSearchCtrl.dispose();
    _dvCtrl.dispose();
    _nombreCtrl.dispose();
    _apellidoCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadComercios() async {
    setState(() => _loadingComercios = true);
    try {
      final list = await _api.getPublicComercios();
      if (!mounted) return;
      setState(() => _comercios = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingComercios = false);
    }
  }

  Future<void> _lookupByCedula() async {
    final doc = _docSearchCtrl.text.trim();
    if (doc.length < 3) {
      LoopaToast.show(context, 'Ingresa un número de cédula o NIT válido', type: LoopaToastType.warning);
      return;
    }
    setState(() {
      _searchingClient = true;
      _savedSuccess = false;
    });
    try {
      final data = await _api.getPublicCliente(doc);
      if (!mounted) return;
      _applyPortalData(data);
      final found = data['encontrado'] == true;
      LoopaToast.show(
        context,
        found ? 'Perfil y compras cargados' : 'Documento nuevo: puedes registrar tus datos en el paso a paso',
        type: found ? LoopaToastType.success : LoopaToastType.info,
      );
    } catch (e) {
      if (!mounted) return;
      LoopaToast.show(context, e.toString(), type: LoopaToastType.error);
    } finally {
      if (mounted) setState(() => _searchingClient = false);
    }
  }

  void _applyPortalData(Map<String, dynamic> data) {
    _portalData = data;
    final c = data['cliente'] as Map?;
    if (c != null) {
      _tipoId = (c['tipoIdentificacion'] ?? 'CC').toString().toUpperCase();
      if (!['CC', 'NIT', 'CE'].contains(_tipoId)) _tipoId = 'CC';
      _dvCtrl.text = (c['digitoVerificacion'] ?? '').toString();
      _nombreCtrl.text = (c['nombre'] ?? '').toString();
      _apellidoCtrl.text = (c['apellido'] ?? '').toString();
      _emailCtrl.text = (c['email'] ?? '').toString();
      _phoneCtrl.text = (c['telefono'] ?? '').toString();
      _cityCtrl.text = (c['ciudad'] ?? '').toString();
      _addrCtrl.text = (c['direccion'] ?? '').toString();
      final reg = (c['regimenTributario'] ?? 'no_responsable_iva').toString();
      _regimen = ['no_responsable_iva', 'responsable_iva', 'regimen_simple'].contains(reg) ? reg : 'no_responsable_iva';
      _fidelizado = c['fidelizado'] == true;
    }
    setState(() {});
  }

  Future<void> _saveWizard() async {
    final doc = _docSearchCtrl.text.trim();
    if (doc.length < 3 || _nombreCtrl.text.trim().isEmpty) {
      LoopaToast.show(context, 'Completa tu cédula y nombre en el Paso 1', type: LoopaToastType.warning);
      setState(() {
        _wizardForward = false;
        _wizardStep = 0;
      });
      return;
    }
    setState(() => _savingClient = true);
    try {
      final updated = await _api.updatePublicCliente(doc, {
        'tipoIdentificacion': _tipoId,
        if (_tipoId == 'NIT' && _dvCtrl.text.trim().isNotEmpty) 'digitoVerificacion': _dvCtrl.text.trim(),
        'nombre': _nombreCtrl.text.trim(),
        if (_apellidoCtrl.text.trim().isNotEmpty) 'apellido': _apellidoCtrl.text.trim(),
        if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
        if (_phoneCtrl.text.trim().isNotEmpty) 'telefono': _phoneCtrl.text.trim(),
        if (_addrCtrl.text.trim().isNotEmpty) 'direccion': _addrCtrl.text.trim(),
        if (_cityCtrl.text.trim().isNotEmpty) 'ciudad': _cityCtrl.text.trim(),
        'regimenTributario': _regimen,
        'fidelizado': _fidelizado,
      });
      if (!mounted) return;
      _applyPortalData(updated);
      setState(() => _savedSuccess = true);
      LoopaToast.show(context, '¡Información de facturación actualizada correctamente!', type: LoopaToastType.success);
    } catch (e) {
      if (!mounted) return;
      LoopaToast.show(context, e.toString(), type: LoopaToastType.error);
    } finally {
      if (mounted) setState(() => _savingClient = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final kbBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isDesktop = w >= 1000;
    final isTablet = w >= 600 && w < 1000;
    final wideLayout = isDesktop || isTablet;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      resizeToAvoidBottomInset: true,
      body: LoopaAmbientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isDesktop ? 1220 : (isTablet ? 900 : 520)),
                  child: Column(
                    children: [
                      _buildTopBar(wideLayout),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            wideLayout ? 28 : 14,
                            wideLayout ? 20 : 12,
                            wideLayout ? 28 : 14,
                            (wideLayout ? 28 : 20) + kbBottom,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LoopaStaggeredEntrance(delayMs: 20, child: _buildHeroHeader(wideLayout)),
                              const SizedBox(height: 16),
                              LoopaStaggeredEntrance(delayMs: 70, child: _buildTabSwitcher()),
                              const SizedBox(height: 16),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 340),
                                switchInCurve: Curves.easeOutCubic,
                                child: KeyedSubtree(
                                  key: ValueKey('tab_$_tab'),
                                  child: switch (_tab) {
                                    0 => _buildConsultaView(wideLayout),
                                    1 => _buildWizardView(wideLayout),
                                    _ => _buildComerciosView(wideLayout),
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_searchingClient || _savingClient)
              Positioned.fill(
                child: LoopaLoadingOverlay(
                  title: _savingClient ? 'Actualizando tu perfil...' : 'Consultando tus compras...',
                  subtitle: 'Conectando con la red de comercios Loopa.',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        border: const Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              LoopaIsologoBadge(height: 34, showTagline: true),
            ],
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 3.5, backgroundColor: AppColors.success),
                    SizedBox(width: 6),
                    Text('Portal Clientes', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    Navigator.of(context).pushReplacementNamed('/');
                  }
                },
                icon: const Icon(Icons.store_mall_directory_outlined, size: 16),
                label: Text(isDesktop ? 'Acceso Comercio' : 'Comercios'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(bool isDesktop) {
    return _Tilt3DContainer(
      ambientAnimation: _ambient3dCtrl,
      maxTilt: 0.035,
      child: Container(
        padding: EdgeInsets.all(isDesktop ? 26 : 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFFFF), Color(0xFFF3F6FA)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(color: AppColors.ink.withValues(alpha: 0.06), blurRadius: 34, offset: const Offset(0, 14)),
          ],
        ),
        child: isDesktop
            ? Row(
                children: [
                  Expanded(
                    flex: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AUTOGESTIÓN SIN CONTRASEÑAS',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.inkMuted),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tus compras, facturación y comercios Loopa en un solo lugar.',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.1),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Consulta con tu cédula tu historial de compras, actualiza paso a paso tus datos para factura electrónica y explora negocios afiliados.',
                          style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  SizedBox(width: 310, child: _build3DIdentityCard()),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tu portal de compras y facturación.',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Consulta con tu cédula, actualiza datos paso a paso y explora catálogos.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 14),
                  _build3DIdentityCard(),
                ],
              ),
      ),
    );
  }

  Widget _build3DIdentityCard() {
    final c = _portalData?['cliente'] as Map?;
    final res = (_portalData?['resumen'] as Map?) ?? {};
    final fullName = c != null ? (c['nombreCompleto'] ?? 'Cliente Loopa').toString() : 'Loopa Pass 3D';
    final doc = c != null ? '${c['tipoIdentificacion']} ${c['documento']}' : (_docSearchCtrl.text.isNotEmpty ? _docSearchCtrl.text : 'Ingresa tu cédula');
    final pts = (c?['puntosFidelidad'] as num?)?.toInt() ?? 0;
    final compras = (res['totalCompras'] as num?)?.toInt() ?? 0;

    return AnimatedBuilder(
      animation: _ambient3dCtrl,
      builder: (_, child) {
        final angle = _ambient3dCtrl.value * math.pi * 2;
        final rx = math.sin(angle) * 0.045;
        final ry = math.cos(angle) * 0.06;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateX(rx)
            ..rotateY(ry),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF192837), Color(0xFF0F172A), Color(0xFF1E3A4C)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: AppColors.ink.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('\$LOOPA PASS', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
                  child: Text('$pts PTS', style: const TextStyle(color: Color(0xFF6EE7B7), fontSize: 10.5, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(fullName, style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 3),
            Text(doc, style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace')),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$compras compras registradas', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                const Icon(Icons.contactless_outlined, color: Colors.white70, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabSwitcher() {
    final tabs = [
      (0, Icons.badge_outlined, 'Consulta Cédula'),
      (1, Icons.auto_fix_high_outlined, 'Actualizar Paso a Paso'),
      (2, Icons.storefront_outlined, 'Comercios (${_comercios.length})'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tabs.map((t) {
        final active = _tab == t.$1;
        return InkWell(
          onTap: () => setState(() => _tab = t.$1),
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: active ? AppColors.ink : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
              boxShadow: active
                  ? [BoxShadow(color: AppColors.ink.withValues(alpha: 0.15), blurRadius: 14, offset: const Offset(0, 6))]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(t.$2, size: 16, color: active ? Colors.white : AppColors.inkMuted),
                const SizedBox(width: 7),
                Text(t.$3, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.ink)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildConsultaView(bool isDesktop) {
    final compras = ((_portalData?['compras'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final resumen = (_portalData?['resumen'] as Map?) ?? {};
    final totalGastado = ((resumen['totalGastadoMinor'] as num?)?.toDouble() ?? 0) / 100.0;
    final found = _portalData?['encontrado'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _portalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('INGRESA TU CÉDULA O NIT', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _docSearchCtrl,
                      onSubmitted: (_) => _lookupByCedula(),
                      decoration: const InputDecoration(
                        hintText: 'Ej. 1012345678 o 900123456',
                        prefixIcon: Icon(Icons.badge_outlined, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _lookupByCedula,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Consultar'),
                  ),
                ],
              ),
              if (_portalData != null) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _miniStat('Compras Totales', '${resumen['totalCompras'] ?? 0}', Icons.shopping_bag_outlined, AppColors.ink),
                    _miniStat('Total Acumulado', _fmt.formatCOP(totalGastado), Icons.payments_outlined, AppColors.success),
                    _miniStat('Comercios Visitados', '${resumen['comerciosVisitados'] ?? 0}', Icons.storefront_outlined, AppColors.ink),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {
                        _tab = 1;
                        _wizardStep = 0;
                        _savedSuccess = false;
                      }),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text(found ? 'Actualizar mis datos (Paso a Paso)' : 'Registrarme Paso a Paso'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_portalData != null) ...[
          const SizedBox(height: 14),
          _portalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('MIS COMPRAS EN LA RED LOOPA', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                const SizedBox(height: 12),
                if (compras.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                    child: const Text('Aún no encontramos compras vinculadas a esta cédula.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
                  )
                else
                  ...compras.map((c) {
                    final total = ((c['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0;
                    final estado = (c['estado'] ?? '').toString();
                    final isPaid = estado == 'pagado';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(color: isPaid ? AppColors.successSoft : AppColors.warningSoft, borderRadius: BorderRadius.circular(11)),
                            child: Icon(isPaid ? Icons.verified_rounded : Icons.schedule_rounded, size: 18, color: isPaid ? AppColors.success : AppColors.warning),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${c['comercioNombre'] ?? 'Comercio Loopa'} · ${c['codigo']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                                const SizedBox(height: 2),
                                Text('${c['tipoPago']} · ${estado.toUpperCase()}${c['facturada'] == true ? ' · Factura DIAN ✓' : ''}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: isPaid ? AppColors.success : AppColors.warning)),
                              ],
                            ),
                          ),
                          Text(_fmt.formatCOP(total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWizardView(bool isDesktop) {
    final steps = ['1. Identidad', '2. Facturación DIAN', '3. Confirmación'];

    return _portalCard(
      child: Stack(
        children: [
          if (_savedSuccess) const Positioned.fill(child: LoopaConfettiOverlay()),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('ACTUALIZACIÓN GUIADA PASO A PASO', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
              const SizedBox(height: 4),
              const Text('Completa tus datos para facturación y fidelización', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              // Stepper animado
              Row(
                children: List.generate(steps.length, (idx) {
                  final active = _wizardStep == idx;
                  final done = _wizardStep > idx || _savedSuccess;
                  return Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _wizardForward = idx >= _wizardStep;
                        _wizardStep = idx;
                        _savedSuccess = false;
                      }),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: done ? AppColors.success : (active ? AppColors.ink : AppColors.surface),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            steps[idx],
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: active || done ? FontWeight.w800 : FontWeight.w500,
                              color: done ? AppColors.success : (active ? AppColors.ink : AppColors.inkMuted),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              // Transición 3D de pasos
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                transitionBuilder: (child, anim) {
                  final rotate = Tween(begin: _wizardForward ? 0.35 : -0.35, end: 0.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
                  return AnimatedBuilder(
                    animation: rotate,
                    builder: (_, inner) => Opacity(
                      opacity: anim.value,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(rotate.value),
                        child: inner,
                      ),
                    ),
                    child: child,
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey('wiz_$_wizardStep\_$_savedSuccess'),
                  child: _savedSuccess
                      ? Column(
                          children: [
                            const LoopaLogoLoader(width: 210, height: 86, successMode: true, playOnce: true),
                            const SizedBox(height: 10),
                            const Text('¡Datos guardados y sincronizados!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('Documento ${_docSearchCtrl.text.trim()} actualizado para facturación DIAN.', style: const TextStyle(color: AppColors.inkMuted)),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton(onPressed: () => setState(() => _tab = 0), child: const Text('Ver mis compras')),
                                const SizedBox(width: 10),
                                ElevatedButton(onPressed: () => setState(() => _tab = 2), child: const Text('Explorar comercios')),
                              ],
                            ),
                          ],
                        )
                      : switch (_wizardStep) {
                          0 => _buildWizardStep1(),
                          1 => _buildWizardStep2(),
                          _ => _buildWizardStep3(),
                        },
                ),
              ),
              if (!_savedSuccess) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_wizardStep > 0)
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _wizardForward = false;
                          _wizardStep -= 1;
                        }),
                        icon: const Icon(Icons.arrow_back_rounded, size: 16),
                        label: const Text('Anterior'),
                      )
                    else
                      const SizedBox.shrink(),
                    if (_wizardStep < 2)
                      ElevatedButton.icon(
                        onPressed: () => setState(() {
                          _wizardForward = true;
                          _wizardStep += 1;
                        }),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text('Siguiente Paso'),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: _saveWizard,
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                        label: const Text('Guardar Mi Información'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWizardStep1() {
    return Column(
      children: [
        LayoutBuilder(
          builder: (_, constraints) {
            final narrow = constraints.maxWidth < 460;
            final tipoField = DropdownButtonFormField<String>(
              initialValue: _tipoId,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: 'CC', child: Text('CC · Cédula', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 'NIT', child: Text('NIT', overflow: TextOverflow.ellipsis)),
                DropdownMenuItem(value: 'CE', child: Text('CE · Extranjería', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _tipoId = v ?? 'CC'),
              decoration: const InputDecoration(labelText: 'Tipo Documento'),
            );
            final docField = TextField(controller: _docSearchCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Cédula o NIT'));
            final dvField = TextField(controller: _dvCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'DV'));
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(flex: 4, child: tipoField),
                      if (_tipoId == 'NIT') ...[
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: dvField),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  docField,
                ],
              );
            }
            return Row(
              children: [
                Expanded(flex: 3, child: tipoField),
                const SizedBox(width: 8),
                Expanded(flex: 5, child: docField),
                if (_tipoId == 'NIT') ...[
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: dvField),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: _nombreCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Nombre o Razón Social'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _apellidoCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Apellido'))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: TextField(controller: _emailCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Correo para recibir facturas'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _phoneCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'WhatsApp / Celular'))),
          ],
        ),
      ],
    );
  }

  Widget _buildWizardStep2() {
    return Column(
      children: [
        LayoutBuilder(
          builder: (_, constraints) {
            final narrow = constraints.maxWidth < 460;
            final cityPicker = LoopaCityPickerField(
              initialValue: _cityCtrl.text,
              onChanged: (v) => setState(() => _cityCtrl.text = v),
            );
            final addrField = TextField(controller: _addrCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Dirección completa'));
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cityPicker,
                  const SizedBox(height: 10),
                  addrField,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: cityPicker),
                const SizedBox(width: 8),
                Expanded(flex: 5, child: addrField),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _regimen,
          items: const [
            DropdownMenuItem(value: 'no_responsable_iva', child: Text('No responsable de IVA')),
            DropdownMenuItem(value: 'responsable_iva', child: Text('Responsable de IVA')),
            DropdownMenuItem(value: 'regimen_simple', child: Text('Régimen Simple de Tributación')),
          ],
          onChanged: (v) => setState(() => _regimen = v ?? 'no_responsable_iva'),
          decoration: const InputDecoration(labelText: 'Régimen Tributario (DIAN)'),
        ),
      ],
    );
  }

  Widget _buildWizardStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderLight)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Resumen de tu perfil fiscal', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 8),
              Text('Documento: $_tipoId ${_docSearchCtrl.text.trim()}${_tipoId == 'NIT' && _dvCtrl.text.trim().isNotEmpty ? '-${_dvCtrl.text.trim()}' : ''}'),
              Text('Nombre: ${_nombreCtrl.text.trim()} ${_apellidoCtrl.text.trim()}'.trim()),
              Text('Correo: ${_emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : 'No indicado'}'),
              Text('Ciudad / Dirección: ${_cityCtrl.text.trim()} ${_addrCtrl.text.trim()}'.trim()),
              Text('Régimen: $_regimen'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          value: _fidelizado,
          onChanged: (v) => setState(() => _fidelizado = v),
          title: const Text('Activar Fidelización Loopa Pass', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          subtitle: const Text('Acumula puntos por cada compra verificada en comercios aliados.', style: TextStyle(fontSize: 12)),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _buildComerciosView(bool isDesktop) {
    if (_selectedComercio != null) {
      final com = _selectedComercio!;
      final prods = ((com['productos'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() => _selectedComercio = null),
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Volver al directorio de negocios'),
          ),
          const SizedBox(height: 12),
          _portalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text((com['nombre'] ?? 'Comercio').toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${com['tipoNegocio'] ?? 'Comercio Loopa'} · ${com['ciudad'] ?? 'Colombia'}${com['whatsapp'] != null && com['whatsapp'].toString().isNotEmpty ? ' · WhatsApp ${com['whatsapp']}' : ''}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                ),
                if ((com['descripcion'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text((com['descripcion'] ?? '').toString(), style: const TextStyle(fontSize: 13)),
                ],
                if ((com['enlaceResena'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          onTap: () => LoopaQrZoom.open(
                            context,
                            data: com['enlaceResena'].toString(),
                            title: 'Reseñas Google · ${com['nombre'] ?? 'Comercio Loopa'}',
                            subtitle: 'Escanea este código QR o acerca tu celular por NFC para dejar una reseña en Google.',
                            badge: 'GOOGLE RESEÑAS',
                            showNfcHint: true,
                            onOpenExternal: () => openExternalUrl(com['enlaceResena'].toString()),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.borderStrong),
                                ),
                                child: QrImageView(
                                  data: com['enlaceResena'].toString(),
                                  version: QrVersions.auto,
                                  size: 96,
                                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
                                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink),
                                ),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                                  child: const Icon(Icons.zoom_out_map_rounded, size: 11, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: isDesktop ? 420 : 250,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LoopaNfcWaveBadge(label: 'Compatible con QR y NFC'),
                              const SizedBox(height: 6),
                              const Row(
                                children: [
                                  Icon(Icons.star_rounded, size: 16, color: AppColors.warning),
                                  SizedBox(width: 5),
                                  Text('RESEÑAS EN GOOGLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.warning)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Califica o consulta las reseñas de ${com['nombre'] ?? 'este comercio'}',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      final url = com['enlaceResena'].toString();
                                      if (!openExternalUrl(url)) {
                                        Clipboard.setData(ClipboardData(text: url));
                                        LoopaToast.show(context, 'Enlace de reseñas copiado al portapapeles', type: LoopaToastType.success);
                                      }
                                    },
                                    icon: const Icon(Icons.rate_review_outlined, size: 16),
                                    label: const Text('Dejar / Ver Reseñas'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: com['enlaceResena'].toString()));
                                      LoopaToast.show(context, 'Enlace de reseñas copiado', type: LoopaToastType.success);
                                    },
                                    icon: const Icon(Icons.copy_rounded, size: 15),
                                    label: const Text('Copiar Link'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 24),
                Text('CATÁLOGO DE PRODUCTOS (${prods.length})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                const SizedBox(height: 12),
                if (prods.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Este comercio opera con cobro directo en caja.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: prods.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 3 : 1,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 108,
                    ),
                    itemBuilder: (_, idx) {
                      final p = prods[idx];
                      final price = ((p['precioMinor'] as num?)?.toDouble() ?? 0) / 100.0;
                      return Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                                  child: Text((p['tipo'] ?? 'bien').toString().toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                                ),
                                if (p['controlaStock'] == true)
                                  Text('Disp: ${p['stock'] ?? 0}', style: const TextStyle(fontSize: 10.5, color: AppColors.success, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            Text((p['nombre'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            Text(_fmt.formatCOP(price), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      );
    }

    final q = _comercioSearch.trim().toLowerCase();
    final filtered = _comercios.where((c) {
      return q.isEmpty ||
          (c['nombre'] ?? '').toString().toLowerCase().contains(q) ||
          (c['ciudad'] ?? '').toString().toLowerCase().contains(q) ||
          (c['tipoNegocio'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    return _portalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DIRECTORIO DE NEGOCIOS LOOPA', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                  Text('Explora comercios y sus productos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
              OutlinedButton.icon(onPressed: _loadComercios, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Actualizar')),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _comercioSearch = v),
            decoration: const InputDecoration(
              hintText: 'Buscar negocio, categoría o ciudad...',
              prefixIcon: Icon(Icons.search_rounded, size: 18),
            ),
          ),
          const SizedBox(height: 14),
          if (_loadingComercios)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: LoopaLogoLoader(width: 170, height: 68)))
          else if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No hay comercios disponibles en este momento.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isDesktop ? 3 : 1,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: 158,
              ),
              itemBuilder: (_, idx) {
                final c = filtered[idx];
                final prods = (c['productos'] as List?) ?? [];
                final nombre = (c['nombre'] ?? 'Comercio').toString();
                final init = nombre.trim().isNotEmpty ? nombre.trim().substring(0, nombre.trim().length >= 2 ? 2 : 1).toUpperCase() : 'LP';
                return _Tilt3DContainer(
                  ambientAnimation: _ambient3dCtrl,
                  maxTilt: 0.04,
                  child: InkWell(
                    onTap: () => setState(() => _selectedComercio = c),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.borderLight),
                        boxShadow: [
                          BoxShadow(color: AppColors.ink.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 8)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(11)),
                                alignment: Alignment.center,
                                child: Text(init, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                    Text((c['ciudad'] ?? 'Colombia').toString().isNotEmpty ? (c['ciudad'] ?? 'Colombia').toString() : 'Colombia',
                                        style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Text(
                            (c['descripcion'] ?? 'Comercio afiliado al ecosistema Loopa POS.').toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Wrap(
                                spacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                                    child: Text('${prods.length} productos', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                  if ((c['enlaceResena'] ?? '').toString().isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.star_rounded, size: 11, color: AppColors.warning),
                                          SizedBox(width: 2),
                                          Text('Google', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.warning)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const Text('Ver catálogo →', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val, IconData icon, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: c),
          const SizedBox(width: 6),
          Text('$label: ', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
          Text(val, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c)),
        ],
      ),
    );
  }

  Widget _portalCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: child,
    );
  }
}

/// Contenedor interactivo con perspectiva 3D ante movimiento del puntero.
class _Tilt3DContainer extends StatefulWidget {
  final Widget child;
  final Animation<double> ambientAnimation;
  final double maxTilt;

  const _Tilt3DContainer({
    required this.child,
    required this.ambientAnimation,
    this.maxTilt = 0.04,
  });

  @override
  State<_Tilt3DContainer> createState() => _Tilt3DContainerState();
}

class _Tilt3DContainerState extends State<_Tilt3DContainer> {
  double _dx = 0;
  double _dy = 0;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) return;
        final rel = box.globalToLocal(e.position);
        final nx = (rel.dx / box.size.width - 0.5).clamp(-0.5, 0.5);
        final ny = (rel.dy / box.size.height - 0.5).clamp(-0.5, 0.5);
        setState(() {
          _dx = nx;
          _dy = ny;
        });
      },
      onExit: (_) => setState(() {
        _dx = 0;
        _dy = 0;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transformAlignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateX(-_dy * widget.maxTilt)
          ..rotateY(_dx * widget.maxTilt),
        child: widget.child,
      ),
    );
  }
}
