import 'package:flutter/material.dart';
import '../../core/models/session_info.dart';
import '../../services/storage_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  late Future<SessionInfo> _f;

  @override
  void initState() {
    super.initState();
    _f = _boot();
  }

  Future<SessionInfo> _boot() async {
    await TokenManager.loadFromPrefs();
    final ses = await Store.loadSession();
    if (ses.loggedIn) {
      try {
        await TokenManager.ensureFresh();
      } catch (_) {}
    }
    return ses;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SessionInfo>(
      future: _f,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final ses = snap.data!;
        if (ses.loggedIn) return TrackerHome(session: ses);
        return const LoginPage();
      },
    );
  }
}
