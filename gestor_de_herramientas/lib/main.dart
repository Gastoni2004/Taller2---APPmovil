import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'firebase_options.dart';
import 'package:gestor_de_herramientas/screens/login_screen.dart';
import 'package:gestor_de_herramientas/screens/option.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AuthGate(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: ConnectivityBanner(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}

class ConnectivityBanner extends StatefulWidget {
  final Widget child;
  const ConnectivityBanner({super.key, required this.child});

  @override
  State<ConnectivityBanner> createState() => _ConnectivityBannerState();
}

class _ConnectivityBannerState extends State<ConnectivityBanner> {
  final _offline = ModoOffline.instance;
  StreamSubscription<bool>? _subscription;
  Timer? _timerOcultar;
  bool _conectado = true;
  bool _mostrarBanner = true;
  int _pendientes = 0;
  bool _sincronizando = false;

  @override
  void initState() {
    super.initState();
    _iniciarConexion();
  }

  Future<void> _iniciarConexion() async {
    _conectado = await _offline.estaConectado();
    _pendientes = await _offline.contarPendientes();
    if (mounted) setState(() {});

    _ocultarSiConectado();
    if (_conectado) _sincronizar();

    _subscription = _offline.estadoConexion().listen((conectado) {
      if (!mounted) return;
      setState(() {
        _conectado = conectado;
        _mostrarBanner = true;
      });
      _ocultarSiConectado();
      if (conectado) _sincronizar();
    });
  }

  void _ocultarSiConectado() {
    _timerOcultar?.cancel();
    if (_conectado) {
      _timerOcultar = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _mostrarBanner = false);
      });
    }
  }

  Future<void> _sincronizar() async {
    if (_sincronizando) return;
    _sincronizando = true;
    final cantidad = await _offline.sincronizarPendientes();
    final pendientes = await _offline.contarPendientes();
    _sincronizando = false;
    if (!mounted) return;
    setState(() => _pendientes = pendientes);
    if (cantidad > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.accent,
          content: Text('Se sincronizaron $cantidad registros pendientes'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timerOcultar?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _conectado ? AppColors.accent : AppColors.warning;
    final texto = _conectado
        ? 'Con conexion'
        : 'Sin conexion - se guardara en SQLite';
    final pendientes = _pendientes == 0 ? '' : ' ($_pendientes pendientes)';

    return Column(
      children: [
        if (_mostrarBanner)
          Container(
            width: double.infinity,
            color: color,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 4,
              bottom: 8,
              left: 12,
              right: 12,
            ),
            child: Text(
              '$texto$pendientes',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) return const MyCustomForm();

        if (!user.emailVerified) return const MyCustomForm();

        return const Principal();
      },
    );
  }
}
