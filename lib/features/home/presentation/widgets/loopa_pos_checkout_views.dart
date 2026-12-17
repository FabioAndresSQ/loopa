import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../core/utils/emv_qr_builder.dart';
import '../../../../core/utils/loopa_url_opener.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';
import '../../../../ui/widgets/loopa_qr_zoom.dart';

/// Vista POS conectada al GatewayLoopa.
/// El modo por defecto es Monto Directo; también permite seleccionar productos del catálogo.
class LoopaPosView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final VoidCallback onOpenCheckout;
  final void Function(String msg) onToast;

  const LoopaPosView({
    super.key,
    required this.store,
    required this.isDesktop,
    required this.onOpenCheckout,
    required this.onToast,
  });

  @override
  State<LoopaPosView> createState() => _LoopaPosViewState();
}

class _LoopaPosViewState extends State<LoopaPosView> {
  String _posMode = 'key'; // Default: Monto Directo ('key' | 'cat')
  String _search = '';
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'todos'; // todos | bien | servicio
  bool _showCustomerForm = false;

  late final _docNumCtrl = TextEditingController(text: widget.store.customerDocNum);
  late final _dvCtrl = TextEditingController(text: widget.store.customerDv);
  late final _nameCtrl = TextEditingController(text: widget.store.customerName);
  late final _emailCtrl = TextEditingController(text: widget.store.customerEmail);
  late final _phoneCtrl = TextEditingController(text: widget.store.customerPhone);

  @override
  void dispose() {
    _searchCtrl.dispose();
    _docNumCtrl.dispose();
    _dvCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  bool _matchesCatalogQuery(LoopaProduct p, String rawQuery, LoopaStore s) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (p.name.toLowerCase().contains(q) ||
        p.sku.toLowerCase().contains(q) ||
        p.tipo.toLowerCase().contains(q)) {
      return true;
    }
    // Búsqueda por monto/precio (ej. "15000", "15.000", "$15.000")
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) {
      final rawPrice = p.price.round().toString();
      final formattedPrice = s.formatCOP(p.price).toLowerCase();
      if (rawPrice.contains(digits) || formattedPrice.contains(q)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDesktopHero(),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 14, child: _buildLeftCard()),
              const SizedBox(width: 18),
              Expanded(flex: 10, child: _buildOrderCard()),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMobileHeaderStrip(),
        const SizedBox(height: 10),
        _buildLeftCard(),
        const SizedBox(height: 12),
        _buildOrderCard(),
      ],
    );
  }

  Widget _buildDesktopHero() {
    final s = widget.store;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Punto de Venta · ${s.commerceName}',
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.6),
              ),
              const SizedBox(height: 4),
              Text(
                s.isPasarelaHabilitada
                    ? 'Digita un monto directo o selecciona productos para cobrar con QR Bre-B, PSE, Nequi, Daviplata o Efectivo.'
                    : 'Digita un monto directo o selecciona productos para cobrar con QR Nequi, QR Daviplata o Efectivo.',
                style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: const LoopaLogoLoader(width: 162, height: 60, showControls: true, showTagline: false),
        ),
      ],
    );
  }

  Widget _buildMobileHeaderStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.store.commerceName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                const Text('Punto de Venta Multicanal', style: TextStyle(fontSize: 11, color: AppColors.inkMuted)),
              ],
            ),
          ),
          const LoopaLogoLoader(width: 120, height: 46, showTagline: false),
        ],
      ),
    );
  }

  Widget _buildLeftCard() {
    final s = widget.store;
    final matchedAllTypes = s.products.where((p) {
      if (!p.activo) return false;
      return _matchesCatalogQuery(p, _search, s);
    }).toList();
    final filtered = matchedAllTypes.where((p) {
      if (_typeFilter != 'todos' && p.tipo != _typeFilter) return false;
      return true;
    }).toList();

    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'MONTO DIRECTO O PRODUCTOS',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  _modePill('key', Icons.dialpad_rounded, 'Monto Directo'),
                  _modePill('cat', Icons.inventory_2_outlined, 'Productos (${s.products.length})'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: _posMode == 'key'
                ? KeyedSubtree(key: const ValueKey('key'), child: _buildKeypad())
                : KeyedSubtree(
                    key: const ValueKey('cat'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (v) => setState(() => _search = v),
                                decoration: InputDecoration(
                                  hintText: 'Buscar por nombre, SKU o monto (ej. 15000)...',
                                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.inkSoft),
                                  suffixIcon: _search.isNotEmpty
                                      ? IconButton(
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() => _search = '');
                                          },
                                          icon: const Icon(Icons.close_rounded, size: 17, color: AppColors.inkMuted),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _typePill('todos', 'Todos (${matchedAllTypes.length})'),
                            _typePill('bien', 'Bienes (${matchedAllTypes.where((p) => p.tipo == 'bien').length})'),
                            _typePill('servicio', 'Servicios (${matchedAllTypes.where((p) => p.tipo == 'servicio').length})'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (filtered.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                            child: Column(
                              children: [
                                const Icon(Icons.inventory_2_outlined, size: 28, color: AppColors.inkSoft),
                                const SizedBox(height: 8),
                                Text(
                                  _typeFilter != 'todos' && matchedAllTypes.isNotEmpty
                                      ? 'No hay coincidencias en ${_typeFilter == 'servicio' ? 'Servicios' : 'Bienes'}, pero hay ${matchedAllTypes.length} en Todos los productos.'
                                      : 'No hay productos que coincidan por nombre, SKU o monto.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (_typeFilter != 'todos' && matchedAllTypes.isNotEmpty)
                                      ElevatedButton.icon(
                                        onPressed: () => setState(() => _typeFilter = 'todos'),
                                        icon: const Icon(Icons.filter_alt_off_rounded, size: 15),
                                        label: Text('Ver en Todos (${matchedAllTypes.length})'),
                                      ),
                                    OutlinedButton.icon(
                                      onPressed: () => setState(() => _posMode = 'key'),
                                      icon: const Icon(Icons.dialpad_rounded, size: 15),
                                      label: const Text('Volver a Monto Directo'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: widget.isDesktop ? 3 : 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              mainAxisExtent: 148,
                            ),
                            itemBuilder: (_, idx) {
                              final p = filtered[idx];
                              final out = p.controlaStock && p.stock <= 0;
                              final inCartQty = s.productQtyInCart(p.id);
                              return InkWell(
                                onTap: () {
                                  final err = s.addProductToCart(p);
                                  widget.onToast(err ?? '+1 ${p.name} agregado');
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: inCartQty > 0 ? AppColors.surface : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: inCartQty > 0 ? AppColors.ink : AppColors.borderLight,
                                      width: inCartQty > 0 ? 1.5 : 1,
                                    ),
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
                                            child: Text(p.tipo.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                                          ),
                                          if (inCartQty > 0)
                                            LoopaTooltip(
                                              message: 'Quitar ${p.name} de la orden',
                                              child: InkWell(
                                                onTap: () {
                                                  s.removeProductFromCart(p.id);
                                                  widget.onToast('${p.name} quitado de la orden');
                                                },
                                                borderRadius: BorderRadius.circular(999),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(999)),
                                                  child: const Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.close_rounded, size: 11, color: AppColors.error),
                                                      SizedBox(width: 2),
                                                      Text('Quitar', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.error)),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            )
                                          else
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                              decoration: BoxDecoration(color: out ? AppColors.errorSoft : AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                                              child: Text(
                                                p.controlaStock ? (out ? 'Agotado' : '${p.stock} disp.') : 'Libre',
                                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: out ? AppColors.error : AppColors.success),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                          if (p.sku.isNotEmpty) Text('SKU: ${p.sku}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: AppColors.inkSoft)),
                                        ],
                                      ),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              s.formatCOP(p.price),
                                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (inCartQty > 0)
                                            Container(
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(999),
                                                border: Border.all(color: AppColors.borderStrong),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  InkWell(
                                                    onTap: () {
                                                      s.decrementProductFromCart(p.id);
                                                      if (inCartQty == 1) widget.onToast('${p.name} quitado');
                                                    },
                                                    borderRadius: BorderRadius.circular(999),
                                                    child: const Padding(
                                                      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                      child: Icon(Icons.remove_rounded, size: 13, color: AppColors.ink),
                                                    ),
                                                  ),
                                                  Text('$inCartQty', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                                                  InkWell(
                                                    onTap: () {
                                                      final err = s.addProductToCart(p);
                                                      if (err != null) widget.onToast(err);
                                                    },
                                                    borderRadius: BorderRadius.circular(999),
                                                    child: const Padding(
                                                      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                      child: Icon(Icons.add_rounded, size: 13, color: AppColors.ink),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          else
                                            const Icon(Icons.add_circle_outline_rounded, size: 18, color: AppColors.ink),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _modePill(String mode, IconData icon, String label) {
    final active = _posMode == mode;
    return InkWell(
      onTap: () => setState(() => _posMode = mode),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: active ? Colors.white : AppColors.inkMuted),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.inkMuted)),
          ],
        ),
      ),
    );
  }

  Widget _typePill(String type, String label) {
    final active = _typeFilter == type;
    return InkWell(
      onTap: () => setState(() => _typeFilter = type),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? AppColors.ink : AppColors.inkMuted)),
      ),
    );
  }

  Widget _buildKeypad() {
    final s = widget.store;
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', 'del'];
    final presets = [5000, 10000, 20000, 50000, 100000];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monto a cobrar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  Text('Cobro rápido sin ítems obligatorios', style: TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                ],
              ),
              Text(s.formatCOP(s.manualAmount), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (s.cart.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(11)),
            child: Row(
              children: [
                const Icon(Icons.shopping_bag_outlined, size: 15, color: AppColors.success),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Tienes productos (${s.formatCOP(s.itemsSubtotal)}) en la orden. El monto directo se sumará al total.',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success),
                  ),
                ),
              ],
            ),
          ),
        ],
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ...presets.map((val) => InkWell(
                  onTap: () {
                    s.setManualAmount(s.manualAmount + val);
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Text('+${s.formatCOP(val)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                )),
            if (s.manualAmount > 0)
              InkWell(
                onTap: s.clearManualAmount,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(999)),
                  child: const Text('Limpiar monto', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: keys.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2.2),
          itemBuilder: (_, idx) {
            final k = keys[idx];
            final isFn = k == '000' || k == 'del';
            return InkWell(
              onTap: () {
                var str = s.manualAmount > 0 ? s.manualAmount.round().toString() : '';
                if (k == 'del') {
                  str = str.isNotEmpty ? str.substring(0, str.length - 1) : '';
                } else {
                  str = (str + k);
                  if (str.length > 9) str = str.substring(0, 9);
                }
                s.setManualAmount(double.tryParse(str) ?? 0);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(color: isFn ? AppColors.surface : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
                alignment: Alignment.center,
                child: Text(k == 'del' ? '⌫' : k, style: TextStyle(fontSize: isFn ? 14 : 18, fontWeight: FontWeight.w700, color: isFn ? AppColors.inkMuted : AppColors.ink)),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildOrderCard() {
    final s = widget.store;
    final total = s.cartTotal;

    final allowOnline = s.isPasarelaHabilitada && !s.isOfflineSession;
    final payOptions = <_PayOptItem>[
      if (allowOnline) ...[
        const _PayOptItem('qr_breb', 'Bre-B QR', 'Pasarela · Tiempo real', Icons.qr_code_2_rounded),
        const _PayOptItem('pse_openpay', 'PSE Openpay', 'QR Enlace Pasarela', Icons.account_balance_rounded),
      ],
      const _PayOptItem('nequi_offline', 'QR Nequi Offline', '3503752816 · Fijo', Icons.lock_outline_rounded),
      const _PayOptItem('daviplata_offline', 'QR Daviplata Offline', '3503752816 · Fijo', Icons.lock_outline_rounded),
      const _PayOptItem('efectivo', 'Efectivo', 'Aprobación inmediata', Icons.payments_outlined),
    ];

    final activePay = payOptions.any((o) => o.code == s.selectedPayMethod)
        ? s.selectedPayMethod
        : payOptions.first.code;
    if (activePay != s.selectedPayMethod) {
      s.selectedPayMethod = activePay;
    }

    return _panelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ORDEN ACTIVA (${s.cartCount})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
              LoopaTooltip(
                message: 'Limpiar monto y productos de la orden actual',
                child: TextButton(
                  onPressed: () {
                    s.clearCart();
                    widget.onToast('Orden vaciada');
                  },
                  child: const Text('Vaciar', style: TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          if (s.cart.isEmpty && s.manualAmount <= 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Digita un monto o agrega productos para generar el cobro.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.inkSoft)),
            )
          else ...[
            ...List.generate(s.cart.length, (idx) {
              final item = s.cart[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(11)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                          Text('${s.formatCOP(item.price)} c/u', style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        _qtyBtn('-', () => s.updateCartQty(idx, -1)),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.w700))),
                        _qtyBtn('+', () => s.updateCartQty(idx, 1)),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            s.removeProductFromCart(item.productId);
                            widget.onToast('${item.name} quitado');
                          },
                          borderRadius: BorderRadius.circular(7),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(7)),
                            alignment: Alignment.center,
                            child: const Icon(Icons.close_rounded, size: 14, color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            if (s.manualAmount > 0)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(11)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Monto Directo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        Text('Valor digitado manualmente', style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted)),
                      ],
                    ),
                    Row(
                      children: [
                        Text(s.formatCOP(s.manualAmount), style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            s.clearManualAmount();
                            widget.onToast('Monto directo eliminado');
                          },
                          borderRadius: BorderRadius.circular(7),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(7)),
                            alignment: Alignment.center,
                            child: const Icon(Icons.close_rounded, size: 14, color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (s.hasBothCartAndManual)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Modo con Productos + Monto Directo',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _combinePill(
                          active: s.combineCartAndManual,
                          label: 'Un solo total (${s.formatCOP(s.itemsSubtotal + s.manualAmount)})',
                          onTap: () => s.setCombineCartAndManual(true),
                        ),
                        _combinePill(
                          active: !s.combineCartAndManual,
                          label: 'Cobrar por aparte',
                          onTap: () => s.setCombineCartAndManual(false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      s.combineCartAndManual
                          ? 'Se suman productos (${s.formatCOP(s.itemsSubtotal)}) + monto directo (${s.formatCOP(s.manualAmount)}) en un único cobro.'
                          : 'Se cobra primero el catálogo (${s.formatCOP(s.itemsSubtotal)}) y el monto directo (${s.formatCOP(s.manualAmount)}) queda listo para el siguiente cobro.',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          if (total <= 0) ...[
            const Text(
              'Cobro rápido sugerido (1 toque):',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [10000, 20000, 50000, 100000].map((preset) {
                return InkWell(
                  onTap: () => s.setManualAmount(preset.toDouble()),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Text(
                      '+ ${s.formatCOP(preset)}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
          LoopaStaggeredEntrance(
            delayMs: 40,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total a Cobrar', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      Text('Listo para facturar y generar QR', style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(s.formatCOP(total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      if (total > 0) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: widget.onOpenCheckout,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.bolt_rounded, size: 13, color: Colors.white),
                                SizedBox(width: 3),
                                Text('Cobrar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (!allowOnline)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: s.isOfflineSession ? AppColors.warningSoft : AppColors.surface, borderRadius: BorderRadius.circular(10)),
              child: Text(
                s.isOfflineSession
                    ? 'Modo sin internet: disponibles QR Nequi/Daviplata Offline y Efectivo.'
                    : 'Medios disponibles para este comercio: QR Offline (Nequi / Daviplata) y Efectivo',
                style: TextStyle(
                  fontSize: 11,
                  color: s.isOfflineSession ? AppColors.warning : AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: payOptions.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.55,
            ),
            itemBuilder: (_, idx) => _payOpt(payOptions[idx]),
          ),
          if (s.selectedPayMethod == 'efectivo' && total > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Efectivo recibido (cálculo rápido de vueltas):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkMuted)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [total.round(), 10000, 20000, 50000, 100000]
                        .where((b) => b >= total.round())
                        .toSet()
                        .map((bill) {
                      final active = s.cashReceived.round() == bill;
                      return InkWell(
                        onTap: () => setState(() => s.cashReceived = bill.toDouble()),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: active ? AppColors.ink : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: active ? AppColors.ink : AppColors.borderStrong),
                          ),
                          child: Text(
                            bill == total.round() ? 'Exacto' : s.formatCOP(bill),
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.ink),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (s.cashReceived > total) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Cambio / Vueltas: ${s.formatCOP(s.cashReceived - total)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.success),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: () => setState(() => _showCustomerForm = !_showCustomerForm),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: (s.selectedClientId != null || s.customerName.isNotEmpty) ? AppColors.successSoft : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.customerName.isNotEmpty
                          ? 'Cliente: ${s.customerName} (${s.customerDocNum})'
                          : (s.isFacturacionHabilitada
                              ? 'Inscribir Cliente (Facturación y Fidelización)'
                              : 'Inscribir Cliente para Fidelización (Opcional)'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: (s.selectedClientId != null || s.customerName.isNotEmpty) ? AppColors.success : AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(_showCustomerForm ? Icons.expand_less : Icons.expand_more, size: 18),
                ],
              ),
            ),
          ),
          if (_showCustomerForm) ...[
            const SizedBox(height: 8),
            if (s.clients.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: s.selectedClientId,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Nuevo / Ingresar manualmente')),
                  ...s.clients.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.nombreCompleto} (${c.numeroIdentificacion})', overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (cid) {
                  setState(() {
                    if (cid == null) {
                      s.clearCustomerDraft();
                      _docNumCtrl.clear();
                      _dvCtrl.clear();
                      _nameCtrl.clear();
                      _emailCtrl.clear();
                      _phoneCtrl.clear();
                    } else {
                      final found = s.clients.firstWhere((c) => c.id == cid);
                      s.selectClientForOrder(found);
                      _docNumCtrl.text = s.customerDocNum;
                      _dvCtrl.text = s.customerDv;
                      _nameCtrl.text = s.customerName;
                      _emailCtrl.text = s.customerEmail;
                      _phoneCtrl.text = s.customerPhone;
                    }
                  });
                },
                decoration: const InputDecoration(labelText: 'Cliente existente (opcional)'),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Flexible(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    initialValue: s.customerDocType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'CC', child: Text('CC')),
                      DropdownMenuItem(value: 'NIT', child: Text('NIT')),
                      DropdownMenuItem(value: 'CE', child: Text('CE')),
                    ],
                    onChanged: (v) => setState(() {
                      s.selectedClientId = null;
                      s.customerDocType = v ?? 'CC';
                    }),
                    decoration: const InputDecoration(labelText: 'Tipo'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 6,
                  child: TextField(
                    controller: _docNumCtrl,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onChanged: (v) {
                      s.selectedClientId = null;
                      s.customerDocNum = v.trim();
                    },
                    decoration: const InputDecoration(labelText: 'Cédula / NIT'),
                  ),
                ),
                if (s.customerDocType == 'NIT') ...[
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _dvCtrl,
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      onChanged: (v) => s.customerDv = v.trim(),
                      decoration: const InputDecoration(labelText: 'DV'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              onChanged: (v) {
                s.selectedClientId = null;
                s.customerName = v.trim();
              },
              decoration: const InputDecoration(labelText: 'Nombre o Razón Social'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _phoneCtrl,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onChanged: (v) {
                      s.selectedClientId = null;
                      s.customerPhone = v.trim();
                    },
                    decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _emailCtrl,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onChanged: (v) {
                      s.selectedClientId = null;
                      s.customerEmail = v.trim();
                    },
                    decoration: const InputDecoration(labelText: 'Correo'),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              value: s.customerFidelizado,
              onChanged: (v) => setState(() => s.customerFidelizado = v),
              title: const Text('Inscribir en fidelización', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ],
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: total > 0 ? widget.onOpenCheckout : null,
            child: Text(_ctaLabel(s.selectedPayMethod, s.formatCOP(total))),
          ),
        ],
      ),
    );
  }

  String _ctaLabel(String method, String amountFormatted) {
    switch (method) {
      case 'qr_breb':
        return 'Generar QR Bre-B ($amountFormatted)';
      case 'pse_openpay':
        return 'Generar QR PSE Openpay ($amountFormatted)';
      case 'nequi_offline':
        return 'Generar QR Nequi Offline ($amountFormatted)';
      case 'daviplata_offline':
        return 'Generar QR Daviplata Offline ($amountFormatted)';
      case 'efectivo':
        return 'Cobrar en Efectivo ($amountFormatted)';
      default:
        return 'Cobrar $amountFormatted';
    }
  }

  Widget _payOpt(_PayOptItem opt) {
    final active = widget.store.selectedPayMethod == opt.code;
    return InkWell(
      onTap: () => setState(() => widget.store.selectedPayMethod = opt.code),
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight, width: active ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(opt.icon, size: 15, color: active ? AppColors.ink : AppColors.inkMuted),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(opt.title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  Text(opt.sub, style: const TextStyle(fontSize: 9.8, color: AppColors.inkMuted), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _combinePill({required bool active, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.inkMuted),
        ),
      ),
    );
  }

  Widget _qtyBtn(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7), border: Border.all(color: AppColors.borderStrong)),
        alignment: Alignment.center,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }

  Widget _panelCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.borderLight)),
      child: child,
    );
  }
}

class _PayOptItem {
  final String code;
  final String title;
  final String sub;
  final IconData icon;
  const _PayOptItem(this.code, this.title, this.sub, this.icon);
}

/// Vista Checkout conectado al GatewayLoopa y modos QR Offline inmutables.
/// Soporta tanto crear una nueva venta como retomar una venta pendiente/expirada,
/// regenerar su QR o cambiar el método de pago.
class LoopaCheckoutView extends StatefulWidget {
  final LoopaStore store;
  final LoopaSale? existingSale;
  final String backLabel;
  final VoidCallback onBack;
  final VoidCallback? onEditInPos;
  final void Function(LoopaSale sale) onViewInvoice;
  final void Function(String msg) onToast;

  const LoopaCheckoutView({
    super.key,
    required this.store,
    this.existingSale,
    this.backLabel = 'Volver al POS',
    required this.onBack,
    this.onEditInPos,
    required this.onViewInvoice,
    required this.onToast,
  });

  @override
  State<LoopaCheckoutView> createState() => _LoopaCheckoutViewState();
}

class _LoopaCheckoutViewState extends State<LoopaCheckoutView> {
  int _stage = 0; // 0 = loading, 1 = esperando QR/Offline, 2 = pagado celebración, 3 = error, 4 = expirada/anulada
  String? _errorMsg;
  LoopaSale? _sale;
  Timer? _pollTimer;
  Timer? _countdownTimer;
  bool _confirmingOffline = false;
  bool _showEnrollInQr = false;
  bool _enrollingClient = false;
  bool _showSwitchMethod = false;
  late String _switchMethodCode = _defaultSwitchMethod();

  final _qrDocCtrl = TextEditingController();
  final _qrNameCtrl = TextEditingController();
  final _qrEmailCtrl = TextEditingController();
  final _qrPhoneCtrl = TextEditingController();
  String _qrDocType = 'CC';
  bool _qrFidelizado = true;

  String _defaultSwitchMethod() {
    final avail = widget.store.availablePayMethods;
    return avail.isNotEmpty ? avail.first : 'nequi_offline';
  }

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _stage == 1 && _sale?.qrExpiraEn != null) {
        setState(() {});
      }
    });
    if (widget.existingSale != null) {
      _resumeSale(widget.existingSale!);
    } else {
      _executeGatewaySale();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    _qrDocCtrl.dispose();
    _qrNameCtrl.dispose();
    _qrEmailCtrl.dispose();
    _qrPhoneCtrl.dispose();
    super.dispose();
  }

  void _startPendingPoll() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkEstadoNow(silent: true));
  }

  Future<void> _resumeSale(LoopaSale source) async {
    setState(() {
      _stage = 0;
      _errorMsg = null;
    });
    try {
      final minWait = Future.delayed(const Duration(milliseconds: 350));
      final future = widget.store.resumePendingOrExpiredSale(source);
      final results = await Future.wait([future, minWait]);
      final loaded = results[0] as LoopaSale;
      if (!mounted) return;
      _applyLoadedSale(loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString();
        _stage = 3;
      });
    }
  }

  void _applyLoadedSale(LoopaSale loaded) {
    final avail = widget.store.availablePayMethods;
    final defaultAlt = avail.firstWhere(
      (m) => m != loaded.tipoPago,
      orElse: () => avail.isNotEmpty ? avail.first : 'nequi_offline',
    );
    setState(() {
      _sale = loaded;
      _switchMethodCode = defaultAlt;
      _showSwitchMethod = false;
      if (loaded.estado == 'pagado') {
        _stage = 2;
      } else if (loaded.estado == 'pendiente' || loaded.estado == 'pendiente_offline') {
        _stage = 1;
      } else {
        _stage = 4; // expirado / anulado / fallido
      }
    });
    if (loaded.estado == 'pendiente') {
      _startPendingPoll();
    } else {
      _pollTimer?.cancel();
    }
  }

  Future<void> _executeGatewaySale() async {
    try {
      final minWait = Future.delayed(const Duration(milliseconds: 520));
      final saleFuture = widget.store.submitVentaToGateway();
      final results = await Future.wait([saleFuture, minWait]);
      final created = results[0] as LoopaSale;
      if (!mounted) return;
      _applyLoadedSale(created);
      if (created.estado == 'pagado') {
        widget.onToast('¡Cobro exitoso! Venta ${created.codigo} registrada.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString();
        _stage = 3;
      });
    }
  }

  Future<void> _switchOrRegenerate(String targetMethod) async {
    if (_sale == null) return;
    _pollTimer?.cancel();
    setState(() => _stage = 0);
    try {
      final nextSale = await widget.store.regenerateOrChangePaymentMethod(
        _sale!,
        newPayMethod: targetMethod,
      );
      if (!mounted) return;
      _applyLoadedSale(nextSale);
      if (nextSale.estado == 'pagado') {
        widget.onToast('¡Cobro aprobado en ${_methodLabel(targetMethod)}!');
      } else {
        widget.onToast('Nuevo QR generado (${nextSale.codigo}) en ${_methodLabel(targetMethod)}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString();
        _stage = 3;
      });
    }
  }

  Future<void> _checkEstadoNow({bool silent = false}) async {
    if (_sale == null) return;
    try {
      final updated = await widget.store.pollVentaEstado(_sale!.id);
      if (!mounted) return;
      setState(() => _sale = updated);
      if (updated.estado == 'pagado') {
        _pollTimer?.cancel();
        setState(() => _stage = 2);
        widget.onToast('¡Felicitaciones! Pago confirmado en tiempo real');
      } else if (updated.estado == 'expirado' || updated.estado == 'anulado' || updated.estado == 'fallido') {
        _pollTimer?.cancel();
        setState(() => _stage = 4);
        if (!silent) widget.onToast('El cobro pasó a estado ${updated.estado.toUpperCase()}');
      } else if (!silent) {
        widget.onToast('Estado actual: ${updated.estado}');
      }
    } catch (e) {
      if (!silent) widget.onToast(e.toString());
    }
  }

  String? _qrRemainingLabel() {
    final raw = _sale?.qrExpiraEn;
    if (raw == null || raw.isEmpty) return null;
    final dt = DateTime.tryParse(raw)?.toUtc();
    if (dt == null) return null;
    final diff = dt.difference(DateTime.now().toUtc());
    if (diff.isNegative) return 'QR vencido';
    final mins = diff.inMinutes.toString().padLeft(2, '0');
    final secs = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return 'Vence en $mins:$secs';
  }

  String _methodLabel(String code) => switch (code) {
        'qr_breb' => 'QR Bre-B',
        'pse_openpay' => 'PSE Openpay',
        'nequi_offline' => 'QR Nequi Offline',
        'daviplata_offline' => 'QR Daviplata Offline',
        'efectivo' => 'Efectivo',
        'nequi' => 'Nequi',
        'daviplata' => 'Daviplata',
        _ => code.toUpperCase(),
      };

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final isOfflineWallet = _sale != null && (_sale!.tipoPago == 'nequi_offline' || _sale!.tipoPago == 'daviplata_offline');
    final isDaviplata = _sale?.tipoPago == 'daviplata_offline';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: Text(widget.backLabel)),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 530),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              switchInCurve: Curves.easeOutCubic,
              child: Container(
                key: ValueKey('stage_$_stage'),
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(color: AppColors.ink.withValues(alpha: 0.05), blurRadius: 34, offset: const Offset(0, 14)),
                  ],
                ),
                child: Stack(
                  children: [
                    if (_stage == 2) const Positioned.fill(child: LoopaConfettiOverlay()),
                    if (_stage == 0)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoopaLogoLoader(width: 220, height: 92),
                          const SizedBox(height: 14),
                          const Text('Preparando cobro en Loopa...', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 5),
                          Text('Comercio: ${s.commerceName}', style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: const LinearProgressIndicator(minHeight: 4, backgroundColor: AppColors.surface, color: AppColors.ink),
                          ),
                        ],
                      )
                    else if (_stage == 3)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircleAvatar(radius: 30, backgroundColor: AppColors.errorSoft, child: Icon(Icons.error_outline_rounded, color: AppColors.error, size: 30)),
                          const SizedBox(height: 12),
                          const Text('No se pudo generar el cobro', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text(_errorMsg ?? 'Error desconocido', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: widget.onBack, child: const Text('Volver al POS')),
                        ],
                      )
                    else if (_stage == 1 && isOfflineWallet)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_outline_rounded, size: 12.5, color: Colors.white),
                                const SizedBox(width: 5),
                                Text(
                                  isDaviplata
                                      ? 'QR DAVIPLATA OFFLINE · DATOS BLOQUEADOS'
                                      : 'QR NEQUI OFFLINE · DATOS BLOQUEADOS',
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(s.formatCOP(_sale!.total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                          Text('${s.commerceName} · Solo lectura (monto y destino inmutables)', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                          const SizedBox(height: 14),
                          if (_sale!.qrPayload != null)
                            LoopaStaggeredEntrance(
                              delayMs: 60,
                              child: LoopaZoomableQrBox(
                                data: _sale!.qrPayload!,
                                size: 196,
                                title: isDaviplata ? 'QR Daviplata Offline' : 'QR Nequi Offline',
                                subtitle: '${s.commerceName} · ${s.formatCOP(_sale!.total)} · Celular 3503752816',
                                badge: isDaviplata ? 'DAVIPLATA OFFLINE' : 'NEQUI OFFLINE',
                              ),
                            ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.lock_rounded, size: 14, color: AppColors.inkMuted),
                                        const SizedBox(width: 5),
                                        Text(isDaviplata ? 'Daviplata Destino' : 'Nequi Destino', style: const TextStyle(fontSize: 12)),
                                      ],
                                    ),
                                    const Text(EmvQrBuilder.fixedWalletNumber, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Referencia Inmutable', style: TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                                    Text(_sale!.codigo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildAttachClientPanel(s),
                          const SizedBox(height: 10),
                          _buildSwitchMethodPanel(s),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _confirmingOffline
                                  ? null
                                  : () async {
                                      setState(() => _confirmingOffline = true);
                                      final confirmed = await s.confirmarOfflineWallet(_sale!);
                                      if (!mounted) return;
                                      setState(() {
                                        _confirmingOffline = false;
                                        _sale = confirmed;
                                        _stage = 2;
                                      });
                                      widget.onToast(isDaviplata ? '¡Pago Daviplata confirmado!' : '¡Pago Nequi confirmado!');
                                    },
                              icon: _confirmingOffline
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.check_circle_outline_rounded, size: 18),
                              label: Text(isDaviplata ? 'Confirmar Pago Daviplata Recibido' : 'Confirmar Pago Nequi Recibido'),
                            ),
                          ),
                        ],
                      )
                    else if (_stage == 1 && _sale != null)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                            child: Text(
                              '${(_sale!.qrPayload ?? '').startsWith('http') ? 'PSE OPENPAY' : 'QR BRE-B'} · ${_sale!.estado.toUpperCase()}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(s.formatCOP(_sale!.total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                          Text('${s.commerceName} · Venta ${_sale!.codigo}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                          if (_qrRemainingLabel() != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.timer_outlined, size: 13, color: AppColors.inkMuted),
                                  const SizedBox(width: 4),
                                  Text(_qrRemainingLabel()!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          if (_sale!.qrPayload != null && _sale!.qrPayload!.isNotEmpty)
                            LoopaStaggeredEntrance(
                              delayMs: 60,
                              child: LoopaZoomableQrBox(
                                data: _sale!.qrPayload!,
                                size: 192,
                                title: (_sale!.qrPayload ?? '').startsWith('http') ? 'QR Enlace PSE Openpay' : 'QR Dinámico Bre-B',
                                subtitle: '${s.commerceName} · ${s.formatCOP(_sale!.total)} · Venta ${_sale!.codigo}',
                                badge: (_sale!.qrPayload ?? '').startsWith('http') ? 'PSE OPENPAY' : 'BRE-B TIEMPO REAL',
                                onOpenExternal: (_sale!.qrPayload ?? '').startsWith('http') ? () => openExternalUrl(_sale!.qrPayload!) : null,
                              ),
                            )
                          else ...[
                            const Icon(Icons.qr_code_2_rounded, size: 120, color: AppColors.inkMuted),
                            const SizedBox(height: 8),
                            const Text(
                              'El QR anterior no está disponible. Pulsa "Regenerar QR" para generar uno nuevo al instante.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                            ),
                          ],
                          if ((_sale!.qrPayload ?? '').startsWith('http')) ...[
                            const SizedBox(height: 10),
                            LoopaTooltip(
                              message: 'Copiar enlace de pago PSE',
                              child: InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: _sale!.qrPayload!));
                                  widget.onToast('Enlace PSE Openpay copiado al portapapeles');
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10)),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.link_rounded, size: 16, color: AppColors.ink),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _sale!.qrPayload!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace'),
                                        ),
                                      ),
                                      const Icon(Icons.copy_rounded, size: 14, color: AppColors.inkMuted),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                            child: const Row(
                              children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.ink)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Esperando confirmación en línea. Te notificaremos automáticamente en cuanto se acredite el pago.',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildAttachClientPanel(s),
                          const SizedBox(height: 10),
                          _buildSwitchMethodPanel(s),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(child: OutlinedButton(onPressed: () => _checkEstadoNow(), child: const Text('Verificar Pago'))),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _switchOrRegenerate(_sale!.tipoPago),
                                  icon: const Icon(Icons.refresh_rounded, size: 15),
                                  label: const Text('Regenerar QR'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(onPressed: widget.onBack, child: const Text('Seguir en segundo plano')),
                          ),
                        ],
                      )
                    else if (_stage == 4 && _sale != null)
                      _buildExpiredOrCancelledBody(s, _sale!)
                    else if (_stage == 2 && _sale != null)
                      _buildSuccessBody(s, _sale!),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessBody(LoopaStore s, LoopaSale sale) {
    final (String headline, String subtitle, String methodBadge) = switch (sale.tipoPago) {
      'efectivo' => ('¡Cobro en efectivo aprobado!', 'Ingreso acreditado al instante en caja.', 'EFECTIVO'),
      'nequi' || 'nequi_offline' => ('¡Felicitaciones! Pago Nequi confirmado', 'Recaudo Nequi verificado y registrado en tu comercio.', 'NEQUI'),
      'daviplata' || 'daviplata_offline' => ('¡Felicitaciones! Pago Daviplata confirmado', 'Recaudo Daviplata verificado y registrado en tu comercio.', 'DAVIPLATA'),
      _ => ('¡Felicitaciones! Pago confirmado', 'Transferencia acreditada exitosamente en tiempo real.', sale.tipoPago.toUpperCase()),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (_, anim, child) => Opacity(
        opacity: anim.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - anim) * 18),
          child: Transform.scale(scale: 0.94 + 0.06 * anim, child: child),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LoopaLogoLoader(width: 220, height: 90, successMode: true, playOnce: true),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
            child: Text('$methodBadge · APROBADO', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.success, letterSpacing: 0.4)),
          ),
          const SizedBox(height: 10),
          Text(headline, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderLight)),
            child: Column(
              children: [
                _receiptRow('Comercio', s.commerceName),
                const SizedBox(height: 6),
                _receiptRow('Comprobante', sale.codigo),
                if (sale.clienteNombre != null && sale.clienteNombre!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _receiptRow('Cliente', sale.clienteNombre!),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total cobrado', style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                    Text(s.formatCOP(sale.total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (s.isFacturacionHabilitada) ...[
                Expanded(
                  child: LoopaTooltip(
                    message: 'Emitir factura electrónica DIAN para esta venta',
                    child: OutlinedButton.icon(
                      onPressed: () => widget.onViewInvoice(sale),
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text('Facturar DIAN'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Nueva Venta'),
                ),
              ),
            ],
          ),
          if (s.hasEnlaceResena) ...[
            const SizedBox(height: 16),
            LoopaStaggeredEntrance(
              delayMs: 120,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => LoopaQrZoom.open(
                        context,
                        data: s.enlaceResena,
                        title: 'Reseñas Google · ${s.commerceName}',
                        subtitle: 'El cliente puede escanear el código QR o usar NFC para calificar en Google.',
                        badge: 'GOOGLE RESEÑAS',
                        showNfcHint: true,
                        onOpenExternal: () => openExternalUrl(s.enlaceResena),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borderStrong),
                            ),
                            child: QrImageView(
                              data: s.enlaceResena,
                              version: QrVersions.auto,
                              size: 84,
                              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
                              dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink),
                            ),
                          ),
                          Positioned(
                            right: 3,
                            bottom: 3,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                              child: const Icon(Icons.zoom_out_map_rounded, size: 11, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Invita a dejar tu reseña en Google',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Toca el QR para ampliarlo o comparte por NFC / enlace.',
                            style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
                          ),
                          const SizedBox(height: 5),
                          const LoopaNfcWaveBadge(label: 'Compatible QR + NFC'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => LoopaQrZoom.open(
                                  context,
                                  data: s.enlaceResena,
                                  title: 'Reseñas Google · ${s.commerceName}',
                                  subtitle: 'Pide al cliente escanear el código QR o acercar el celular con NFC.',
                                  badge: 'GOOGLE RESEÑAS',
                                  showNfcHint: true,
                                  onOpenExternal: () => openExternalUrl(s.enlaceResena),
                                ),
                                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                icon: const Icon(Icons.zoom_out_map_rounded, size: 13),
                                label: const Text('Ampliar QR', style: TextStyle(fontSize: 11)),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final ok = openExternalUrl(s.enlaceResena);
                                  if (!ok) {
                                    Clipboard.setData(ClipboardData(text: s.enlaceResena));
                                  }
                                  widget.onToast(ok ? 'Abriendo Google Reseñas' : 'Enlace de reseñas copiado');
                                },
                                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                icon: const Icon(Icons.open_in_new_rounded, size: 13),
                                label: const Text('Abrir', style: TextStyle(fontSize: 11)),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: s.enlaceResena));
                                  widget.onToast('Enlace de reseñas copiado');
                                },
                                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                icon: const Icon(Icons.copy_rounded, size: 13),
                                label: const Text('Copiar', style: TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSwitchMethodPanel(LoopaStore s) {
    final avail = s.availablePayMethods;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _showSwitchMethod = !_showSwitchMethod),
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
                const Text('Cambiar método de pago de esta orden', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                Icon(_showSwitchMethod ? Icons.expand_less : Icons.swap_horiz_rounded, size: 18),
              ],
            ),
          ),
        ),
        if (_showSwitchMethod) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Se anulará el QR anterior y se emitirá el nuevo cobro con los mismos ítems y cliente.',
                  style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: avail.map((code) {
                    final active = _switchMethodCode == code;
                    return InkWell(
                      onTap: () => setState(() => _switchMethodCode = code),
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: active ? AppColors.ink : AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
                        ),
                        child: Text(
                          _methodLabel(code),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.ink),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () => _switchOrRegenerate(_switchMethodCode),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                  label: Text('Cambiar a ${_methodLabel(_switchMethodCode)}'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExpiredOrCancelledBody(LoopaStore s, LoopaSale sale) {
    final avail = s.availablePayMethods;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircleAvatar(
          radius: 30,
          backgroundColor: AppColors.errorSoft,
          child: Icon(Icons.timer_off_outlined, color: AppColors.error, size: 28),
        ),
        const SizedBox(height: 12),
        Text(
          sale.estado == 'expirado' ? 'Venta Expirada · ${sale.codigo}' : 'Venta ${sale.estado.toUpperCase()} · ${sale.codigo}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(s.formatCOP(sale.total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
          child: const Text(
            'El tiempo límite del QR venció sin acreditación bancaria (el QR anterior no acepta pagos tardíos). Puedes retomar esta venta generando un nuevo QR, cambiar el medio de pago o editarla en el POS.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted, height: 1.4),
          ),
        ),
        const SizedBox(height: 14),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Elige cómo retomar el cobro:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: avail.map((code) {
            final active = _switchMethodCode == code;
            return InkWell(
              onTap: () => setState(() => _switchMethodCode = code),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? AppColors.ink : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
                ),
                child: Text(_methodLabel(code), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.ink)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _switchOrRegenerate(_switchMethodCode),
            icon: const Icon(Icons.replay_rounded, size: 17),
            label: Text('Retomar en ${_methodLabel(_switchMethodCode)}'),
          ),
        ),
        if (widget.onEditInPos != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                s.loadSaleIntoPos(sale);
                widget.onEditInPos!();
              },
              icon: const Icon(Icons.point_of_sale_rounded, size: 16),
              label: const Text('Cargar Productos / Monto al POS'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAttachClientPanel(LoopaStore s) {
    if (_sale == null) return const SizedBox.shrink();
    final hasClient = _sale!.clienteNombre != null && _sale!.clienteNombre!.isNotEmpty;
    if (hasClient) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(11)),
        child: Row(
          children: [
            const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cliente inscrito a esta venta: ${_sale!.clienteNombre}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _showEnrollInQr = !_showEnrollInQr),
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
                const Text('Inscribir / asociar cliente a este cobro QR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                Icon(_showEnrollInQr ? Icons.expand_less : Icons.person_add_alt_1_outlined, size: 17),
              ],
            ),
          ),
        ),
        if (_showEnrollInQr) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _qrDocType,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'CC', child: Text('CC')),
                          DropdownMenuItem(value: 'NIT', child: Text('NIT')),
                          DropdownMenuItem(value: 'CE', child: Text('CE')),
                        ],
                        onChanged: (v) => setState(() => _qrDocType = v ?? 'CC'),
                        decoration: const InputDecoration(labelText: 'Tipo'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 6,
                      child: TextField(controller: _qrDocCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Cédula / NIT')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: _qrNameCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Nombre completo')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _qrPhoneCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'WhatsApp'))),
                    const SizedBox(width: 6),
                    Expanded(child: TextField(controller: _qrEmailCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Correo'))),
                  ],
                ),
                SwitchListTile(
                  value: _qrFidelizado,
                  onChanged: (v) => setState(() => _qrFidelizado = v),
                  title: const Text('Activar fidelización y facturación', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                ElevatedButton(
                  onPressed: _enrollingClient
                      ? null
                      : () async {
                          if (_qrDocCtrl.text.trim().length < 3 || _qrNameCtrl.text.trim().isEmpty) {
                            widget.onToast('Ingresa documento y nombre del cliente');
                            return;
                          }
                          setState(() => _enrollingClient = true);
                          try {
                            final payload = {
                              'tipoIdentificacion': _qrDocType,
                              'numeroIdentificacion': _qrDocCtrl.text.trim(),
                              'nombre': _qrNameCtrl.text.trim(),
                              if (_qrEmailCtrl.text.trim().isNotEmpty) 'email': _qrEmailCtrl.text.trim(),
                              if (_qrPhoneCtrl.text.trim().isNotEmpty) 'telefono': _qrPhoneCtrl.text.trim(),
                              'regimenTributario': 'no_responsable_iva',
                              'fidelizado': _qrFidelizado,
                              'esConsumidorFinal': false,
                            };
                            if (_sale!.id.startsWith('offline_')) {
                              final saved = await s.saveClientGateway(
                                tipoIdentificacion: _qrDocType,
                                numeroIdentificacion: _qrDocCtrl.text.trim(),
                                nombre: _qrNameCtrl.text.trim(),
                                email: _qrEmailCtrl.text.trim().isEmpty ? null : _qrEmailCtrl.text.trim(),
                                telefono: _qrPhoneCtrl.text.trim().isEmpty ? null : _qrPhoneCtrl.text.trim(),
                                fidelizado: _qrFidelizado,
                              );
                              _sale!.clienteId = saved.id;
                              _sale!.clienteNombre = saved.nombreCompleto;
                            } else {
                              await s.attachClientToSale(_sale!, cliente: payload);
                            }
                            if (!mounted) return;
                            setState(() => _showEnrollInQr = false);
                            widget.onToast('Cliente inscrito y asociado a ${_sale!.codigo}');
                          } catch (e) {
                            widget.onToast(e.toString());
                          } finally {
                            if (mounted) setState(() => _enrollingClient = false);
                          }
                        },
                  child: Text(_enrollingClient ? 'Guardando cliente...' : 'Guardar y Asociar a la Venta'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _receiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
        Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
