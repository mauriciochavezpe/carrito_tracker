import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/models/session_info.dart';
import 'tms_api_service.dart';

class Store {
  static const _kSession = "app_session";
  static const _kTokens = "app_tokens";

  static Future<SessionInfo> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_kSession);
    if (s == null || s.trim().isEmpty) return SessionInfo.empty();
    try {
      return SessionInfo.fromJson(Map<String, dynamic>.from(jsonDecode(s)));
    } catch (_) {
      return SessionInfo.empty();
    }
  }

  static Future<void> saveSession(SessionInfo ses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSession, jsonEncode(ses.toJson()));
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSession);
  }

  static Future<void> saveTokens({
    required String msuiteToken,
    required String trackingToken,
    required int expSec,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTokens,
      jsonEncode({
        "msuiteToken": msuiteToken,
        "trackingToken": trackingToken,
        "expSec": expSec,
      }),
    );
  }

  static Future<Map<String, dynamic>> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_kTokens);
    if (s == null || s.trim().isEmpty) return <String, dynamic>{};
    try {
      return Map<String, dynamic>.from(jsonDecode(s));
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokens);
  }
}

class TokenManager {
  static const int _skewSec = 120;

  static Future<void> loadFromPrefs() async {
    final m = await Store.loadTokens();
    kMsuiteToken = str(m["msuiteToken"]);
    kTrackingToken = str(m["trackingToken"]);
    kTokenExpSec = toIntLoose(m["expSec"]);
  }

  static bool _stillValid() {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (kTrackingToken.trim().isEmpty) return false;
    if (kTokenExpSec <= 0) return false;
    return (kTokenExpSec - nowSec) > _skewSec;
  }

  static Future<void> ensureFresh({bool force = false}) async {
    if (!force && _stillValid()) return;
    // Sin token no hay nada que refrescar (sesión cerrada o no iniciada)
    if (kTrackingToken.trim().isEmpty) return;

    final ti = await TmsApiService().refresh(kTrackingToken.trim());

    kTrackingToken = ti.token;
    kTokenExpSec = ti.exp;

    await Store.saveTokens(
      msuiteToken: ti.token,
      trackingToken: ti.token,
      expSec: ti.exp,
    );
  }
}
