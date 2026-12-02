import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'tms_api_service.dart';

@pragma('vm:entry-point')
void startCallback() {
  DartPluginRegistrant.ensureInitialized();
  FlutterForegroundTask.setTaskHandler(CarritoLocationTaskHandler());
}

class CarritoLocationTaskHandler extends TaskHandler {
  StreamSubscription<Position>? _posSub;
  Position? _lastPos;
  DateTime? _lastSentAt;

  int _minSendMs = 2000;
  int _distanceFilterM = 3;
  int _heartbeatSec = 10;

  String? _backend;
  String? _deviceId;
  String? _token;
  int _tokenExpSec = 0;

  String _email = '';
  String _fullName = '';
  String _placa = '';
  String _socketName = '';
  String _codigoUnidad = '';

  int _pkSucursal = 0;
  String _sucursalNombre = '';
  String _sucursalCode = '';

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _backend = await FlutterForegroundTask.getData<String>(key: 'backend');
    _deviceId = await FlutterForegroundTask.getData<String>(key: 'deviceId');
    _token = await FlutterForegroundTask.getData<String>(key: 'token');
    _tokenExpSec =
        (await FlutterForegroundTask.getData<int>(key: 'tokenExpSec')) ?? 0;

    _email = (await FlutterForegroundTask.getData<String>(key: 'email')) ?? '';
    _fullName =
        (await FlutterForegroundTask.getData<String>(key: 'fullName')) ?? '';
    _placa = (await FlutterForegroundTask.getData<String>(key: 'placa')) ?? '';
    _socketName =
        (await FlutterForegroundTask.getData<String>(key: 'socketName')) ?? '';
    _codigoUnidad =
        (await FlutterForegroundTask.getData<String>(key: 'codigoUnidad')) ?? '';

    _pkSucursal =
        (await FlutterForegroundTask.getData<int>(key: 'pkSucursal')) ?? 0;
    _sucursalNombre =
        (await FlutterForegroundTask.getData<String>(key: 'sucursalNombre')) ?? '';
    _sucursalCode =
        (await FlutterForegroundTask.getData<String>(key: 'sucursalCode')) ?? '';

    _minSendMs =
        (await FlutterForegroundTask.getData<int>(key: 'minSendMs')) ?? 2000;
    _distanceFilterM =
        (await FlutterForegroundTask.getData<int>(key: 'distanceFilterM')) ?? 3;
    _heartbeatSec =
        (await FlutterForegroundTask.getData<int>(key: 'heartbeatSec')) ?? 10;

    final sucTag =
        _sucursalCode.trim().isEmpty ? "" : " · ${_sucursalCode.trim()}";
    FlutterForegroundTask.updateService(
      notificationTitle: _socketName.trim().isEmpty
          ? 'Carrito Tracker$sucTag'
          : 'Carrito · $_socketName$sucTag',
      notificationText: 'Conectando a GPS…',
    );

    await _ensureTokenFreshInIsolate();
    await _tryRegisterOnce();

    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      FlutterForegroundTask.updateService(
        notificationText: 'GPS apagado. Enciende ubicación.',
      );
      return;
    }

    final settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: _distanceFilterM,
    );

    _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) async {
        _lastPos = pos;
        await _maybeSend(pos, reason: 'stream', force: false);
      },
      onError: (e) {
        FlutterForegroundTask.updateService(notificationText: 'Error GPS: $e');
      },
    );
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    final p = _lastPos;
    if (p == null) return;

    final now = DateTime.now();
    if (_lastSentAt != null) {
      final diffSec = now.difference(_lastSentAt!).inSeconds;
      if (diffSec < _heartbeatSec) return;
    }

    // ignore: unawaited_futures
    _maybeSend(p, reason: 'heartbeat', force: true);
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    await _posSub?.cancel();
    _posSub = null;
  }

  Uri _positionUrl(String backend, String deviceId) {
    final safeId = Uri.encodeComponent(deviceId);
    return Uri.parse("$backend/api/devices/$safeId/position");
  }

  Uri _registerUrl(String backend, String empId) {
    final safeEmp = Uri.encodeComponent(empId);
    return Uri.parse("$backend/api/devices/$safeEmp/register");
  }

  Future<void> _ensureTokenFreshInIsolate({bool force = false}) async {
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final hasToken = _token != null && _token!.trim().isNotEmpty;
    final stillValid =
        hasToken && _tokenExpSec > 0 && (_tokenExpSec - nowSec) > 120;

    if (!force && stillValid) return;
    if (!hasToken) return; // sin token no hay forma de refrescar

    try {
      final backend = _backend ?? '';
      final ti = await TmsApiService(baseUrl: backend).refresh(_token!.trim());
      _token = ti.token;
      _tokenExpSec = ti.exp;

      await FlutterForegroundTask.saveData(key: 'token', value: _token!.trim());
      await FlutterForegroundTask.saveData(key: 'tokenExpSec', value: _tokenExpSec);

      FlutterForegroundTask.sendDataToMain({
        'tokenRefreshed': true,
        'token': _token,
        'tokenExpSec': _tokenExpSec,
        'status': 'Token renovado',
      });
    } catch (e) {
      FlutterForegroundTask.sendDataToMain(
          {'status': '⚠ No pude renovar token: $e'});
    }
  }

  Future<void> _tryRegisterOnce() async {
    final backend = _backend;
    final deviceId = _deviceId;
    if (backend == null ||
        deviceId == null ||
        backend.isEmpty ||
        deviceId.isEmpty) return;

    final url = _registerUrl(backend, deviceId.trim());

    final body = jsonEncode({
      "email": _email,
      "fullName": _fullName,
      "placa": _placa,
      "codigoUnidad": _codigoUnidad,
      "socketName": _socketName,
      "tipo": _socketName,
      "pk_Sucursal": _pkSucursal,
      "sucursalCode": _sucursalCode,
      "sucursalNombre": _sucursalNombre,
    });

    final headers = <String, String>{"Content-Type": "application/json"};
    final tok = _token?.trim() ?? "";
    if (tok.isNotEmpty) headers["Authorization"] = "Bearer $tok";

    try {
      await http.post(url, headers: headers, body: body);
    } catch (_) {}
  }

  Future<void> _maybeSend(Position pos,
      {required String reason, required bool force}) async {
    final backend = _backend;
    final deviceId = _deviceId;
    if (backend == null || deviceId == null || backend.isEmpty) return;

    final now = DateTime.now();

    if (!force && _lastSentAt != null) {
      final diffMs = now.difference(_lastSentAt!).inMilliseconds;
      if (diffMs < _minSendMs) return;
    }

    // Renovar token si expira pronto
    final nowSec = now.millisecondsSinceEpoch ~/ 1000;
    if (_tokenExpSec > 0 && (_tokenExpSec - nowSec) < 300) {
      await _ensureTokenFreshInIsolate(force: true);
    }

    final url = _positionUrl(backend, deviceId.trim());
    final body = jsonEncode({
      "lat": pos.latitude,
      "lng": pos.longitude,
      "accuracy": pos.accuracy,
      "speed": pos.speed,
      "heading": pos.heading,
      "ts": now.millisecondsSinceEpoch ~/ 1000,
      "reason": reason,
      "sucursalCode": _sucursalCode,
      "sucursalNombre": _sucursalNombre,
      "pk_Sucursal": _pkSucursal,
    });

    final headers = <String, String>{"Content-Type": "application/json"};
    final tok = _token?.trim() ?? "";
    if (tok.isNotEmpty) headers["Authorization"] = "Bearer $tok";

    try {
      final res = await http
          .post(url, headers: headers, body: body)
          .timeout(const Duration(seconds: 8));

      _lastSentAt = now;

      final statusText =
          '📍 ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';

      FlutterForegroundTask.updateService(
        notificationTitle: _socketName.trim().isEmpty
            ? 'Carrito Tracker'
            : 'Carrito · $_socketName',
        notificationText: statusText,
      );

      FlutterForegroundTask.sendDataToMain({
        'lat': pos.latitude,
        'lng': pos.longitude,
        'acc': pos.accuracy,
        'speed': pos.speed,
        'heading': pos.heading,
        'status': res.statusCode < 300 ? statusText : 'Error enviando',
      });
    } catch (e) {
      FlutterForegroundTask.sendDataToMain({'status': 'Error enviando: $e'});
    }
  }
}
