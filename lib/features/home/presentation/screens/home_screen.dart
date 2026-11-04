import 'package:flutter/material.dart';
import 'package:loopa/features/payment/presentation/screens/cobro_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../calculator/presentation/screens/commission_calculator_screen.dart';

/// Pantalla Principal (HomePage) de Loopa: Diseño limpio enfocado en el botón
/// principal de acción "Cobrar" que navega a [CobroScreen].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors
          .scaffoldBackground, // Casi blanco (tono crema/gris levísimo)
      // 1. AppBar Personalizado
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        // Lado izquierdo: "Loopa" en fuente gruesa y color azul pastel
        title: const Text(
          'Loopa',
          style: TextStyle(
            color: AppColors.primaryBlue,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        // Lado derecho: Notificaciones outline y avatar/perfil outline en color oscuro
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            color: AppColors.textPrimary,
            iconSize: 24,
            tooltip: 'Notificaciones',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sin notificaciones pendientes'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline_rounded),
            color: AppColors.textPrimary,
            iconSize: 24,
            tooltip: 'Perfil de usuario',
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),

      // Cuerpo: Scaffold con SafeArea y ListView
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          children: [
            // 2. Tarjeta de Usuario y Balance (Container blanco con divisor vertical)
            _buildUserAndBalanceCard(),
            const SizedBox(height: 20),

            // 3. Tarjeta de Acción "Cobrar" (El bloque más importante)
            _buildCobrarCard(context),
            const SizedBox(height: 24),

            // 4. Acciones Rápidas (Quick Actions)
            _buildQuickActions(context),
            const SizedBox(height: 24),

            // 5. Sección de Ventas de Hoy
            _buildTodaySalesCard(),
            const SizedBox(height: 16),
          ],
        ),
      ),

      // 6. Bottom Navigation Bar (tipo fixed, fondo blanco, 4 ítems)
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1.0)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: (index) {
            setState(() {
              _currentNavIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor:
              AppColors.primaryBlue, // Estado activo en azul pastel
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_filled),
              label: 'Inicio',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.swap_horiz_rounded),
              label: 'Movimientos',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.qr_code_2_rounded),
              label: 'Mi QR',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              label: 'Ajustes',
            ),
          ],
        ),
      ),
    );
  }

  /// 2. Tarjeta de Usuario y Balance (Card blanco con divisor vertical delgado)
  Widget _buildUserAndBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Columna Izquierda: Saludo y nombre del negocio
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    'Hola, Don Carlos',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Tienda El Progreso',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B), // Texto gris
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

            // Divisor vertical delgado entre ambas columnas
            Container(
              width: 1,
              height: 42,
              color: const Color(0xFFE2E8F0),
              margin: const EdgeInsets.symmetric(horizontal: 14),
            ),

            // Columna Derecha (Alineada al final): Balance del día
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Balance del día',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '\$185,000 COP',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue, // Azul pastel
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 3. Tarjeta de Acción "Cobrar" (El bloque más importante)
  Widget _buildCobrarCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título superior izquierdo: "Cobrar"
          const Text(
            'Cobrar',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),

          // Botón Central: ElevatedButton.icon muy ancho en azul pastel
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.1,
                ),
              ),
              icon: const Icon(
                Icons
                    .point_of_sale_rounded, // Símbolo de caja registradora / dinero
                size: 22,
                color: Colors.white,
              ),
              label: const Text('Ingresar Monto'),
              onPressed: () {
                // Navegación a la pantalla CobroScreen
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const CobroScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Banner de Transparencia (fondo azul muy clarito, casi blanco)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7FF), // Azul muy clarito (casi blanco)
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: AppColors.primaryBlue.withValues(alpha: 0.2),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Menos de 40k: 2.5% + \$150 | Más de 40k: \$850 + \$150',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Acciones Rápidas (Quick Actions): Row con MainAxisAlignment.spaceEvenly
  Widget _buildQuickActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildActionItem(
          icon: Icons.history_rounded, // Reloj / flecha circular
          label: 'Historial de\nventas',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Historial de ventas disponible próximamente.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        _buildActionItem(
          icon: Icons.payments_outlined, // Billete / cámara / dinero
          label: 'Retirar\ndinero',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Retiro de saldo disponible próximamente.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        _buildActionItem(
          icon: Icons.calculate_outlined, // Calculadora / caja
          label: 'Calculadora\nde ahorro',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CommissionCalculatorScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Contenedor circular claro con icono oscuro adentro
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9), // Contenedor circular claro
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
              ),
              child: Icon(
                icon,
                color: AppColors.textPrimary, // Icono oscuro
                size: 25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 5. Sección de Ventas de Hoy
  Widget _buildTodaySalesCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título y subtítulo
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Ventas de hoy',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Últimos 2 rápidas transacciones',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B), // Texto gris pequeño
                    ),
                  ),
                ],
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),

          // Fila 1: "Hace 5 min - $12,500" a la izq y check circular verde a la der
          _buildTransactionRow(transactionText: 'Hace 5 min - \$12,500'),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Fila 2: "Hace 20 min - $45,000" a la izq y check circular verde a la der
          _buildTransactionRow(transactionText: 'Hace 20 min - \$45,000'),
        ],
      ),
    );
  }

  Widget _buildTransactionRow({required String transactionText}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Lado izquierdo: tiempo y monto
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                size: 20,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              transactionText,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),

        // Lado derecho: icono circular verde con check blanco en el centro
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFF16A34A), // Verde
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, size: 14, color: Colors.white),
        ),
      ],
    );
  }
}
