import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../utils/loopa_local_storage.dart';

class GatewayException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  GatewayException(this.statusCode, this.code, this.message);

  @override
  String toString() => message;
}

/// Cliente HTTP oficial contra ApiGatewayPay (.NET 10) en https://gate.ingedevsolutions.com.
/// Solo consume los endpoints operativos en el gateway (sin /api/v1/pagos).
class LoopaGatewayClient {
  LoopaGatewayClient._();
  static final LoopaGatewayClient instance = LoopaGatewayClient._();

  static const String _sessionKey = 'loopa_auth_session_v1';

  String baseUrl = 'https://gate.ingedevsolutions.com';
  String? accessToken;
  String? refreshTokenValue;
  String? comercioId;
  String? comercioNombre;
  String? username;
  Future<bool>? _refreshInFlight;

  bool get isAuthenticated => accessToken != null && accessToken!.isNotEmpty;

  Future<void> persistSession() async {
    if (!isAuthenticated && (refreshTokenValue == null || refreshTokenValue!.isEmpty)) {
      await removeLocalValue(_sessionKey);
      return;
    }
    await writeLocalValue(
      _sessionKey,
      jsonEncode({
        'baseUrl': baseUrl,
        'accessToken': accessToken,
        'refreshToken': refreshTokenValue,
        'comercioId': comercioId,
        'comercioNombre': comercioNombre,
        'username': username,
        'savedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
  }

  Future<bool> loadPersistedSession() async {
    final raw = await readLocalValue(_sessionKey);
    if (raw == null || raw.isEmpty) return false;
    try {
      final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final savedBase = (m['baseUrl'] ?? '').toString().trim();
      final savedAccess = (m['accessToken'] ?? '').toString().trim();
      final savedRefresh = (m['refreshToken'] ?? '').toString().trim();
      if (savedAccess.isEmpty && savedRefresh.isEmpty) return false;
      if (savedBase.isNotEmpty) baseUrl = savedBase;
      accessToken = savedAccess.isNotEmpty ? savedAccess : null;
      refreshTokenValue = savedRefresh.isNotEmpty ? savedRefresh : null;
      comercioId = m['comercioId']?.toString();
      comercioNombre = m['comercioNombre']?.toString();
      username = m['username']?.toString();
      return true;
    } catch (_) {
      return false;
    }
  }

  String generateIdempotencyKey([String prefix = 'loopa']) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final rnd = Random().nextInt(999999).toString().padLeft(6, '0');
    return '${prefix}_${ts}_$rnd';
  }

  Map<String, String> _headers({bool auth = true, String? idempotencyKey}) {
    final h = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (auth && accessToken != null) {
      h['Authorization'] = 'Bearer $accessToken';
    }
    if (idempotencyKey != null) {
      h['Idempotency-Key'] = idempotencyKey;
    }
    return h;
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    String? idempotencyKey,
    bool retryOn401 = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final encoded = body != null ? jsonEncode(body) : null;
    final headers = _headers(auth: auth, idempotencyKey: idempotencyKey);

    http.Response res;
    try {
      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 22));
          break;
        case 'POST':
          res = await http.post(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 22));
          break;
        case 'PUT':
          res = await http.put(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 22));
          break;
        case 'PATCH':
          res = await http.patch(uri, headers: headers, body: encoded).timeout(const Duration(seconds: 22));
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: headers).timeout(const Duration(seconds: 22));
          break;
        default:
          throw ArgumentError('Método HTTP no soportado: $method');
      }
    } catch (e) {
      throw GatewayException(0, 'network_error', 'Sin conexión al servidor ($e)');
    }

    if (res.statusCode == 401 && auth && retryOn401 && refreshTokenValue != null) {
      final refreshed = await refreshSession();
      if (refreshed) {
        return _send(
          method,
          path,
          body: body,
          auth: auth,
          idempotencyKey: idempotencyKey,
          retryOn401: false,
        );
      }
    }

    if (res.statusCode == 204 || res.body.trim().isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return null;
      throw GatewayException(res.statusCode, 'http_${res.statusCode}', 'Error HTTP ${res.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }

    if (decoded is Map<String, dynamic>) {
      final code = (decoded['code'] ?? decoded['error'] ?? 'gateway_error').toString();
      final msg = (decoded['detail'] ?? decoded['title'] ?? decoded['message'] ?? 'Error del gateway (${res.statusCode})').toString();
      throw GatewayException(res.statusCode, code, msg);
    }
    throw GatewayException(res.statusCode, 'gateway_error', 'Error HTTP ${res.statusCode}');
  }

  /// GET /ready (verifica gateway + SuiteCRM)
  Future<Map<String, dynamic>> checkReady() async {
    final data = await _send('GET', '/ready', auth: false);
    return Map<String, dynamic>.from(data as Map);
  }

  /// POST /api/v1/auth/login
  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    String? comercioId,
  }) async {
    final payload = <String, dynamic>{
      'username': username.trim(),
      'password': password,
    };
    if (comercioId != null && comercioId.trim().isNotEmpty) {
      payload['comercio_id'] = comercioId.trim();
    }

    final data = await _send(
      'POST',
      '/api/v1/auth/login',
      auth: false,
      body: payload,
    ) as Map<String, dynamic>;

    accessToken = data['access_token']?.toString();
    refreshTokenValue = data['refresh_token']?.toString();
    this.comercioId = (data['comercio_id'] ?? comercioId ?? '').toString();
    comercioNombre = data['comercio_nombre']?.toString();
    this.username = username.trim();
    await persistSession();
    return data;
  }

  /// POST /api/v1/auth/refresh con exclusión mutua (single-flight)
  /// para evitar que múltiples llamadas paralelas roten dos veces el mismo refresh token.
  Future<bool> refreshSession() async {
    if (refreshTokenValue == null || refreshTokenValue!.isEmpty) return false;
    if (_refreshInFlight != null) return _refreshInFlight!;
    final completer = Completer<bool>();
    _refreshInFlight = completer.future;
    try {
      final data = await _send(
        'POST',
        '/api/v1/auth/refresh',
        auth: false,
        retryOn401: false,
        body: {'refresh_token': refreshTokenValue},
      ) as Map<String, dynamic>;
      accessToken = data['access_token']?.toString();
      refreshTokenValue = data['refresh_token']?.toString();
      await persistSession();
      final ok = accessToken != null && accessToken!.isNotEmpty;
      completer.complete(ok);
      return ok;
    } on GatewayException catch (e) {
      // Solo descartamos tokens si el gateway rechazó explícitamente el refresh (401/403), nunca por error temporal de red
      if (e.statusCode == 401 || e.statusCode == 403) {
        accessToken = null;
        refreshTokenValue = null;
        await removeLocalValue(_sessionKey);
      }
      completer.complete(false);
      return false;
    } catch (_) {
      completer.complete(false);
      return false;
    } finally {
      _refreshInFlight = null;
    }
  }

  /// POST /api/v1/auth/logout
  Future<void> logout() async {
    if (refreshTokenValue != null) {
      try {
        await _send(
          'POST',
          '/api/v1/auth/logout',
          auth: false,
          body: {'refresh_token': refreshTokenValue},
        );
      } catch (_) {}
    }
    accessToken = null;
    refreshTokenValue = null;
    comercioId = null;
    comercioNombre = null;
    username = null;
    await removeLocalValue(_sessionKey);
  }

  /// GET /api/v1/comercio/parametrizacion
  Future<Map<String, dynamic>> getParametrizacion() async {
    final data = await _send('GET', '/api/v1/comercio/parametrizacion');
    return Map<String, dynamic>.from(data as Map);
  }

  /// PUT /api/v1/comercio/resena (actualiza enlace_resena en parametrización / respaldo comercio)
  Future<Map<String, dynamic>> updateReviewLink(String? enlaceResena) async {
    final data = await _send(
      'PUT',
      '/api/v1/comercio/resena',
      body: {'enlaceResena': enlaceResena?.trim()},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/public/v1/perfil/{slug}
  Future<Map<String, dynamic>> getPublicProfile(String slug) async {
    final data = await _send('GET', '/api/public/v1/perfil/${Uri.encodeComponent(slug)}', auth: false);
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/productos
  Future<List<Map<String, dynamic>>> getProductos({int pagina = 1, int limite = 50}) async {
    final data = await _send('GET', '/api/v1/productos?pagina=$pagina&limite=$limite') as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// POST /api/v1/productos
  Future<Map<String, dynamic>> createProducto({
    required String nombre,
    String? sku,
    required String tipo, // bien | servicio
    required int precioMinor,
    int? costoMinor,
    double porcentajeIva = 0,
    int? stock,
    required bool controlaStock,
    bool activo = true,
  }) async {
    final body = <String, dynamic>{
      'nombre': nombre,
      'tipo': tipo,
      'precioMinor': precioMinor,
      'porcentajeIva': porcentajeIva,
      'controlaStock': controlaStock,
      'activo': activo,
    };
    if (sku != null && sku.trim().isNotEmpty) body['sku'] = sku.trim();
    if (costoMinor != null) body['costoMinor'] = costoMinor;
    if (stock != null) body['stock'] = stock;

    final data = await _send('POST', '/api/v1/productos', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// PUT /api/v1/productos/{id}
  Future<Map<String, dynamic>> updateProducto(
    String id, {
    required String nombre,
    String? sku,
    required String tipo,
    required int precioMinor,
    int? costoMinor,
    double porcentajeIva = 0,
    int? stock,
    required bool controlaStock,
    bool activo = true,
  }) async {
    final body = <String, dynamic>{
      'nombre': nombre,
      'tipo': tipo,
      'precioMinor': precioMinor,
      'porcentajeIva': porcentajeIva,
      'controlaStock': controlaStock,
      'activo': activo,
    };
    if (sku != null && sku.trim().isNotEmpty) body['sku'] = sku.trim();
    if (costoMinor != null) body['costoMinor'] = costoMinor;
    if (stock != null) body['stock'] = stock;

    final data = await _send('PUT', '/api/v1/productos/${Uri.encodeComponent(id)}', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/ventas
  Future<List<Map<String, dynamic>>> getVentas({int pagina = 1, int limite = 30}) async {
    final data = await _send('GET', '/api/v1/ventas?pagina=$pagina&limite=$limite') as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// POST /api/v1/ventas
  /// Con catálogo: envía items. Monto directo (productos opcionales): envía montoMinor.
  Future<Map<String, dynamic>> createVenta({
    required String tipoPago, // qr_breb | efectivo | nequi | daviplata | transferencia
    List<Map<String, dynamic>>? items,
    int? montoMinor,
    int descuentoMinor = 0,
    int propinaMinor = 0,
    int? efectivoRecibidoMinor,
    String? clienteId,
    Map<String, dynamic>? cliente,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'tipoPago': tipoPago,
      'descuentoMinor': descuentoMinor,
      'propinaMinor': propinaMinor,
    };
    if (items != null && items.isNotEmpty) {
      body['items'] = items;
    } else if (montoMinor != null) {
      body['montoMinor'] = montoMinor;
    }
    if (tipoPago == 'efectivo' && efectivoRecibidoMinor != null) {
      body['efectivoRecibidoMinor'] = efectivoRecibidoMinor;
    }
    if (clienteId != null && clienteId.trim().isNotEmpty) {
      body['clienteId'] = clienteId.trim();
    } else if (cliente != null && cliente.isNotEmpty) {
      body['cliente'] = cliente;
    }

    final data = await _send(
      'POST',
      '/api/v1/ventas',
      body: body,
      idempotencyKey: idempotencyKey ?? generateIdempotencyKey('vta'),
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/ventas/{id}
  Future<Map<String, dynamic>> getVentaDetalle(String id) async {
    final data = await _send('GET', '/api/v1/ventas/${Uri.encodeComponent(id)}');
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/ventas/{id}/estado
  Future<Map<String, dynamic>> getVentaEstado(String id) async {
    final data = await _send('GET', '/api/v1/ventas/${Uri.encodeComponent(id)}/estado');
    return Map<String, dynamic>.from(data as Map);
  }

  /// PATCH /api/v1/ventas/{id}
  Future<Map<String, dynamic>> patchVenta(String id, {String? codigo, String? estado}) async {
    final body = <String, dynamic>{};
    if (codigo != null) body['codigo'] = codigo;
    if (estado != null) body['estado'] = estado;
    final data = await _send('PATCH', '/api/v1/ventas/${Uri.encodeComponent(id)}', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// DELETE /api/v1/ventas/{id}
  Future<void> deleteVenta(String id) async {
    await _send('DELETE', '/api/v1/ventas/${Uri.encodeComponent(id)}');
  }

  /// POST /api/v1/ventas/{id}/facturar-electronica
  Future<Map<String, dynamic>> emitirFacturaElectronica(
    String ventaId, {
    required String tipoIdentificacion,
    required String numeroIdentificacion,
    String? digitoVerificacion,
    required String nombre,
    required String correo,
    required String regimen,
    String? telefono,
  }) async {
    final body = <String, dynamic>{
      'tipoIdentificacion': tipoIdentificacion,
      'numeroIdentificacion': numeroIdentificacion,
      'nombre': nombre,
      'correo': correo,
      'regimen': regimen,
    };
    if (tipoIdentificacion == 'NIT' && digitoVerificacion != null) {
      body['digitoVerificacion'] = digitoVerificacion;
    }
    if (telefono != null && telefono.trim().isNotEmpty) {
      body['telefono'] = telefono.trim();
    }

    final data = await _send(
      'POST',
      '/api/v1/ventas/${Uri.encodeComponent(ventaId)}/facturar-electronica',
      body: body,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/casos & POST /api/v1/casos
  Future<List<Map<String, dynamic>>> getCasos() async {
    final data = await _send('GET', '/api/v1/casos?pagina=1&limite=20') as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> createCaso({
    required String asunto,
    required String descripcion,
    String prioridad = 'media',
  }) async {
    final data = await _send(
      'POST',
      '/api/v1/casos',
      body: {'asunto': asunto, 'descripcion': descripcion, 'prioridad': prioridad},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// POST /api/v1/auth/cambiar-clave
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final data = await _send(
      'POST',
      '/api/v1/auth/cambiar-clave',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/clientes
  Future<List<Map<String, dynamic>>> getClientes({String? q}) async {
    final qs = q != null && q.trim().isNotEmpty ? '?q=${Uri.encodeQueryComponent(q.trim())}' : '';
    final data = await _send('GET', '/api/v1/clientes$qs') as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// POST /api/v1/clientes o PUT /api/v1/clientes/{id}
  Future<Map<String, dynamic>> upsertCliente({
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
    bool esConsumidorFinal = false,
  }) async {
    final body = <String, dynamic>{
      'tipoIdentificacion': tipoIdentificacion,
      'numeroIdentificacion': numeroIdentificacion,
      'nombre': nombre,
      'regimenTributario': regimenTributario,
      'fidelizado': fidelizado,
      'esConsumidorFinal': esConsumidorFinal,
    };
    if (digitoVerificacion != null && digitoVerificacion.trim().isNotEmpty) {
      body['digitoVerificacion'] = digitoVerificacion.trim();
    }
    if (apellido != null && apellido.trim().isNotEmpty) body['apellido'] = apellido.trim();
    if (email != null && email.trim().isNotEmpty) body['email'] = email.trim();
    if (telefono != null && telefono.trim().isNotEmpty) body['telefono'] = telefono.trim();
    if (direccion != null && direccion.trim().isNotEmpty) body['direccion'] = direccion.trim();
    if (ciudad != null && ciudad.trim().isNotEmpty) body['ciudad'] = ciudad.trim();

    final data = existingId != null && existingId.isNotEmpty
        ? await _send('PUT', '/api/v1/clientes/${Uri.encodeComponent(existingId)}', body: body)
        : await _send('POST', '/api/v1/clientes', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/clientes/{id}/ventas
  Future<Map<String, dynamic>> getClienteDetalleVentas(String clientId) async {
    final data = await _send('GET', '/api/v1/clientes/${Uri.encodeComponent(clientId)}/ventas');
    return Map<String, dynamic>.from(data as Map);
  }

  /// POST /api/v1/ventas/{id}/cliente
  Future<Map<String, dynamic>> attachClienteToVenta(
    String ventaId, {
    String? clienteId,
    Map<String, dynamic>? cliente,
  }) async {
    final body = <String, dynamic>{};
    if (clienteId != null && clienteId.isNotEmpty) body['clienteId'] = clienteId;
    if (cliente != null && cliente.isNotEmpty) body['cliente'] = cliente;
    final data = await _send('POST', '/api/v1/ventas/${Uri.encodeComponent(ventaId)}/cliente', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/v1/reportes/resumen
  Future<Map<String, dynamic>> getReporteResumen() async {
    final data = await _send('GET', '/api/v1/reportes/resumen');
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/public/v1/clientes/{documento} (sin login)
  Future<Map<String, dynamic>> getPublicCliente(String documento) async {
    final data = await _send('GET', '/api/public/v1/clientes/${Uri.encodeComponent(documento.trim())}', auth: false);
    return Map<String, dynamic>.from(data as Map);
  }

  /// PUT /api/public/v1/clientes/{documento} (sin login)
  Future<Map<String, dynamic>> updatePublicCliente(String documento, Map<String, dynamic> body) async {
    final data = await _send('PUT', '/api/public/v1/clientes/${Uri.encodeComponent(documento.trim())}', auth: false, body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// GET /api/public/v1/comercios (sin login)
  Future<List<Map<String, dynamic>>> getPublicComercios() async {
    final data = await _send('GET', '/api/public/v1/comercios', auth: false) as Map<String, dynamic>;
    final items = (data['items'] as List?) ?? [];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Stream de eventos SSE (GET /api/v1/eventos) para recibir "venta.pagada" en vivo.
  Stream<Map<String, dynamic>> subscribeEvents() async* {
    if (!isAuthenticated) return;
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse('$baseUrl/api/v1/eventos'));
      req.headers['Authorization'] = 'Bearer $accessToken';
      req.headers['Accept'] = 'text/event-stream';
      final streamed = await client.send(req);
      if (streamed.statusCode != 200) return;

      String currentEvent = 'message';
      await for (final line in streamed.stream.transform(utf8.decoder).transform(const LineSplitter())) {
        if (line.startsWith('event:')) {
          currentEvent = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          final raw = line.substring(5).trim();
          try {
            final parsed = jsonDecode(raw);
            if (parsed is Map<String, dynamic>) {
              yield {'event': currentEvent, ...parsed};
            }
          } catch (_) {}
        }
      }
    } catch (_) {
      // Silencioso: la app mantiene el polling /estado como respaldo.
    } finally {
      client.close();
    }
  }
}
