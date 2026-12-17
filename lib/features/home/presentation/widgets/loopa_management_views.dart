import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';

/// Vistas administrativas: Inventario visual, CRUD Producto, Ventas, Facturación DIAN condicional, Soporte y Perfil Comercio.
class LoopaInventoryView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(LoopaProduct? product) onOpenForm;

  const LoopaInventoryView({
    super.key,
    required this.store,
    this.isDesktop = false,
    required this.onOpenForm,
  });

  @override
  State<LoopaInventoryView> createState() => _LoopaInventoryViewState();
}

class _LoopaInventoryViewState extends State<LoopaInventoryView> {
  String _search = '';
  String _filter = 'todos'; // todos | activos | bien | servicio | bajo

  bool _matchesQuery(LoopaProduct p, String raw, LoopaStore s) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q) || p.tipo.toLowerCase().contains(q)) {
      return true;
    }
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) {
      return p.price.round().toString().contains(digits) || s.formatCOP(p.price).toLowerCase().contains(q);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;

    final totalCount = s.products.length;
    final activeCount = s.products.where((p) => p.activo).length;
    final lowStockCount = s.products.where((p) => p.controlaStock && p.stock <= 5).length;
    final totalStockValue = s.products.fold<double>(0, (acc, p) => acc + (p.controlaStock ? p.price * p.stock : 0));

    final items = s.products.where((p) {
      if (!_matchesQuery(p, _search, s)) return false;
      switch (_filter) {
        case 'activos':
          return p.activo;
        case 'bien':
          return p.tipo == 'bien';
        case 'servicio':
          return p.tipo == 'servicio';
        case 'bajo':
          return p.controlaStock && p.stock <= 5;
        default:
          return true;
      }
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado independiente con botón Nuevo Producto fuera del card del catálogo
        _card(
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ADMINISTRACIÓN DE PRODUCTOS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                  Text('Catálogo de ${s.commerceName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                ],
              ),
              LoopaTooltip(
                message: 'Crear nuevo bien o servicio en el catálogo',
                child: ElevatedButton.icon(
                  onPressed: () => widget.onOpenForm(null),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Nuevo Producto'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // KPI Strip con scroll horizontal
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _kpiCard('Total Productos', '$totalCount', Icons.inventory_2_outlined, AppColors.ink),
              const SizedBox(width: 10),
              _kpiCard('Activos en POS', '$activeCount', Icons.check_circle_outline_rounded, AppColors.success),
              const SizedBox(width: 10),
              _kpiCard('Stock Bajo (≤5)', '$lowStockCount', Icons.warning_amber_rounded, lowStockCount > 0 ? AppColors.warning : AppColors.inkMuted),
              const SizedBox(width: 10),
              _kpiCard('Valor Inventario', s.formatCOP(totalStockValue), Icons.analytics_outlined, AppColors.ink),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Productos (${items.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  if (items.length > 1)
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swipe_rounded, size: 14, color: AppColors.inkSoft),
                        SizedBox(width: 4),
                        Text('Desliza horizontalmente', style: TextStyle(fontSize: 11, color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar por nombre, SKU o monto (ej. 15000)...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.inkSoft),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _filterChip('todos', 'Todos ($totalCount)'),
                  _filterChip('activos', 'Activos ($activeCount)'),
                  _filterChip('bien', 'Bienes'),
                  _filterChip('servicio', 'Servicios'),
                  _filterChip('bajo', 'Stock bajo ($lowStockCount)'),
                ],
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 32, color: AppColors.inkSoft),
                      const SizedBox(height: 8),
                      const Text('No hay productos para el filtro seleccionado.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => widget.onOpenForm(null),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Agregar primer producto'),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 178,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) {
                      final p = items[idx];
                      final low = p.controlaStock && p.stock <= 5;
                      final out = p.controlaStock && p.stock <= 0;
                      final initials = p.name.trim().isNotEmpty ? p.name.trim().substring(0, p.name.trim().length >= 2 ? 2 : 1).toUpperCase() : 'PR';
                      final margin = p.price > 0 && p.cost > 0 ? (((p.price - p.cost) / p.price) * 100).round() : null;

                      return Container(
                        width: widget.isDesktop ? 310 : 284,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderLight),
                          boxShadow: [
                            BoxShadow(color: AppColors.ink.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: p.activo ? AppColors.surface : AppColors.errorSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.borderLight),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(initials, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: p.activo ? AppColors.ink : AppColors.error)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${p.tipo.toUpperCase()}${p.sku.isNotEmpty ? ' · SKU ${p.sku}' : ''}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(s.formatCOP(p.price), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.ink)),
                                if (margin != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                                    child: Text('Margen $margin%', style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w700)),
                                  ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: out ? AppColors.errorSoft : (low ? AppColors.warningSoft : AppColors.successSoft),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        p.controlaStock ? (out ? 'Agotado' : 'Stock: ${p.stock}') : 'Stock libre',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: out ? AppColors.error : (low ? AppColors.warning : AppColors.success),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(p.activo ? '● Activo' : '● Inactivo', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: p.activo ? AppColors.success : AppColors.inkSoft)),
                                  ],
                                ),
                                LoopaTooltip(
                                  message: 'Editar producto en vista completa',
                                  child: OutlinedButton.icon(
                                    onPressed: () => widget.onOpenForm(p),
                                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                                    icon: const Icon(Icons.edit_outlined, size: 13),
                                    label: const Text('Editar', style: TextStyle(fontSize: 11.5)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color accent) {
    return SizedBox(
      width: 215,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: accent),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: accent), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final active = _filter == id;
    return InkWell(
      onTap: () => setState(() => _filter = id),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
        ),
        child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.inkMuted)),
      ),
    );
  }
}

class LoopaProductFormView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final LoopaProduct? product;
  final VoidCallback onBack;
  final void Function(String msg) onToast;

  const LoopaProductFormView({
    super.key,
    required this.store,
    this.isDesktop = false,
    this.product,
    required this.onBack,
    required this.onToast,
  });

  @override
  State<LoopaProductFormView> createState() => _LoopaProductFormViewState();
}

class _LoopaProductFormViewState extends State<LoopaProductFormView> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _price = TextEditingController(text: (widget.product?.price.round() ?? 5000).toString());
  late final _cost = TextEditingController(text: (widget.product?.cost.round() ?? 2000).toString());
  late final _stock = TextEditingController(text: (widget.product?.stock ?? 20).toString());
  late String _tipo = widget.product?.tipo ?? 'bien';
  late bool _controlaStock = widget.product?.controlaStock ?? true;
  late bool _activo = widget.product?.activo ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _price.dispose();
    _cost.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      widget.onToast('Ingresa un nombre para el producto');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.saveProductGateway(
        existingId: widget.product?.id,
        nombre: _name.text.trim(),
        sku: _sku.text.trim().isEmpty ? null : _sku.text.trim(),
        tipo: _tipo,
        precioCop: double.tryParse(_price.text) ?? 0,
        costoCop: double.tryParse(_cost.text),
        stock: _controlaStock ? (int.tryParse(_stock.text) ?? 0) : null,
        controlaStock: _controlaStock,
        activo: _activo,
      );
      widget.onToast(widget.product != null ? 'Producto actualizado exitosamente' : 'Producto creado exitosamente');
      widget.onBack();
    } catch (e) {
      widget.onToast(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.product != null;
    final priceVal = double.tryParse(_price.text) ?? 0;
    final costVal = double.tryParse(_cost.text) ?? 0;
    final marginPct = priceVal > 0 && costVal > 0 ? (((priceVal - costVal) / priceVal) * 100).round() : 0;

    final formCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isEdit ? 'Editar Producto' : 'Nuevo Producto en Catálogo', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Comercio: ${widget.store.commerceName}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Nombre del Producto o Servicio'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _sku,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'SKU / Código (opcional)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _tipo,
                  items: const [
                    DropdownMenuItem(value: 'bien', child: Text('Bien')),
                    DropdownMenuItem(value: 'servicio', child: Text('Servicio')),
                  ],
                  onChanged: (v) => setState(() => _tipo = v ?? 'bien'),
                  decoration: const InputDecoration(labelText: 'Tipo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Precio Venta COP'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _cost,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Costo COP'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _stock,
                  enabled: _controlaStock,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Stock'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _controlaStock,
            onChanged: (v) => setState(() => _controlaStock = v),
            title: const Text('Controlar Stock automáticamente', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: _activo,
            onChanged: (v) => setState(() => _activo = v),
            title: const Text('Disponible para venta en POS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(_saving ? 'Guardando en catálogo...' : (isEdit ? 'Guardar Cambios' : 'Crear Producto')),
          ),
        ],
      ),
    );

    final previewCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('VISTA PREVIA EN POS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderLight)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                      child: Text(_tipo.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: _activo ? AppColors.successSoft : AppColors.errorSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text(_activo ? 'ACTIVO' : 'INACTIVO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _activo ? AppColors.success : AppColors.error)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(_name.text.trim().isNotEmpty ? _name.text.trim() : 'Nombre del producto', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                if (_sku.text.trim().isNotEmpty) Text('SKU: ${_sku.text.trim()}', style: const TextStyle(fontSize: 11, color: AppColors.inkSoft)),
                const SizedBox(height: 12),
                Text(widget.store.formatCOP(priceVal), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  'Margen estimado: $marginPct% · ${_controlaStock ? 'Stock inicial: ${_stock.text}' : 'Stock libre'}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('Volver a Productos')),
            const SizedBox(height: 12),
            if (widget.isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 13, child: formCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 8, child: previewCard),
                ],
              )
            else ...[
              formCard,
              const SizedBox(height: 12),
              previewCard,
            ],
          ],
        ),
        if (_saving)
          const Positioned.fill(
            child: LoopaLoadingOverlay(
              title: 'Guardando producto...',
              subtitle: 'Sincronizando cambios en tu inventario.',
            ),
          ),
      ],
    );
  }
}

class LoopaSalesView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(LoopaSale s) onOpenDetail;
  final void Function(LoopaSale s) onOpenInvoice;
  final void Function(LoopaSale s) onContinueQr;
  final VoidCallback onRefresh;

  const LoopaSalesView({
    super.key,
    required this.store,
    this.isDesktop = false,
    required this.onOpenDetail,
    required this.onOpenInvoice,
    required this.onContinueQr,
    required this.onRefresh,
  });

  @override
  State<LoopaSalesView> createState() => _LoopaSalesViewState();
}

class _LoopaSalesViewState extends State<LoopaSalesView> {
  String _search = '';
  String _statusFilter = 'todas'; // todas | pagado | pendiente | expirado | anulado

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final paidSales = s.sales.where((x) => x.estado == 'pagado').toList();
    final pendingSales = s.sales.where((x) => x.estado == 'pendiente').toList();
    final expiredSales = s.sales.where((x) => x.estado == 'expirado').toList();
    final voidSales = s.sales.where((x) => x.estado == 'anulado' || x.estado == 'fallido').toList();
    final recaudo = paidSales.fold<double>(0, (acc, x) => acc + x.total);

    final q = _search.trim().toLowerCase();
    final items = s.sales.where((x) {
      if (_statusFilter == 'anulado') {
        if (x.estado != 'anulado' && x.estado != 'fallido') return false;
      } else if (_statusFilter != 'todas' && x.estado != _statusFilter) {
        return false;
      }
      return q.isEmpty ||
          x.codigo.toLowerCase().contains(q) ||
          x.tipoPago.toLowerCase().contains(q) ||
          (x.clienteNombre ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cards de contadores de ventas con nuevo diseño y scroll horizontal
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _kpiTile(
                label: 'Ventas Totales',
                val: '${s.sales.length}',
                sub: 'Historial completo',
                icon: Icons.receipt_long_outlined,
                accent: AppColors.ink,
                bg: AppColors.surface,
              ),
              const SizedBox(width: 10),
              _kpiTile(
                label: 'Pagadas',
                val: '${paidSales.length}',
                sub: 'Aprobadas en caja',
                icon: Icons.check_circle_outline_rounded,
                accent: AppColors.success,
                bg: AppColors.successSoft,
              ),
              const SizedBox(width: 10),
              _kpiTile(
                label: 'Pendientes QR',
                val: '${pendingSales.length}',
                sub: 'Listas para continuar',
                icon: Icons.qr_code_2_rounded,
                accent: AppColors.warning,
                bg: AppColors.warningSoft,
              ),
              const SizedBox(width: 10),
              _kpiTile(
                label: 'Expiradas',
                val: '${expiredSales.length}',
                sub: 'Retomables desde detalle',
                icon: Icons.timer_off_outlined,
                accent: AppColors.error,
                bg: AppColors.errorSoft,
              ),
              const SizedBox(width: 10),
              _kpiTile(
                label: 'Recaudado',
                val: s.formatCOP(recaudo),
                sub: '${paidSales.length} cobros confirmados',
                icon: Icons.payments_outlined,
                accent: AppColors.ink,
                bg: AppColors.surface,
                wide: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('HISTORIAL DE VENTAS Y COBROS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                        Text('${s.commerceName} (${items.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  LoopaTooltip(
                    message: 'Recargar listado de ventas',
                    child: OutlinedButton.icon(
                      onPressed: widget.onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Actualizar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar por código, cliente o medio de pago...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.inkSoft),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _saleFilterChip('todas', 'Todas (${s.sales.length})'),
                  _saleFilterChip('pagado', 'Pagadas (${paidSales.length})'),
                  _saleFilterChip('pendiente', 'Pendientes (${pendingSales.length})'),
                  _saleFilterChip('expirado', 'Expiradas (${expiredSales.length})'),
                  if (voidSales.isNotEmpty) _saleFilterChip('anulado', 'Anuladas (${voidSales.length})'),
                ],
              ),
              if (_statusFilter == 'expirado' || expiredSales.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(11)),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 15, color: AppColors.inkMuted),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '¿Qué pasa con una venta expirada? Su QR venció sin pago bancario, pero puedes retomarla con "Retomar QR" o cambiar el medio de pago.',
                          style: TextStyle(fontSize: 11, color: AppColors.inkMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: const Text('No hay ventas para este filtro.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
                )
              else
                ...items.map((sale) {
                  final isPaid = sale.estado == 'pagado';
                  final isPending = sale.estado == 'pendiente';
                  final isExpired = sale.estado == 'expirado';
                  final (Color stBg, Color stFg, IconData stIcon) = isPaid
                      ? (AppColors.successSoft, AppColors.success, Icons.check_circle_rounded)
                      : isPending
                          ? (AppColors.warningSoft, AppColors.warning, Icons.schedule_rounded)
                          : isExpired
                              ? (AppColors.errorSoft, AppColors.error, Icons.timer_off_outlined)
                              : (AppColors.surface, AppColors.inkMuted, Icons.cancel_outlined);
                  return InkWell(
                    onTap: () => widget.onOpenDetail(sale),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: stBg, borderRadius: BorderRadius.circular(12)),
                            child: Icon(stIcon, size: 20, color: stFg),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(child: Text(sale.codigo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5), overflow: TextOverflow.ellipsis)),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                                      child: Text(sale.tipoPago.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      sale.estado.toUpperCase(),
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: stFg),
                                    ),
                                    if (sale.clienteNombre != null && sale.clienteNombre!.isNotEmpty) ...[
                                      const Text(' · ', style: TextStyle(color: AppColors.inkSoft)),
                                      Flexible(
                                        child: Text('Cliente: ${sale.clienteNombre}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted), overflow: TextOverflow.ellipsis),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(s.formatCOP(sale.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                alignment: WrapAlignment.end,
                                children: [
                                  if (isPending)
                                    LoopaTooltip(
                                      message: 'Mostrar código QR o cambiar método de pago',
                                      child: InkWell(
                                        onTap: () => widget.onContinueQr(sale),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                                          child: const Text('Continuar QR →', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                                        ),
                                      ),
                                    ),
                                  if (isExpired)
                                    LoopaTooltip(
                                      message: 'Retomar venta expirada generando nuevo cobro',
                                      child: InkWell(
                                        onTap: () => widget.onContinueQr(sale),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(999)),
                                          child: const Text('Retomar QR →', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.error)),
                                        ),
                                      ),
                                    ),
                                  LoopaTooltip(
                                    message: 'Ver detalle completo',
                                    child: InkWell(
                                      onTap: () => widget.onOpenDetail(sale),
                                      child: const Text('Detalle →', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                    ),
                                  ),
                                  if (isPaid && s.isFacturacionHabilitada)
                                    LoopaTooltip(
                                      message: sale.facturada ? 'Ver factura DIAN' : 'Facturar DIAN',
                                      child: InkWell(
                                        onTap: () => widget.onOpenInvoice(sale),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                                          child: Text(sale.facturada ? 'DIAN ✓' : 'Facturar', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.success)),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _saleFilterChip(String id, String label) {
    final active = _statusFilter == id;
    return InkWell(
      onTap: () => setState(() => _statusFilter = id),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.ink : AppColors.borderLight),
        ),
        child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.inkMuted)),
      ),
    );
  }

  Widget _kpiTile({
    required String label,
    required String val,
    required String sub,
    required IconData icon,
    required Color accent,
    required Color bg,
    bool wide = false,
  }) {
    return Container(
      width: wide ? 236 : 194,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(color: AppColors.ink.withValues(alpha: 0.03), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: accent),
              ),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          Text(val, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: accent, letterSpacing: -0.5), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class LoopaSaleDetailView extends StatefulWidget {
  final LoopaStore store;
  final LoopaSale sale;
  final VoidCallback onBack;
  final VoidCallback onOpenInvoice;
  final void Function(LoopaSale s) onContinueQr;
  final void Function(LoopaSale s) onEditInPos;
  final void Function(String msg) onToast;

  const LoopaSaleDetailView({
    super.key,
    required this.store,
    required this.sale,
    required this.onBack,
    required this.onOpenInvoice,
    required this.onContinueQr,
    required this.onEditInPos,
    required this.onToast,
  });

  @override
  State<LoopaSaleDetailView> createState() => _LoopaSaleDetailViewState();
}

class _LoopaSaleDetailViewState extends State<LoopaSaleDetailView> {
  late LoopaSale _sale = widget.sale;
  late final _codeCtrl = TextEditingController(text: widget.sale.codigo);
  bool _showAttachClient = false;
  String? _pickedClientId;
  bool _attaching = false;

  @override
  void initState() {
    super.initState();
    _loadFull();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFull() async {
    try {
      final full = await widget.store.cargarDetalleVenta(_sale.id);
      if (mounted) {
        setState(() {
          _sale = full;
          _codeCtrl.text = full.codigo;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final isPaid = _sale.estado == 'pagado';
    final isPending = _sale.estado == 'pendiente';
    final isExpired = _sale.estado == 'expirado';
    final (Color badgeBg, Color badgeFg) = isPaid
        ? (AppColors.successSoft, AppColors.success)
        : isPending
            ? (AppColors.warningSoft, AppColors.warning)
            : isExpired
                ? (AppColors.errorSoft, AppColors.error)
                : (AppColors.surface, AppColors.inkMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('Volver a Ventas')),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_sale.codigo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                        const SizedBox(height: 2),
                        Text('${s.commerceName} · ${_sale.tipoPago.toUpperCase()}', style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(999)),
                    child: Text(_sale.estado.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: badgeFg)),
                  ),
                ],
              ),
              if (isPending || isExpired) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isPending ? AppColors.warningSoft : AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isPending ? AppColors.warning.withValues(alpha: 0.35) : AppColors.error.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isPending
                            ? 'Cobro Pendiente · Puedes retomar el QR o cambiar el medio de pago'
                            : 'Venta Expirada · ¿Qué pasa con esta orden?',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: isPending ? AppColors.warning : AppColors.error),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isPending
                            ? 'Esta orden espera confirmación. Reabre el QR vigente para cobrarla o cámbiala a Efectivo, Nequi Offline, Daviplata Offline o PSE.'
                            : 'El QR superó el tiempo límite sin acreditarse y ya no acepta pagos. Puedes retomarla generando un nuevo QR, cambiando de método de pago o cargándola en el POS.',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => widget.onContinueQr(_sale),
                            icon: Icon(isPending ? Icons.qr_code_2_rounded : Icons.replay_rounded, size: 16),
                            label: Text(isPending ? 'Continuar QR / Cambiar Método' : 'Retomar Cobro / Nuevo QR'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => widget.onEditInPos(_sale),
                            icon: const Icon(Icons.point_of_sale_rounded, size: 15),
                            label: const Text('Cargar al POS'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              // Timeline visual de estado
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    _stepDot('Orden Creada', true),
                    const Expanded(child: Divider(thickness: 1.5)),
                    _stepDot('Pago Confirmado', isPaid),
                    if (s.isFacturacionHabilitada) ...[
                      const Expanded(child: Divider(thickness: 1.5)),
                      _stepDot('Factura DIAN', _sale.facturada),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Cliente asociado
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.person_outline_rounded, size: 17, color: AppColors.inkMuted),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _sale.clienteNombre != null && _sale.clienteNombre!.isNotEmpty
                                      ? 'Cliente: ${_sale.clienteNombre}'
                                      : 'Sin cliente asociado',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (s.clients.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() => _showAttachClient = !_showAttachClient),
                            child: Text(_showAttachClient ? 'Cerrar' : (_sale.clienteId != null ? 'Cambiar' : 'Asociar Cliente')),
                          ),
                      ],
                    ),
                    if (_showAttachClient && s.clients.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _pickedClientId,
                              isExpanded: true,
                              items: s.clients
                                  .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.nombreCompleto} (${c.numeroIdentificacion})')))
                                  .toList(),
                              onChanged: (v) => setState(() => _pickedClientId = v),
                              decoration: const InputDecoration(labelText: 'Seleccionar cliente'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _attaching || _pickedClientId == null
                                ? null
                                : () async {
                                    setState(() => _attaching = true);
                                    try {
                                      await s.attachClientToSale(_sale, clienteId: _pickedClientId);
                                      if (mounted) {
                                        setState(() => _showAttachClient = false);
                                        widget.onToast('Cliente asociado a la venta');
                                      }
                                    } catch (e) {
                                      widget.onToast(e.toString());
                                    } finally {
                                      if (mounted) setState(() => _attaching = false);
                                    }
                                  },
                            child: const Text('Asociar'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 24),
              const Text('DETALLE DE ÍTEMS Y TOTALES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
              const SizedBox(height: 8),
              if (_sale.items.isEmpty)
                const Text('Venta por monto directo (sin ítems de catálogo).', style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted))
              else
                ..._sale.items.map((i) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${i['cantidad']}x ${i['descripcion']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(s.formatCOP(((i['subtotalMinor'] as num?)?.toDouble() ?? 0) / 100.0), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    )),
              const Divider(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subtotal: ${s.formatCOP(_sale.subtotal)}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                      Text('Impuestos: ${s.formatCOP(_sale.impuestos)}', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('TOTAL', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                      Text(s.formatCOP(_sale.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: TextField(controller: _codeCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Editar Código'))),
                  const SizedBox(width: 8),
                  LoopaTooltip(
                    message: 'Guardar nuevo código de comprobante',
                    child: OutlinedButton(
                      onPressed: () async {
                        try {
                          await s.api.patchVenta(_sale.id, codigo: _codeCtrl.text.trim());
                          await _loadFull();
                          widget.onToast('Código actualizado correctamente');
                        } catch (e) {
                          widget.onToast(e.toString());
                        }
                      },
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        try {
                          await s.api.deleteVenta(_sale.id);
                          await s.refreshAll();
                          widget.onToast('Venta eliminada');
                          widget.onBack();
                        } catch (e) {
                          widget.onToast(e.toString());
                        }
                      },
                      child: const Text('Eliminar Venta', style: TextStyle(color: AppColors.error)),
                    ),
                  ),
                  if (isPaid && s.isFacturacionHabilitada) ...[
                    const SizedBox(width: 10),
                    Expanded(child: ElevatedButton(onPressed: widget.onOpenInvoice, child: const Text('Facturar DIAN'))),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepDot(String label, bool active) {
    return Column(
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: active ? AppColors.success : Colors.white,
          child: Icon(active ? Icons.check_rounded : Icons.circle_outlined, size: 12, color: active ? Colors.white : AppColors.inkSoft),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: active ? AppColors.ink : AppColors.inkSoft)),
      ],
    );
  }
}

class LoopaInvoiceView extends StatefulWidget {
  final LoopaStore store;
  final LoopaSale sale;
  final VoidCallback onBack;
  final void Function(String msg) onToast;

  const LoopaInvoiceView({super.key, required this.store, required this.sale, required this.onBack, required this.onToast});

  @override
  State<LoopaInvoiceView> createState() => _LoopaInvoiceViewState();
}

class _LoopaInvoiceViewState extends State<LoopaInvoiceView> {
  late String _tipoId = widget.store.customerDocType;
  late final _numCtrl = TextEditingController(text: widget.store.customerDocNum.isNotEmpty ? widget.store.customerDocNum : '222222222222');
  late final _dvCtrl = TextEditingController(text: widget.store.customerDv);
  late final _nameCtrl = TextEditingController(text: widget.store.customerName.isNotEmpty ? widget.store.customerName : 'Consumidor Final');
  late final _emailCtrl = TextEditingController(text: widget.store.customerEmail.isNotEmpty ? widget.store.customerEmail : 'pos@loopa.co');
  late String _regimen = widget.store.customerRegimen;
  bool _emitting = false;

  Future<void> _emitir() async {
    setState(() => _emitting = true);
    try {
      await widget.store.facturarVenta(
        widget.sale,
        tipoId: _tipoId,
        numId: _numCtrl.text.trim(),
        dv: _tipoId == 'NIT' ? _dvCtrl.text.trim() : null,
        nombre: _nameCtrl.text.trim(),
        correo: _emailCtrl.text.trim(),
        regimen: _regimen,
      );
      widget.onToast('¡Felicitaciones! Factura Electrónica DIAN emitida');
      setState(() {});
    } catch (e) {
      widget.onToast(e.toString());
    } finally {
      if (mounted) setState(() => _emitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.sale.facturaEmitida;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('Volver')),
        const SizedBox(height: 12),
        _card(
          child: Stack(
            children: [
              if (f != null) const Positioned.fill(child: LoopaConfettiOverlay()),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Facturación Electrónica DIAN · ${widget.sale.codigo}', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (f != null) ...[
                    const Center(child: LoopaLogoLoader(width: 200, height: 82, successMode: true, playOnce: true)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Número: ${f['numero']} (${f['estado']})', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success)),
                          const SizedBox(height: 4),
                          Text('CUFE: ${f['cufe'] ?? 'Pendiente'}', style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
                        ],
                      ),
                    ),
                  ] else ...[
                    DropdownButtonFormField<String>(
                      initialValue: _tipoId,
                      items: const [
                        DropdownMenuItem(value: 'CC', child: Text('Cédula (CC)')),
                        DropdownMenuItem(value: 'NIT', child: Text('NIT')),
                        DropdownMenuItem(value: 'CE', child: Text('CE')),
                      ],
                      onChanged: (v) => setState(() => _tipoId = v ?? 'CC'),
                      decoration: const InputDecoration(labelText: 'Tipo Identificación'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(flex: 3, child: TextField(controller: _numCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Número Identificación'))),
                        if (_tipoId == 'NIT') ...[
                          const SizedBox(width: 8),
                          Expanded(flex: 1, child: TextField(controller: _dvCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'DV'))),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: _nameCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Nombre o Razón Social')),
                    const SizedBox(height: 8),
                    TextField(controller: _emailCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Correo Electrónico')),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _regimen,
                      items: const [
                        DropdownMenuItem(value: 'no_responsable_iva', child: Text('No responsable de IVA')),
                        DropdownMenuItem(value: 'responsable_iva', child: Text('Responsable de IVA')),
                        DropdownMenuItem(value: 'regimen_simple', child: Text('Régimen Simple')),
                      ],
                      onChanged: (v) => setState(() => _regimen = v ?? 'no_responsable_iva'),
                      decoration: const InputDecoration(labelText: 'Régimen Fiscal'),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _emitting ? null : _emitir,
                      child: Text(_emitting ? 'Emitiendo en Gateway...' : 'Emitir Factura Electrónica DIAN'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LoopaCasesView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(String msg) onToast;

  const LoopaCasesView({super.key, required this.store, this.isDesktop = false, required this.onToast});

  @override
  State<LoopaCasesView> createState() => _LoopaCasesViewState();
}

class _LoopaCasesViewState extends State<LoopaCasesView> {
  final _asunto = TextEditingController();
  final _desc = TextEditingController();
  String _priority = 'media';
  bool _sending = false;

  @override
  void dispose() {
    _asunto.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final openCount = s.cases.where((c) => !(c['estado']?.toString().toLowerCase().contains('cerr') ?? false)).length;

    final formCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('CENTRO DE SOPORTE LOOPA', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 4),
          Text('Nueva solicitud · ${s.commerceName}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          TextField(controller: _asunto, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Asunto o tema')),
          const SizedBox(height: 10),
          TextField(controller: _desc, maxLines: 3, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Describe tu solicitud con detalle')),
          const SizedBox(height: 12),
          const Text('Prioridad', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ['baja', 'media', 'alta'].map((p) {
              final active = _priority == p;
              return InkWell(
                onTap: () => setState(() => _priority = p),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: active ? AppColors.ink : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(p.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.inkMuted)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _sending
                ? null
                : () async {
                    if (_asunto.text.trim().isEmpty) {
                      widget.onToast('Escribe un asunto para tu caso');
                      return;
                    }
                    setState(() => _sending = true);
                    try {
                      await s.createCaseGateway(_asunto.text.trim(), _desc.text.trim(), _priority);
                      _asunto.clear();
                      _desc.clear();
                      widget.onToast('Caso enviado exitosamente al equipo Loopa');
                    } catch (e) {
                      widget.onToast(e.toString());
                    } finally {
                      if (mounted) setState(() => _sending = false);
                    }
                  },
            icon: const Icon(Icons.send_rounded, size: 16),
            label: Text(_sending ? 'Enviando solicitud...' : 'Enviar Caso de Soporte'),
          ),
        ],
      ),
    );

    final listCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('HISTORIAL DE TICKETS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                  Text('${s.cases.length} registrados · $openCount abiertos', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                ],
              ),
              const Icon(Icons.support_agent_rounded, color: AppColors.ink),
            ],
          ),
          const SizedBox(height: 12),
          if (s.cases.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              child: const Text('No tienes casos abiertos. Nuestro equipo responde 24/7.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
            )
          else
            ...s.cases.map((c) {
              final prio = (c['prioridad'] ?? 'media').toString().toLowerCase();
              final isHigh = prio == 'alta';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.confirmation_number_outlined, size: 18, color: isHigh ? AppColors.error : AppColors.ink),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((c['asunto'] ?? c['id'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          const SizedBox(height: 2),
                          Text('${(c['estado'] ?? 'Nuevo').toString().toUpperCase()} · Prioridad ${prio.toUpperCase()}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isHigh ? AppColors.error : AppColors.inkMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );

    if (widget.isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 10, child: formCard),
          const SizedBox(width: 16),
          Expanded(flex: 12, child: listCard),
        ],
      );
    }

    return Column(
      children: [
        formCard,
        const SizedBox(height: 12),
        listCard,
      ],
    );
  }
}

class LoopaVitrinaView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(String msg) onToast;
  final VoidCallback? onOpenChangePassword;
  final VoidCallback? onOpenReviewsQr;

  const LoopaVitrinaView({
    super.key,
    required this.store,
    this.isDesktop = false,
    required this.onToast,
    this.onOpenChangePassword,
    this.onOpenReviewsQr,
  });

  @override
  State<LoopaVitrinaView> createState() => _LoopaVitrinaViewState();
}

class _LoopaVitrinaViewState extends State<LoopaVitrinaView> {
  late final _slugCtrl = TextEditingController(text: widget.store.commerceSlug);

  @override
  void dispose() {
    _slugCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final p = s.parametrizacion ?? {};
    final com = s.comercioResumen;
    final pas = (p['pasarela'] as Map?) ?? {};
    final fac = (p['facturacion'] as Map?) ?? {};
    final plan = (p['plan'] as Map?) ?? {};
    final pub = s.publicProfile;

    final docTipo = (com['tipoIdentificacion'] ?? '').toString();
    final docNum = (com['numeroIdentificacion'] ?? '').toString();
    final docDv = (com['digitoVerificacion'] ?? '').toString();
    final docFull = docNum.isNotEmpty ? '$docTipo $docNum${docDv.isNotEmpty ? '-$docDv' : ''}'.trim() : 'Sin documento';
    final initials = s.commerceName.trim().isNotEmpty
        ? s.commerceName.trim().substring(0, s.commerceName.trim().length >= 2 ? 2 : 1).toUpperCase()
        : 'LP';

    final profileHeader = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 21)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(s.commerceName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.4)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                          child: Text(
                            (com['estado'] ?? 'ACTIVO').toString().toUpperCase(),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.success),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (com['razonSocial'] ?? '').toString().isNotEmpty ? com['razonSocial'].toString() : 'Comercio verificado en Loopa',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _infoTile(Icons.badge_outlined, 'Identificación', docFull),
              _infoTile(Icons.location_city_outlined, 'Ciudad', (com['ciudad'] ?? 'Colombia').toString().isNotEmpty ? (com['ciudad'] ?? 'Colombia').toString() : 'Colombia'),
              _infoTile(Icons.chat_outlined, 'WhatsApp', (com['whatsapp'] ?? 'No registrado').toString().isNotEmpty ? (com['whatsapp'] ?? 'No registrado').toString() : 'No registrado'),
              _infoTile(Icons.workspace_premium_outlined, 'Plan', (plan['plan'] ?? 'Estándar').toString()),
              _infoTile(Icons.person_outline_rounded, 'Operador activo', s.username.isNotEmpty ? s.username : 'Operador'),
            ],
          ),
        ],
      ),
    );

    final capabilitiesCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('CANALES Y MÓDULOS HABILITADOS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 12),
          _capRow(
            Icons.qr_code_2_rounded,
            'Nequi & Daviplata QR Offline + Efectivo',
            'Siempre activos · Destino fijo 3503752816',
            true,
          ),
          if (s.isPasarelaHabilitada) ...[
            const SizedBox(height: 8),
            _capRow(
              Icons.account_balance_rounded,
              'Pasarela Bre-B / Openpay PSE',
              'Ambiente: ${pas['ambiente'] ?? 'Sandbox'} · Merchant: ${pas['merchantId'] ?? '-'} · Llave: ${pas['llaveBrebEnmascarada'] ?? '-'}',
              true,
            ),
          ],
          if (s.isFacturacionHabilitada) ...[
            const SizedBox(height: 8),
            _capRow(
              Icons.receipt_long_rounded,
              'Facturación Electrónica DIAN',
              'Proveedor: ${fac['proveedor'] ?? '-'} · Prefijo: ${fac['prefijo'] ?? '-'} · Res: ${fac['resolucionNumero'] ?? '-'}',
              true,
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.star_rounded, size: 18, color: s.hasEnlaceResena ? AppColors.warning : AppColors.inkSoft),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('QR de Reseñas Google (enlace_resena)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      Text(
                        s.hasEnlaceResena ? s.enlaceResena : 'Sin configurar en parametrización',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ),
                if (widget.onOpenReviewsQr != null)
                  OutlinedButton.icon(
                    onPressed: widget.onOpenReviewsQr,
                    icon: const Icon(Icons.qr_code_2_rounded, size: 15),
                    label: Text(s.hasEnlaceResena ? 'Ver QR' : 'Configurar'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    final vitrinaCard = _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('VITRINA WEB PÚBLICA', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 4),
          const Text('Perfil y catálogo público (loopa.co/p/{slug})', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: TextField(controller: _slugCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(hintText: 'Ej. panaderia-el-trigo'))),
              const SizedBox(width: 8),
              LoopaTooltip(
                message: 'Consultar vitrina pública en GatewayLoopa',
                child: ElevatedButton(
                  onPressed: () async {
                    if (_slugCtrl.text.trim().isEmpty) return;
                    try {
                      await s.loadPublicProfile(_slugCtrl.text.trim());
                      widget.onToast('Vitrina pública cargada');
                    } catch (e) {
                      widget.onToast(e.toString());
                    }
                  },
                  child: const Text('Consultar'),
                ),
              ),
            ],
          ),
          if (pub != null && pub.isNotEmpty) ...[
            const Divider(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderLight)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text((pub['nombre'] ?? s.commerceName).toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                      LoopaTooltip(
                        message: 'Copiar enlace público de vitrina',
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final slug = (pub['slug'] ?? _slugCtrl.text.trim()).toString();
                            Clipboard.setData(ClipboardData(text: 'https://loopa.co/p/$slug'));
                            widget.onToast('Enlace de vitrina copiado');
                          },
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          label: const Text('Copiar Link'),
                        ),
                      ),
                    ],
                  ),
                  if ((pub['descripcion'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text((pub['descripcion'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                  ],
                  if ((pub['whatsapp'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('WhatsApp directo: ${pub['whatsapp']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        profileHeader,
        const SizedBox(height: 12),
        if (widget.isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: capabilitiesCard),
              const SizedBox(width: 14),
              Expanded(child: vitrinaCard),
            ],
          )
        else ...[
          capabilitiesCard,
          const SizedBox(height: 12),
          vitrinaCard,
        ],
      ],
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(11)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.inkMuted),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
              Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _capRow(IconData icon, String title, String sub, bool enabled) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: enabled ? AppColors.ink : AppColors.inkSoft),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                Text(sub, style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
              ],
            ),
          ),
          const Icon(Icons.check_circle_rounded, size: 17, color: AppColors.success),
        ],
      ),
    );
  }
}

/// Vista dedicada (sin modal) para cambiar la contraseña del operador desde la barra de menú.
class LoopaChangePasswordView extends StatefulWidget {
  final LoopaStore store;
  final VoidCallback onBack;
  final void Function(String msg) onToast;

  const LoopaChangePasswordView({
    super.key,
    required this.store,
    required this.onBack,
    required this.onToast,
  });

  @override
  State<LoopaChangePasswordView> createState() => _LoopaChangePasswordViewState();
}

class _LoopaChangePasswordViewState extends State<LoopaChangePasswordView> {
  final _curPass = TextEditingController();
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();
  bool _hideCur = true;
  bool _hideNew = true;
  bool _hideConf = true;
  bool _saving = false;
  bool _done = false;

  @override
  void dispose() {
    _curPass.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_curPass.text.isEmpty || _newPass.text.length < 6) {
      widget.onToast('Ingresa tu contraseña actual y una nueva de mínimo 6 caracteres');
      return;
    }
    if (_newPass.text != _confirmPass.text) {
      widget.onToast('La confirmación de contraseña no coincide');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.changePassword(
        currentPassword: _curPass.text,
        newPassword: _newPass.text,
        confirmPassword: _confirmPass.text,
      );
      _curPass.clear();
      _newPass.clear();
      _confirmPass.clear();
      if (!mounted) return;
      setState(() => _done = true);
      widget.onToast('¡Contraseña actualizada correctamente!');
    } catch (e) {
      widget.onToast(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back_rounded, size: 16),
          label: const Text('Volver al Panel'),
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: _card(
              child: Stack(
                children: [
                  if (_done) const Positioned.fill(child: LoopaConfettiOverlay()),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('SEGURIDAD DEL OPERADOR', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                      const SizedBox(height: 4),
                      Text(
                        'Cambiar Contraseña · ${s.username.isNotEmpty ? s.username : s.commerceName}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Actualiza tu clave de acceso de forma segura en SuiteCRM.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                      ),
                      const SizedBox(height: 18),
                      if (_done) ...[
                        const Center(child: LoopaLogoLoader(width: 190, height: 80, successMode: true, playOnce: true)),
                        const SizedBox(height: 10),
                        const Text(
                          '¡Contraseña actualizada con éxito!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(onPressed: widget.onBack, child: const Text('Listo, volver')),
                      ] else ...[
                        TextField(
                          controller: _curPass,
                          obscureText: _hideCur,
                          decoration: InputDecoration(
                            labelText: 'Contraseña actual',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hideCur = !_hideCur),
                              icon: Icon(_hideCur ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _newPass,
                          obscureText: _hideNew,
                          decoration: InputDecoration(
                            labelText: 'Nueva contraseña (mín. 6 caracteres)',
                            prefixIcon: const Icon(Icons.vpn_key_outlined, size: 18),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hideNew = !_hideNew),
                              icon: Icon(_hideNew ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _confirmPass,
                          obscureText: _hideConf,
                          decoration: InputDecoration(
                            labelText: 'Confirmar nueva contraseña',
                            prefixIcon: const Icon(Icons.verified_user_outlined, size: 18),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hideConf = !_hideConf),
                              icon: Icon(_hideConf ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _saving ? null : _submit,
                          icon: _saving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.lock_reset_rounded, size: 18),
                          label: Text(_saving ? 'Actualizando clave...' : 'Guardar Nueva Contraseña'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _card({required Widget child}) {
  return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderLight),
    ),
    child: child,
  );
}
