import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../../ui/widgets/loopa_qr_zoom.dart';
import '../../../home/presentation/screens/home_screen.dart';

/// Vista de Login conectada al GatewayLoopa con persistencia de sesión,
/// acceso rápido para comercio registrado, soporte offline cuando no hay internet
/// y opción para ingresar con otro comercio.
class LoginScreen extends StatefulWidget {
  final bool skipAutoRestore;

  const LoginScreen({super.key, this.skipAutoRestore = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String _gatewayUrl = String.fromEnvironment(
    'LOOPA_GATEWAY_URL',
    defaultValue: 'https://gate.ingedevsolutions.com',
  );

  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _checkingSession = true;
  bool _submitting = false;
  bool _postLoginLoading = false;
  bool _obscurePass = true;
  bool _rememberPass = true;
  bool _usingOtherCommerce = false;
  SavedCommerceAccount? _remembered;
  String? _errorMsg;
  int _phraseIndex = 0;
  Timer? _phraseTimer;

  static const _phrases = [
    'Cobra inmediato con códigos QR dinámicos Bre-B y PSE Openpay.',
    'Controla inventario en tiempo real y vende desde cualquier dispositivo.',
    'Soporte offline inteligente para seguir cobrando aunque falle internet.',
  ];

  @override
  void initState() {
    super.initState();
    _phraseTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() => _phraseIndex = (_phraseIndex + 1) % _phrases.length);
    });
    _bootstrapLogin();
  }

  Future<void> _bootstrapLogin() async {
    final store = LoopaStore.instance;
    if (!widget.skipAutoRestore) {
      final restored = await store.tryRestoreSession();
      if (restored && mounted) {
        _navigateToHome(isOffline: store.isOfflineSession);
        return;
      }
    }
    final saved = await store.getRememberedAccount();
    if (!mounted) return;
    setState(() {
      _remembered = saved;
      _checkingSession = false;
      if (saved != null && !_usingOtherCommerce) {
        _userCtrl.text = saved.username;
        if (saved.rememberPassword && (saved.savedPassword ?? '').isNotEmpty) {
          _passCtrl.text = saved.savedPassword!;
        }
        _rememberPass = saved.rememberPassword;
      }
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _switchToOtherCommerce() {
    setState(() {
      _usingOtherCommerce = true;
      _errorMsg = null;
      _userCtrl.clear();
      _passCtrl.clear();
    });
  }

  void _useSavedCommerce() {
    if (_remembered == null) return;
    setState(() {
      _usingOtherCommerce = false;
      _errorMsg = null;
      _userCtrl.text = _remembered!.username;
      _passCtrl.text = _remembered!.savedPassword ?? '';
      _rememberPass = _remembered!.rememberPassword;
    });
  }

  void _navigateToHome({required bool isOffline}) {
    LoopaToast.show(
      context,
      isOffline
          ? '¡Acceso sin conexión activado para ${LoopaStore.instance.commerceName}!'
          : '¡Bienvenido a ${LoopaStore.instance.commerceName}!',
      type: isOffline ? LoopaToastType.warning : LoopaToastType.success,
    );
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, anim, _, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.025), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Future<void> _submitLogin() async {
    if (_userCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _errorMsg = 'Ingresa tu usuario y contraseña.');
      return;
    }

    setState(() {
      _submitting = true;
      _postLoginLoading = true;
      _errorMsg = null;
    });

    try {
      await Future.wait([
        LoopaStore.instance.loginAndLoad(
          baseUrl: _gatewayUrl,
          user: _userCtrl.text,
          password: _passCtrl.text,
          rememberPassword: _rememberPass,
        ),
        Future.delayed(const Duration(milliseconds: 780)),
      ]);
      if (!mounted) return;
      _navigateToHome(isOffline: LoopaStore.instance.isOfflineSession);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _postLoginLoading = false;
        _errorMsg = e.toString();
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 980;
    final isTablet = width >= 600 && width < 980;
    final kbBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: LoopaAmbientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    isDesktop ? 40 : (isTablet ? 32 : 18),
                    24,
                    isDesktop ? 40 : (isTablet ? 32 : 18),
                    28 + kbBottom,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 1140 : (isTablet ? 740 : 450)),
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 11, child: _buildHero(isDesktop: true, isTablet: false)),
                              const SizedBox(width: 52),
                              Expanded(flex: 9, child: _buildLoginCard()),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHero(isDesktop: false, isTablet: isTablet),
                              const SizedBox(height: 20),
                              _buildLoginCard(),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            if (_checkingSession)
              const Positioned.fill(
                child: LoopaLoadingOverlay(
                  title: 'Verificando sesión...',
                  subtitle: 'Comprobando credenciales guardadas y conectividad.',
                ),
              ),
            if (_postLoginLoading)
              Positioned.fill(
                child: LoopaLoadingOverlay(
                  title: 'Cargando tu comercio...',
                  subtitle: 'Validando sesión y trayendo catálogo, parámetros y ventas.',
                  steps: const ['Sesión segura', 'Datos del comercio', 'Catálogo POS'],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero({required bool isDesktop, required bool isTablet}) {
    final wide = isDesktop || isTablet;
    return LoopaStaggeredEntrance(
      delayMs: 40,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: [
                BoxShadow(color: AppColors.ink.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 3.5, backgroundColor: AppColors.success),
                SizedBox(width: 8),
                Text(
                  'Plataforma Fintech · POS Multicanal Colombia',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LoopaLogoLoader(width: wide ? 220 : 186, height: wide ? 84 : 72),
          const SizedBox(height: 12),
          Text(
            'Bienvenido a Loopa.',
            style: TextStyle(
              fontSize: isDesktop ? 46 : (isTablet ? 38 : 31),
              fontWeight: FontWeight.w800,
              letterSpacing: -1.2,
              height: 1.05,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            child: Text(
              _phrases[_phraseIndex],
              key: ValueKey(_phraseIndex),
              style: TextStyle(fontSize: wide ? 15 : 13.5, color: AppColors.inkMuted, height: 1.5),
            ),
          ),
          if (wide) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: _metricPill(Icons.qr_code_2_rounded, 'QR Inmediato', 'Bre-B · Nequi · Daviplata')),
                const SizedBox(width: 12),
                Expanded(child: _metricPill(Icons.offline_bolt_outlined, 'Acceso Offline', 'Cobra sin internet')),
                const SizedBox(width: 12),
                Expanded(child: _metricPill(Icons.star_outline_rounded, 'Reseñas + NFC', 'Google Reviews en vivo')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _metricPill(IconData icon, String title, String sub) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.ink),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    final hasSaved = _remembered != null && !_usingOtherCommerce;
    final saved = _remembered;

    return LoopaStaggeredEntrance(
      delayMs: 120,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(color: AppColors.ink.withValues(alpha: 0.07), blurRadius: 42, offset: const Offset(0, 16)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const LoopaIsologoBadge(height: 30, showWordmark: false),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasSaved ? AppColors.successSoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hasSaved ? 'Comercio Recordado · Offline Ready' : 'Acceso Comercio',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: hasSaved ? AppColors.success : AppColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (hasSaved && saved != null) ...[
              // Tarjeta destacada del comercio registrado al principio del login
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(12)),
                      alignment: Alignment.center,
                      child: Text(
                        saved.commerceName.trim().isNotEmpty
                            ? saved.commerceName.trim().substring(0, saved.commerceName.trim().length >= 2 ? 2 : 1).toUpperCase()
                            : 'LP',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(saved.commerceName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                          Text('Usuario: ${saved.username}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Icon(Icons.verified_rounded, size: 19, color: AppColors.success),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              const Text('Inicia sesión en Loopa', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
              const SizedBox(height: 4),
              const Text(
                'Ingresa con tu usuario y contraseña. Tu comercio se sincroniza automáticamente y queda listo para uso sin internet.',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _userCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                hintText: 'Ej. cajero o propietario',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              obscureText: _obscurePass,
              onSubmitted: (_) => _submitLogin(),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                  icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              value: _rememberPass,
              onChanged: (v) => setState(() => _rememberPass = v),
              title: const Text('Recordar contraseña y acceso sin internet', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFFECDD3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMsg!, style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _submitting ? null : _submitLogin,
              child: _submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(hasSaved && saved != null ? 'Continuar con ${saved.commerceName} →' : 'Entrar a Loopa →'),
            ),
            if (hasSaved) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _switchToOtherCommerce,
                icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                label: const Text('Ingresar con otro comercio o usuario'),
              ),
            ] else if (_remembered != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _useSavedCommerce,
                icon: const Icon(Icons.storefront_outlined, size: 17),
                label: Text('Volver a ${_remembered!.commerceName}'),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 15, color: AppColors.inkMuted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sesión persistente automática con respaldo offline.',
                      style: TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            LoopaTooltip(
              message: 'Consulta tus compras con cédula y explora negocios sin iniciar sesión',
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushNamed('/cliente'),
                icon: const Icon(Icons.person_search_outlined, size: 17),
                label: const Text('¿Eres cliente? Consulta compras y comercios →'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
