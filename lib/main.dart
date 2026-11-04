import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'features/calculator/presentation/screens/commission_calculator_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Barra de estado transparente con iconos oscuros sobre fondo blanco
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

/// Aplicación principal Loopa para dueños de tiendas con ventas recurrentes.
class LoopaApp extends StatelessWidget {
  const LoopaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Loopa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const CommissionCalculatorScreen(),
    );
  }
}
