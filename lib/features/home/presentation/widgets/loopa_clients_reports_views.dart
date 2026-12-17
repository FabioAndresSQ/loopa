import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/loopa_store.dart';
import '../../../../ui/widgets/loopa_city_picker.dart';
import '../../../../ui/widgets/loopa_logo_loader.dart';

/// Vista de directorio y CRM de Clientes (búsqueda, fidelización y acceso a compras).
class LoopaClientsView extends StatefulWidget {
  final LoopaStore store;
  final bool isDesktop;
  final void Function(LoopaClient client) onOpenDetail;
  final void Function(LoopaClient? client) onOpenForm;

  const LoopaClientsView({
    super.key,
    required this.store,
    required this.isDesktop,
    required this.onOpenDetail,
    required this.onOpenForm,
  });

  @override
  State<LoopaClientsView> createState() => _LoopaClientsViewState();
}

class _LoopaClientsViewState extends State<LoopaClientsView> {
  String _search = '';
  String _filter = 'todos'; // todos | fidelizados | compras

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final q = _search.trim().toLowerCase();

    final totalClients = s.clients.length;
    final loyalCount = s.clients.where((c) => c.fidelizado).length;
    final buyersCount = s.clients.where((c) => c.ventasCount > 0).length;
    final totalSpent = s.clients.fold<double>(0, (acc, c) => acc + c.totalComprado);

    final filtered = s.clients.where((c) {
      final matchesText = q.isEmpty ||
          c.nombreCompleto.toLowerCase().contains(q) ||
          c.numeroIdentificacion.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q) ||
          c.telefono.toLowerCase().contains(q);
      if (!matchesText) return false;
      if (_filter == 'fidelizados') return c.fidelizado;
      if (_filter == 'compras') return c.ventasCount > 0;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado superior independiente con botón Nuevo Cliente
        _surfaceCard(
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CRM Y FIDELIZACIÓN', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                  Text('Clientes de ${s.commerceName}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                ],
              ),
              LoopaTooltip(
                message: 'Registrar un nuevo cliente para facturación o fidelización',
                child: ElevatedButton.icon(
                  onPressed: () => widget.onOpenForm(null),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                  label: const Text('Nuevo Cliente'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _kpiMini('Total Clientes', '$totalClients', Icons.people_outline_rounded, AppColors.ink, widget.isDesktop),
              const SizedBox(width: 10),
              _kpiMini('Fidelizados', '$loyalCount', Icons.stars_rounded, AppColors.warning, widget.isDesktop),
              const SizedBox(width: 10),
              _kpiMini('Con Compras', '$buyersCount', Icons.shopping_bag_outlined, AppColors.success, widget.isDesktop),
              const SizedBox(width: 10),
              _kpiMini('Recaudo Clientes', s.formatCOP(totalSpent), Icons.payments_outlined, AppColors.ink, widget.isDesktop),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Directorio (${filtered.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  if (filtered.length > 1)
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
                  hintText: 'Buscar por cédula, NIT, nombre, teléfono o correo...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.inkSoft),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chip('todos', 'Todos ($totalClients)'),
                  _chip('fidelizados', 'Fidelizados ($loyalCount)'),
                  _chip('compras', 'Con compras ($buyersCount)'),
                ],
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    children: [
                      const Icon(Icons.people_outline_rounded, size: 32, color: AppColors.inkSoft),
                      const SizedBox(height: 8),
                      const Text(
                        'No se encontraron clientes con ese criterio.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.inkMuted),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => widget.onOpenForm(null),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                        label: const Text('Inscribir Cliente'),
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
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) {
                      final c = filtered[idx];
                      final initials = c.nombreCompleto.trim().isNotEmpty
                          ? c.nombreCompleto.trim().substring(0, c.nombreCompleto.trim().length >= 2 ? 2 : 1).toUpperCase()
                          : 'CL';
                      return InkWell(
                        onTap: () => widget.onOpenDetail(c),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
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
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: c.fidelizado ? AppColors.ink : AppColors.surface,
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(color: AppColors.borderLight),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      initials,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: c.fidelizado ? Colors.white : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.nombreCompleto,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${c.tipoIdentificacion} ${c.numeroIdentificacion}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                [
                                  if (c.ciudad.isNotEmpty) c.ciudad,
                                  if (c.telefono.isNotEmpty) c.telefono,
                                  if (c.email.isNotEmpty) c.email,
                                ].join(' · ').isNotEmpty
                                    ? [
                                        if (c.ciudad.isNotEmpty) c.ciudad,
                                        if (c.telefono.isNotEmpty) c.telefono,
                                        if (c.email.isNotEmpty) c.email,
                                      ].join(' · ')
                                    : 'Sin contacto registrado',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(999)),
                                    child: Text(
                                      '${c.ventasCount} compras · ${s.formatCOP(c.totalComprado)}',
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.success),
                                    ),
                                  ),
                                  if (c.fidelizado)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                                      child: const Text('FIDELIZADO', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.warning)),
                                    )
                                  else
                                    const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkMuted),
                                ],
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
      ],
    );
  }

  Widget _chip(String id, String label) {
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

/// Formulario completo (sin modal) para crear o editar un cliente en SuiteCRM.
class LoopaClientFormView extends StatefulWidget {
  final LoopaStore store;
  final LoopaClient? client;
  final VoidCallback onBack;
  final void Function(String msg) onToast;

  const LoopaClientFormView({
    super.key,
    required this.store,
    this.client,
    required this.onBack,
    required this.onToast,
  });

  @override
  State<LoopaClientFormView> createState() => _LoopaClientFormViewState();
}

class _LoopaClientFormViewState extends State<LoopaClientFormView> {
  late String _tipoId = widget.client?.tipoIdentificacion ?? 'CC';
  late final _docCtrl = TextEditingController(text: widget.client?.numeroIdentificacion ?? '');
  late final _dvCtrl = TextEditingController(text: widget.client?.digitoVerificacion ?? '');
  late final _nameCtrl = TextEditingController(text: widget.client?.nombre ?? '');
  late final _lastCtrl = TextEditingController(text: widget.client?.apellido ?? '');
  late final _emailCtrl = TextEditingController(text: widget.client?.email ?? '');
  late final _phoneCtrl = TextEditingController(text: widget.client?.telefono ?? '');
  late String _cityValue = widget.client?.ciudad ?? '';
  late final _addrCtrl = TextEditingController(text: widget.client?.direccion ?? '');
  late String _regimen = widget.client?.regimenTributario ?? 'no_responsable_iva';
  late bool _fidelizado = widget.client?.fidelizado ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _docCtrl.dispose();
    _dvCtrl.dispose();
    _nameCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_docCtrl.text.trim().length < 3 || _nameCtrl.text.trim().isEmpty) {
      widget.onToast('Ingresa al menos documento y nombre del cliente');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.saveClientGateway(
        existingId: widget.client?.id,
        tipoIdentificacion: _tipoId,
        numeroIdentificacion: _docCtrl.text.trim(),
        digitoVerificacion: _tipoId == 'NIT' ? _dvCtrl.text.trim() : null,
        nombre: _nameCtrl.text.trim(),
        apellido: _lastCtrl.text.trim().isEmpty ? null : _lastCtrl.text.trim(),
        email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        telefono: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        direccion: _addrCtrl.text.trim().isEmpty ? null : _addrCtrl.text.trim(),
        ciudad: _cityValue.trim().isEmpty ? null : _cityValue.trim(),
        regimenTributario: _regimen,
        fidelizado: _fidelizado,
      );
      widget.onToast(widget.client != null ? 'Cliente actualizado correctamente' : 'Cliente registrado y sincronizado');
      widget.onBack();
    } catch (e) {
      widget.onToast(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.client != null;
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('Volver a Clientes')),
            const SizedBox(height: 12),
            _surfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(isEdit ? 'Editar Cliente' : 'Inscribir Cliente', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Información fiscal para Factura DIAN y programa de fidelización.', style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (_, constraints) {
                      final narrow = constraints.maxWidth < 460;
                      final docDropdown = DropdownButtonFormField<String>(
                        initialValue: _tipoId,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'CC', child: Text('CC · Cédula', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'NIT', child: Text('NIT', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'CE', child: Text('CE · Extranjería', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) => setState(() => _tipoId = v ?? 'CC'),
                        decoration: const InputDecoration(labelText: 'Tipo Doc.'),
                      );
                      final docField = TextField(
                        controller: _docCtrl,
                        decoration: const InputDecoration(labelText: 'Número de Identificación / Cédula'),
                      );
                      final dvField = TextField(
                        controller: _dvCtrl,
                        decoration: const InputDecoration(labelText: 'DV'),
                      );
                      if (narrow) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(flex: 4, child: docDropdown),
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
                          Expanded(flex: 3, child: docDropdown),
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
                      Expanded(child: TextField(controller: _nameCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Nombre o Razón Social'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _lastCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Apellido (opcional)'))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _emailCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Correo Electrónico'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _phoneCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp'))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (_, constraints) {
                      final narrow = constraints.maxWidth < 460;
                      final cityPicker = LoopaCityPickerField(
                        initialValue: _cityValue,
                        onChanged: (v) => _cityValue = v,
                      );
                      final addrField = TextField(controller: _addrCtrl, scrollPadding: const EdgeInsets.only(bottom: 140), decoration: const InputDecoration(labelText: 'Dirección'));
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
                      DropdownMenuItem(value: 'regimen_simple', child: Text('Régimen Simple')),
                    ],
                    onChanged: (v) => setState(() => _regimen = v ?? 'no_responsable_iva'),
                    decoration: const InputDecoration(labelText: 'Régimen Tributario'),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    value: _fidelizado,
                    onChanged: (v) => setState(() => _fidelizado = v),
                    title: const Text('Inscribir en Programa de Fidelización Loopa', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Acumula compras verificadas y puntos automáticos', style: TextStyle(fontSize: 11.5)),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(isEdit ? 'Guardar Cambios' : 'Guardar Cliente'),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_saving)
          const Positioned.fill(
            child: LoopaLoadingOverlay(title: 'Guardando cliente...', subtitle: 'Actualizando CRM en SuiteCRM.'),
          ),
      ],
    );
  }
}

/// Detalle de cliente + historial verificado de ventas del cliente.
class LoopaClientDetailView extends StatefulWidget {
  final LoopaStore store;
  final LoopaClient client;
  final VoidCallback onBack;
  final void Function(LoopaClient client) onEdit;
  final void Function(String saleId) onOpenSaleId;

  const LoopaClientDetailView({
    super.key,
    required this.store,
    required this.client,
    required this.onBack,
    required this.onEdit,
    required this.onOpenSaleId,
  });

  @override
  State<LoopaClientDetailView> createState() => _LoopaClientDetailViewState();
}

class _LoopaClientDetailViewState extends State<LoopaClientDetailView> {
  bool _loading = true;
  late LoopaClient _client = widget.client;
  List<Map<String, dynamic>> _ventas = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.store.loadClientDetail(widget.client.id);
      if (!mounted) return;
      final cMap = data['cliente'];
      final vList = (data['ventas'] as List?) ?? [];
      setState(() {
        if (cMap is Map) _client = LoopaClient.fromGateway(Map<String, dynamic>.from(cMap));
        _ventas = vList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final pts = (_client.totalComprado / 1000).floor();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back_rounded, size: 16), label: const Text('Volver a Clientes')),
        const SizedBox(height: 12),
        _surfaceCard(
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
                        Row(
                          children: [
                            Flexible(child: Text(_client.nombreCompleto, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                            if (_client.fidelizado) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                                child: Text('FIDELIZADO · $pts PTS', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.warning)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_client.tipoIdentificacion} ${_client.numeroIdentificacion}${_client.digitoVerificacion != null && _client.digitoVerificacion!.isNotEmpty ? '-${_client.digitoVerificacion}' : ''} · ${_client.regimenTributario}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  LoopaTooltip(
                    message: 'Editar perfil del cliente',
                    child: OutlinedButton.icon(
                      onPressed: () => widget.onEdit(_client),
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Editar'),
                    ),
                  ),
                ],
              ),
              const Divider(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _infoChip(Icons.email_outlined, _client.email.isNotEmpty ? _client.email : 'Sin correo'),
                  _infoChip(Icons.phone_outlined, _client.telefono.isNotEmpty ? _client.telefono : 'Sin teléfono'),
                  _infoChip(Icons.location_on_outlined, _client.ciudad.isNotEmpty ? '${_client.ciudad} ${_client.direccion}'.trim() : 'Sin ciudad'),
                  _infoChip(Icons.shopping_bag_outlined, '${_client.ventasCount} compras · ${s.formatCOP(_client.totalComprado)}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('VENTAS VERIFICADAS DEL CLIENTE', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(padding: EdgeInsets.all(20), child: Center(child: LoopaLogoLoader(width: 150, height: 60)))
              else if (_ventas.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aún no tiene ventas asociadas en este comercio.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted)),
                )
              else
                ..._ventas.map((v) {
                  final total = ((v['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0;
                  final estado = (v['estado'] ?? '').toString();
                  final isPaid = estado == 'pagado';
                  return InkWell(
                    onTap: () => widget.onOpenSaleId((v['id'] ?? '').toString()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.borderLight))),
                      child: Row(
                        children: [
                          Icon(isPaid ? Icons.verified_rounded : Icons.schedule_rounded, size: 18, color: isPaid ? AppColors.success : AppColors.warning),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text((v['codigo'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                Text('${v['tipoPago']} · ${estado.toUpperCase()}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                              ],
                            ),
                          ),
                          Text(s.formatCOP(total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkSoft),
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

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.inkMuted),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Visual de Reportería con gráficos animados (barras diarias, donut de medios y ranking de clientes logrados).
class LoopaReportsView extends StatelessWidget {
  final LoopaStore store;
  final bool isDesktop;
  final VoidCallback onRefresh;

  const LoopaReportsView({
    super.key,
    required this.store,
    required this.isDesktop,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final rep = store.reportResumen;
    // Fallback local calculado si aún no cargó o si es primera carga
    final paidSales = store.sales.where((s) => s.estado == 'pagado').toList();
    final totalRevenue = rep != null
        ? ((rep['recaudoTotalMinor'] as num?)?.toDouble() ?? 0) / 100.0
        : paidSales.fold<double>(0, (acc, s) => acc + s.total);
    final totalVentas = (rep?['ventasTotales'] as num?)?.toInt() ?? store.sales.length;
    final ventasPagadas = (rep?['ventasPagadas'] as num?)?.toInt() ?? paidSales.length;
    final avgTicket = rep != null
        ? ((rep['ticketPromedioMinor'] as num?)?.toDouble() ?? 0) / 100.0
        : (paidSales.isNotEmpty ? totalRevenue / paidSales.length : 0);

    final clientesTotales = (rep?['clientesTotales'] as num?)?.toInt() ?? store.clients.length;
    final clientesFidelizados = (rep?['clientesFidelizados'] as num?)?.toInt() ?? store.clients.where((c) => c.fidelizado).length;
    final clientesConCompras = (rep?['clientesConCompras'] as num?)?.toInt() ?? store.clients.where((c) => c.ventasCount > 0).length;
    final clientesRecurrentes = (rep?['clientesRecurrentes'] as num?)?.toInt() ?? store.clients.where((c) => c.ventasCount >= 2).length;

    final rawMethods = (rep?['porMedioPago'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ??
        _fallbackMethods(paidSales);
    final rawDays = (rep?['serieDiaria'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];
    final topClients = (rep?['topClientes'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('REPORTERÍA E INTELIGENCIA COMERCIAL', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                Text('Desempeño de ${store.commerceName}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              ],
            ),
            LoopaTooltip(
              message: 'Recalcular estadísticas desde GatewayLoopa',
              child: OutlinedButton.icon(onPressed: onRefresh, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Actualizar')),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _kpiMini('Recaudo Logrado', store.formatCOP(totalRevenue), Icons.account_balance_wallet_outlined, AppColors.success, isDesktop),
            _kpiMini('Ventas Logradas', '$ventasPagadas / $totalVentas', Icons.trending_up_rounded, AppColors.ink, isDesktop),
            _kpiMini('Ticket Promedio', store.formatCOP(avgTicket), Icons.receipt_long_outlined, AppColors.ink, isDesktop),
            _kpiMini('Clientes Logrados', '$clientesTotales ($clientesFidelizados fid.)', Icons.people_alt_outlined, AppColors.warning, isDesktop),
          ],
        ),
        const SizedBox(height: 14),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 12, child: _buildDailyBarCard(rawDays)),
              const SizedBox(width: 14),
              Expanded(flex: 10, child: _buildDonutCard(rawMethods, totalRevenue)),
            ],
          )
        else ...[
          _buildDailyBarCard(rawDays),
          const SizedBox(height: 12),
          _buildDonutCard(rawMethods, totalRevenue),
        ],
        const SizedBox(height: 14),
        _buildClientsFunnelCard(clientesTotales, clientesConCompras, clientesRecurrentes, clientesFidelizados, topClients),
      ],
    );
  }

  List<Map<String, dynamic>> _fallbackMethods(List<LoopaSale> paidSales) {
    final map = <String, double>{};
    final counts = <String, int>{};
    for (final s in paidSales) {
      map[s.tipoPago] = (map[s.tipoPago] ?? 0) + s.total;
      counts[s.tipoPago] = (counts[s.tipoPago] ?? 0) + 1;
    }
    return map.entries
        .map((e) => {'medio': e.key, 'cantidad': counts[e.key] ?? 0, 'totalMinor': (e.value * 100).round()})
        .toList();
  }

  Widget _buildDailyBarCard(List<Map<String, dynamic>> days) {
    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('EVOLUCIÓN DIARIA DE VENTAS LOGRADAS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 14),
          if (days.isEmpty)
            Container(
              height: 180,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.center,
              child: const Text('Registra ventas pagadas para visualizar la curva diaria.', style: TextStyle(fontSize: 12, color: AppColors.inkMuted)),
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, progress, _) => SizedBox(
                height: 195,
                child: CustomPaint(
                  painter: _DailyBarsPainter(days, progress),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDonutCard(List<Map<String, dynamic>> methods, double totalRevenue) {
    const palette = [AppColors.ink, AppColors.success, Color(0xFF3B82F6), AppColors.warning, AppColors.inkMuted];

    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('DESGLOSE POR MEDIO DE PAGO', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 14),
          if (methods.isEmpty)
            Container(
              height: 180,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.center,
              child: const Text('Sin cobros confirmados aún.', style: TextStyle(fontSize: 12, color: AppColors.inkMuted)),
            )
          else
            Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 750),
                  curve: Curves.easeOutCubic,
                  builder: (_, p, _) => SizedBox(
                    width: 146,
                    height: 146,
                    child: CustomPaint(
                      painter: _DonutChartPainter(methods, palette, p),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Total', style: TextStyle(fontSize: 10.5, color: AppColors.inkMuted)),
                            Text(store.formatCOP(totalRevenue), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(methods.length, (i) {
                      final m = methods[i];
                      final amt = ((m['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0;
                      final count = (m['cantidad'] as num?)?.toInt() ?? 0;
                      final col = palette[i % palette.length];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(3))),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${m['medio']} ($count)', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                                  Text(store.formatCOP(amt), style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildClientsFunnelCard(
    int total,
    int conCompras,
    int recurrentes,
    int fidelizados,
    List<Map<String, dynamic>> topClients,
  ) {
    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('CLIENTES LOGRADOS Y TOP COMPRADORES', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _funnelPill('Registrados', '$total', AppColors.ink),
              _funnelPill('Con compras', '$conCompras', AppColors.success),
              _funnelPill('Recurrentes (2+)', '$recurrentes', const Color(0xFF3B82F6)),
              _funnelPill('Fidelizados', '$fidelizados', AppColors.warning),
            ],
          ),
          const Divider(height: 22),
          if (topClients.isEmpty)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Asocia clientes a tus ventas para ver el ranking de compradores.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted)),
            )
          else
            ...List.generate(topClients.length, (i) {
              final c = topClients[i];
              final totalMinor = ((c['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0;
              final count = (c['ventasCount'] as num?)?.toInt() ?? 0;
              final fid = c['fidelizado'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: i == 0 ? AppColors.ink : Colors.white,
                      child: Text('${i + 1}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: i == 0 ? Colors.white : AppColors.ink)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(child: Text((c['nombre'] ?? 'Cliente').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                              if (fid) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.stars_rounded, size: 14, color: AppColors.warning),
                              ],
                            ],
                          ),
                          Text('Doc. ${c['documento']} · $count compras', style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
                        ],
                      ),
                    ),
                    Text(store.formatCOP(totalMinor), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _funnelPill(String label, String val, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderLight)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 4, backgroundColor: c),
          const SizedBox(width: 7),
          Text('$label: ', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
          Text(val, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
        ],
      ),
    );
  }
}

class _DailyBarsPainter extends CustomPainter {
  final List<Map<String, dynamic>> days;
  final double progress;
  _DailyBarsPainter(this.days, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final maxVal = days.fold<double>(1, (m, d) => math.max(m, ((d['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0));
    final chartH = size.height - 28;
    final stepW = size.width / days.length;
    final barW = math.min(28.0, stepW * 0.54);

    // Líneas guía horizontales
    final gridPaint = Paint()..color = AppColors.borderLight..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = chartH - (chartH * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (int i = 0; i < days.length; i++) {
      final val = ((days[i]['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0;
      final h = (val / maxVal) * (chartH - 14) * progress;
      final cx = stepW * i + stepW / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - barW / 2, chartH - h, barW, math.max(4, h)),
        topLeft: const Radius.circular(7),
        topRight: const Radius.circular(7),
      );
      canvas.drawRRect(rect, Paint()..color = i == days.length - 1 ? AppColors.success : AppColors.ink);

      final fecha = (days[i]['fecha'] ?? '').toString();
      final label = fecha.length >= 10 ? fecha.substring(5, 10) : fecha;
      final tp = TextPainter(
        text: TextSpan(text: label, style: const TextStyle(fontSize: 9.5, color: AppColors.inkMuted, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, chartH + 8));
    }
  }

  @override
  bool shouldRepaint(_DailyBarsPainter old) => old.progress != progress || old.days != days;
}

class _DonutChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> methods;
  final List<Color> palette;
  final double progress;
  _DonutChartPainter(this.methods, this.palette, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final total = methods.fold<double>(0, (a, m) => a + ((m['totalMinor'] as num?)?.toDouble() ?? 0));
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const stroke = 18.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    if (total <= 0) return;
    double start = -math.pi / 2;
    for (int i = 0; i < methods.length; i++) {
      final val = ((methods[i]['totalMinor'] as num?)?.toDouble() ?? 0);
      final sweep = (val / total) * math.pi * 2 * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        math.max(0.02, sweep - 0.04),
        false,
        Paint()
          ..color = palette[i % palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutChartPainter old) => old.progress != progress;
}

Widget _kpiMini(String label, String val, IconData icon, Color accent, bool isDesktop) {
  return SizedBox(
    width: isDesktop ? 280 : 196,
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
                Text(val, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: accent), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _surfaceCard({required Widget child}) {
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
