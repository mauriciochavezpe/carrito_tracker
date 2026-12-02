import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../core/models/token_info.dart';
import '../core/models/sucursal_info.dart';

// DEPRECADO — reemplazado por TmsApiService. Mantener hasta confirmar prod.
// ignore_for_file: unused_element
class BranchTokenApi {
  final String baseUrl;
  const BranchTokenApi({this.baseUrl = kTrackingBackend});

  static List<SucursalInfo>? _sucCache;
  static DateTime? _sucCacheAt;

  Future<Map<String, dynamic>> postToken(
    Map<String, dynamic> body, {
    bool includeToken = false,
  }) async {
    final url = Uri.parse(includeToken ? "$baseUrl?includeToken=1" : baseUrl);

    final res = await http
        .post(
          url,
          headers: const {
            "content-type": "application/json",
            "accept": "application/json",
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 25));

    final raw = res.body;

    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      data = {"_raw": raw};
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception("HTTP ${res.statusCode}: $raw");
    }
    return data;
  }

  Future<TokenInfo> fetchTokenInfo() async {
    final r = await postToken({"clave": ''}, includeToken: true);
    final st = r["status"];
    if (!(st == 1 || st == true)) {
      throw Exception(r["message"] ?? "No se pudo obtener tokenInfo.");
    }

    final ti = (r["tokenInfo"] is Map)
        ? Map<String, dynamic>.from(r["tokenInfo"])
        : <String, dynamic>{};

    final out = TokenInfo.fromJson(ti);
    if (out.token.trim().isEmpty) throw Exception("tokenInfo.token vacío.");
    return out;
  }

  Future<List<Map<String, dynamic>>> listOhem() async {
    final r = await postToken({
      "clave": '',
      "table": "OHEM",
    });

    final st = r["status"];
    if (!(st == 1 || st == true)) {
      throw Exception(r["message"] ?? "No se pudo listar OHEM.");
    }

    final list = (r["data"] is List) ? (r["data"] as List) : <dynamic>[];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> ohemDetails(int empId) async {
    final r = await postToken({
      "clave": '',
      "table": "OHEM",
      "search": empId,
    });

    final st = r["status"];
    if (!(st == 1 || st == true)) {
      throw Exception(r["message"] ?? "No se pudo obtener details OHEM.");
    }
    return r;
  }

  Future<List<SucursalInfo>> listSucursalesCached() async {
    final now = DateTime.now();
    if (_sucCache != null && _sucCacheAt != null) {
      final age = now.difference(_sucCacheAt!).inMinutes;
      if (age < 30) return _sucCache!;
    }

    final r = await postToken({
      "clave": '',
      "table": "SUCURSALES",
    });

    final st = r["status"];
    if (!(st == 1 || st == true)) {
      throw Exception(r["message"] ?? "No se pudo listar SUCURSALES.");
    }

    final list = (r["data"] is List) ? (r["data"] as List) : <dynamic>[];
    final rows = list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final parsed = rows.map(SucursalInfo.fromJson).toList();
    _sucCache = parsed;
    _sucCacheAt = now;
    return parsed;
  }

  Future<SucursalInfo?> sucursalByPk(int pkSucursal) async {
    if (pkSucursal <= 0) return null;
    final list = await listSucursalesCached();
    for (final s in list) {
      if (s.pkSucursal == pkSucursal) return s;
    }
    return null;
  }
}
