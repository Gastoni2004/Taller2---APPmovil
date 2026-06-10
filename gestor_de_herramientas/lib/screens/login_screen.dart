import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestor_de_herramientas/app_theme.dart';
import 'package:gestor_de_herramientas/screens/option.dart';
import 'package:gestor_de_herramientas/user_roles.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:gestor_de_herramientas/modo_offline.dart';
import 'contrasena.dart';
import 'registro.dart';

class MyCustomForm extends StatefulWidget {
  const MyCustomForm({super.key});

  @override
  State<MyCustomForm> createState() => _MyCustomFormState();
}

class _MyCustomFormState extends State<MyCustomForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _passwordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          body: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, AppColors.background, Color(0xFFEFF6FF)],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 22,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 74,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLight,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.accent.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.handyman_outlined,
                                    size: 42,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Gestor de herramientas',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Iniciar sesion',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 24),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                style: const TextStyle(color: AppColors.text),
                                decoration: const InputDecoration(
                                  labelText: 'Correo electronico',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor ingrese texto';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_passwordVisible,
                                style: const TextStyle(color: AppColors.text),
                                decoration: InputDecoration(
                                  labelText: 'Contrasena',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    tooltip: _passwordVisible
                                        ? 'Ocultar contrasena'
                                        : 'Mostrar contrasena',
                                    icon: Icon(
                                      _passwordVisible
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _passwordVisible = !_passwordVisible;
                                      });
                                    },
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor ingrese texto';
                                  }
                                  if (value.length < 6) {
                                    return 'Por favor ingrese texto';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        FocusScope.of(context).unfocus();
                                        fnIniciarSesion(
                                          _emailController.text,
                                          _passwordController.text,
                                        );
                                      },
                                icon: const Icon(Icons.login),
                                label: const Text('Entrar'),
                              ),
                              const SizedBox(height: 12),
                              const Center(
                                child: Text(
                                  'o',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF303633),
                                  side: BorderSide.none,
                                  minimumSize: const Size(double.infinity, 46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => signInWithGoogle(context),
                                icon: Image.asset(
                                  'assets/images/google.png',
                                  height: 22,
                                ),
                                label: const Text('Continuar con Google'),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (context) => const Contrasena(),
                                    ),
                                  );
                                },
                                child: const Text('Restablecer contraseña'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (context) => const Registro(),
                                    ),
                                  );
                                },
                                child: const Text('Registrarse'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black.withValues(alpha: 0.5),
            child: const Center(
              child: SizedBox(
                height: 60,
                width: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  void fnIniciarSesion(String email, String password) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (email.trim().isEmpty || password.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Por favor, completa todos los campos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final conectado = await ModoOffline.instance.estaConectado();
    if (!conectado) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Sin conexión. Conéctate para iniciar sesión.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      User? user = credential.user;

      if (user == null) {
        throw Exception('Usuario no encontrado');
      }

      await user.reload();
      user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Error al actualizar usuario');
      }

      if (!user.emailVerified) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Correo no verificado'),
            content: const Text(
              'Debes verificar tu correo antes de iniciar sesion. Quieres que te reenviemos el enlace?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await reenviarVerificacion();
                },
                child: const Text('Reenviar enlace'),
              ),
            ],
          ),
        );

        return;
      }

      if (!mounted) return;
      await UserRoles.ensureUserDocument(user);

      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const Principal()),
      );
    } on FirebaseAuthException catch (e) {
      String mensaje = 'Error de autenticacion';

      if (e.code == 'user-not-found') {
        mensaje = 'Usuario no encontrado';
      } else if (e.code == 'wrong-password') {
        mensaje = 'Contrasena incorrecta';
      } else if (e.code == 'invalid-email') {
        mensaje = 'Correo invalido';
      }

      messenger.showSnackBar(
        SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<UserCredential?> signInWithGoogle(BuildContext context) async {
    final conectado = await ModoOffline.instance.estaConectado();
    if (!conectado) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sin conexión. Conéctate para iniciar sesión.'),
          backgroundColor: Colors.red,
        ),
      );
      return null;
    }

    try {
      final googleSignIn = GoogleSignIn(
        serverClientId:
            '470914911392-aepleg72ertndomipb7hj95o5n51nr8m.apps.googleusercontent.com',
      );

      await googleSignIn.signOut();
      final googleUser = await googleSignIn.signIn();

      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );

      if (!context.mounted) return null;

      await UserRoles.ensureUserDocument(result.user!);

      if (!context.mounted) return null;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Principal()),
        (route) => false,
      );

      return result;
    } catch (e) {
      debugPrint('ERROR GOOGLE SIGN-IN: $e');
      return null;
    }
  }

  Future<void> reenviarVerificacion() async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      await credential.user?.sendEmailVerification();
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Correo reenviado. Revisa tu bandeja.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Error al reenviar el correo.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
