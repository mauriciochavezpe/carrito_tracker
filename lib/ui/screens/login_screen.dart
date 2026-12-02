import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants.dart';
import '../../services/tms_api_service.dart';
import '../../services/storage_service.dart';
import 'home_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _loading = false;
  bool _hidePass = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _doLogin() async {
    final usuario = _userCtrl.text.trim();
    final password = _passCtrl.text;

    if (usuario.isEmpty || password.isEmpty) {
      _toast("Ingresa usuario y contraseña.");
      return;
    }

    setState(() => _loading = true);

    try {
      final resp = await TmsApiService().login(usuario, password);

      if (resp.vehiculo == null) {
        _toast("Sin vehículo asignado. Contacta al administrador.");
        return;
      }

      final tokenInfo = resp.toTokenInfo();
      kTrackingToken = tokenInfo.token;
      kTokenExpSec = tokenInfo.exp;

      final ses = resp.toSession();

      await Store.saveSession(ses);
      await Store.saveTokens(
        msuiteToken: tokenInfo.token,
        trackingToken: tokenInfo.token,
        expSec: tokenInfo.exp,
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => TrackerHome(session: ses)),
      );
    } catch (e) {
      _toast("Error: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: kBrandSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_shipping_rounded,
                    size: 60, color: kBrand),
              ),
              const SizedBox(height: 24),
              Text(
                "Carrito Tracker",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: kBrand,
                  letterSpacing: -1.0,
                ),
              ),
              Text(
                "Llama Gas — Seguimiento GPS",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: kTextSecondary,
                ),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _userCtrl,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: "Usuario",
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passCtrl,
                obscureText: _hidePass,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: "Contraseña",
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _hidePass ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _hidePass = !_hidePass),
                  ),
                ),
                onSubmitted: (_) => _doLogin(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading ? null : _doLogin,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Ingresar"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
