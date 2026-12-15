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

/// Aplicación Loopa con diseño minimalista blanco y Portal Público /cliente.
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
