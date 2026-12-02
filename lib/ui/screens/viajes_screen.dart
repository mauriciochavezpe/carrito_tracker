import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants.dart';
import '../../core/models/viaje_info.dart';
import '../../services/tms_api_service.dart';

class ViajesScreen extends StatefulWidget {
  final String token;
  const ViajesScreen({super.key, required this.token});

  @override
  State<ViajesScreen> createState() => _ViajesScreenState();
}

class _ViajesScreenState extends State<ViajesScreen> {
  List<ViajeInfo> _viajes = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final items = await TmsApiService().misViajes(widget.token);
      if (!mounted) return;
      setState(() => _viajes = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? kError : kBrandDark,
    ));
  }

  Future<void> _iniciar(ViajeInfo v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: 'Iniciar Viaje',
        body: '¿Confirmas el inicio del viaje ${v.codigo}?\n\nDestino: ${v.destinoLabel}',
        confirmLabel: 'Iniciar',
        confirmColor: kBrand,
      ),
    );
    if (ok != true) return;

    try {
      await TmsApiService().iniciarViaje(v.id, widget.token);
      _snack('✅ Viaje ${v.codigo} iniciado');
      _load();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _finalizar(ViajeInfo v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: 'Finalizar Viaje',
        body: '¿Confirmas la finalización del viaje ${v.codigo}?',
        confirmLabel: 'Finalizar',
        confirmColor: kSuccess,
      ),
    );
    if (ok != true) return;

    try {
      await TmsApiService().finalizarViaje(v.id, widget.token);
      _snack('✅ Viaje ${v.codigo} finalizado');
      _load();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enCurso     = _viajes.where((v) => v.esEnCurso).toList();
    final programados = _viajes.where((v) => v.esProgramado).toList();
    final pasados     = _viajes.where((v) => v.esFinalizado || v.esCancelado).toList();

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: kBrand),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Mis Viajes',
          style: GoogleFonts.outfit(
            color: kTextStrong,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: kBrand),
            onPressed: _loading ? null : _load,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _load)
              : _viajes.isEmpty
                  ? _EmptyView()
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // ── EN CURSO ──
                          if (enCurso.isNotEmpty) ...[
                            _SectionHeader(
                              label: 'En Curso',
                              count: enCurso.length,
                              color: kSuccess,
                            ),
                            const SizedBox(height: 8),
                            ...enCurso.map((v) => _ViajeCard(
                              viaje: v,
                              onAction: () => _finalizar(v),
                              actionLabel: 'Finalizar',
                              actionColor: kSuccess,
                              actionIcon: Icons.check_circle_outline_rounded,
                            )),
                            const SizedBox(height: 20),
                          ],

                          // ── PROGRAMADOS ──
                          if (programados.isNotEmpty) ...[
                            _SectionHeader(
                              label: 'Programados',
                              count: programados.length,
                              color: kBrand,
                            ),
                            const SizedBox(height: 8),
                            ...programados.map((v) => _ViajeCard(
                              viaje: v,
                              onAction: () => _iniciar(v),
                              actionLabel: 'Iniciar',
                              actionColor: kBrand,
                              actionIcon: Icons.play_circle_outline_rounded,
                            )),
                            const SizedBox(height: 20),
                          ],

                          // ── HISTORIAL ──
                          if (pasados.isNotEmpty) ...[
                            _SectionHeader(
                              label: 'Historial',
                              count: pasados.length,
                              color: kTextSecondary,
                            ),
                            const SizedBox(height: 8),
                            ...pasados.map((v) => _ViajeCard(viaje: v)),
                          ],
                        ],
                      ),
                    ),
    );
  }
}

// ─── Sección header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _SectionHeader({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: kTextStrong,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Viaje card ───────────────────────────────────────────────────────────────

class _ViajeCard extends StatelessWidget {
  final ViajeInfo viaje;
  final VoidCallback? onAction;
  final String? actionLabel;
  final Color? actionColor;
  final IconData? actionIcon;

  const _ViajeCard({
    required this.viaje,
    this.onAction,
    this.actionLabel,
    this.actionColor,
    this.actionIcon,
  });

  Color get _estadoColor {
    switch (viaje.estado) {
      case 'EN_CURSO':    return kSuccess;
      case 'PROGRAMADO':  return kBrand;
      case 'FINALIZADO':  return kTextSecondary;
      case 'CANCELADO':   return kError;
      default:            return kTextSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Código + estado
            Row(
              children: [
                Expanded(
                  child: Text(
                    viaje.codigo,
                    style: GoogleFonts.robotoMono(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: kBrandMid,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _estadoColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: _estadoColor.withOpacity(0.25)),
                  ),
                  child: Text(
                    viaje.estado.replaceAll('_', ' '),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _estadoColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Destino
            _Row(
              icon: Icons.location_on_rounded,
              iconColor: kError,
              child: Text(
                viaje.destinoLabel,
                style: GoogleFonts.outfit(
                  color: kTextStrong,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),

            // Origen
            if (viaje.origenNombre != null) ...[
              const SizedBox(height: 6),
              _Row(
                icon: Icons.warehouse_rounded,
                iconColor: kBrand,
                child: Text(
                  viaje.origenNombre!,
                  style: GoogleFonts.outfit(color: kTextSecondary, fontSize: 13),
                ),
              ),
            ],

            // Vehículo
            if (viaje.vehiculoPlaca != null) ...[
              const SizedBox(height: 6),
              _Row(
                icon: Icons.local_shipping_rounded,
                iconColor: kTextSecondary,
                child: Text(
                  '${viaje.vehiculoPlaca}${viaje.vehiculoTipo != null ? " · ${viaje.vehiculoTipo}" : ""}',
                  style: GoogleFonts.outfit(color: kTextSecondary, fontSize: 13),
                ),
              ),
            ],

            // Fecha
            const SizedBox(height: 6),
            _Row(
              icon: Icons.schedule_rounded,
              iconColor: kTextSecondary,
              child: Text(
                'Programado: ${viaje.fechaProgramadaFmt}',
                style: GoogleFonts.outfit(color: kTextSecondary, fontSize: 12),
              ),
            ),

            // Notas
            if (viaje.notas != null && viaje.notas!.isNotEmpty) ...[
              const SizedBox(height: 6),
              _Row(
                icon: Icons.notes_rounded,
                iconColor: kTextSecondary,
                child: Text(
                  viaje.notas!,
                  style: GoogleFonts.outfit(color: kTextSecondary, fontSize: 12),
                ),
              ),
            ],

            // Botón acción
            if (onAction != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon ?? Icons.play_arrow_rounded, size: 18),
                  label: Text(actionLabel ?? 'Acción'),
                  style: FilledButton.styleFrom(
                    backgroundColor: actionColor ?? kBrand,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Widget child;
  const _Row({required this.icon, required this.iconColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    );
  }
}

// ─── Diálogo confirmación ─────────────────────────────────────────────────────

class _ConfirmDialog extends StatelessWidget {
  final String title;
  final String body;
  final String confirmLabel;
  final Color confirmColor;
  const _ConfirmDialog({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      content: Text(body, style: GoogleFonts.outfit(color: kTextSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: confirmColor),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

// ─── Empty / Error views ──────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: const BoxDecoration(color: kBrandSoft, shape: BoxShape.circle),
            child: const Icon(Icons.route_rounded, size: 56, color: kBrand),
          ),
          const SizedBox(height: 20),
          Text(
            'Sin viajes asignados',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kTextStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Cuando el administrador te asigne\nun viaje, aparecerá aquí.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(fontSize: 14, color: kTextSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: kError),
            const SizedBox(height: 16),
            Text(
              'Error al cargar viajes',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kTextStrong,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 13, color: kTextSecondary),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
