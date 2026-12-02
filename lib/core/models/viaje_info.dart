class ViajeInfo {
  final int id;
  final String codigo;
  final String estado; // PROGRAMADO | EN_CURSO | FINALIZADO | CANCELADO
  final double destinoLat;
  final double destinoLon;
  final String? destinoDireccion;
  final String? notas;
  final String fechaProgramada;
  final String? fechaInicioReal;
  final String? fechaFinReal;
  final String? vehiculoPlaca;
  final String? vehiculoTipo;
  final String? origenNombre;

  const ViajeInfo({
    required this.id,
    required this.codigo,
    required this.estado,
    required this.destinoLat,
    required this.destinoLon,
    this.destinoDireccion,
    this.notas,
    required this.fechaProgramada,
    this.fechaInicioReal,
    this.fechaFinReal,
    this.vehiculoPlaca,
    this.vehiculoTipo,
    this.origenNombre,
  });

  factory ViajeInfo.fromJson(Map<String, dynamic> j) {
    double parseDbl(dynamic v, double fallback) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    String s(dynamic v) => (v ?? '').toString().trim();

    return ViajeInfo(
      id:                j['id'] is int ? j['id'] : int.tryParse(s(j['id'])) ?? 0,
      codigo:            s(j['codigo']),
      estado:            s(j['estado']).isEmpty ? 'PROGRAMADO' : s(j['estado']),
      destinoLat:        parseDbl(j['destino_lat'], 0),
      destinoLon:        parseDbl(j['destino_lon'], 0),
      destinoDireccion:  j['destino_direccion'] != null ? s(j['destino_direccion']) : null,
      notas:             j['notas'] != null ? s(j['notas']) : null,
      fechaProgramada:   s(j['fecha_programada']),
      fechaInicioReal:   j['fecha_inicio_real'] != null ? s(j['fecha_inicio_real']) : null,
      fechaFinReal:      j['fecha_fin_real'] != null ? s(j['fecha_fin_real']) : null,
      vehiculoPlaca:     j['vehiculo_placa'] != null ? s(j['vehiculo_placa']) : null,
      vehiculoTipo:      j['vehiculo_tipo'] != null ? s(j['vehiculo_tipo']) : null,
      origenNombre:      j['origen_nombre'] != null ? s(j['origen_nombre']) : null,
    );
  }

  bool get esProgramado  => estado == 'PROGRAMADO';
  bool get esEnCurso     => estado == 'EN_CURSO';
  bool get esFinalizado  => estado == 'FINALIZADO';
  bool get esCancelado   => estado == 'CANCELADO';

  String get destinoLabel {
    if (destinoDireccion != null && destinoDireccion!.isNotEmpty) {
      return destinoDireccion!;
    }
    return '${destinoLat.toStringAsFixed(5)}, ${destinoLon.toStringAsFixed(5)}';
  }

  String get fechaProgramadaFmt {
    try {
      final d = DateTime.parse(fechaProgramada).toLocal();
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} $h:$m';
    } catch (_) {
      return fechaProgramada;
    }
  }
}
