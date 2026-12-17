import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/portal/presentation/screens/public_client_portal_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const LoopaApp());
}

/// Aplicación Loopa con diseño minimalista blanco, persistencia de sesión,
/// portal público /cliente y ajuste automático de scroll para inputs sobre el teclado móvil.
class LoopaApp extends StatelessWidget {
  const LoopaApp({super.key});

  String get _initialRoute {
    final uri = Uri.base;
    if (uri.path.contains('/cliente') || uri.fragment.contains('/cliente')) {
      return '/cliente';
    }
    return '/';
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Loopa — POS, Inventario & Bre-B',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: _initialRoute,
      builder: (context, child) {
        return _LoopaKeyboardFocusScope(
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/cliente') {
          return PageRouteBuilder(
            settings: settings,
            transitionDuration: const Duration(milliseconds: 360),
            pageBuilder: (_, _, _) => const PublicClientPortalScreen(),
            transitionsBuilder: (_, anim, _, child) => FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
              child: child,
            ),
          );
        }
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginScreen(),
        );
      },
    );
  }
}

/// Asegura que al enfocar cualquier campo de texto o al abrirse el teclado móvil,
/// la vista se desplace suavemente para mantener el input visible encima del teclado.
class _LoopaKeyboardFocusScope extends StatefulWidget {
  final Widget child;
  const _LoopaKeyboardFocusScope({required this.child});

  @override
  State<_LoopaKeyboardFocusScope> createState() => _LoopaKeyboardFocusScopeState();
}

class _LoopaKeyboardFocusScopeState extends State<_LoopaKeyboardFocusScope>
    with WidgetsBindingObserver {
  double _lastBottomInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onFocusChanged() {
    _scheduleEnsureVisible(delayMs: 220);
  }

  @override
  void didChangeMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final view = views.first;
    final bottom = view.viewInsets.bottom / view.devicePixelRatio;
    if (bottom > _lastBottomInset) {
      _scheduleEnsureVisible(delayMs: 140);
    }
    _lastBottomInset = bottom;
  }

  void _scheduleEnsureVisible({required int delayMs}) {
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      final focus = FocusManager.instance.primaryFocus;
      final ctx = focus?.context;
      if (ctx == null || !ctx.mounted) return;
      try {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: 0.28,
        );
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
