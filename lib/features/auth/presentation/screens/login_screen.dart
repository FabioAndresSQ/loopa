import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../home/presentation/screens/home_screen.dart';

/// Vista de Login conectada al GatewayLoopa (POST /api/v1/auth/login)
/// usando únicamente usuario y contraseña.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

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

  bool _submitting = false;
  bool _postLoginLoading = false;
  bool _obscurePass = true;
  String? _errorMsg;
  int _phraseIndex = 0;
  Timer? _phraseTimer;

  static const _phrases = [
    'Cobra inmediato con códigos QR dinámicos Bre-B y PSE Openpay.',
    'Controla inventario en tiempo real y vende desde cualquier dispositivo.',
    'Al iniciar sesión sincronizamos automáticamente tu comercio y parámetros.',
  ];

  @override
  void initState() {
    super.initState();
    _phraseTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() => _phraseIndex = (_phraseIndex + 1) % _phrases.length);
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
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
        ),
        Future.delayed(const Duration(milliseconds: 950)),
      ]);
      if (!mounted) return;
      LoopaToast.show(
        context,
        '¡Bienvenido a ${LoopaStore.instance.commerceName}!',
        type: LoopaToastType.success,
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
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: LoopaAmbientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 18, vertical: 28),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 1140 : 440),
                    child: isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 11, child: _buildHero(isDesktop: true)),
                              const SizedBox(width: 52),
                              Expanded(flex: 9, child: _buildLoginCard()),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHero(isDesktop: false),
                              const SizedBox(height: 20),
                              _buildLoginCard(),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            if (_postLoginLoading)
              Positioned.fill(
                child: LoopaLoadingOverlay(
                  title: 'Cargando tu comercio...',
                  subtitle: 'Validando sesión y trayendo catálogo, parámetros y ventas desde GatewayLoopa.',
                  steps: const ['Sesión segura', 'Datos del comercio', 'Catálogo POS'],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero({required bool isDesktop}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
      ),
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
          const SizedBox(height: 18),
          LoopaLogoLoader(width: isDesktop ? 226 : 190, height: isDesktop ? 86 : 74),
          const SizedBox(height: 14),
          Text(
            'Bienvenido a Loopa.',
            style: TextStyle(
              fontSize: isDesktop ? 46 : 32,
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
              style: TextStyle(fontSize: isDesktop ? 15.5 : 13.5, color: AppColors.inkMuted, height: 1.5),
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(child: _metricPill(Icons.qr_code_2_rounded, 'QR Inmediato', 'Bre-B · Nequi · Daviplata')),
                const SizedBox(width: 12),
                Expanded(child: _metricPill(Icons.storefront_outlined, 'Cero Hardware', 'Web y Móvil unificados')),
                const SizedBox(width: 12),
                Expanded(child: _metricPill(Icons.verified_outlined, 'CRM Multi-Tenant', 'Sincronizado 24/7')),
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
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 20), child: child),
      ),
      child: Container(
        padding: const EdgeInsets.all(26),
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
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                  child: const Text('Acceso Comercio', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkMuted)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Inicia sesión en Loopa', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
            const SizedBox(height: 4),
            const Text(
              'Ingresa con tu usuario y contraseña. Tu comercio y configuración se cargan automáticamente.',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _userCtrl,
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
            if (_errorMsg != null) ...[
              const SizedBox(height: 12),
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
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _submitting ? null : _submitLogin,
              child: _submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Entrar a Loopa →'),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, size: 15, color: AppColors.inkMuted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sesión protegida con aislamiento multi-tenant por comercio.',
                      style: TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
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
