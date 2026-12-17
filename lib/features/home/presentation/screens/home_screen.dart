import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../widgets/loopa_clients_reports_views.dart';
import '../widgets/loopa_management_views.dart';
import '../widgets/loopa_pos_checkout_views.dart';
import '../widgets/loopa_reviews_view.dart';

/// Shell Principal de Loopa conectado al GatewayLoopa.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LoopaStore _store = LoopaStore.instance;

  String _activeSub = 'pos'; // pos | checkout | inventario | productForm | ventas | ventaDetail | factura | clientes | clientDetail | clientForm | reportes | resenas | casos | vitrina | cambiarClave
  LoopaProduct? _editingProduct;
  LoopaSale? _selectedSale;
  LoopaSale? _resumingSale;
  String _checkoutReturnSub = 'pos';
  LoopaClient? _selectedClient;
  LoopaClient? _editingClient;
  String _facturaReturnSub = 'ventas';
  String _passReturnSub = 'pos';
  bool _showNotificationsPanel = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _store.onBackgroundPaymentConfirmed = (sale) {
      if (!mounted) return;
      LoopaToast.show(
        context,
        '¡Felicitaciones! Pago confirmado de ${sale.codigo}',
        type: LoopaToastType.success,
      );
    };
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _store.onBackgroundPaymentConfirmed = null;
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _toast(String msg, {LoopaToastType type = LoopaToastType.info}) {
    if (!mounted) return;
    LoopaToast.show(context, msg, type: type);
  }

  Future<void> _logout() async {
    await _store.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen(skipAutoRestore: true)),
    );
  }

  int get _mobileNavIndex {
    switch (_activeSub) {
      case 'pos':
      case 'checkout':
        return 0;
      case 'inventario':
      case 'productForm':
        return 1;
      case 'ventas':
      case 'ventaDetail':
      case 'factura':
        return 2;
      case 'clientes':
      case 'clientDetail':
      case 'clientForm':
        return 3;
      case 'vitrina':
      case 'reportes':
      case 'resenas':
      case 'casos':
      case 'cambiarClave':
        return 4;
      default:
        return 0;
    }
  }

  void _onMobileNavTap(int idx) {
    const map = ['pos', 'inventario', 'ventas', 'clientes', 'vitrina'];
    setState(() => _activeSub = map[idx]);
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final isDesktop = screenW >= 1060;
    final isTablet = screenW >= 600 && screenW < 1060;
    final wideLayout = isDesktop || isTablet;
    final kbBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      resizeToAvoidBottomInset: true,
      appBar: wideLayout ? null : _buildMobileAppBar(),
      endDrawer: wideLayout ? null : _buildMobileDrawer(),
      body: LoopaAmbientBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isDesktop ? 1340 : (isTablet ? 980 : 540)),
                  child: Column(
                    children: [
                      if (wideLayout) _buildTopNavbar(isDesktop: isDesktop, isTablet: isTablet),
                      if (_store.isOfflineSession)
                        Container(
                          width: double.infinity,
                          margin: EdgeInsets.fromLTRB(wideLayout ? 24 : 14, 8, wideLayout ? 24 : 14, 0),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.offline_bolt_rounded, size: 17, color: AppColors.warning),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Modo sin conexión activo · Puedes cobrar con QR Nequi/Daviplata Offline y Efectivo.',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await _store.syncWithLoader();
                                  _toast(
                                    _store.isOfflineSession
                                        ? 'Aún sin conexión al servidor'
                                        : '¡Conexión recuperada y datos sincronizados!',
                                  );
                                },
                                child: const Text('Reintentar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            isDesktop ? 28 : (isTablet ? 20 : 14),
                            wideLayout ? 18 : 12,
                            isDesktop ? 28 : (isTablet ? 20 : 14),
                            (wideLayout ? 24 : 18) + kbBottom,
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(begin: const Offset(0, 0.018), end: Offset.zero).animate(anim),
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(key: ValueKey(_activeSub), child: _buildActiveSubview(wideLayout)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_showNotificationsPanel) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _showNotificationsPanel = false),
                  child: Container(color: AppColors.ink.withValues(alpha: 0.24)),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: wideLayout ? 400 : MediaQuery.sizeOf(context).width * 0.88,
                child: _buildNotificationsPanel(),
              ),
            ],
            if (_store.isLoading)
              const Positioned.fill(
                child: LoopaLoadingOverlay(
                  title: 'Sincronizando tu comercio...',
                  subtitle: 'Actualizando parámetros, productos, clientes y ventas desde GatewayLoopa.',
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: wideLayout || kbBottom > 0
          ? null
          : Container(
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.borderLight, width: 1))),
              child: BottomNavigationBar(
                currentIndex: _mobileNavIndex,
                onTap: _onMobileNavTap,
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.white,
                selectedItemColor: AppColors.ink,
                unselectedItemColor: AppColors.inkSoft,
                selectedFontSize: 10.5,
                unselectedFontSize: 10.5,
                selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
                elevation: 0,
                items: const [
                  BottomNavigationBarItem(icon: Icon(Icons.point_of_sale_rounded), label: 'Cobrar'),
                  BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Productos'),
                  BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Ventas'),
                  BottomNavigationBarItem(icon: Icon(Icons.people_outline_rounded), label: 'Clientes'),
                  BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Perfil'),
                ],
              ),
            ),
    );
  }

  Widget _buildNotificationBell() {
    final count = _store.unreadNotifications;
    return LoopaTooltip(
      message: count > 0 ? 'Tienes $count notificaciones nuevas' : 'Centro de notificaciones',
      child: InkWell(
        onTap: () => setState(() => _showNotificationsPanel = !_showNotificationsPanel),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: _showNotificationsPanel ? AppColors.ink : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _showNotificationsPanel ? AppColors.ink : AppColors.borderStrong),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 19,
                color: _showNotificationsPanel ? Colors.white : AppColors.ink,
              ),
              if (count > 0)
                Positioned(
                  right: -5,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      count > 9 ? '9+' : '$count',
                      style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationsPanel() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 0.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (_, offsetFactor, child) => Transform.translate(
        offset: Offset(offsetFactor * 120, 0),
        child: child,
      ),
      child: Material(
        color: Colors.white,
        elevation: 16,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.borderLight))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Notificaciones', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('${_store.unreadNotifications} sin leer · En vivo', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                      ],
                    ),
                    Row(
                      children: [
                        if (_store.unreadNotifications > 0)
                          TextButton(
                            onPressed: _store.markAllNotificationsRead,
                            child: const Text('Marcar leídas', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ),
                        IconButton(
                          onPressed: () => setState(() => _showNotificationsPanel = false),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _store.notifications.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Aún no hay eventos registrados.', style: TextStyle(color: AppColors.inkMuted)),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _store.notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final n = _store.notifications[idx];
                          final (IconData icon, Color bg, Color fg) = switch (n.type) {
                            'pago' => (Icons.check_circle_rounded, AppColors.successSoft, AppColors.success),
                            'qr' => (Icons.qr_code_2_rounded, AppColors.warningSoft, AppColors.warning),
                            'alerta' => (Icons.warning_amber_rounded, AppColors.errorSoft, AppColors.error),
                            'cliente' => (Icons.person_add_alt_1_rounded, AppColors.surface, AppColors.ink),
                            _ => (Icons.notifications_active_outlined, AppColors.surface, AppColors.ink),
                          };
                          return InkWell(
                            onTap: () {
                              _store.markNotificationRead(n.id);
                              if (n.saleId != null) {
                                final match = _store.sales.where((s) => s.id == n.saleId).toList();
                                if (match.isNotEmpty) {
                                  setState(() {
                                    _selectedSale = match.first;
                                    _activeSub = 'ventaDetail';
                                    _showNotificationsPanel = false;
                                  });
                                }
                              }
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: n.read ? Colors.white : AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: n.read ? AppColors.borderLight : AppColors.borderStrong),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                                    child: Icon(icon, size: 17, color: fg),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(child: Text(n.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800))),
                                            if (!n.read) const CircleAvatar(radius: 4, backgroundColor: AppColors.error),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(n.message, style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildMobileAppBar() {
    return AppBar(
      backgroundColor: Colors.white.withValues(alpha: 0.92),
      title: Row(
        children: [
          const LoopaIsologoBadge(height: 30, showWordmark: false),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_store.commerceName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                const Text('Comercio activo · Loopa', style: TextStyle(fontSize: 10.5, color: AppColors.success, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          _buildNotificationBell(),
          const SizedBox(width: 6),
          LoopaTooltip(
            message: 'Sincronizar catálogo, clientes y ventas',
            child: InkWell(
              onTap: () async {
                await _store.syncWithLoader();
                _toast('Datos sincronizados desde GatewayLoopa');
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8.5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: const Icon(Icons.sync_rounded, size: 18, color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(width: 6),
          LoopaTooltip(
            message: 'Cambiar contraseña del operador',
            child: InkWell(
              onTap: () => setState(() {
                _passReturnSub = _activeSub == 'cambiarClave' ? _passReturnSub : _activeSub;
                _activeSub = 'cambiarClave';
              }),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8.5),
                decoration: BoxDecoration(
                  color: _activeSub == 'cambiarClave' ? AppColors.ink : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _activeSub == 'cambiarClave' ? AppColors.ink : AppColors.borderStrong),
                ),
                child: Icon(
                  Icons.lock_reset_rounded,
                  size: 18,
                  color: _activeSub == 'cambiarClave' ? Colors.white : AppColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildMobileDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoopaIsologoBadge(height: 36, showTagline: true),
              const SizedBox(height: 16),
              Text(_store.commerceName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              if (_store.username.isNotEmpty)
                Text('Operador: ${_store.username}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.bar_chart_rounded),
                title: const Text('Reportería y Gráficos'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _activeSub = 'reportes');
                },
              ),
              ListTile(
                leading: const Icon(Icons.star_outline_rounded),
                title: const Text('QR Reseñas Google'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _activeSub = 'resenas');
                },
              ),
              ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Centro de Soporte'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _activeSub = 'casos');
                },
              ),
              ListTile(
                leading: const Icon(Icons.refresh_rounded),
                title: const Text('Sincronizar Datos'),
                onTap: () async {
                  Navigator.pop(context);
                  await _store.syncWithLoader();
                  _toast('Datos sincronizados desde GatewayLoopa');
                },
              ),
              ListTile(
                leading: const Icon(Icons.lock_reset_rounded),
                title: const Text('Cambiar Contraseña'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _passReturnSub = _activeSub == 'cambiarClave' ? _passReturnSub : _activeSub;
                    _activeSub = 'cambiarClave';
                  });
                },
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 17, color: AppColors.error),
                label: const Text('Cerrar Sesión', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopNavbar({required bool isDesktop, required bool isTablet}) {
    final navItems = [
      ('pos', Icons.point_of_sale_rounded, 'POS Caja'),
      ('inventario', Icons.inventory_2_outlined, 'Productos'),
      ('ventas', Icons.receipt_long_outlined, 'Ventas'),
      ('clientes', Icons.people_outline_rounded, 'Clientes'),
      ('reportes', Icons.bar_chart_rounded, 'Reportería'),
      ('resenas', Icons.star_outline_rounded, 'Reseñas QR'),
      ('casos', Icons.support_agent_outlined, 'Soporte'),
      ('vitrina', Icons.storefront_outlined, 'Perfil'),
    ];

    final brandBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LoopaIsologoBadge(height: 36, showWordmark: false),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_store.commerceName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Row(
              children: [
                CircleAvatar(radius: 3, backgroundColor: _store.isOfflineSession ? AppColors.warning : AppColors.success),
                const SizedBox(width: 5),
                Text(
                  _store.isOfflineSession ? 'Modo Offline · Contingencia' : 'Comercio conectado · Loopa',
                  style: const TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final navStrip = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: navItems.map((item) {
          final active = _activeSub == item.$1;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              onTap: () => setState(() => _activeSub = item.$1),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: isTablet ? 11 : 12, vertical: 7),
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? AppColors.borderLight : Colors.transparent),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.$2, size: 17.5, color: active ? AppColors.ink : AppColors.inkMuted),
                    const SizedBox(height: 2),
                    Text(item.$3, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? AppColors.ink : AppColors.inkMuted)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    final actionsRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildNotificationBell(),
        const SizedBox(width: 8),
        LoopaTooltip(
          message: 'Actualizar catálogo, clientes y ventas',
          child: OutlinedButton.icon(
            onPressed: () async {
              await _store.syncWithLoader();
              _toast('Datos sincronizados correctamente');
            },
            icon: const Icon(Icons.sync_rounded, size: 16),
            label: Text(isTablet ? 'Sync' : 'Sincronizar'),
          ),
        ),
        const SizedBox(width: 8),
        LoopaTooltip(
          message: 'Cambiar contraseña del operador',
          child: OutlinedButton.icon(
            onPressed: () => setState(() {
              _passReturnSub = _activeSub == 'cambiarClave' ? _passReturnSub : _activeSub;
              _activeSub = 'cambiarClave';
            }),
            style: OutlinedButton.styleFrom(
              backgroundColor: _activeSub == 'cambiarClave' ? AppColors.ink : Colors.white,
              foregroundColor: _activeSub == 'cambiarClave' ? Colors.white : AppColors.ink,
            ),
            icon: const Icon(Icons.lock_reset_rounded, size: 16),
            label: Text(isTablet ? 'Clave' : 'Cambiar clave'),
          ),
        ),
        const SizedBox(width: 8),
        LoopaTooltip(
          message: 'Cerrar sesión del comercio',
          child: OutlinedButton(onPressed: _logout, child: const Text('Salir')),
        ),
      ],
    );

    if (isTablet) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
        decoration: BoxDecoration(
          color: AppColors.scaffoldBackground.withValues(alpha: 0.92),
          border: const Border(bottom: BorderSide(color: AppColors.borderLight)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [brandBlock, actionsRow],
            ),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: navStrip),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
      decoration: BoxDecoration(color: AppColors.scaffoldBackground.withValues(alpha: 0.90), border: const Border(bottom: BorderSide(color: AppColors.borderLight))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          brandBlock,
          Flexible(child: navStrip),
          actionsRow,
        ],
      ),
    );
  }

  Widget _buildActiveSubview(bool isDesktop) {
    switch (_activeSub) {
      case 'pos':
        return LoopaPosView(
          store: _store,
          isDesktop: isDesktop,
          onOpenCheckout: () => setState(() {
            _resumingSale = null;
            _checkoutReturnSub = 'pos';
            _activeSub = 'checkout';
          }),
          onToast: _toast,
        );
      case 'checkout':
        return LoopaCheckoutView(
          store: _store,
          existingSale: _resumingSale,
          backLabel: _checkoutReturnSub == 'pos' ? 'Volver al POS' : 'Volver a Ventas',
          onBack: () => setState(() {
            _resumingSale = null;
            _activeSub = _checkoutReturnSub;
          }),
          onEditInPos: () => setState(() {
            _resumingSale = null;
            _activeSub = 'pos';
          }),
          onViewInvoice: (sale) => setState(() {
            _selectedSale = sale;
            _facturaReturnSub = 'pos';
            _activeSub = 'factura';
          }),
          onToast: _toast,
        );
      case 'inventario':
        return LoopaInventoryView(
          store: _store,
          isDesktop: isDesktop,
          onOpenForm: (p) => setState(() {
            _editingProduct = p;
            _activeSub = 'productForm';
          }),
        );
      case 'productForm':
        return LoopaProductFormView(
          store: _store,
          isDesktop: isDesktop,
          product: _editingProduct,
          onBack: () => setState(() => _activeSub = 'inventario'),
          onToast: _toast,
        );
      case 'ventas':
        return LoopaSalesView(
          store: _store,
          isDesktop: isDesktop,
          onOpenDetail: (s) => setState(() {
            _selectedSale = s;
            _activeSub = 'ventaDetail';
          }),
          onOpenInvoice: (s) => setState(() {
            _selectedSale = s;
            _facturaReturnSub = 'ventas';
            _activeSub = 'factura';
          }),
          onContinueQr: (s) => setState(() {
            _resumingSale = s;
            _checkoutReturnSub = 'ventas';
            _activeSub = 'checkout';
          }),
          onRefresh: () async {
            await _store.syncWithLoader();
            _toast('Ventas actualizadas');
          },
        );
      case 'ventaDetail':
        return LoopaSaleDetailView(
          store: _store,
          sale: _selectedSale ?? _store.sales.first,
          onBack: () => setState(() => _activeSub = 'ventas'),
          onOpenInvoice: () => setState(() {
            _facturaReturnSub = 'ventaDetail';
            _activeSub = 'factura';
          }),
          onContinueQr: (s) => setState(() {
            _resumingSale = s;
            _checkoutReturnSub = 'ventaDetail';
            _activeSub = 'checkout';
          }),
          onEditInPos: (s) {
            _store.loadSaleIntoPos(s);
            setState(() {
              _resumingSale = null;
              _activeSub = 'pos';
            });
            _toast('Orden ${s.codigo} cargada en POS');
          },
          onToast: _toast,
        );
      case 'factura':
        return LoopaInvoiceView(
          store: _store,
          sale: _selectedSale ?? _store.sales.first,
          onBack: () => setState(() => _activeSub = _facturaReturnSub),
          onToast: _toast,
        );
      case 'clientes':
        return LoopaClientsView(
          store: _store,
          isDesktop: isDesktop,
          onOpenDetail: (c) => setState(() {
            _selectedClient = c;
            _activeSub = 'clientDetail';
          }),
          onOpenForm: (c) => setState(() {
            _editingClient = c;
            _activeSub = 'clientForm';
          }),
        );
      case 'clientDetail':
        return LoopaClientDetailView(
          store: _store,
          client: _selectedClient ?? _store.clients.first,
          onBack: () => setState(() => _activeSub = 'clientes'),
          onEdit: (c) => setState(() {
            _editingClient = c;
            _activeSub = 'clientForm';
          }),
          onOpenSaleId: (saleId) {
            final match = _store.sales.where((s) => s.id == saleId).toList();
            if (match.isNotEmpty) {
              setState(() {
                _selectedSale = match.first;
                _activeSub = 'ventaDetail';
              });
            }
          },
        );
      case 'clientForm':
        return LoopaClientFormView(
          store: _store,
          client: _editingClient,
          onBack: () => setState(() => _activeSub = 'clientes'),
          onToast: _toast,
        );
      case 'reportes':
        return LoopaReportsView(
          store: _store,
          isDesktop: isDesktop,
          onRefresh: () async {
            await _store.syncWithLoader();
            _toast('Reportes actualizados');
          },
        );
      case 'resenas':
        return LoopaReviewsQrView(
          store: _store,
          isDesktop: isDesktop,
          onToast: _toast,
        );
      case 'casos':
        return LoopaCasesView(store: _store, isDesktop: isDesktop, onToast: _toast);
      case 'vitrina':
        return LoopaVitrinaView(
          store: _store,
          isDesktop: isDesktop,
          onToast: _toast,
          onOpenReviewsQr: () => setState(() => _activeSub = 'resenas'),
          onOpenChangePassword: () => setState(() {
            _passReturnSub = 'vitrina';
            _activeSub = 'cambiarClave';
          }),
        );
      case 'cambiarClave':
        return LoopaChangePasswordView(
          store: _store,
          onBack: () => setState(() => _activeSub = _passReturnSub),
          onToast: _toast,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
