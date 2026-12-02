import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/models/token_info.dart';
import '../core/models/vehicle_info.dart';
import '../core/models/session_info.dart';
import '../core/models/viaje_info.dart';

// Respuesta completa del POST /api/tms/login
class TmsLoginResponse {
  final String token;
  final int expSec;
  final int choferId;
  final String choferNombre;
  final String choferUsuario;
  final VehicleInfo? vehiculo;
  final int sucursalId;
  final String sucursalNombre;
  final String sucursalCode;

  const TmsLoginResponse({
    required this.token,
    required this.expSec,
    required this.choferId,
    required this.choferNombre,
    required this.choferUsuario,
    required this.vehiculo,
    required this.sucursalId,
    required this.sucursalNombre,
    required this.sucursalCode,
  });

  SessionInfo toSession() {
    return SessionInfo(
      loggedIn: true,
      empId: choferId,
      email: choferUsuario,
      fullName: choferNombre,
      modules: const [],
      vehicles: vehiculo != null ? [vehiculo!] : const [],
      selectedVehicle: vehiculo,
      pkSucursal: sucursalId,
      sucursalNombre: sucursalNombre,
      sucursalCode: sucursalCode,
    );
  }

  TokenInfo toTokenInfo() {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return TokenInfo(
      token: token,
      exp: expSec,
      expiresInSec: expSec > nowSec ? expSec - nowSec : 0,
    );
  }
}

class TmsApiService {
  final String baseUrl;
  TmsApiService({String? baseUrl})
      : baseUrl = trimTrailingSlash(baseUrl ?? kTmsBase);

  // Extrae el campo `exp` (unix seconds) del payload del JWT
  static int parseExpFromJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return _fallbackExp();
      String p = parts[1];
      switch (p.length % 4) {
        case 2:
          p += '==';
          break;
        case 3:
          p += '=';
          break;
      }
      p = p.replaceAll('-', '+').replaceAll('_', '/');
      final decoded = utf8.decode(base64Decode(p));
      final j = Map<String, dynamic>.from(jsonDecode(decoded));
      final exp = toIntLoose(j['exp']);
      return exp > 0 ? exp : _fallbackExp();
    } catch (_) {
      return _fallbackExp();
    }
  }

  static int _fallbackExp() =>
      (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 43200; // +12h

  Future<Map<String, dynamic>> _get(
    String path, {
    String? bearerToken,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json',
      'accept': 'application/json',
    };
    if (bearerToken != null && bearerToken.trim().isNotEmpty) {
      headers['authorization'] = 'Bearer ${bearerToken.trim()}';
    }
    final res = await http
        .get(url, headers: headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = 'HTTP ${res.statusCode}';
      try {
        final j = jsonDecode(res.body);
        if (j is Map && j['message'] != null) msg = str(j['message']);
      } catch (_) {}
      throw Exception(msg);
    }
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<Map<String, dynamic>> _patch(
    String path, {
    Map<String, dynamic>? body,
    String? bearerToken,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json',
      'accept': 'application/json',
    };
    if (bearerToken != null && bearerToken.trim().isNotEmpty) {
      headers['authorization'] = 'Bearer ${bearerToken.trim()}';
    }
    final res = await http
        .patch(
          url,
          headers: headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = 'HTTP ${res.statusCode}';
      try {
        final j = jsonDecode(res.body);
        if (j is Map && j['message'] != null) msg = str(j['message']);
      } catch (_) {}
      throw Exception(msg);
    }
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    Map<String, dynamic>? body,
    String? bearerToken,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'content-type': 'application/json',
      'accept': 'application/json',
    };
    if (bearerToken != null && bearerToken.trim().isNotEmpty) {
      headers['authorization'] = 'Bearer ${bearerToken.trim()}';
    }

    final res = await http
        .post(
          url,
          headers: headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 20));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = 'HTTP ${res.statusCode}';
      try {
        final j = jsonDecode(res.body);
        if (j is Map && j['message'] != null) msg = str(j['message']);
      } catch (_) {}
      throw Exception(msg);
    }

    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  // POST /api/tms/login → TmsLoginResponse
  Future<TmsLoginResponse> login(String usuario, String password) async {
    final r = await _post(
      '/api/tms/login',
      body: {'usuario': usuario.trim().toLowerCase(), 'password': password},
    );

    final token = str(r['token']);
    if (token.isEmpty) throw Exception('TMS login: token vacío en la respuesta');

    final expSec = parseExpFromJwt(token);

    final choferMap = (r['chofer'] is Map)
        ? Map<String, dynamic>.from(r['chofer'])
        : <String, dynamic>{};

    final vehiculoMap = (r['vehiculo'] is Map)
        ? Map<String, dynamic>.from(r['vehiculo'])
        : null;

    final sucursalMap = (r['sucursal'] is Map)
        ? Map<String, dynamic>.from(r['sucursal'])
        : <String, dynamic>{};

    final sucursalId = toIntLoose(sucursalMap['id']);

    VehicleInfo? vehiculo;
    if (vehiculoMap != null) {
      vehiculo = VehicleInfo(
        codigoUnidad: str(vehiculoMap['codigoUnidad']),
        placa: str(vehiculoMap['placa']).isEmpty ? '-' : str(vehiculoMap['placa']),
        tipoUnidad: str(vehiculoMap['tipo']).isEmpty ? '-' : str(vehiculoMap['tipo']),
        driverEmpId: toIntLoose(choferMap['id']),
        pkSucursal: sucursalId,
      );
    }

    return TmsLoginResponse(
      token: token,
      expSec: expSec,
      choferId: toIntLoose(choferMap['id']),
      choferNombre: str(choferMap['nombre']),
      choferUsuario: str(choferMap['usuario']),
      vehiculo: vehiculo,
      sucursalId: sucursalId,
      sucursalNombre: str(sucursalMap['nombre']),
      sucursalCode: str(sucursalMap['code']),
    );
  }

  // GET /api/tms/mis-viajes → List<ViajeInfo>
  Future<List<ViajeInfo>> misViajes(String token, {String? estado}) async {
    final qs = estado != null ? '?estado=${Uri.encodeComponent(estado)}' : '';
    final r = await _get('/api/tms/mis-viajes$qs', bearerToken: token);
    final items = r['items'];
    if (items is! List) return [];
    return items
        .map((e) => ViajeInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // PATCH /api/tms/viajes/:id/iniciar → ViajeInfo
  Future<ViajeInfo> iniciarViaje(int id, String token) async {
    final r = await _patch('/api/tms/viajes/$id/iniciar', bearerToken: token);
    return ViajeInfo.fromJson(Map<String, dynamic>.from(r['viaje']));
  }

  // PATCH /api/tms/viajes/:id/finalizar → ViajeInfo
  Future<ViajeInfo> finalizarViaje(int id, String token) async {
    final r = await _patch('/api/tms/viajes/$id/finalizar', bearerToken: token);
    return ViajeInfo.fromJson(Map<String, dynamic>.from(r['viaje']));
  }

  // POST /api/tms/refresh → TokenInfo
  Future<TokenInfo> refresh(String currentToken) async {
    final r = await _post(
      '/api/tms/refresh',
      bearerToken: currentToken,
    );

    final token = str(r['token']);
    if (token.isEmpty) throw Exception('TMS refresh: token vacío en la respuesta');

    final expSec = parseExpFromJwt(token);
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    return TokenInfo(
      token: token,
      exp: expSec,
      expiresInSec: expSec > nowSec ? expSec - nowSec : 0,
    );
  }
}
