import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/models/session_info.dart';
import '../../core/models/vehicle_info.dart';
import '../../core/models/viaje_info.dart';
import '../../services/storage_service.dart';
import '../../services/foreground_service.dart';
import '../../services/tms_api_service.dart';
import 'login_screen.dart';
import 'viajes_screen.dart';

class TrackerHome extends StatefulWidget {
  final SessionInfo session;
  const TrackerHome({super.key, required this.session});

  @override
  State<TrackerHome> createState() => _TrackerHomeState();
}

class _TrackerHomeState extends State<TrackerHome> {
  late SessionInfo _ses;

  bool _running = false;
  bool _isLoading = false;
  String _status = "Listo";

  Position? _lastPos;

  // Viajes
  ViajeInfo? _viajeEnCurso;
  int _viajesPendientes = 0;

  double _distanciaDestinoKm = -1;

  final MapController _mapCtl = MapController();
  bool _autoCenter = true;

  int _minSendMs = 900;
  int _distanceFilterM = 3;
  int _heartbeatSec = 10;

  @override
  void initState() {
    super.initState();
    _ses = widget.session;
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    _syncRunning();
    _initForegroundTask();
    _loadViajesResumen();
  }

  @override
  void dispose() {
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    super.dispose();
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) * math.cos(lat2 * math.pi / 180) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  void _recalcDistancia() {
    final viaje = _viajeEnCurso;
    final pos   = _lastPos;
    if (viaje == null || pos == null) {
      _distanciaDestinoKm = -1;
      return;
    }
    _distanciaDestinoKm = _haversineKm(
      pos.latitude, pos.longitude,
      viaje.destinoLat, viaje.destinoLon,
    );
  }

  Future<void> _loadViajesResumen() async {
    final token = kTrackingToken.trim();
    if (token.isEmpty) return;
    try {
      final viajes = await TmsApiService().misViajes(token);
      if (!mounted) return;
      final enCurso = viajes.where((v) => v.esEnCurso).toList();
      final pendientes = viajes.where((v) => v.esProgramado).length;
      setState(() {
        _viajeEnCurso = enCurso.isNotEmpty ? enCurso.first : null;
        _viajesPendientes = pendientes;
        _recalcDistancia();
      });
    } catch (_) {}
  }

  void _openViajes() {
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => ViajesScreen(token: kTrackingToken.trim()),
        ))
        .then((_) => _loadViajesResumen());
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _applyTokenFromIsolate(String token, int expSec) async {
    kMsuiteToken = token;
    kTrackingToken = token;
    kTokenExpSec = expSec;
    await Store.saveTokens(
        msuiteToken: token, trackingToken: token, expSec: expSec);
  }

  void _onReceiveTaskData(Object data) {
    if (!mounted) return;

    if (data is Map) {
      final status = data['status']?.toString();
      final latNum = data['lat'];
      final lngNum = data['lng'];
      final headingNum = data['heading'];

      final refreshed = data['tokenRefreshed'] == true;
      final tok = data['token']?.toString();
      final exp = data['tokenExpSec'];
      if (refreshed && tok != null && tok.trim().isNotEmpty) {
        final expSec = (exp is num) ? exp.toInt() : 0;
        // ignore: unawaited_futures
        _applyTokenFromIsolate(tok.trim(), expSec);
      }

      setState(() {
        if (status != null) _status = status;

        final lat = (latNum is num) ? latNum.toDouble() : null;
        final lng = (lngNum is num) ? lngNum.toDouble() : null;
        final heading = (headingNum is num) ? headingNum.toDouble() : 0.0;

        if (lat != null && lng != null) {
          final newPos = LatLng(lat, lng);
          _lastPos = Position(
            longitude: lng,
            latitude: lat,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            heading: heading,
            speed: 0,
            speedAccuracy: 0,
            altitudeAccuracy: 0,
            headingAccuracy: 0,
            isMocked: false,
          );
          _recalcDistancia();

          if (_autoCenter) {
            _moveMapAnimated(newPos);
          }
        }
      });
    }
  }

  void _moveMapAnimated(LatLng pos) {
    final curr = _mapCtl.camera.center;
    final dist = const Distance().as(LengthUnit.Meter, curr, pos);
    if (dist > 5) {
      _mapCtl.move(pos, _mapCtl.camera.zoom);
    }
  }

  Future<void> _syncRunning() async {
    final isRunning = await FlutterForegroundTask.isRunningService;
    if (!mounted) return;
    setState(() => _running = isRunning);
  }

  Future<void> _initForegroundTask() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'carrito_tracker',
        channelName: 'Carrito Tracker',
        channelDescription: 'Notificación de seguimiento de ubicación.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> _requestForegroundServicePrereqs() async {
    final n = await FlutterForegroundTask.checkNotificationPermission();
    if (n != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (Platform.isAndroid) {
      try {
        final ignoring =
            await FlutterForegroundTask.isIgnoringBatteryOptimizations;
        if (!ignoring) {
          await FlutterForegroundTask.requestIgnoreBatteryOptimization();
        }
      } catch (_) {}
    }
  }

  Future<bool> _ensureLocationReady() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      _toast("Activa la Ubicación (GPS).");
      await Geolocator.openLocationSettings();
      return false;
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }

    if (perm == LocationPermission.denied) {
      _toast("Permiso denegado. No puedo leer la ubicación.");
      return false;
    }

    if (perm == LocationPermission.deniedForever) {
      _toast("Permiso bloqueado. Entra a Configuración y habilítalo.");
      await Geolocator.openAppSettings();
      return false;
    }

    if (Platform.isAndroid && perm != LocationPermission.always) {
      _toast("Activa 'Permitir siempre' en permisos de Ubicación.");
      await Geolocator.openAppSettings();
      return false;
    }

    return true;
  }

  String _socketNameFromVehicle(VehicleInfo v) {
    final tipo = niceType(v.tipoUnidad);
    if (tipo.isNotEmpty) return tipo;
    final codigo = v.codigoUnidad.trim();
    return codigo.isNotEmpty ? codigo : "Carrito";
  }

  Future<void> _registerOnBackend({
    required String backend,
    required String empId,
    required VehicleInfo vehicle,
    required String socketName,
  }) async {
    try {
      await TokenManager.ensureFresh();

      final url = Uri.parse(
        "${trimTrailingSlash(backend)}/api/devices/${Uri.encodeComponent(empId)}/register",
      );

      final body = jsonEncode({
        "email": _ses.email,
        "fullName": _ses.fullName,
        "placa": vehicle.placa,
        "codigoUnidad": vehicle.codigoUnidad,
        "socketName": socketName,
        "tipo": socketName,
        "pk_Sucursal": _ses.pkSucursal,
        "sucursalCode": _ses.sucursalCode,
        "sucursalNombre": _ses.sucursalNombre,
      });

      final headers = <String, String>{"Content-Type": "application/json"};
      final tok = kTrackingToken.trim();
      if (tok.isNotEmpty) headers["Authorization"] = "Bearer $tok";

      await http.post(url, headers: headers, body: body);
    } catch (_) {}
  }

  Future<void> _start() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final vehicle = _ses.selectedVehicle;
      if (vehicle == null || vehicle.codigoUnidad.trim().isEmpty) {
        _toast("No tienes vehículo asignado.");
        return;
      }

      final backend = trimTrailingSlash(kTrackingBackend);
      if (!backend.startsWith("http://") && !backend.startsWith("https://")) {
        _toast("Backend inválido.");
        return;
      }

      await _requestForegroundServicePrereqs();
      final ok = await _ensureLocationReady();
      if (!ok) return;

      await TokenManager.ensureFresh();

      final socketName = _socketNameFromVehicle(vehicle);
      final sucTag =
          _ses.sucursalCode.trim().isEmpty ? "" : " · ${_ses.sucursalCode.trim()}";

      await _registerOnBackend(
        backend: backend,
        empId: _ses.empId.toString(),
        vehicle: vehicle,
        socketName: socketName,
      );

      await FlutterForegroundTask.saveData(key: 'backend', value: backend);
      await FlutterForegroundTask.saveData(
          key: 'deviceId', value: _ses.empId.toString());
      await FlutterForegroundTask.saveData(
          key: 'codigoUnidad', value: vehicle.codigoUnidad.trim());
      await FlutterForegroundTask.saveData(
          key: 'token', value: kTrackingToken.trim());
      await FlutterForegroundTask.saveData(key: 'tokenExpSec', value: kTokenExpSec);
      await FlutterForegroundTask.saveData(key: 'empId', value: _ses.empId);
      await FlutterForegroundTask.saveData(key: 'email', value: _ses.email);
      await FlutterForegroundTask.saveData(key: 'fullName', value: _ses.fullName);
      await FlutterForegroundTask.saveData(key: 'placa', value: vehicle.placa);
      await FlutterForegroundTask.saveData(key: 'socketName', value: socketName);
      await FlutterForegroundTask.saveData(key: 'pkSucursal', value: _ses.pkSucursal);
      await FlutterForegroundTask.saveData(
          key: 'sucursalNombre', value: _ses.sucursalNombre);
      await FlutterForegroundTask.saveData(
          key: 'sucursalCode', value: _ses.sucursalCode);
      await FlutterForegroundTask.saveData(key: 'minSendMs', value: _minSendMs);
      await FlutterForegroundTask.saveData(
          key: 'distanceFilterM', value: _distanceFilterM);
      await FlutterForegroundTask.saveData(
          key: 'heartbeatSec', value: _heartbeatSec);

      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.restartService();
      } else {
        await FlutterForegroundTask.startService(
          serviceId: 256,
          notificationTitle: 'Carrito · $socketName$sucTag',
          notificationText: 'Seguimiento activo…',
          callback: startCallback,
        );
      }

      await _syncRunning();
      _toast("✅ Tracking Iniciado! 🚚");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _stop() async {
    await FlutterForegroundTask.stopService();
    await _syncRunning();
    setState(() => _status = "Detenido");
    _toast("Tracking Detenido 🛑");
  }

  Future<void> _logout() async {
    await Store.clearSession();
    await Store.clearTokens();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
  }

  void _showDetails() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                    color: kBorder,
                    borderRadius: BorderRadius.circular(2)),
                margin: const EdgeInsets.only(bottom: 20),
              ),
            ),
            Text("Información Completa",
                style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kBrand,
                    letterSpacing: -0.3)),
            const SizedBox(height: 16),
            _infoRow("Empleado", _ses.fullName),
            _infoRow("Email", _ses.email),
            _infoRow("ID Interno", "${_ses.empId}"),
            const Divider(color: kBorder),
            _infoRow(
                "Vehículo",
                "${_ses.selectedVehicle?.codigoUnidad}"
                    " (${_ses.selectedVehicle?.placa})"),
            _infoRow("Sucursal",
                "${_ses.sucursalNombre} (${_ses.sucursalCode})"),
            const Divider(color: kBorder),
            const SizedBox(height: 10),
            if (_lastPos != null) ...[
              Text("Estado GPS en vivo:",
                  style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600, fontSize: 14, color: kTextStrong)),
              const SizedBox(height: 5),
              Text(
                  "Lat/Lng: ${_lastPos!.latitude.toStringAsFixed(5)}, "
                  "${_lastPos!.longitude.toStringAsFixed(5)}",
                  style: GoogleFonts.robotoMono(fontSize: 12, color: kTextSecondary)),
              Text(
                  "Precisión: ${_lastPos!.accuracy.toStringAsFixed(1)} m",
                  style: GoogleFonts.robotoMono(fontSize: 12, color: kTextSecondary)),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 90,
              child: Text(label,
                  style: GoogleFonts.outfit(
                      color: kTextSecondary,
                      fontWeight: FontWeight.w600))),
          Expanded(
              child: Text(value,
                  style: GoogleFonts.outfit(
                      color: kTextStrong,
                      fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = LatLng(-12.046374, -77.042793);
    final currentCenter = _lastPos != null
        ? LatLng(_lastPos!.latitude, _lastPos!.longitude)
        : initialCenter;

    return Scaffold(
      body: Stack(
        children: [
          // 1. MAPA
          if (_running)
            FlutterMap(
              mapController: _mapCtl,
              options: MapOptions(
                initialCenter: currentCenter,
                initialZoom: 16.0,
                cameraConstraint: CameraConstraint.contain(
                  bounds: LatLngBounds(
                    const LatLng(-0.038, -81.328),
                    const LatLng(-18.350, -68.650),
                  ),
                ),
                onPositionChanged: (pos, hasGesture) {
                  if (hasGesture && _autoCenter) {
                    setState(() => _autoCenter = false);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.llamagas.carrito_tracker',
                  keepBuffer: 5,
                  panBuffer: 1,
                ),
                if (_lastPos != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: currentCenter,
                        width: 120,
                        height: 120,
                        child: Transform.rotate(
                          angle: _lastPos!.heading * (math.pi / 180),
                          child: const _LocationMarker(),
                        ),
                      ),
                      // Marcador de destino del viaje en curso
                      if (_viajeEnCurso != null)
                        Marker(
                          point: LatLng(_viajeEnCurso!.destinoLat, _viajeEnCurso!.destinoLon),
                          width: 40,
                          height: 40,
                          child: const _DestinationMarker(),
                        ),
                    ],
                  ),
              ],
            )
          else
            // PANTALLA DE ESPERA
            Container(
              color: kBg,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(30),
                      decoration: const BoxDecoration(
                        color: kBrandSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.map_outlined,
                          size: 80, color: kBrand),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "Listo para iniciar",
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: kTextStrong,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Presiona 'Iniciar Ruta' para comenzar\nel seguimiento en el mapa.",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: kTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 2. OVERLAY SUPERIOR
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kCard.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: kBrandSoft,
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          child: const Icon(Icons.person_rounded,
                              color: kBrand),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _ses.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: kTextStrong,
                                ),
                              ),
                              Text(
                                "${_ses.selectedVehicle?.codigoUnidad} · ${_ses.selectedVehicle?.placa}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: kTextSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Stack(
                          children: [
                            IconButton(
                              onPressed: _openViajes,
                              icon: const Icon(Icons.route_rounded, color: kBrand),
                              tooltip: "Mis Viajes",
                            ),
                            if (_viajesPendientes > 0 || _viajeEnCurso != null)
                              Positioned(
                                right: 6,
                                top: 6,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _viajeEnCurso != null ? kSuccess : kWarning,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: kCard, width: 1.5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          onPressed: _showDetails,
                          icon: const Icon(Icons.info_outline_rounded,
                              color: kBrand),
                          tooltip: "Ver Detalles",
                        ),
                        IconButton(
                          onPressed: _logout,
                          icon: const Icon(Icons.logout_rounded,
                              color: kError),
                          tooltip: "Cerrar Sesión",
                        ),
                      ],
                    ),
                    // Banner viaje en curso
                    if (_viajeEnCurso != null) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _openViajes,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: kSuccess.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kSuccess.withOpacity(0.30)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: kSuccess,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Viaje en curso · ${_viajeEnCurso!.codigo}',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: kSuccess,
                                      ),
                                    ),
                                    Text(
                                      _viajeEnCurso!.destinoLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        color: kTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: kSuccess),
                            ],
                          ),
                        ),
                      ),
                    ] else if (_viajesPendientes > 0) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _openViajes,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: kWarning.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: kWarning.withOpacity(0.30)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.event_note_rounded,
                                  size: 16, color: kWarning),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tienes $_viajesPendientes viaje(s) programado(s)',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: kWarning,
                                  ),
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 18, color: kWarning),
                            ],
                          ),
                        ),
                      ),
                    ],

                    if (_running) ...[
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatusBadge(
                              status: _status, isRunning: _running),
                          if (!_autoCenter)
                            TextButton.icon(
                              onPressed: () {
                                setState(() => _autoCenter = true);
                                if (_lastPos != null) {
                                  _mapCtl.move(
                                      LatLng(_lastPos!.latitude,
                                          _lastPos!.longitude),
                                      _mapCtl.camera.zoom);
                                }
                              },
                              icon: const Icon(Icons.my_location, size: 16),
                              label: const Text("Centrar"),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // 3. CARD DISTANCIA AL DESTINO (viaje en curso)
          if (_running && _viajeEnCurso != null && _distanciaDestinoKm >= 0)
            Positioned(
              bottom: 90,
              left: 24,
              right: 24,
              child: GestureDetector(
                onTap: _openViajes,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: kCard.withOpacity(0.96),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kSuccess.withOpacity(0.4)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kSuccess.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.location_on_rounded,
                            color: kSuccess, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Destino · ${_viajeEnCurso!.codigo}',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: kTextSecondary,
                              ),
                            ),
                            Text(
                              _viajeEnCurso!.destinoLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: kTextStrong,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _distanciaDestinoKm < 1
                                ? '${(_distanciaDestinoKm * 1000).toStringAsFixed(0)} m'
                                : '${_distanciaDestinoKm.toStringAsFixed(1)} km',
                            style: GoogleFonts.robotoMono(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: kSuccess,
                            ),
                          ),
                          Text(
                            'al destino',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              color: kTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. FAB INFERIOR
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _running
                    ? ElevatedButton.icon(
                        onPressed: _stop,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text("Detener Ruta"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kError,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24)),
                          textStyle: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold, fontSize: 16),
                          elevation: 0,
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: _start,
                        icon: const Icon(Icons.play_circle_outline),
                        label: const Text("Iniciar Ruta"),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24)),
                          textStyle: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final bool isRunning;
  const _StatusBadge({required this.status, required this.isRunning});

  @override
  Widget build(BuildContext context) {
    final color = isRunning ? kSuccess : kWarning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationMarker extends StatelessWidget {
  const _LocationMarker();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size(120, 120),
          painter: _BeamPainter(color: kBrand.withOpacity(0.5)),
        ),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: kBrand,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DestinationMarker extends StatelessWidget {
  const _DestinationMarker();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Icon(Icons.location_on_rounded, color: kError, size: 40),
        Positioned(
          bottom: 10,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

class _BeamPainter extends CustomPainter {
  final Color color;
  _BeamPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withOpacity(0.0)],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final path = Path();
    path.moveTo(center.dx, center.dy);

    final startAngle = -125 * (math.pi / 180);
    final endAngle = -55 * (math.pi / 180);

    path.arcTo(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      endAngle - startAngle,
      false,
    );
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BeamPainter oldDelegate) => false;
}
