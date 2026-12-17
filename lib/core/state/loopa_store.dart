import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/loopa_gateway_client.dart';
import '../utils/emv_qr_builder.dart';
import '../utils/loopa_local_storage.dart';

class SavedCommerceAccount {
  final String username;
  final String commerceName;
  final String commerceId;
  final String baseUrl;
  final String? savedPassword;
  final bool rememberPassword;
  final String lastLoginIso;

  const SavedCommerceAccount({
    required this.username,
    required this.commerceName,
    required this.commerceId,
    required this.baseUrl,
    this.savedPassword,
    this.rememberPassword = true,
    required this.lastLoginIso,
  });

  factory SavedCommerceAccount.fromJson(Map<String, dynamic> m) => SavedCommerceAccount(
        username: (m['username'] ?? '').toString(),
        commerceName: (m['commerceName'] ?? 'Comercio Loopa').toString(),
        commerceId: (m['commerceId'] ?? '').toString(),
        baseUrl: (m['baseUrl'] ?? 'https://gate.ingedevsolutions.com').toString(),
        savedPassword: m['savedPassword']?.toString(),
        rememberPassword: m['rememberPassword'] != false,
        lastLoginIso: (m['lastLoginIso'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'username': username,
        'commerceName': commerceName,
        'commerceId': commerceId,
        'baseUrl': baseUrl,
        if (rememberPassword && savedPassword != null) 'savedPassword': savedPassword,
        'rememberPassword': rememberPassword,
        'lastLoginIso': lastLoginIso,
      };
}

class LoopaProduct {
  String id;
  String name;
  String sku;
  String tipo; // bien | servicio
  double price; // en COP (desde precioMinor / 100)
  double cost; // en COP
  int stock;
  bool controlaStock;
  bool activo;
  double tax;

  LoopaProduct({
    required this.id,
    required this.name,
    required this.sku,
    this.tipo = 'bien',
    required this.price,
    this.cost = 0,
    required this.stock,
    this.controlaStock = true,
    this.activo = true,
    this.tax = 0,
  });

  factory LoopaProduct.fromGateway(Map<String, dynamic> m) {
    final pMinor = (m['precioMinor'] as num?)?.toDouble() ?? 0;
    final cMinor = (m['costoMinor'] as num?)?.toDouble() ?? 0;
    return LoopaProduct(
      id: m['id'].toString(),
      name: (m['nombre'] ?? '').toString(),
      sku: (m['sku'] ?? '').toString(),
      tipo: (m['tipo'] ?? 'bien').toString(),
      price: pMinor / 100.0,
      cost: cMinor / 100.0,
      stock: (m['stock'] as num?)?.toInt() ?? 0,
      controlaStock: m['controlaStock'] == true,
      activo: m['activo'] != false,
      tax: (m['porcentajeIva'] as num?)?.toDouble() ?? 0,
    );
  }
}

class LoopaCartItem {
  final String productId;
  final String name;
  final double price;
  int qty;

  LoopaCartItem({
    required this.productId,
    required this.name,
    required this.price,
    this.qty = 1,
  });
}

class LoopaClient {
  final String id;
  final String tipoIdentificacion;
  final String numeroIdentificacion;
  final String? digitoVerificacion;
  final String nombre;
  final String apellido;
  final String nombreCompleto;
  final String email;
  final String telefono;
  final String direccion;
  final String ciudad;
  final String regimenTributario;
  final bool fidelizado;
  final bool esConsumidorFinal;
  final int ventasCount;
  final double totalComprado;
  final String? ultimaCompra;

  LoopaClient({
    required this.id,
    required this.tipoIdentificacion,
    required this.numeroIdentificacion,
    this.digitoVerificacion,
    required this.nombre,
    required this.apellido,
    required this.nombreCompleto,
    required this.email,
    required this.telefono,
    required this.direccion,
    required this.ciudad,
    required this.regimenTributario,
    required this.fidelizado,
    required this.esConsumidorFinal,
    required this.ventasCount,
    required this.totalComprado,
    this.ultimaCompra,
  });

  factory LoopaClient.fromGateway(Map<String, dynamic> m) => LoopaClient(
        id: (m['id'] ?? '').toString(),
        tipoIdentificacion: (m['tipoIdentificacion'] ?? 'CC').toString(),
        numeroIdentificacion: (m['numeroIdentificacion'] ?? '').toString(),
        digitoVerificacion: m['digitoVerificacion']?.toString(),
        nombre: (m['nombre'] ?? '').toString(),
        apellido: (m['apellido'] ?? '').toString(),
        nombreCompleto: (m['nombreCompleto'] ?? m['nombre'] ?? 'Cliente').toString(),
        email: (m['email'] ?? '').toString(),
        telefono: (m['telefono'] ?? '').toString(),
        direccion: (m['direccion'] ?? '').toString(),
        ciudad: (m['ciudad'] ?? '').toString(),
        regimenTributario: (m['regimenTributario'] ?? 'no_responsable_iva').toString(),
        fidelizado: m['fidelizado'] == true,
        esConsumidorFinal: m['esConsumidorFinal'] == true,
        ventasCount: (m['ventasCount'] as num?)?.toInt() ?? 0,
        totalComprado: ((m['totalCompradoMinor'] as num?)?.toDouble() ?? 0) / 100.0,
        ultimaCompra: m['ultimaCompra']?.toString(),
      );
}

class LoopaNotification {
  final String id;
  final String title;
  final String message;
  final String type; // pago | qr | alerta | cliente | sistema
  final DateTime createdAt;
  bool read;
  final String? saleId;

  LoopaNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.read = false,
    this.saleId,
  });
}

class LoopaSale {
  final String id;
  String codigo;
  String estado; // pendiente | pagado | fallido | expirado | anulado
  String tipoPago;
  final double subtotal;
  final double impuestos;
  final double total;
  bool facturada;
  final String? fecha;
  String? qrPayload;
  String? qrExpiraEn;
  List<Map<String, dynamic>> items;
  Map<String, dynamic>? facturaEmitida;
  String? clienteId;
  String? clienteNombre;

  LoopaSale({
    required this.id,
    required this.codigo,
    required this.estado,
    required this.tipoPago,
    required this.subtotal,
    required this.impuestos,
    required this.total,
    this.facturada = false,
    this.fecha,
    this.qrPayload,
    this.qrExpiraEn,
    this.items = const [],
    this.facturaEmitida,
    this.clienteId,
    this.clienteNombre,
  });

  factory LoopaSale.fromGateway(Map<String, dynamic> m) {
    final tot = (m['totales'] as Map?) ?? {};
    final qr = m['qr'] as Map?;
    final rawItems = (m['items'] as List?) ?? [];
    return LoopaSale(
      id: (m['id'] ?? '').toString(),
      codigo: (m['codigo'] ?? m['id'] ?? '').toString(),
      estado: (m['estado'] ?? 'pendiente').toString(),
      tipoPago: (m['tipoPago'] ?? '').toString(),
      subtotal: ((tot['subtotalMinor'] as num?)?.toDouble() ?? 0) / 100.0,
      impuestos: ((tot['impuestosMinor'] as num?)?.toDouble() ?? 0) / 100.0,
      total: ((tot['totalMinor'] as num?)?.toDouble() ?? 0) / 100.0,
      facturada: m['facturada'] == true,
      fecha: m['fecha']?.toString(),
      qrPayload: qr?['payload']?.toString(),
      qrExpiraEn: qr?['expiraEn']?.toString(),
      items: rawItems.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      clienteId: m['clienteId']?.toString(),
      clienteNombre: m['clienteNombre']?.toString(),
    );
  }
}

/// Estado global conectado al GatewayLoopa real (http://127.0.0.1:8080).
class LoopaStore extends ChangeNotifier {
  static final LoopaStore instance = LoopaStore._();
  LoopaStore._();

  static const String _rememberedAccountKey = 'loopa_remembered_account_v1';
  static const String _snapshotKey = 'loopa_offline_snapshot_v1';

  final LoopaGatewayClient api = LoopaGatewayClient.instance;

  bool isLoading = false;
  bool isOfflineSession = false;
  String? lastError;

  String tenantId = '';
  String _commerceNameFromLogin = '';
  String username = '';
  Map<String, dynamic>? parametrizacion;
  Map<String, dynamic>? publicProfile;

  Map<String, dynamic> get comercioResumen {
    final raw = parametrizacion?['comercio'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  String get commerceName {
    final fromParam = (comercioResumen['nombre'] ?? '').toString().trim();
    if (fromParam.isNotEmpty) return fromParam;
    if (_commerceNameFromLogin.trim().isNotEmpty) return _commerceNameFromLogin.trim();
    return 'Comercio Loopa';
  }

  String get commerceSlug => (comercioResumen['slug'] ?? '').toString().trim();

  String get enlaceResena {
    final res = parametrizacion?['resena'];
    if (res is Map) {
      final v = (res['enlaceResena'] ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }
    return (comercioResumen['enlaceResena'] ?? '').toString().trim();
  }

  bool get hasEnlaceResena => enlaceResena.isNotEmpty;

  bool get isPasarelaHabilitada {
    final pas = parametrizacion?['pasarela'];
    if (pas is! Map) return false;
    return pas['habilitada'] == true;
  }

  bool get isFacturacionHabilitada {
    final fac = parametrizacion?['facturacion'];
    if (fac is! Map) return false;
    return fac['habilitada'] == true;
  }

  final List<LoopaProduct> products = [];
  final List<LoopaSale> sales = [];
  final List<Map<String, dynamic>> cases = [];
  final List<LoopaClient> clients = [];
  final List<LoopaNotification> notifications = [];
  Map<String, dynamic>? reportResumen;

  int get unreadNotifications => notifications.where((n) => !n.read).length;

  // Carrito / Orden POS (productos opcionales)
  final List<LoopaCartItem> cart = [];
  double manualAmount = 0; // COP
  bool combineCartAndManual = true; // true = sumar Productos + Monto Directo en un solo cobro
  double cashReceived = 0; // COP para efectivo
  String selectedPayMethod = 'qr_breb'; // qr_breb | pse_openpay | nequi_offline | daviplata_offline | efectivo

  // Datos opcionales del cliente para facturación DIAN y/o fidelización
  bool optInFactura = false;
  bool customerFidelizado = true;
  String? selectedClientId;
  String customerDocType = 'CC';
  String customerDocNum = '';
  String customerDv = '';
  String customerName = '';
  String customerEmail = '';
  String customerPhone = '';
  String customerCity = '';
  String customerAddress = '';
  String customerRegimen = 'no_responsable_iva';

  // Suscripción en segundo plano para ventas QR pendientes y renovación preventiva de token
  StreamSubscription<Map<String, dynamic>>? _sseSub;
  Timer? _keepAliveTimer;
  final Map<String, Timer> _pendingPollers = {};
  void Function(LoopaSale sale)? onBackgroundPaymentConfirmed;

  bool get isTipsEnabled {
    final ventas = parametrizacion?['ventas'];
    if (ventas is! Map) return false;
    return ventas['propinas'] == true;
  }

  double get itemsSubtotal => cart.fold<double>(0, (sum, i) => sum + i.price * i.qty);

  bool get hasBothCartAndManual => cart.isNotEmpty && manualAmount > 0;

  double get cartTotal {
    final itemsSum = itemsSubtotal;
    if (cart.isNotEmpty && manualAmount > 0) {
      return combineCartAndManual ? (itemsSum + manualAmount) : itemsSum;
    }
    if (cart.isNotEmpty) return itemsSum;
    return manualAmount;
  }

  int get cartCount =>
      cart.fold<int>(0, (sum, i) => sum + i.qty) + (manualAmount > 0 ? 1 : 0);

  void setCombineCartAndManual(bool value) {
    combineCartAndManual = value;
    notifyListeners();
  }

  void setManualAmount(double value) {
    manualAmount = value < 0 ? 0 : value;
    notifyListeners();
  }

  void clearManualAmount() {
    manualAmount = 0;
    notifyListeners();
  }

  List<String> get availablePayMethods => [
        if (isPasarelaHabilitada) ...['qr_breb', 'pse_openpay'],
        'nequi_offline',
        'daviplata_offline',
        'efectivo',
      ];

  void _startKeepAliveTimer() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(minutes: 6), (_) async {
      if (!api.isAuthenticated || isOfflineSession) return;
      final ok = await api.refreshSession();
      if (!ok && api.refreshTokenValue == null) {
        // Si falló por expiración definitiva, no borramos snapshot para mantener acceso offline
      }
    });
  }

  Future<SavedCommerceAccount?> getRememberedAccount() async {
    final raw = await readLocalValue(_rememberedAccountKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        final acc = SavedCommerceAccount.fromJson(Map<String, dynamic>.from(parsed));
        return acc.username.isNotEmpty ? acc : null;
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearRememberedAccount() async {
    await removeLocalValue(_rememberedAccountKey);
  }

  Future<void> _saveRememberedAccount({
    required String baseUrl,
    required String user,
    required String password,
    required bool rememberPassword,
  }) async {
    final acc = SavedCommerceAccount(
      username: user.trim(),
      commerceName: commerceName,
      commerceId: tenantId,
      baseUrl: baseUrl,
      savedPassword: rememberPassword ? password : null,
      rememberPassword: rememberPassword,
      lastLoginIso: DateTime.now().toUtc().toIso8601String(),
    );
    await writeLocalValue(_rememberedAccountKey, jsonEncode(acc.toJson()));
  }

  Future<void> _saveOfflineSnapshot(List<dynamic> rawResults) async {
    try {
      await writeLocalValue(
        _snapshotKey,
        jsonEncode({
          'tenantId': tenantId,
          'commerceName': commerceName,
          'username': username,
          'parametrizacion': rawResults[0],
          'productos': rawResults[1],
          'ventas': rawResults[2],
          'casos': rawResults[3],
          'clientes': rawResults[4],
          'reportResumen': rawResults[5],
          'savedAt': DateTime.now().toUtc().toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  Future<bool> _loadOfflineSnapshot() async {
    final raw = await readLocalValue(_snapshotKey);
    if (raw == null || raw.isEmpty) return false;
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final p = map['parametrizacion'];
      if (p is Map) parametrizacion = Map<String, dynamic>.from(p);
      final prods = (map['productos'] as List?) ?? [];
      final vts = (map['ventas'] as List?) ?? [];
      final cs = (map['casos'] as List?) ?? [];
      final cls = (map['clientes'] as List?) ?? [];
      final rep = map['reportResumen'];

      products
        ..clear()
        ..addAll(prods.map((e) => LoopaProduct.fromGateway(Map<String, dynamic>.from(e as Map))));
      sales
        ..clear()
        ..addAll(vts.map((e) => LoopaSale.fromGateway(Map<String, dynamic>.from(e as Map))));
      cases
        ..clear()
        ..addAll(cs.map((e) => Map<String, dynamic>.from(e as Map)));
      clients
        ..clear()
        ..addAll(cls.map((e) => LoopaClient.fromGateway(Map<String, dynamic>.from(e as Map))));
      if (rep is Map && rep.isNotEmpty) {
        reportResumen = Map<String, dynamic>.from(rep);
      }
      if (!isPasarelaHabilitada &&
          (selectedPayMethod == 'qr_breb' || selectedPayMethod == 'pse_openpay')) {
        selectedPayMethod = 'nequi_offline';
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Restaura la sesión persistida tras recargar página o reabrir la app.
  Future<bool> tryRestoreSession() async {
    final loaded = await api.loadPersistedSession();
    if (!loaded) return false;

    tenantId = api.comercioId ?? '';
    _commerceNameFromLogin = (api.comercioNombre ?? '').trim();
    username = (api.username ?? '').trim();
    await _loadOfflineSnapshot();

    try {
      // Validamos sesión contra el gateway; si accessToken expiró, _send refresca automáticamente (single-flight).
      final param = await api.getParametrizacion();
      parametrizacion = param;
      isOfflineSession = false;
      await refreshAll();
      _startSseListener();
      _startKeepAliveTimer();
      notifyListeners();
      return true;
    } on GatewayException catch (e) {
      if (e.statusCode == 0 && (parametrizacion != null || products.isNotEmpty)) {
        // Sin internet al reabrir pero con sesión y snapshot local válidos -> mantener en modo contingencia offline
        isOfflineSession = true;
        if (!isPasarelaHabilitada || isOfflineSession) {
          if (selectedPayMethod == 'qr_breb' || selectedPayMethod == 'pse_openpay') {
            selectedPayMethod = 'nequi_offline';
          }
        }
        addNotification(
          title: 'Sesión restaurada sin conexión',
          message: 'Operando en modo offline con catálogo y cobros Nequi/Daviplata/Efectivo.',
          type: 'alerta',
        );
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> loginAndLoad({
    String baseUrl = 'https://gate.ingedevsolutions.com',
    required String user,
    required String password,
    String? comercioId,
    bool rememberPassword = true,
  }) async {
    isLoading = true;
    lastError = null;
    notifyListeners();
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/$'), '');
    try {
      api.baseUrl = cleanBase;
      await api.login(username: user, password: password, comercioId: comercioId);
      isOfflineSession = false;
      tenantId = api.comercioId ?? '';
      _commerceNameFromLogin = (api.comercioNombre ?? '').trim();
      username = user.trim();
      await refreshAll();
      await _saveRememberedAccount(
        baseUrl: cleanBase,
        user: username,
        password: password,
        rememberPassword: rememberPassword,
      );
      _startSseListener();
      _startKeepAliveTimer();
    } on GatewayException catch (e) {
      // Si no hay internet / gateway inalcanzable, validamos contra el comercio registrado offline
      if (e.statusCode == 0) {
        final saved = await getRememberedAccount();
        if (saved != null &&
            saved.username.toLowerCase() == user.trim().toLowerCase() &&
            saved.savedPassword != null &&
            saved.savedPassword == password) {
          await _loadOfflineSnapshot();
          isOfflineSession = true;
          tenantId = saved.commerceId;
          _commerceNameFromLogin = saved.commerceName;
          username = saved.username;
          if (selectedPayMethod == 'qr_breb' || selectedPayMethod == 'pse_openpay') {
            selectedPayMethod = 'nequi_offline';
          }
          addNotification(
            title: 'Acceso Offline Activado',
            message: 'Ingresaste sin internet como ${saved.username}. Disponibles Nequi Offline, Daviplata Offline y Efectivo.',
            type: 'alerta',
          );
          notifyListeners();
          return;
        }
      }
      lastError = e.toString();
      rethrow;
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    final results = await Future.wait([
      api.getParametrizacion().catchError((_) => <String, dynamic>{}),
      api.getProductos().catchError((_) => <Map<String, dynamic>>[]),
      api.getVentas().catchError((_) => <Map<String, dynamic>>[]),
      api.getCasos().catchError((_) => <Map<String, dynamic>>[]),
      api.getClientes().catchError((_) => <Map<String, dynamic>>[]),
      api.getReporteResumen().catchError((_) => <String, dynamic>{}),
    ]);

    final fetchedParam = results[0] as Map<String, dynamic>;
    if (fetchedParam.isNotEmpty) {
      isOfflineSession = false;
      parametrizacion = fetchedParam;
      await _saveOfflineSnapshot(results);
    }
    final cid = (parametrizacion?['comercioId'] ?? '').toString();
    if (cid.isNotEmpty) tenantId = cid;

    if (!isPasarelaHabilitada &&
        (selectedPayMethod == 'qr_breb' || selectedPayMethod == 'pse_openpay')) {
      selectedPayMethod = 'nequi_offline';
    }

    if (commerceSlug.isNotEmpty) {
      final loadedProfile = await api.getPublicProfile(commerceSlug).catchError((_) => <String, dynamic>{});
      if (loadedProfile.isNotEmpty) publicProfile = loadedProfile;
    }

    if (fetchedParam.isNotEmpty) {
      products
        ..clear()
        ..addAll((results[1] as List<Map<String, dynamic>>).map(LoopaProduct.fromGateway));

      final prevPse = {
        for (final s in sales)
          if (s.tipoPago == 'pse_openpay' && s.qrPayload != null) s.id: s.qrPayload!,
      };
      sales
        ..clear()
        ..addAll((results[2] as List<Map<String, dynamic>>).map((raw) {
          final s = LoopaSale.fromGateway(raw);
          if (prevPse.containsKey(s.id) && s.estado == 'pendiente') {
            s.tipoPago = 'pse_openpay';
            s.qrPayload = prevPse[s.id];
          }
          return s;
        }));

      cases
        ..clear()
        ..addAll(results[3] as List<Map<String, dynamic>>);

      clients
        ..clear()
        ..addAll((results[4] as List<Map<String, dynamic>>).map(LoopaClient.fromGateway));

      final rep = results[5] as Map<String, dynamic>;
      if (rep.isNotEmpty) reportResumen = rep;
    }

    _syncSmartNotifications();
    notifyListeners();
  }

  void _syncSmartNotifications() {
    for (final p in products.where((p) => p.activo && p.controlaStock && p.stock <= 5)) {
      _pushNotificationOnce(
        id: 'stock_${p.id}',
        title: 'Stock bajo en ${p.name}',
        message: 'Quedan ${p.stock} unidades disponibles en inventario.',
        type: 'alerta',
      );
    }
    for (final s in sales.where((s) => s.estado == 'pendiente').take(3)) {
      _pushNotificationOnce(
        id: 'pend_${s.id}',
        title: 'Cobro pendiente ${s.codigo}',
        message: 'Esperando acreditación de ${formatCOP(s.total)} (${s.tipoPago}).',
        type: 'qr',
        saleId: s.id,
      );
    }
    if (sales.isNotEmpty) {
      final latestPaid = sales.where((s) => s.estado == 'pagado').take(2);
      for (final s in latestPaid) {
        _pushNotificationOnce(
          id: 'paid_${s.id}',
          title: 'Venta confirmada ${s.codigo}',
          message: 'Recaudado ${formatCOP(s.total)} (${s.tipoPago}).',
          type: 'pago',
          saleId: s.id,
          initiallyRead: true,
        );
      }
    }
  }

  void _pushNotificationOnce({
    required String id,
    required String title,
    required String message,
    required String type,
    String? saleId,
    bool initiallyRead = false,
  }) {
    if (notifications.any((n) => n.id == id)) return;
    notifications.insert(
      0,
      LoopaNotification(
        id: id,
        title: title,
        message: message,
        type: type,
        createdAt: DateTime.now(),
        read: initiallyRead,
        saleId: saleId,
      ),
    );
  }

  void addNotification({
    required String title,
    required String message,
    String type = 'sistema',
    String? saleId,
  }) {
    notifications.insert(
      0,
      LoopaNotification(
        id: 'ev_${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        message: message,
        type: type,
        createdAt: DateTime.now(),
        read: false,
        saleId: saleId,
      ),
    );
    notifyListeners();
  }

  void markNotificationRead(String id) {
    final idx = notifications.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      notifications[idx].read = true;
      notifyListeners();
    }
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void _startSseListener() {
    _sseSub?.cancel();
    _sseSub = api.subscribeEvents().listen((ev) {
      final type = ev['event']?.toString() ?? '';
      final saleId = (ev['ventaId'] ?? ev['id'] ?? '').toString();
      if (type == 'venta.pagada' && saleId.isNotEmpty) {
        _handleConfirmedSale(saleId);
      }
    });
  }

  Future<void> _handleConfirmedSale(String saleId) async {
    _pendingPollers.remove(saleId)?.cancel();
    try {
      final detail = await api.getVentaDetalle(saleId);
      final updated = LoopaSale.fromGateway(detail);
      final idx = sales.indexWhere((s) => s.id == saleId);
      if (idx >= 0) {
        sales[idx] = updated;
      } else {
        sales.insert(0, updated);
      }
      addNotification(
        title: 'Pago confirmado ${updated.codigo}',
        message: 'Recaudado ${formatCOP(updated.total)} (${updated.tipoPago}).',
        type: 'pago',
        saleId: updated.id,
      );
      notifyListeners();
      onBackgroundPaymentConfirmed?.call(updated);
    } catch (_) {
      await refreshAll();
    }
  }

  void watchPendingSaleInBackground(String saleId) {
    if (_pendingPollers.containsKey(saleId)) return;
    _pendingPollers[saleId] = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final st = await api.getVentaEstado(saleId);
        if (st['estado'] == 'pagado') {
          await _handleConfirmedSale(saleId);
        } else if (st['estado'] == 'fallido' || st['estado'] == 'expirado' || st['estado'] == 'anulado') {
          _pendingPollers.remove(saleId)?.cancel();
          await refreshAll();
        }
      } catch (_) {}
    });
  }

  String? addProductToCart(LoopaProduct p) {
    if (!p.activo) return 'Producto inactivo';
    if (p.controlaStock && p.stock <= 0) return 'Sin stock disponible';
    final idx = cart.indexWhere((i) => i.productId == p.id);
    if (idx >= 0) {
      if (p.controlaStock && cart[idx].qty >= p.stock) return 'Stock máximo alcanzado';
      cart[idx].qty += 1;
    } else {
      cart.add(LoopaCartItem(productId: p.id, name: p.name, price: p.price, qty: 1));
    }
    notifyListeners();
    return null;
  }

  int productQtyInCart(String productId) {
    return cart.where((i) => i.productId == productId).fold<int>(0, (a, b) => a + b.qty);
  }

  void decrementProductFromCart(String productId) {
    final idx = cart.indexWhere((i) => i.productId == productId);
    if (idx < 0) return;
    cart[idx].qty -= 1;
    if (cart[idx].qty <= 0) cart.removeAt(idx);
    notifyListeners();
  }

  void removeProductFromCart(String productId) {
    final removed = cart.length;
    cart.removeWhere((i) => i.productId == productId);
    if (cart.length != removed) notifyListeners();
  }

  void updateCartQty(int index, int delta) {
    if (index < 0 || index >= cart.length) return;
    cart[index].qty += delta;
    if (cart[index].qty <= 0) cart.removeAt(index);
    notifyListeners();
  }

  void selectClientForOrder(LoopaClient client) {
    selectedClientId = client.id;
    customerDocType = client.tipoIdentificacion;
    customerDocNum = client.numeroIdentificacion;
    customerDv = client.digitoVerificacion ?? '';
    customerName = client.nombreCompleto;
    customerEmail = client.email;
    customerPhone = client.telefono;
    customerCity = client.ciudad;
    customerAddress = client.direccion;
    customerRegimen = client.regimenTributario;
    customerFidelizado = client.fidelizado;
    notifyListeners();
  }

  void clearCustomerDraft() {
    selectedClientId = null;
    customerDocType = 'CC';
    customerDocNum = '';
    customerDv = '';
    customerName = '';
    customerEmail = '';
    customerPhone = '';
    customerCity = '';
    customerAddress = '';
    customerRegimen = 'no_responsable_iva';
    customerFidelizado = true;
    notifyListeners();
  }

  Map<String, dynamic>? _buildInlineCustomerPayload() {
    if (selectedClientId != null && selectedClientId!.isNotEmpty) return null;
    if (customerDocNum.trim().length < 3 || customerName.trim().isEmpty) return null;
    return {
      'tipoIdentificacion': customerDocType,
      'numeroIdentificacion': customerDocNum.trim(),
      if (customerDocType == 'NIT' && customerDv.trim().isNotEmpty) 'digitoVerificacion': customerDv.trim(),
      'nombre': customerName.trim(),
      if (customerEmail.trim().isNotEmpty) 'email': customerEmail.trim(),
      if (customerPhone.trim().isNotEmpty) 'telefono': customerPhone.trim(),
      if (customerAddress.trim().isNotEmpty) 'direccion': customerAddress.trim(),
      if (customerCity.trim().isNotEmpty) 'ciudad': customerCity.trim(),
      'regimenTributario': customerRegimen,
      'fidelizado': customerFidelizado,
      'esConsumidorFinal': false,
    };
  }

  void clearCart() {
    cart.clear();
    manualAmount = 0;
    cashReceived = 0;
    notifyListeners();
  }

  /// Crea la venta en el gateway (POST /api/v1/ventas) o genera Nequi Offline bloqueado.
  /// Para QR Bre-B y PSE Openpay nace "pendiente"; para QR Nequi Offline genera payload inmutable a 3503752816.
  Future<LoopaSale> submitVentaToGateway() async {
    final totalCop = cartTotal;
    if (totalCop <= 0) {
      throw GatewayException(400, 'invalid_amount', 'Ingresa un monto o selecciona productos.');
    }

    // Modo Offline (Nequi / Daviplata): no requiere red, datos bloqueados hacia 3503752816
    final keepSeparateManualAfterCart = !combineCartAndManual && cart.isNotEmpty && manualAmount > 0;
    if (selectedPayMethod == 'nequi_offline' || selectedPayMethod == 'daviplata_offline') {
      final isDavi = selectedPayMethod == 'daviplata_offline';
      final ts = DateTime.now().millisecondsSinceEpoch;
      final suffix = ts.toString().substring(ts.toString().length - 8);
      final ref = '${isDavi ? 'DP' : 'NQ'}-$suffix';
      final merchantLabel = commerceName;
      final qrPayload = isDavi
          ? EmvQrBuilder.buildDaviplataOfflinePayload(
              amountCop: totalCop,
              reference: ref,
              merchantName: merchantLabel,
            )
          : EmvQrBuilder.buildNequiOfflinePayload(
              amountCop: totalCop,
              reference: ref,
              merchantName: merchantLabel,
            );
      final itemsCopy = cart
          .map((i) => {
                'productoId': i.productId,
                'descripcion': i.name,
                'cantidad': i.qty,
                'subtotalMinor': (i.price * i.qty * 100).round(),
              })
          .toList();
      final inlineCliente = _buildInlineCustomerPayload();
      String? offlineClientId = selectedClientId;
      String? offlineClientName = customerName.trim().isNotEmpty ? customerName.trim() : null;
      if (offlineClientId == null && inlineCliente != null) {
        try {
          final saved = await api.upsertCliente(
            tipoIdentificacion: inlineCliente['tipoIdentificacion']?.toString() ?? 'CC',
            numeroIdentificacion: inlineCliente['numeroIdentificacion']?.toString() ?? '',
            digitoVerificacion: inlineCliente['digitoVerificacion']?.toString(),
            nombre: inlineCliente['nombre']?.toString() ?? '',
            email: inlineCliente['email']?.toString(),
            telefono: inlineCliente['telefono']?.toString(),
            direccion: inlineCliente['direccion']?.toString(),
            ciudad: inlineCliente['ciudad']?.toString(),
            regimenTributario: inlineCliente['regimenTributario']?.toString() ?? 'no_responsable_iva',
            fidelizado: inlineCliente['fidelizado'] == true,
          );
          offlineClientId = saved['id']?.toString();
          offlineClientName = saved['nombreCompleto']?.toString() ?? offlineClientName;
        } catch (_) {}
      }
      final offlineSale = LoopaSale(
        id: 'offline_$ts',
        codigo: ref,
        estado: 'pendiente_offline',
        tipoPago: selectedPayMethod,
        subtotal: totalCop,
        impuestos: 0,
        total: totalCop,
        qrPayload: qrPayload,
        items: itemsCopy,
        clienteId: offlineClientId,
        clienteNombre: offlineClientName,
      );
      if (keepSeparateManualAfterCart) {
        cart.clear();
        cashReceived = 0;
      } else {
        clearCart();
        clearCustomerDraft();
      }
      notifyListeners();
      return offlineSale;
    }

    List<Map<String, dynamic>>? itemsPayload;
    int? montoMinor;
    int propinaMinor = 0;
    if (cart.isNotEmpty && manualAmount > 0 && combineCartAndManual) {
      if (isTipsEnabled) {
        itemsPayload = cart.map((i) => {'productoId': i.productId, 'cantidad': i.qty}).toList();
        propinaMinor = (manualAmount * 100).round();
      } else {
        // El gateway recibe items O montoMinor excluyentes: al combinarlos enviamos montoMinor con el total exacto.
        montoMinor = (totalCop * 100).round();
      }
    } else if (cart.isNotEmpty) {
      itemsPayload = cart.map((i) => {'productoId': i.productId, 'cantidad': i.qty}).toList();
    } else {
      montoMinor = (totalCop * 100).round();
    }

    int? efectivoMinor;
    if (selectedPayMethod == 'efectivo') {
      final rec = cashReceived >= totalCop ? cashReceived : totalCop;
      efectivoMinor = (rec * 100).round();
    }

    // PSE Openpay crea la orden pendiente en el gateway vía qr_breb y luego construye el enlace PSE de Openpay
    final gatewayMethod = selectedPayMethod == 'pse_openpay' ? 'qr_breb' : selectedPayMethod;
    final inlineCliente = _buildInlineCustomerPayload();
    final chosenClientId = selectedClientId;

    Map<String, dynamic> res;
    try {
      res = await api.createVenta(
        tipoPago: gatewayMethod,
        items: itemsPayload,
        montoMinor: montoMinor,
        propinaMinor: propinaMinor,
        efectivoRecibidoMinor: efectivoMinor,
        clienteId: chosenClientId,
        cliente: inlineCliente,
      );
    } on GatewayException catch (e) {
      if (e.statusCode == 0 && selectedPayMethod == 'efectivo') {
        final ts = DateTime.now().millisecondsSinceEpoch;
        final suffix = ts.toString().substring(ts.toString().length - 8);
        final itemsCopy = cart
            .map((i) => {
                  'productoId': i.productId,
                  'descripcion': i.name,
                  'cantidad': i.qty,
                  'subtotalMinor': (i.price * i.qty * 100).round(),
                })
            .toList();
        final cashSale = LoopaSale(
          id: 'offline_cash_$ts',
          codigo: 'EF-$suffix',
          estado: 'pagado',
          tipoPago: 'efectivo',
          subtotal: totalCop,
          impuestos: 0,
          total: totalCop,
          items: itemsCopy,
          clienteId: chosenClientId,
          clienteNombre: customerName.trim().isNotEmpty ? customerName.trim() : null,
        );
        sales.insert(0, cashSale);
        if (keepSeparateManualAfterCart) {
          cart.clear();
          cashReceived = 0;
        } else {
          clearCart();
          clearCustomerDraft();
        }
        addNotification(
          title: 'Cobro Efectivo (Modo Offline) ${cashSale.codigo}',
          message: '${formatCOP(cashSale.total)} · Guardado localmente sin conexión.',
          type: 'pago',
          saleId: cashSale.id,
        );
        notifyListeners();
        return cashSale;
      }
      rethrow;
    }

    final created = LoopaSale.fromGateway(res);
    if (selectedPayMethod == 'pse_openpay') {
      final pasarela = (parametrizacion?['pasarela'] as Map?) ?? {};
      created.tipoPago = 'pse_openpay';
      created.qrPayload = EmvQrBuilder.buildOpenpayPseUrl(
        ambiente: (pasarela['ambiente'] ?? 'sandbox').toString(),
        merchantId: (pasarela['merchantId'] ?? '').toString(),
        publicKey: (pasarela['llavePublica'] ?? '').toString(),
        saleId: created.id,
        saleCode: created.codigo,
        amountCop: created.total,
        customerName: customerName,
        customerEmail: customerEmail,
      );
    }

    sales.insert(0, created);
    addNotification(
      title: created.estado == 'pagado' ? 'Venta cobrada ${created.codigo}' : 'QR generado ${created.codigo}',
      message: '${formatCOP(created.total)} · ${created.clienteNombre != null ? 'Cliente: ${created.clienteNombre}' : created.tipoPago}',
      type: created.estado == 'pagado' ? 'pago' : 'qr',
      saleId: created.id,
    );
    if (keepSeparateManualAfterCart) {
      cart.clear();
      cashReceived = 0;
    } else {
      clearCart();
      clearCustomerDraft();
    }
    notifyListeners();

    if (created.estado == 'pendiente') {
      watchPendingSaleInBackground(created.id);
    } else {
      refreshAll();
    }
    return created;
  }

  /// Registra una venta Offline (Nequi / Daviplata) cuando el usuario confirma la recepción manual.
  Future<LoopaSale> confirmarOfflineWallet(LoopaSale offlineSale) async {
    final gatewayMethod = offlineSale.tipoPago == 'daviplata_offline' ? 'daviplata' : 'nequi';
    try {
      final itemsPayload = offlineSale.items.isNotEmpty
          ? offlineSale.items
              .map((i) => {'productoId': i['productoId'], 'cantidad': i['cantidad']})
              .toList()
          : null;
      final res = await api.createVenta(
        tipoPago: gatewayMethod,
        items: itemsPayload,
        montoMinor: itemsPayload == null ? (offlineSale.total * 100).round() : null,
        clienteId: offlineSale.clienteId,
      );
      final synced = LoopaSale.fromGateway(res);
      synced.clienteId ??= offlineSale.clienteId;
      synced.clienteNombre ??= offlineSale.clienteNombre;
      sales.insert(0, synced);
      addNotification(
        title: 'Cobro offline confirmado ${synced.codigo}',
        message: '${formatCOP(synced.total)} · ${gatewayMethod.toUpperCase()}',
        type: 'pago',
        saleId: synced.id,
      );
      notifyListeners();
      refreshAll();
      return synced;
    } catch (_) {
      offlineSale.estado = 'pagado';
      sales.insert(0, offlineSale);
      notifyListeners();
      return offlineSale;
    }
  }

  Future<LoopaSale> confirmarNequiOffline(LoopaSale offlineSale) => confirmarOfflineWallet(offlineSale);

  Future<LoopaSale> pollVentaEstado(String saleId) async {
    final st = await api.getVentaEstado(saleId);
    final idx = sales.indexWhere((s) => s.id == saleId);
    if (idx >= 0) {
      sales[idx].estado = (st['estado'] ?? sales[idx].estado).toString();
      if (sales[idx].estado == 'pagado') {
        final detail = await api.getVentaDetalle(saleId);
        sales[idx] = LoopaSale.fromGateway(detail);
        _pendingPollers.remove(saleId)?.cancel();
      }
      notifyListeners();
      return sales[idx];
    }
    final detail = await api.getVentaDetalle(saleId);
    return LoopaSale.fromGateway(detail);
  }

  Future<LoopaSale> cargarDetalleVenta(String saleId) async {
    final detail = await api.getVentaDetalle(saleId);
    final updated = LoopaSale.fromGateway(detail);
    final idx = sales.indexWhere((s) => s.id == saleId);
    if (idx >= 0) {
      if (sales[idx].tipoPago == 'pse_openpay' &&
          updated.estado == 'pendiente' &&
          sales[idx].qrPayload != null &&
          sales[idx].qrPayload!.startsWith('http')) {
        updated.tipoPago = 'pse_openpay';
        updated.qrPayload = sales[idx].qrPayload;
      }
      sales[idx] = updated;
    }
    notifyListeners();
    return updated;
  }

  /// Retoma una venta pendiente o expirada consultando estado y QR vigente en el gateway.
  Future<LoopaSale> resumePendingOrExpiredSale(LoopaSale sale) async {
    if (sale.id.startsWith('offline_')) return sale;
    LoopaSale refreshed = sale;
    try {
      refreshed = await cargarDetalleVenta(sale.id);
    } catch (_) {}
    if (refreshed.estado == 'pendiente') {
      try {
        final st = await api.getVentaEstado(sale.id);
        refreshed.estado = (st['estado'] ?? refreshed.estado).toString();
        final stQr = st['qr'];
        if (stQr is Map && stQr['payload'] != null && !refreshed.tipoPago.startsWith('pse_openpay')) {
          refreshed.qrPayload = stQr['payload']?.toString();
          refreshed.qrExpiraEn = stQr['expiraEn']?.toString();
        }
      } catch (_) {}
      if (refreshed.estado == 'pendiente') {
        if ((refreshed.qrPayload == null || refreshed.qrPayload!.isEmpty) &&
            (sale.tipoPago == 'pse_openpay' || refreshed.tipoPago == 'pse_openpay')) {
          final pasarela = (parametrizacion?['pasarela'] as Map?) ?? {};
          refreshed.tipoPago = 'pse_openpay';
          refreshed.qrPayload = EmvQrBuilder.buildOpenpayPseUrl(
            ambiente: (pasarela['ambiente'] ?? 'sandbox').toString(),
            merchantId: (pasarela['merchantId'] ?? '').toString(),
            publicKey: (pasarela['llavePublica'] ?? '').toString(),
            saleId: refreshed.id,
            saleCode: refreshed.codigo,
            amountCop: refreshed.total,
          );
        }
        watchPendingSaleInBackground(refreshed.id);
      }
      notifyListeners();
    }
    return refreshed;
  }

  /// Cambia el método de pago de una venta pendiente o retoma una venta expirada
  /// generando el nuevo cobro con los mismos ítems/monto y cliente.
  Future<LoopaSale> regenerateOrChangePaymentMethod(
    LoopaSale sourceSale, {
    required String newPayMethod,
    double? cashReceivedCop,
    bool cancelPreviousIfPending = true,
  }) async {
    LoopaSale detailed = sourceSale;
    if (!sourceSale.id.startsWith('offline_') && sourceSale.items.isEmpty) {
      try {
        detailed = await cargarDetalleVenta(sourceSale.id);
      } catch (_) {}
    }

    // Construimos ítems válidos desde detalle (si tienen productoId) o monto directo equivalente
    final validItems = detailed.items
        .where((i) => (i['productoId']?.toString() ?? '').isNotEmpty)
        .map((i) => {
              'productoId': i['productoId'].toString(),
              'cantidad': i['cantidad'] ?? 1,
            })
        .toList();

    // Si el origen estaba pendiente en gateway, lo anulamos primero para no dejar órdenes duplicadas vivas
    if (cancelPreviousIfPending &&
        detailed.estado == 'pendiente' &&
        !detailed.id.startsWith('offline_')) {
      try {
        await api.patchVenta(detailed.id, estado: 'anulado');
        final idx = sales.indexWhere((s) => s.id == detailed.id);
        if (idx >= 0) sales[idx].estado = 'anulado';
      } catch (_) {}
      _pendingPollers.remove(detailed.id)?.cancel();
    }

    // Caso QR Offline (Nequi / Daviplata)
    if (newPayMethod == 'nequi_offline' || newPayMethod == 'daviplata_offline') {
      final isDavi = newPayMethod == 'daviplata_offline';
      final ts = DateTime.now().millisecondsSinceEpoch;
      final suffix = ts.toString().substring(ts.toString().length - 8);
      final ref = '${isDavi ? 'DP' : 'NQ'}-$suffix';
      final qrPayload = isDavi
          ? EmvQrBuilder.buildDaviplataOfflinePayload(
              amountCop: detailed.total,
              reference: ref,
              merchantName: commerceName,
            )
          : EmvQrBuilder.buildNequiOfflinePayload(
              amountCop: detailed.total,
              reference: ref,
              merchantName: commerceName,
            );
      final offlineSale = LoopaSale(
        id: 'offline_$ts',
        codigo: ref,
        estado: 'pendiente_offline',
        tipoPago: newPayMethod,
        subtotal: detailed.subtotal > 0 ? detailed.subtotal : detailed.total,
        impuestos: detailed.impuestos,
        total: detailed.total,
        qrPayload: qrPayload,
        items: detailed.items,
        clienteId: detailed.clienteId,
        clienteNombre: detailed.clienteNombre,
      );
      notifyListeners();
      return offlineSale;
    }

    final gatewayMethod = newPayMethod == 'pse_openpay' ? 'qr_breb' : newPayMethod;
    int? efectivoMinor;
    if (gatewayMethod == 'efectivo') {
      final rec = (cashReceivedCop != null && cashReceivedCop >= detailed.total)
          ? cashReceivedCop
          : detailed.total;
      efectivoMinor = (rec * 100).round();
    }

    final res = await api.createVenta(
      tipoPago: gatewayMethod,
      items: validItems.isNotEmpty ? validItems : null,
      montoMinor: validItems.isEmpty ? (detailed.total * 100).round() : null,
      efectivoRecibidoMinor: efectivoMinor,
      clienteId: detailed.clienteId,
    );

    final created = LoopaSale.fromGateway(res);
    if (newPayMethod == 'pse_openpay') {
      final pasarela = (parametrizacion?['pasarela'] as Map?) ?? {};
      created.tipoPago = 'pse_openpay';
      created.qrPayload = EmvQrBuilder.buildOpenpayPseUrl(
        ambiente: (pasarela['ambiente'] ?? 'sandbox').toString(),
        merchantId: (pasarela['merchantId'] ?? '').toString(),
        publicKey: (pasarela['llavePublica'] ?? '').toString(),
        saleId: created.id,
        saleCode: created.codigo,
        amountCop: created.total,
      );
    }

    sales.insert(0, created);
    addNotification(
      title: created.estado == 'pagado'
          ? 'Cobro retomado ${created.codigo}'
          : 'Nuevo QR generado ${created.codigo}',
      message: 'Desde ${detailed.codigo} · ${formatCOP(created.total)} (${created.tipoPago})',
      type: created.estado == 'pagado' ? 'pago' : 'qr',
      saleId: created.id,
    );
    notifyListeners();

    if (created.estado == 'pendiente') {
      watchPendingSaleInBackground(created.id);
    } else {
      refreshAll();
    }
    return created;
  }

  /// Carga los productos o monto y el cliente de una venta al POS para editar y volver a cobrar.
  void loadSaleIntoPos(LoopaSale sale) {
    clearCart();
    clearCustomerDraft();
    var loadedProducts = 0;
    for (final item in sale.items) {
      final pid = item['productoId']?.toString() ?? '';
      final qty = (item['cantidad'] as num?)?.toInt() ?? 1;
      final match = products.where((p) => p.id == pid && p.activo).toList();
      if (match.isNotEmpty) {
        cart.add(LoopaCartItem(
          productId: match.first.id,
          name: match.first.name,
          price: match.first.price,
          qty: qty > 0 ? qty : 1,
        ));
        loadedProducts++;
      }
    }
    if (loadedProducts == 0) {
      manualAmount = sale.total;
    }
    if (sale.clienteId != null && sale.clienteId!.isNotEmpty) {
      final clientMatch = clients.where((c) => c.id == sale.clienteId).toList();
      if (clientMatch.isNotEmpty) {
        selectClientForOrder(clientMatch.first);
      } else {
        selectedClientId = sale.clienteId;
        customerName = sale.clienteNombre ?? '';
      }
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> facturarVenta(
    LoopaSale sale, {
    required String tipoId,
    required String numId,
    String? dv,
    required String nombre,
    required String correo,
    required String regimen,
  }) async {
    final res = await api.emitirFacturaElectronica(
      sale.id,
      tipoIdentificacion: tipoId,
      numeroIdentificacion: numId,
      digitoVerificacion: dv,
      nombre: nombre,
      correo: correo,
      regimen: regimen,
    );
    sale.facturada = true;
    sale.facturaEmitida = res;
    notifyListeners();
    return res;
  }

  Future<void> saveProductGateway({
    String? existingId,
    required String nombre,
    String? sku,
    required String tipo,
    required double precioCop,
    double? costoCop,
    int? stock,
    required bool controlaStock,
    bool activo = true,
  }) async {
    final pMinor = (precioCop * 100).round();
    final cMinor = costoCop != null ? (costoCop * 100).round() : null;
    if (existingId != null && existingId.isNotEmpty) {
      await api.updateProducto(
        existingId,
        nombre: nombre,
        sku: sku,
        tipo: tipo,
        precioMinor: pMinor,
        costoMinor: cMinor,
        porcentajeIva: 0,
        stock: stock,
        controlaStock: controlaStock,
        activo: activo,
      );
    } else {
      await api.createProducto(
        nombre: nombre,
        sku: sku,
        tipo: tipo,
        precioMinor: pMinor,
        costoMinor: cMinor,
        porcentajeIva: 0,
        stock: stock,
        controlaStock: controlaStock,
        activo: activo,
      );
    }
    await refreshAll();
  }

  Future<void> createCaseGateway(String asunto, String descripcion, String prioridad) async {
    await api.createCaso(asunto: asunto, descripcion: descripcion, prioridad: prioridad);
    addNotification(
      title: 'Caso enviado',
      message: asunto,
      type: 'sistema',
    );
    await refreshAll();
  }

  Future<LoopaClient> saveClientGateway({
    String? existingId,
    required String tipoIdentificacion,
    required String numeroIdentificacion,
    String? digitoVerificacion,
    required String nombre,
    String? apellido,
    String? email,
    String? telefono,
    String? direccion,
    String? ciudad,
    String regimenTributario = 'no_responsable_iva',
    bool fidelizado = false,
  }) async {
    final res = await api.upsertCliente(
      existingId: existingId,
      tipoIdentificacion: tipoIdentificacion,
      numeroIdentificacion: numeroIdentificacion,
      digitoVerificacion: digitoVerificacion,
      nombre: nombre,
      apellido: apellido,
      email: email,
      telefono: telefono,
      direccion: direccion,
      ciudad: ciudad,
      regimenTributario: regimenTributario,
      fidelizado: fidelizado,
    );
    final saved = LoopaClient.fromGateway(res);
    addNotification(
      title: existingId != null ? 'Cliente actualizado' : 'Cliente registrado',
      message: '${saved.nombreCompleto} (${saved.numeroIdentificacion})',
      type: 'cliente',
    );
    await refreshAll();
    return saved;
  }

  Future<LoopaClient> attachClientToSale(
    LoopaSale sale, {
    String? clienteId,
    Map<String, dynamic>? cliente,
  }) async {
    final res = await api.attachClienteToVenta(sale.id, clienteId: clienteId, cliente: cliente);
    final linked = LoopaClient.fromGateway(res);
    sale.clienteId = linked.id;
    sale.clienteNombre = linked.nombreCompleto;
    addNotification(
      title: 'Cliente asociado a ${sale.codigo}',
      message: '${linked.nombreCompleto} (${linked.fidelizado ? 'Fidelizado' : 'Facturación'})',
      type: 'cliente',
      saleId: sale.id,
    );
    notifyListeners();
    refreshAll();
    return linked;
  }

  Future<Map<String, dynamic>> loadClientDetail(String clientId) => api.getClienteDetalleVentas(clientId);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    final saved = await getRememberedAccount();
    if (saved != null && saved.username.toLowerCase() == username.toLowerCase() && saved.rememberPassword) {
      await _saveRememberedAccount(
        baseUrl: api.baseUrl,
        user: username,
        password: newPassword,
        rememberPassword: true,
      );
    }
    addNotification(
      title: 'Contraseña actualizada',
      message: 'Tu clave de operador fue actualizada correctamente.',
      type: 'sistema',
    );
  }

  Future<String?> saveEnlaceResena(String? url) async {
    final res = await api.updateReviewLink(url);
    final saved = (res['enlaceResena'] ?? '').toString().trim();
    parametrizacion ??= {};
    parametrizacion!['resena'] = {
      'habilitada': saved.isNotEmpty,
      'enlaceResena': saved.isEmpty ? null : saved,
    };
    final com = parametrizacion!['comercio'];
    if (com is Map) {
      final copy = Map<String, dynamic>.from(com);
      copy['enlaceResena'] = saved.isEmpty ? null : saved;
      parametrizacion!['comercio'] = copy;
    }
    addNotification(
      title: saved.isNotEmpty ? 'QR de Reseñas Google actualizado' : 'Enlace de reseñas limpiado',
      message: saved.isNotEmpty ? saved : 'El comercio ya no muestra enlace de reseñas.',
      type: 'sistema',
    );
    notifyListeners();
    refreshAll();
    return saved.isEmpty ? null : saved;
  }

  Future<void> loadPublicProfile(String slug) async {
    publicProfile = await api.getPublicProfile(slug);
    notifyListeners();
  }

  Future<void> syncWithLoader() async {
    isLoading = true;
    notifyListeners();
    try {
      await Future.wait([
        refreshAll(),
        Future.delayed(const Duration(milliseconds: 650)),
      ]);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout({bool forgetRemembered = false}) async {
    _sseSub?.cancel();
    _keepAliveTimer?.cancel();
    for (final t in _pendingPollers.values) {
      t.cancel();
    }
    _pendingPollers.clear();
    await api.logout();
    if (forgetRemembered) {
      await clearRememberedAccount();
    }
    isOfflineSession = false;
    tenantId = '';
    _commerceNameFromLogin = '';
    username = '';
    parametrizacion = null;
    publicProfile = null;
    reportResumen = null;
    products.clear();
    sales.clear();
    cases.clear();
    clients.clear();
    notifications.clear();
    clearCart();
    clearCustomerDraft();
    notifyListeners();
  }

  String formatCOP(num n) {
    final val = n.round();
    final str = val.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final revIdx = str.length - i;
      if (i > 0 && revIdx % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return '${val < 0 ? '-' : ''}\$${buf.toString()}';
  }
}
